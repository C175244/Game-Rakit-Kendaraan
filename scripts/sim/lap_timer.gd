class_name LapTimer
extends RefCounted

var center := Vector2.ZERO
var min_radius := 12.0
var max_radius := 45.0
var lap_count := 0
var lap_time_s := 0.0
var last_lap_s := 0.0
var best_lap_s := 0.0
var _prev_angle := 0.0
var _angle := 0.0
var _started := false


func _init(p_center: Vector2 = Vector2.ZERO, p_min_radius: float = 12.0,
        p_max_radius: float = 45.0) -> void:
    center = p_center
    min_radius = p_min_radius
    max_radius = p_max_radius


func reset(pos: Vector3) -> void:
    _prev_angle = _angle_of(pos)
    _angle = 0.0
    lap_time_s = 0.0
    _started = true


func step(pos: Vector3, dt: float) -> bool:
    if not _started:
        reset(pos)
        return false
    var radius := Vector2(pos.x, pos.z).distance_to(center)
    var angle := _angle_of(pos)
    var delta := wrapf(angle - _prev_angle, -PI, PI)
    _prev_angle = angle
    if radius < min_radius or radius > max_radius:
        return false
    if delta > 0.0:
        _angle += delta
    if _angle >= TAU:
        _angle -= TAU
        last_lap_s = lap_time_s
        if best_lap_s <= 0.0 or last_lap_s < best_lap_s:
            best_lap_s = last_lap_s
        lap_count += 1
        lap_time_s = 0.0
        return true
    lap_time_s += dt
    return false


func _angle_of(pos: Vector3) -> float:
    return atan2(pos.z - center.y, pos.x - center.x)


func lap_number() -> int:
    return lap_count + 1


static func format_time(seconds: float) -> String:
    var total := maxf(0.0, seconds)
    var minutes := int(total / 60.0)
    var rest := total - float(minutes) * 60.0
    return "%02d:%04.1f" % [minutes, rest]
