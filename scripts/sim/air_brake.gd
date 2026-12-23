class_name AirBrakeSystem
extends RefCounted

## Air brakes for heavy vehicles: tank pressure, compressor refill, apply delay.

var max_bar := 8.0
var tank_bar := 8.0
var compressor_bar_s := 0.20
var apply_bar := 0.0
var brake_input := 0.0


func setup(capacity_l: float = 80.0) -> void:
    max_bar = clampf(6.0 + capacity_l / 40.0, 6.0, 12.0)
    tank_bar = max_bar
    apply_bar = 0.0


func step(dt: float, engine_running: bool, input: float) -> void:
    if dt <= 0.0:
        return
    brake_input = clampf(input, 0.0, 1.0)
    var target := brake_input * max_bar * 0.6
    apply_bar = move_toward(apply_bar, target, dt * 4.0)
    tank_bar = maxf(0.0, tank_bar - brake_input * 0.35 * dt)
    if engine_running:
        tank_bar = minf(max_bar, tank_bar + compressor_bar_s * dt)


func brake_factor() -> float:
    if tank_bar < 1.5:
        return 0.0
    var apply := clampf(apply_bar / (max_bar * 0.5), 0.0, 1.0)
    return apply * clampf(tank_bar / 2.0, 0.0, 1.0)


func low_pressure() -> bool:
    return tank_bar < 3.0
