class_name BuildMode
extends Node3D

## Simple assembly mode: place structural parts on a snapping grid, rotate,
## delete, measure and undo. Parts add real mass to the driven car.

signal closed

const PARTS := {
    "chassis_rail": {"name": "Rangka", "mass_kg": 40.0, "size": Vector3(0.12, 0.12, 2.4),
        "color": Color(0.35, 0.36, 0.38)},
    "body_panel": {"name": "Panel bodi", "mass_kg": 12.0, "size": Vector3(1.2, 0.05, 1.2),
        "color": Color(0.72, 0.24, 0.18)},
    "seat": {"name": "Jok", "mass_kg": 8.0, "size": Vector3(0.5, 0.55, 0.55),
        "color": Color(0.16, 0.18, 0.22)},
    "fuel_tank": {"name": "Tangki bahan bakar", "mass_kg": 15.0, "size": Vector3(0.7, 0.35, 1.0),
        "color": Color(0.55, 0.58, 0.62)},
    "roll_cage": {"name": "Roll cage", "mass_kg": 25.0, "size": Vector3(1.2, 1.0, 1.4),
        "color": Color(0.80, 0.62, 0.18)},
    "engine_mount": {"name": "Dudukan mesin", "mass_kg": 6.0, "size": Vector3(0.5, 0.3, 0.5),
        "color": Color(0.28, 0.42, 0.55)},
}

var parts: Array = []
var _undo: Array = []
var _redo: Array = []
var _selected := -1
var _part_type := "chassis_rail"
var _snap := true
var _measure := false
var _measure_start := Vector3.ZERO
var _measure_label: Label
var _info: Label
var _camera: Camera3D
var _yaw := 0.7
var _pitch := 0.55
var _distance := 9.0
var _dragging := false
var _layer: CanvasLayer


func _ready() -> void:
    _build_environment()
    _build_grid()
    _camera = Camera3D.new()
    _camera.fov = 60.0
    _camera.current = true
    add_child(_camera)
    _build_ui()
    _load_existing()
    _refresh()


func _build_environment() -> void:
    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.10, 0.14, 0.20)
    sky_mat.sky_horizon_color = Color(0.22, 0.28, 0.34)
    sky.sky_material = sky_mat
    environment.sky = sky
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    environment.ambient_light_energy = 0.9
    env.environment = environment
    add_child(env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-50.0, -40.0, 0.0)
    sun.light_energy = 1.1
    sun.shadow_enabled = true
    add_child(sun)


func _build_grid() -> void:
    var body := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(60.0, 1.0, 60.0)
    shape.shape = box
    shape.position = Vector3(0.0, -0.5, 0.0)
    body.add_child(shape)
    add_child(body)

    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(40.0, 40.0)
    ground.mesh = plane
    var ground_mat := StandardMaterial3D.new()
    ground_mat.albedo_color = Color(0.16, 0.19, 0.23)
    ground_mat.roughness = 0.95
    ground.material_override = ground_mat
    ground.position = Vector3(0.0, -0.001, 0.0)
    add_child(ground)
    for i in range(-20, 21):
        for axis in [0, 1]:
            var line := MeshInstance3D.new()
            var mesh := BoxMesh.new()
            mesh.size = Vector3(0.03, 0.01, 40.0) if axis == 0 else Vector3(40.0, 0.01, 0.03)
            line.mesh = mesh
            var line_mat := StandardMaterial3D.new()
            var major := i % 5 == 0
            line_mat.albedo_color = Color(0.45, 0.52, 0.6) if major else Color(0.24, 0.28, 0.33)
            line.material_override = line_mat
            line.position = Vector3(float(i), 0.005, 0.0) if axis == 0 else Vector3(0.0, 0.005, float(i))
            add_child(line)


