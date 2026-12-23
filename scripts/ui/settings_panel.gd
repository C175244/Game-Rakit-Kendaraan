class_name SettingsPanel
extends Control

signal closed

var _language: OptionButton
var _quality: OptionButton
var _sim_depth: OptionButton
var _scale: HSlider
var _auto_clutch: CheckButton
var _vehicle: OptionButton
var _weather: OptionButton
var _map: OptionButton
var _blueprint_status: Label
var _control_side: OptionButton


func _export_blueprint() -> void:
    var dialog := FileDialog.new()
    dialog.access = FileDialog.ACCESS_FILESYSTEM
    dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
    dialog.add_filter("*.json", "Blueprint JSON")
    dialog.current_dir = GameState.blueprint_dir()
    dialog.current_file = "blueprint.json"
    dialog.file_selected.connect(func(path: String):
        var ok := GameState.save_blueprint(path, GameState.blueprint)
        _blueprint_status.text = "%s: %s" % [
            GameState.t("export_blueprint"), path if ok else GameState.t("export_failed")]
        if ok:
            GameState.save_game()
        dialog.queue_free())
    add_child(dialog)
    dialog.popup_centered_ratio(0.8)


func _import_blueprint() -> void:
    var dialog := FileDialog.new()
    dialog.access = FileDialog.ACCESS_FILESYSTEM
    dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
    dialog.add_filter("*.json", "Blueprint JSON")
    dialog.current_dir = GameState.blueprint_dir()
    dialog.file_selected.connect(func(path: String):
        var data := GameState.import_blueprint(path)
        _blueprint_status.text = "%s: %s" % [GameState.t("import_blueprint"),
            path if not data.is_empty() else GameState.t("import_failed")]
        dialog.queue_free())
    add_child(dialog)
    dialog.popup_centered_ratio(0.8)


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var bg := ColorRect.new()
    bg.color = Color(0.05, 0.07, 0.09, 0.96)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(520.0, 0.0)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.10, 0.13, 0.17)
    style.set_corner_radius_all(14)
    style.set_content_margin_all(24)
    panel.add_theme_stylebox_override("panel", style)
    center.add_child(panel)

    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 12)
    panel.add_child(box)

    var title := Label.new()
    title.text = GameState.t("settings_title")
    title.add_theme_font_size_override("font_size", 28)
    box.add_child(title)

    _language = OptionButton.new()
    _language.add_item("Bahasa Indonesia", 0)
    _language.add_item("English", 1)
    _language.selected = 0 if GameState.language == "id" else 1
    _language.item_selected.connect(_on_language)
    _row(box, GameState.t("language"), _language)

    _quality = OptionButton.new()
    _quality.add_item(GameState.t("quality_low"), 0)
    _quality.add_item(GameState.t("quality_medium"), 1)
    _quality.add_item(GameState.t("quality_high"), 2)
    _quality.selected = {"low": 0, "medium": 1, "high": 2}.get(
        String(GameState.settings.get("quality", "medium")), 1)
    _quality.item_selected.connect(_on_quality)
    _row(box, GameState.t("quality"), _quality)

    _control_side = OptionButton.new()
    _control_side.add_item(GameState.t("right_handed"), 0)
    _control_side.add_item(GameState.t("left_handed"), 1)
    _control_side.selected = 0 if String(GameState.settings.get("control_side", "right")) == "right" else 1
    _control_side.item_selected.connect(_on_control_side)
    _row(box, GameState.t("control_side"), _control_side)

    _sim_depth = OptionButton.new()
    _sim_depth.add_item(GameState.t("sim_basic"), 0)
    _sim_depth.add_item(GameState.t("sim_full"), 1)
    _sim_depth.selected = 0 if String(GameState.settings.get("sim_depth", "full")) == "basic" else 1
    _sim_depth.item_selected.connect(_on_sim_depth)
    _row(box, GameState.t("sim_depth"), _sim_depth)

    _scale = HSlider.new()
    _scale.min_value = 0.7
    _scale.max_value = 1.4
    _scale.step = 0.05
    _scale.value = float(GameState.settings.get("button_scale", 1.0))
    _scale.custom_minimum_size = Vector2(220.0, 24.0)
    _scale.value_changed.connect(_on_scale)
    _row(box, GameState.t("button_scale"), _scale)

    var device := Label.new()
    device.text = "%s: %s" % [GameState.t("device_info"), DeviceInfo.summary()]
    device.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    device.custom_minimum_size = Vector2(460.0, 0.0)
    device.add_theme_font_size_override("font_size", 13)
    device.add_theme_color_override("font_color", Color(0.62, 0.78, 0.92))
    box.add_child(device)

    var blueprint_row := HBoxContainer.new()
    blueprint_row.add_theme_constant_override("separation", 8)
    var export_button := Button.new()
    export_button.text = GameState.t("export_blueprint")
    export_button.custom_minimum_size = Vector2(210.0, 42.0)
    export_button.pressed.connect(_export_blueprint)
    blueprint_row.add_child(export_button)
    var import_button := Button.new()
    import_button.text = GameState.t("import_blueprint")
    import_button.custom_minimum_size = Vector2(210.0, 42.0)
    import_button.pressed.connect(_import_blueprint)
    blueprint_row.add_child(import_button)
    box.add_child(blueprint_row)

    _blueprint_status = Label.new()
    _blueprint_status.add_theme_font_size_override("font_size", 13)
    _blueprint_status.add_theme_color_override("font_color", Color(0.65, 0.9, 0.7))
    box.add_child(_blueprint_status)

    _vehicle = OptionButton.new()
    var ids := PartDB.vehicle_ids()
    ids.sort()
    for i in ids.size():
        var vehicle: Dictionary = PartDB.vehicles[ids[i]]
        _vehicle.add_item(String(vehicle.get("name", ids[i])))
        _vehicle.set_item_metadata(i, ids[i])
        if ids[i] == GameState.selected_vehicle:
            _vehicle.select(i)
    _vehicle.item_selected.connect(func(index: int):
        GameState.selected_vehicle = String(_vehicle.get_item_metadata(index))
        GameState.save_game())
    _row(box, GameState.t("vehicle"), _vehicle)

    _weather = OptionButton.new()
    var weather_ids := WeatherSystem.PROFILES.keys()
    for i in weather_ids.size():
        _weather.add_item(WeatherSystem.name(String(weather_ids[i])))
        _weather.set_item_metadata(i, weather_ids[i])
        if String(weather_ids[i]) == String(GameState.settings.get("drive_weather", "clear")):
            _weather.select(i)
    _weather.item_selected.connect(func(index: int):
        GameState.settings["drive_weather"] = String(_weather.get_item_metadata(index))
        GameState.save_game())
    _row(box, GameState.t("weather"), _weather)

    _map = OptionButton.new()
    var map_ids := ["arena", "kota", "sirkuit", "bengkel", "gurun", "tropis",
        "salju", "gunung", "bebatuan"]
    for i in map_ids.size():
        _map.add_item(MapSystem.name(map_ids[i]))
        _map.set_item_metadata(i, map_ids[i])
        if map_ids[i] == String(GameState.settings.get("drive_map", "arena")):
            _map.select(i)
    _map.item_selected.connect(func(index: int):
        GameState.settings["drive_map"] = String(_map.get_item_metadata(index))
        GameState.save_game())
    _row(box, GameState.t("map"), _map)

    _auto_clutch = CheckButton.new()
    _auto_clutch.button_pressed = bool(GameState.settings.get("auto_clutch", true))
    _auto_clutch.toggled.connect(_on_auto_clutch)
    _row(box, GameState.t("auto_clutch"), _auto_clutch)

    var back := Button.new()
    back.text = GameState.t("back")
    back.custom_minimum_size = Vector2(0.0, 52.0)
    back.add_theme_font_size_override("font_size", 20)
    back.pressed.connect(func():
        GameState.save_game()
        closed.emit())
    box.add_child(back)


