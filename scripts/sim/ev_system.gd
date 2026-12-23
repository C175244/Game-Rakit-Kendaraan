class_name EVSystem
extends RefCounted

const CELL_NOMINAL_V := 3.7
const CELL_MASS_KG := 0.75
const CELL_HEAT_CAPACITY := 900.0
const REGEN_EFFICIENCY := 0.70
const MOTOR_EFFICIENCY := 0.93
const INVERTER_EFFICIENCY := 0.95


static func default_config() -> Dictionary:
    return {
        "cells_series": 96,
        "cells_parallel": 4,
        "cell_ah": 50.0,
        "bms": true,
        "cooling": true,
        "regen": true,
        "inverter_max_kw": 150.0,
        "inverter_eff": 0.95,
        "charger_kw": 11.0,
        "hybrid": false,
        "assist_kw": 40.0,
    }


var cells_series := 96
var cells_parallel := 4
var cell_ah := 50.0
var bms_enabled := true
var cooling_on := true
var regen_enabled := true
var inverter_max_kw := 150.0
var inverter_eff := 0.95
var charger_kw := 11.0
var hybrid := false
var assist_kw := 40.0
var soc := 1.0
var temp_c := 25.0
var ambient_c := 25.0
var regen_kw_now := 0.0
var charge_kw_now := 0.0


func _init(data: Dictionary = {}) -> void:
    setup(data)


func setup(data: Dictionary) -> void:
    var base := default_config()
    cells_series = clampi(int(data.get("cells_series", base["cells_series"])), 20, 200)
    cells_parallel = clampi(int(data.get("cells_parallel", base["cells_parallel"])), 1, 12)
    cell_ah = clampf(float(data.get("cell_ah", base["cell_ah"])), 5.0, 300.0)
    bms_enabled = bool(data.get("bms", base["bms"]))
    cooling_on = bool(data.get("cooling", base["cooling"]))
    regen_enabled = bool(data.get("regen", base["regen"]))
    inverter_max_kw = clampf(float(data.get("inverter_max_kw", base["inverter_max_kw"])), 5.0, 600.0)
    inverter_eff = clampf(float(data.get("inverter_eff", base["inverter_eff"])), 0.80, 0.99)
    charger_kw = clampf(float(data.get("charger_kw", base["charger_kw"])), 1.0, 350.0)
    hybrid = bool(data.get("hybrid", base["hybrid"]))
    assist_kw = clampf(float(data.get("assist_kw", base["assist_kw"])), 0.0, 400.0)


func config() -> Dictionary:
    return {
        "cells_series": cells_series, "cells_parallel": cells_parallel,
        "cell_ah": cell_ah, "bms": bms_enabled, "cooling": cooling_on,
        "regen": regen_enabled, "inverter_max_kw": inverter_max_kw,
        "inverter_eff": inverter_eff, "charger_kw": charger_kw,
        "hybrid": hybrid, "assist_kw": assist_kw,
    }


func pack_voltage() -> float:
    return float(cells_series) * CELL_NOMINAL_V


func energy_kwh() -> float:
    return pack_voltage() * float(cells_parallel) * cell_ah / 1000.0


func cell_count() -> int:
    return cells_series * cells_parallel


func pack_mass_kg() -> float:
    return float(cell_count()) * CELL_MASS_KG


func discharge_limit_kw() -> float:
    var limit := energy_kwh() * 3.0
    if not bms_enabled:
        return limit * 0.65
    return limit * temperature_factor()


func temperature_factor() -> float:
    if not bms_enabled:
        return 0.80
    if temp_c > 55.0:
        return clampf(1.0 - (temp_c - 55.0) * 0.03, 0.25, 1.0)
    if temp_c < 0.0:
        return clampf(0.80 + temp_c * 0.02, 0.35, 0.80)
    return 1.0


func available_power_kw() -> float:
    return minf(inverter_max_kw, discharge_limit_kw()) * inverter_eff


