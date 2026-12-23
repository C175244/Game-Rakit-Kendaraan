class_name ThermalModel
extends RefCounted

const CP_WATER := 4180.0

var coolant_c := 25.0
var oil_c := 25.0
var ambient_c := 25.0
var radiator_ua := 620.0
var coolant_mass_kg := 6.0
var fan_on := true
var thermostat_open_c := 82.0
var damaged := false


func _init(engine: EngineModel = null) -> void:
    if engine != null:
        var cooling: Dictionary = engine.spec.get("cooling", {})
        radiator_ua = float(cooling.get("radiator_ua_w_per_k", 620.0))
        coolant_mass_kg = float(cooling.get("coolant_mass_kg", 6.0))


func airflow_factor(speed_ms: float) -> float:
    var factor := clampf(0.35 + speed_ms / 25.0, 0.35, 1.7)
    if fan_on and speed_ms < 5.0:
        factor = maxf(factor, 0.6)
    return factor


func step(dt: float, heat_w: float, speed_ms: float) -> void:
    if dt <= 0.0:
        return
    var open := clampf((coolant_c - thermostat_open_c) / 8.0, 0.05, 1.0)
    var q_out := radiator_ua * airflow_factor(speed_ms) * open * maxf(0.0, coolant_c - ambient_c)
    var delta := (heat_w - q_out) / (coolant_mass_kg * CP_WATER) * dt
    coolant_c = clampf(coolant_c + delta, ambient_c - 10.0, 260.0)
    oil_c = lerpf(oil_c, coolant_c + 12.0, clampf(dt * 0.02, 0.0, 1.0))
    if coolant_c > 118.0:
        damaged = true


func status() -> String:
    if coolant_c >= 118.0:
        return "critical"
    if coolant_c >= 108.0:
        return "overheat"
    if coolant_c >= 98.0:
        return "hot"
    if coolant_c < 60.0:
        return "cold"
    return "normal"


func is_overheating() -> bool:
    return coolant_c >= 108.0


func power_derate() -> float:
    if coolant_c <= 105.0:
        return 1.0
    return clampf(1.0 - (coolant_c - 105.0) * 0.03, 0.5, 1.0)


func reset(temp: float = 25.0) -> void:
    coolant_c = temp
    oil_c = temp
    damaged = false
