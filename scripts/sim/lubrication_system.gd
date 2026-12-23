class_name LubricationSystem
extends RefCounted

var oil_pressure_kpa := 240.0
var oil_temp_c := 90.0
var film_strength := 1.0
var wear_added := 0.0


func step(dt: float, rpm: float, throttle: float, oil_life: float,
        coolant_c: float, pump_factor: float = 1.0) -> void:
    var target_temp := coolant_c + 8.0 + throttle * 14.0
    oil_temp_c = lerpf(oil_temp_c, target_temp, clampf(dt * 0.08, 0.0, 1.0))
    var viscosity := clampf(1.0 - (oil_temp_c - 90.0) * 0.0035, 0.62, 1.15)
    var pump := clampf(pump_factor, 0.05, 1.2)
    var pressure := (95.0 + rpm * 0.085) * viscosity * pump
    pressure *= lerpf(0.55, 1.0, clampf(oil_life, 0.0, 1.0))
    oil_pressure_kpa = clampf(pressure, 15.0, 650.0)
    film_strength = clampf(oil_pressure_kpa / 300.0 * lerpf(0.55, 1.0,
        clampf(oil_life, 0.0, 1.0)), 0.12, 1.0)
    var load := clampf(rpm / 6500.0, 0.0, 1.4) * (0.35 + throttle * 0.65)
    wear_added = maxf(0.0, 1.0 - film_strength) * load * dt * 0.002


func power_factor() -> float:
    return clampf(0.72 + film_strength * 0.28, 0.72, 1.0)


func friction_factor() -> float:
    return clampf(0.80 + film_strength * 0.20, 0.80, 1.0)


func status() -> String:
    if oil_pressure_kpa < 90.0:
        return "low"
    if oil_temp_c > 125.0:
        return "hot"
    return "ok"
