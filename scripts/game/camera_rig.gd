class_name CameraRig
extends Camera3D

var target: Car
var mode := 1  # 0 first person, 1 third person, 2 drone
var distance := 6.8
var height := 2.4
var drone_yaw := 0.6
var drone_pitch := -0.35
var drone_distance := 9.0
var _drag_last := Vector2.ZERO
var _dragging := false


func _ready() -> void:
    fov = 72.0
    near = 0.08
    far = 800.0
    current = true


func cycle_mode() -> void:
    mode = (mode + 1) % 3


func _process(dt: float) -> void:
    if target == null:
        return
    match mode:
        0:
            _first_person(dt)
        1:
            _third_person(dt)
        _:
            _drone(dt)


func _first_person(dt: float) -> void:
    var basis := target.global_transform.basis
    var desired := target.global_position + basis * Vector3(0.34, 0.78, -0.15)
    global_position = global_position.lerp(desired, clampf(dt * 14.0, 0.0, 1.0))
    look_at(target.global_position + basis * Vector3(0.0, 0.75, -12.0), Vector3.UP)


func _third_person(dt: float) -> void:
    var basis := target.global_transform.basis
    var desired := target.global_position + basis * Vector3(0.0, height, distance)
    global_position = global_position.lerp(desired, clampf(dt * 5.0, 0.0, 1.0))
    look_at(target.global_position + Vector3.UP * 1.0, Vector3.UP)


func _drone(dt: float) -> void:
    var offset := Vector3(
        cos(drone_pitch) * sin(drone_yaw),
        sin(drone_pitch),
        cos(drone_pitch) * cos(drone_yaw)) * drone_distance
    var desired := target.global_position + offset
    global_position = global_position.lerp(desired, clampf(dt * 6.0, 0.0, 1.0))
    look_at(target.global_position, Vector3.UP)


func handle_drag(relative: Vector2) -> void:
    if mode != 2:
        return
    drone_yaw -= relative.x * 0.01
    drone_pitch = clampf(drone_pitch - relative.y * 0.006, -1.2, 0.5)


func handle_zoom(factor: float) -> void:
    drone_distance = clampf(drone_distance * factor, 3.0, 40.0)