func power_factor(requested_kw: float) -> float:
    if requested_kw <= 0.0:
        return 1.0
    if soc <= 0.01:
        return 0.0
    return clampf(available_power_kw() / requested_kw, 0.0, 1.0)


func is_hot() -> bool:
    return temp_c >= 55.0


func is_empty() -> bool:
    return soc <= 0.01


func step(dt: float, power_kw: float, speed_ms: float, cooling_flow: float = 1.0) -> void:
    if dt <= 0.0:
        return
    var draw := maxf(0.0, power_kw) / maxf(0.05, inverter_eff * MOTOR_EFFICIENCY)
    var used_kwh := draw * dt / 3600.0
    soc = clampf(soc - used_kwh / maxf(0.1, energy_kwh()), 0.0, 1.0)
    _thermal(dt, draw * 1000.0, power_kw * 1000.0, speed_ms, cooling_flow)


func charge(dt: float, kw: float = -1.0) -> float:
    if dt <= 0.0:
        return 0.0
    var target := charger_kw if kw < 0.0 else clampf(kw, 0.0, 350.0)
    var limit_c := energy_kwh() * (1.0 if bms_enabled else 0.5)
    var accepted := minf(target, limit_c)
    if bms_enabled and temp_c > 55.0:
        accepted *= 0.35
    if bms_enabled and temp_c < 0.0:
        accepted *= 0.5
    accepted = minf(accepted, maxf(0.0, (1.0 - soc) * energy_kwh() * 3600.0 / dt))
    soc = clampf(soc + accepted * dt / 3600.0 / maxf(0.1, energy_kwh()), 0.0, 1.0)
    charge_kw_now = accepted
    _thermal(dt, accepted * 1000.0 * 0.08, 0.0, 0.0, 1.0)
    return accepted


func charge_full() -> void:
    soc = 1.0
    charge_kw_now = 0.0


func regen(dt: float, brake: float, speed_ms: float) -> float:
    regen_kw_now = 0.0
    if dt <= 0.0 or not regen_enabled or brake <= 0.0 or speed_ms < 1.0:
        return 0.0
    if soc >= 0.98 or is_hot():
        return 0.0
    var speed_factor := clampf(speed_ms / 25.0, 0.0, 1.0)
    var wheel_kw := brake * 60.0 * speed_factor
    var accepted := minf(wheel_kw * REGEN_EFFICIENCY, available_power_kw() * 0.6)
    var added := accepted * dt / 3600.0 / maxf(0.1, energy_kwh())
    soc = clampf(soc + added, 0.0, 0.98)
    regen_kw_now = accepted
    _thermal(dt, accepted * 1000.0 * 0.10, 0.0, speed_ms, 1.0)
    return accepted


func assist_torque_nm(rpm: float, throttle: float) -> float:
    if not hybrid or assist_kw <= 0.0 or soc <= 0.10 or throttle <= 0.0:
        return 0.0
    var kw := minf(assist_kw, available_power_kw()) * clampf(throttle, 0.0, 1.0)
    if kw <= 0.0:
        return 0.0
    return kw * 1000.0 / maxf(10.0, rpm * TAU / 60.0)


func hybrid_draw_kw(rpm: float, throttle: float) -> float:
    var torque := assist_torque_nm(rpm, throttle)
    return torque * maxf(0.0, rpm) * TAU / 60.0 / 1000.0


func _thermal(dt: float, loss_w: float, output_w: float, speed_ms: float, cooling_flow: float) -> void:
    var airflow := clampf(0.4 + speed_ms / 25.0, 0.4, 1.6)
    var cooling := (1500.0 if cooling_on else 25.0) * airflow * clampf(cooling_flow, 0.2, 1.2)
    var internal := output_w * 0.02
    var heat := loss_w + internal
    var mass := maxf(20.0, pack_mass_kg())
    var delta := (heat - cooling * maxf(0.0, temp_c - ambient_c)) / (mass * CELL_HEAT_CAPACITY) * dt
    temp_c = clampf(temp_c + delta, ambient_c - 15.0, 95.0)