func _build_ui() -> void:
    _layer = CanvasLayer.new()
    add_child(_layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _layer.add_child(root)

    var palette := VBoxContainer.new()
    palette.position = Vector2(16.0, 16.0)
    palette.add_theme_constant_override("separation", 6)
    root.add_child(palette)

    var title := Label.new()
    title.text = GameState.t("build_title")
    title.add_theme_font_size_override("font_size", 22)
    palette.add_child(title)

    for key in PARTS.keys():
        var button := Button.new()
        button.text = "%s (%.0f kg)" % [String(PARTS[key]["name"]), float(PARTS[key]["mass_kg"])]
        button.custom_minimum_size = Vector2(220.0, 38.0)
        button.pressed.connect(func():
            _part_type = String(key)
            _refresh())
        palette.add_child(button)

    var actions := HBoxContainer.new()
    actions.position = Vector2(16.0, 16.0 + 300.0)
    actions.add_theme_constant_override("separation", 6)
    root.add_child(actions)
    _action_button(actions, GameState.t("rotate"), _rotate_selected)
    _action_button(actions, GameState.t("delete"), _delete_selected)
    _action_button(actions, GameState.t("undo"), _undo_last)
    _action_button(actions, GameState.t("redo"), _redo_last)
    _action_button(actions, GameState.t("measure"), _toggle_measure)
    _action_button(actions, GameState.t("snap"), _toggle_snap)
    _action_button(actions, GameState.t("save"), _save)
    _action_button(actions, GameState.t("back"), func(): closed.emit())

    _info = Label.new()
    _info.position = Vector2(16.0, 620.0)
    _info.add_theme_font_size_override("font_size", 16)
    root.add_child(_info)

    _measure_label = Label.new()
    _measure_label.position = Vector2(16.0, 650.0)
    _measure_label.add_theme_font_size_override("font_size", 16)
    _measure_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.35))
    root.add_child(_measure_label)


func _action_button(parent: Node, text: String, callback: Callable) -> void:
    var button := Button.new()
    button.text = text
    button.custom_minimum_size = Vector2(84.0, 40.0)
    button.pressed.connect(callback)
    parent.add_child(button)


func _load_existing() -> void:
    var data := GameState.blueprint
    if data.has("parts"):
        for part in data["parts"]:
            _add_part_node(part)


func _add_part_node(part: Dictionary) -> void:
    var type := String(part.get("type", "chassis_rail"))
    var def: Dictionary = PARTS.get(type, PARTS["chassis_rail"])
    var node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = def["size"]
    node.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = def["color"]
    mat.metallic = 0.3
    mat.roughness = 0.6
    node.material_override = mat
    var pos: Array = part.get("pos", [0, 0, 0])
    node.position = Vector3(float(pos[0]), float(pos[1]) + float(def["size"].y) * 0.5,
        float(pos[2]))
    node.rotation.y = deg_to_rad(float(part.get("rot_y", 0.0)))
    add_child(node)
    part["node"] = node
    parts.append(part)


func _refresh() -> void:
    var total_mass := 0.0
    for part in parts:
        total_mass += float(part.get("mass_kg", 0.0))
        var node: MeshInstance3D = part.get("node")
        if node != null:
            node.modulate = Color(1.0, 0.85, 0.4) if parts.find(part) == _selected else Color.WHITE
    _info.text = "%s: %s | %s %d | %s %.1f kg | %s %s" % [
        GameState.t("part_list"), String(PARTS[_part_type]["name"]),
        GameState.t("selected"), _selected,
        GameState.t("mass"), total_mass,
        GameState.t("snap"), "on" if _snap else "off"]


