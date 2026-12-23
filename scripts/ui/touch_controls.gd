class_name TouchControls
extends CanvasLayer

## Touch-only driving controls. Sizes come from GameState.settings.

var car: Car
var camera_rig: CameraRig
var throttle := 0.0
var brake := 0.0
var steer := 0.0
var clutch := 0.0
var handbrake := false
var _steer_target := 0.0
var _gas_pressed := false
var _brake_pressed := false
var _clutch_pressed := false
var _buttons: Array[Button] = []
var _scale := 1.0
var _drag_active := false
var _steer_box: HBoxContainer
var _spare_button: Button
var _pedal_box: HBoxContainer
var control_side := "right"


func _ready() -> void:
    layer = 5
    _scale = float(GameState.settings.get("button_scale", 1.0))
    control_side = String(GameState.settings.get("control_side", "right"))
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root)
    var view := get_viewport().get_visible_rect().size

    var steer_box := HBoxContainer.new()
    steer_box.add_theme_constant_override("separation", 12)
    _steer_box = steer_box
    var steer_x := 20.0 if control_side != "left" else view.x - 320.0 * _scale
    _place(steer_box, Vector2(steer_x, view.y - 210.0 * _scale), Vector2(300.0, 150.0) * _scale)
    root.add_child(steer_box)
    _make_button(steer_box, "<", Vector2(140.0, 120.0) * _scale, _on_left_down, _on_left_up)
    _make_button(steer_box, ">", Vector2(140.0, 120.0) * _scale, _on_right_down, _on_right_up)

    var pedal_box := HBoxContainer.new()
    pedal_box.add_theme_constant_override("separation", 12)
    _pedal_box = pedal_box
    var pedal_x := view.x - 470.0 * _scale if control_side != "left" else 20.0
    _place(pedal_box, Vector2(pedal_x, view.y - 230.0 * _scale),
        Vector2(450.0, 180.0) * _scale)
    root.add_child(pedal_box)
    _make_button(pedal_box, GameState.t("clutch"), Vector2(120.0, 90.0) * _scale,
        _on_clutch_down, _on_clutch_up)
    _make_button(pedal_box, GameState.t("brake"), Vector2(140.0, 130.0) * _scale,
        _on_brake_down, _on_brake_up)
    _make_button(pedal_box, GameState.t("throttle"), Vector2(150.0, 170.0) * _scale,
        _on_gas_down, _on_gas_up)

    var side := VBoxContainer.new()
    side.add_theme_constant_override("separation", 8)
    _place(side, Vector2(view.x - 130.0 * _scale, 150.0), Vector2(110.0, 300.0) * _scale)
    root.add_child(side)
    _make_button(side, "+", Vector2(100.0, 60.0) * _scale, _on_gear_up, func(): pass)
    _make_button(side, "-", Vector2(100.0, 60.0) * _scale, _on_gear_down, func(): pass)
    _make_button(side, GameState.t("handbrake"), Vector2(100.0, 60.0) * _scale,
        _on_handbrake_down, _on_handbrake_up)

    var top := HBoxContainer.new()
    top.add_theme_constant_override("separation", 8)
    _place(top, Vector2(view.x - 560.0 * _scale, 14.0), Vector2(540.0, 60.0) * _scale)
    root.add_child(top)
    _make_button(top, GameState.t("lights"), Vector2(95.0, 54.0) * _scale,
        func(): if car != null: car.toggle_lights(), func(): pass)
    _make_button(top, GameState.t("wiper"), Vector2(95.0, 54.0) * _scale,
        func(): if car != null: car.toggle_wipers(), func(): pass)
    _make_button(top, GameState.t("horn"), Vector2(95.0, 54.0) * _scale,
        func(): if car != null: car.set_horn(true), func(): if car != null: car.set_horn(false))
    _make_button(top, GameState.t("camera"), Vector2(95.0, 54.0) * _scale,
        func(): if camera_rig != null: camera_rig.cycle_mode(), func(): pass)
    _make_button(top, GameState.t("reset"), Vector2(85.0, 54.0) * _scale,
        _on_reset, func(): pass)

    var top2 := HBoxContainer.new()
    top2.add_theme_constant_override("separation", 8)
    _place(top2, Vector2(view.x - 660.0 * _scale, 76.0), Vector2(640.0, 54.0) * _scale)
    root.add_child(top2)
    _make_button(top2, "4L", Vector2(95.0, 50.0) * _scale,
        func(): if car != null: car.toggle_low_range(), func(): pass)
    _make_button(top2, GameState.t("inflate"), Vector2(100.0, 50.0) * _scale,
        func(): if car != null: car.apply_command({"inflate_tires": true}), func(): pass)
    _make_button(top2, GameState.t("deflate"), Vector2(100.0, 50.0) * _scale,
        func(): if car != null: car.apply_command({"deflate_tires": true}), func(): pass)
    _make_button(top2, GameState.t("refuel"), Vector2(100.0, 50.0) * _scale,
        func(): if car != null: car.refuel(), func(): pass)
    _make_button(top2, GameState.t("undo"), Vector2(85.0, 50.0) * _scale,
        func(): if car != null: car.undo_drive(), func(): pass)
    _make_button(top2, GameState.t("engine"), Vector2(100.0, 50.0) * _scale,
        func(): if car != null: car.request_start(), func(): pass)

    var top3 := HBoxContainer.new()
    top3.add_theme_constant_override("separation", 8)
    _place(top3, Vector2(18.0, 300.0 * _scale), Vector2(510.0, 50.0) * _scale)
    root.add_child(top3)
    _make_button(top3, GameState.t("signal_left"), Vector2(120.0, 52.0) * _scale,
        func(): if car != null: car.toggle_left_signal(), func(): pass)
    _make_button(top3, GameState.t("signal_right"), Vector2(120.0, 52.0) * _scale,
        func(): if car != null: car.toggle_right_signal(), func(): pass)
    _make_button(top3, GameState.t("hazards"), Vector2(120.0, 52.0) * _scale,
        func(): if car != null: car.toggle_hazards(), func(): pass)
    _spare_button = _make_button(top3, GameState.t("spare_tire"), Vector2(110.0, 52.0) * _scale,
        func(): if car != null: car.use_spare_tire(), func(): pass)
    _spare_button.visible = false