func _row(parent: Node, label_text: String, control: Control) -> void:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 16)
    var label := Label.new()
    label.text = label_text
    label.custom_minimum_size = Vector2(220.0, 0.0)
    row.add_child(label)
    row.add_child(control)
    parent.add_child(row)


func _on_language(index: int) -> void:
    GameState.set_language("id" if index == 0 else "en")
    GameState.save_game()
    closed.emit()


func _on_quality(index: int) -> void:
    GameState.settings["quality"] = ["low", "medium", "high"][index]
    _apply_quality()
    GameState.save_game()


func _on_control_side(index: int) -> void:
    GameState.settings["control_side"] = "right" if index == 0 else "left"
    GameState.save_game()


func _on_sim_depth(index: int) -> void:
    GameState.settings["sim_depth"] = "basic" if index == 0 else "full"
    GameState.save_game()


func _on_scale(value: float) -> void:
    GameState.settings["button_scale"] = value
    GameState.save_game()


func _on_auto_clutch(value: bool) -> void:
    GameState.settings["auto_clutch"] = value
    GameState.save_game()


func _apply_quality() -> void:
    var quality := String(GameState.settings.get("quality", "medium"))
    var scale: float = {"low": 0.65, "medium": 0.85, "high": 1.0}.get(quality, 0.85)
    get_tree().root.scaling_3d_scale = scale
