class_name TrafficCar
extends Node3D

const HALF_LENGTH := 130.0

var axis := "z"
var offset := 0.0
var direction := 1
var speed := 10.0
var progress := 0.0
var moving := true
var color := Color(0.4, 0.5, 0.7)


func setup(p_axis: String, p_offset: float, p_direction: int, p_start: float,
        p_speed: float, p_color: Color) -> void:
    axis = p_axis if p_axis in ["x", "z"] else "z"
    offset = p_offset
    direction = 1 if p_direction >= 0 else -1
    progress = p_start
    speed = maxf(0.0, p_speed)
    color = p_color
    if get_child_count() == 0:
        _build()
    _place()


func _ready() -> void:
    if get_child_count() == 0:
        _build()
        _place()


func advance(dt: float) -> void:
    if not moving or dt <= 0.0:
        return
    progress += float(direction) * speed * dt
    while progress > HALF_LENGTH:
        progress -= HALF_LENGTH * 2.0
    while progress < -HALF_LENGTH:
        progress += HALF_LENGTH * 2.0
    _place()


func _place() -> void:
    if axis == "z":
        position = Vector3(offset, 0.0, progress)
        rotation_degrees.y = 0.0 if direction < 0 else 180.0
    else:
        position = Vector3(progress, 0.0, offset)
        rotation_degrees.y = 90.0 if direction < 0 else -90.0


func _build() -> void:
    var body_node := StaticBody3D.new()
    body_node.collision_layer = 1
    body_node.collision_mask = 0
    add_child(body_node)
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(1.8, 1.4, 4.0)
    shape.shape = box
    shape.position.y = 0.9
    body_node.add_child(shape)
    var body := MeshInstance3D.new()
    var body_mesh := BoxMesh.new()
    body_mesh.size = Vector3(1.8, 0.8, 4.0)
    body.mesh = body_mesh
    body.position.y = 0.75
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.55
    mat.metallic = 0.2
    body.material_override = mat
    add_child(body)
    var cabin := MeshInstance3D.new()
    var cabin_mesh := BoxMesh.new()
    cabin_mesh.size = Vector3(1.55, 0.55, 1.9)
    cabin.mesh = cabin_mesh
    cabin.position = Vector3(0.0, 1.35, -0.15)
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.10, 0.14, 0.18)
    glass.metallic = 0.5
    cabin.material_override = glass
    add_child(cabin)
    var wheel_mesh := CylinderMesh.new()
    wheel_mesh.top_radius = 0.32
    wheel_mesh.bottom_radius = 0.32
    wheel_mesh.height = 0.22
    var wheel_mat := StandardMaterial3D.new()
    wheel_mat.albedo_color = Color(0.05, 0.05, 0.05)
    for x in [-0.82, 0.82]:
        for z in [-1.25, 1.25]:
            var wheel := MeshInstance3D.new()
            wheel.mesh = wheel_mesh
            wheel.material_override = wheel_mat
            wheel.rotation_degrees.z = 90.0
            wheel.position = Vector3(x, 0.32, z)
            add_child(wheel)