func _place(c: Control, pos: Vector2, size: Vector2) -> void:
    c.position = pos
    c.size = size


func _make_button(parent: Node, text: String, min_size: Vector2,
        on_down: Callable, on_up: Callable) -> Button:
    var button := Button.new()
    button.text = text
    button.custom_minimum_size = min_size
    button.focus_mode = Control.FOCUS_NONE
    button.add_theme_font_size_override("font_size", int(20 * _scale))
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.10, 0.13, 0.18, 0.72)
    normal.border_color = Color(0.55, 0.66, 0.78, 0.55)
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(14)
    var pressed := normal.duplicate()
    pressed.bg_color = Color(0.95, 0.70, 0.24, 0.85)
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", normal)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
    button.add_theme_color_override("font_pressed_color", Color(0.08, 0.08, 0.1))
    button.button_down.connect(on_down)
    button.button_up.connect(on_up)
    parent.add_child(button)
    _buttons.append(button)
    return button


func _process(dt: float) -> void:
    if _spare_button != null:
        _spare_button.visible = car != null and car.punctured and car.spare_tire_available
    var gas_target := 1.0 if _gas_pressed else 0.0
    var brake_target := 1.0 if _brake_pressed else 0.0
    var clutch_target := 1.0 if _clutch_pressed else 0.0
    throttle = move_toward(throttle, gas_target, dt * 3.5)
    brake = move_toward(brake, brake_target, dt * 5.0)
    clutch = move_toward(clutch, clutch_target, dt * 4.0)
    steer = move_toward(steer, _steer_target, dt * 4.5)
    if car != null:
        car.apply_command({
            "throttle": throttle,
            "brake": brake,
            "steer": steer,
            "handbrake": handbrake,
            "clutch": clutch,
        })


func _on_gas_down() -> void:
    _gas_pressed = true


func _on_gas_up() -> void:
    _gas_pressed = false


func _on_brake_down() -> void:
    _brake_pressed = true


func _on_brake_up() -> void:
    _brake_pressed = false


func _on_clutch_down() -> void:
    _clutch_pressed = true


func _on_clutch_up() -> void:
    _clutch_pressed = false


func _on_left_down() -> void:
    _steer_target = -1.0


func _on_right_down() -> void:
    _steer_target = 1.0


func _on_left_up() -> void:
    if _steer_target < 0.0:
        _steer_target = 0.0


func _on_right_up() -> void:
    if _steer_target > 0.0:
        _steer_target = 0.0


func _on_handbrake_down() -> void:
    handbrake = true


func _on_handbrake_up() -> void:
    handbrake = false


func _on_gear_up() -> void:
    if car != null:
        car.apply_command({"shift_up": true})


func _on_gear_down() -> void:
    if car != null:
        car.apply_command({"shift_down": true})


func _on_reset() -> void:
    if car != null and car.get_parent() != null:
        var arena := car.get_parent() as Arena
        if arena != null:
            arena.reset_car()


func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenDrag and camera_rig != null:
        camera_rig.handle_drag(event.relative)
    elif event is InputEventMouseMotion and camera_rig != null and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        camera_rig.handle_drag(event.relative)
    elif event is InputEventKey and event.pressed:
        _keyboard(event)
    elif event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP and camera_rig != null:
            camera_rig.handle_zoom(0.92)
        elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and camera_rig != null:
            camera_rig.handle_zoom(1.08)


func _keyboard(event: InputEventKey) -> void:
    match event.keycode:
        KEY_W, KEY_UP:
            _gas_pressed = true
        KEY_S, KEY_DOWN:
            _brake_pressed = true
        KEY_A, KEY_LEFT:
            _steer_target = -1.0
        KEY_D, KEY_RIGHT:
            _steer_target = 1.0
        KEY_SHIFT:
            _clutch_pressed = true
        KEY_SPACE:
            handbrake = true
        KEY_E:
            _on_gear_up()
        KEY_Q:
            _on_gear_down()
        KEY_I:
            if car != null and not event.echo:
                car.request_start()
        KEY_Z:
            if car != null and not event.echo:
                car.undo_drive()
        KEY_C:
            if camera_rig != null:
                camera_rig.cycle_mode()
        KEY_L:
            if car != null and not event.echo:
                car.toggle_lights()
        KEY_J:
            if car != null and not event.echo:
                car.toggle_left_signal()
        KEY_K:
            if car != null and not event.echo:
                car.toggle_right_signal()
        KEY_H:
            if car != null and not event.echo:
                car.toggle_hazards()


func _input(event: InputEvent) -> void:
    if event is InputEventKey and not event.pressed:
        match event.keycode:
            KEY_W, KEY_UP:
                _gas_pressed = false
            KEY_S, KEY_DOWN:
                _brake_pressed = false
            KEY_A, KEY_LEFT:
                if _steer_target < 0.0:
                    _steer_target = 0.0
            KEY_D, KEY_RIGHT:
                if _steer_target > 0.0:
                    _steer_target = 0.0
            KEY_SHIFT:
                _clutch_pressed = false
            KEY_SPACE:
                handbrake = false