func _process(dt: float) -> void:
    var offset := Vector3(
        cos(_pitch) * sin(_yaw),
        sin(_pitch),
        cos(_pitch) * cos(_yaw)) * _distance
    var target := Vector3(0.0, 0.5, 0.0)
    _camera.global_position = _camera.global_position.lerp(target + offset, clampf(dt * 8.0, 0.0, 1.0))
    _camera.look_at(target, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
            _dragging = true
            _handle_click(event.position)
        elif event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
            _dragging = false
        elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
            _distance = maxf(3.0, _distance - 0.6)
        elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            _distance = minf(30.0, _distance + 0.6)
    elif event is InputEventMouseMotion and _dragging:
        _yaw -= event.relative.x * 0.008
        _pitch = clampf(_pitch - event.relative.y * 0.005, 0.12, 1.35)
    elif event is InputEventScreenTouch and event.pressed:
        _handle_click(event.position)
    elif event is InputEventScreenDrag:
        _yaw -= event.relative.x * 0.008
        _pitch = clampf(_pitch - event.relative.y * 0.005, 0.12, 1.35)


func _handle_click(screen_pos: Vector2) -> void:
    var origin := _camera.project_ray_origin(screen_pos)
    var direction := _camera.project_ray_normal(screen_pos)
    var plane := Plane(Vector3.UP, 0.0)
    var hit: Variant = plane.intersects_ray(origin, direction)
    if hit == null:
        return
    var point: Vector3 = hit
    if _measure:
        if _measure_start == Vector3.ZERO:
            _measure_start = point
            _measure_label.text = "%s: %.2f, %.2f" % [GameState.t("measure"), point.x, point.z]
        else:
            var distance := _measure_start.distance_to(point)
            _measure_label.text = "%s: %.2f m" % [GameState.t("measure"), distance]
            _measure_start = Vector3.ZERO
        return
    var snapped := point
    if _snap:
        snapped = Vector3(roundf(point.x * 2.0) * 0.5, 0.0, roundf(point.z * 2.0) * 0.5)
    var nearest := _nearest_part(snapped)
    if nearest >= 0 and snapped.distance_to(_part_position(nearest)) < 0.45:
        _selected = nearest
        _refresh()
        return
    _push_undo()
    _add_part_node({
        "id": "part_%d" % Time.get_ticks_usec(),
        "type": _part_type,
        "pos": [snapped.x, 0.0, snapped.z],
        "rot_y": 0.0,
        "mass_kg": float(PARTS[_part_type]["mass_kg"]),
    })
    _selected = parts.size() - 1
    _refresh()


func _part_position(index: int) -> Vector3:
    var node: Node3D = parts[index].get("node")
    return node.global_position if node != null else Vector3.ZERO


func _nearest_part(point: Vector3) -> int:
    var best := -1
    var best_distance := INF
    for i in parts.size():
        var d := _part_position(i).distance_to(point)
        if d < best_distance:
            best_distance = d
            best = i
    return best


func _rotate_selected() -> void:
    if _selected < 0 or _selected >= parts.size():
        return
    _push_undo()
    parts[_selected]["rot_y"] = fmod(float(parts[_selected].get("rot_y", 0.0)) + 90.0, 360.0)
    var node: Node3D = parts[_selected].get("node")
    if node != null:
        node.rotation.y = deg_to_rad(float(parts[_selected]["rot_y"]))
    _refresh()


func _delete_selected() -> void:
    if _selected < 0 or _selected >= parts.size():
        return
    _push_undo()
    var node: Node = parts[_selected].get("node")
    if node != null:
        node.queue_free()
    parts.remove_at(_selected)
    _selected = -1
    _refresh()


func _push_undo() -> void:
    _undo.append(_snapshot())
    if _undo.size() > 50:
        _undo.pop_front()
    _redo.clear()


func _snapshot() -> Array:
    var copy: Array = []
    for part in parts:
        copy.append({
            "id": part.get("id", "part_%d" % Time.get_ticks_usec()),
            "type": part.get("type"),
            "pos": part.get("pos"),
            "rot_y": part.get("rot_y", 0.0),
            "mass_kg": part.get("mass_kg", 0.0),
        })
    return copy


func _restore(snapshot: Array) -> void:
    for part in parts:
        var node: Node = part.get("node")
        if node != null:
            node.queue_free()
    parts.clear()
    for part in snapshot:
        _add_part_node(part.duplicate(true))
    _selected = -1
    _refresh()


func _undo_last() -> void:
    if _undo.is_empty():
        return
    _redo.append(_snapshot())
    _restore(_undo.pop_back())


func _redo_last() -> void:
    if _redo.is_empty():
        return
    _undo.append(_snapshot())
    _restore(_redo.pop_back())


func _toggle_measure() -> void:
    _measure = not _measure
    _measure_start = Vector3.ZERO
    _measure_label.text = "%s: %s" % [GameState.t("measure"), "on" if _measure else "off"]


func _toggle_snap() -> void:
    _snap = not _snap
    _refresh()


func _save() -> void:
    GameState.blueprint = {"parts": _snapshot(), "vehicle_id": GameState.selected_vehicle}
    GameState.save_blueprint("user://blueprint.json", GameState.blueprint)
    GameState.save_game()
    _info.text = "%s: %s (%d)" % [GameState.t("save"), GameState.t("saved"), parts.size()]
