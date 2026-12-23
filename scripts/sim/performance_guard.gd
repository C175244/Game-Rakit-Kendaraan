class_name PerformanceGuard
extends RefCounted

## Drops 3D resolution when FPS stays low, and restores it when there is room.

const LOW_FPS := 30.0
const HIGH_FPS := 55.0
const LOW_SECONDS := 4.0
const HIGH_SECONDS := 10.0
const MIN_SCALE := 0.55
const STEP := 0.15

var base_scale := 0.85
var scale := 0.85
var low_time := 0.0
var high_time := 0.0


func _init(initial_scale: float = 0.85) -> void:
    base_scale = clampf(initial_scale, MIN_SCALE, 1.0)
    scale = base_scale


func update(fps: float, dt: float) -> float:
    if fps <= 0.0:
        return scale
    if fps < LOW_FPS:
        low_time += dt
        high_time = 0.0
        if low_time >= LOW_SECONDS:
            low_time = 0.0
            scale = maxf(MIN_SCALE, scale - STEP)
    elif fps > HIGH_FPS:
        high_time += dt
        low_time = 0.0
        if high_time >= HIGH_SECONDS:
            high_time = 0.0
            scale = minf(base_scale, scale + STEP)
    else:
        low_time = maxf(0.0, low_time - dt * 0.5)
        high_time = maxf(0.0, high_time - dt * 0.5)
    return scale


static func scale_for_quality(quality: String) -> float:
    return {"low": 0.65, "medium": 0.85, "high": 1.0}.get(quality, 0.85)
