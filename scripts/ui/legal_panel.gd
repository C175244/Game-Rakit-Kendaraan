class_name LegalPanel
extends Control

signal closed

var _car: Car
var _status: Label
var _emission: Label
var _rows: VBoxContainer
var _ignore: Button


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var bg := ColorRect.new()
    bg.color = Color(0.05, 0.07, 0.09, 0.97)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(720.0, 0.0)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.10, 0.13, 0.17)
    style.set_corner_radius_all(14)
    style.set_content_margin_all(24)
    panel.add_theme_stylebox_override("panel", style)
    center.add_child(panel)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 10)
    panel.add_child(box)

    var title := Label.new()
    title.text = _txt("Uji KIR", "Roadworthiness test")
    title.add_theme_font_size_override("font_size", 30)
    box.add_child(title)
    var standard := Label.new()
    standard.text = "Euro 4 | " + _txt("standar emisi", "emission standard")
    standard.add_theme_font_size_override("font_size", 15)
    standard.add_theme_color_override("font_color", Color(0.65, 0.82, 0.95))
    box.add_child(standard)
    _status = Label.new()
    _status.add_theme_font_size_override("font_size", 22)
    box.add_child(_status)
    _emission = Label.new()
    _emission.add_theme_font_size_override("font_size", 14)
    _emission.add_theme_color_override("font_color", Color(0.78, 0.82, 0.88))
    box.add_child(_emission)
    _rows = VBoxContainer.new()
    _rows.add_theme_constant_override("separation", 6)
    box.add_child(_rows)

    var footer := HBoxContainer.new()
    footer.add_theme_constant_override("separation", 10)
    box.add_child(footer)
    var retest := Button.new()
    retest.text = _txt("Uji ulang", "Retest")
    retest.custom_minimum_size = Vector2(150.0, 48.0)
    retest.pressed.connect(refresh)
    footer.add_child(retest)
    _ignore = Button.new()
    _ignore.custom_minimum_size = Vector2(190.0, 48.0)
    _ignore.pressed.connect(func():
        LegalSystem.ignore(not bool(GameState.progress.get("legal_ignored", false)))
        refresh())
    footer.add_child(_ignore)
    var filler := Control.new()
    filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer.add_child(filler)
    var back := Button.new()
    back.text = _txt("Kembali", "Back")
    back.custom_minimum_size = Vector2(130.0, 48.0)
    back.pressed.connect(func():
        GameState.save_game()
        closed.emit())
    footer.add_child(back)

    _car = Car.new()
    _car.visible = false
    _car.process_mode = Node.PROCESS_MODE_DISABLED
    add_child(_car)
    var vehicle := PartDB.vehicle(GameState.selected_vehicle)
    _car.setup(vehicle, PartDB.engines.get(String(vehicle.get("engine_id", "")), {}),
        GameState.blueprint)
    _car.apply_weather(String(GameState.settings.get("drive_weather", "clear")))
    refresh()


func refresh() -> void:
    if _car == null:
        return
    var result := LegalSystem.inspect(_car)
    var ignored := bool(result["ignored"])
    var passed := bool(result["passed"])
    _status.text = _txt("LULUS", "PASS") if passed else _txt("TIDAK LULUS", "FAIL")
    if ignored:
        _status.text += " | " + _txt("diabaikan", "ignored")
    _status.add_theme_color_override("font_color",
        Color(0.45, 0.95, 0.55) if passed else Color(1.0, 0.45, 0.35))
    _emission.text = EmissionsSystem.summary(result["emissions"])
    _ignore.text = _txt("Batalkan abaikan", "Stop ignoring") if ignored \
        else _txt("Tetap jalan", "Drive anyway")
    for child in _rows.get_children():
        child.queue_free()
    for check in result["checks"]:
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 10)
        var mark := Label.new()
        mark.text = "OK" if bool(check["ok"]) else "X"
        mark.custom_minimum_size = Vector2(34.0, 0.0)
        mark.add_theme_font_size_override("font_size", 18)
        mark.add_theme_color_override("font_color",
            Color(0.45, 0.95, 0.55) if bool(check["ok"]) else Color(1.0, 0.45, 0.35))
        row.add_child(mark)
        var name := Label.new()
        name.text = _check_name(String(check["id"]))
        name.custom_minimum_size = Vector2(150.0, 0.0)
        name.add_theme_font_size_override("font_size", 17)
        row.add_child(name)
        var detail := Label.new()
        detail.text = String(check["detail"])
        detail.add_theme_font_size_override("font_size", 15)
        detail.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
        row.add_child(detail)
        _rows.add_child(row)


func _check_name(id: String) -> String:
    var names := {
        "emisi": ["Emisi", "Emissions"], "lampu": ["Lampu", "Lights"],
        "rem": ["Rem", "Brakes"], "ban": ["Ban", "Tires"],
        "kaca": ["Kaca", "Glass"], "bodi": ["Bodi", "Body"],
        "rangka": ["Rangka", "Chassis"],
    }
    var pair: Array = names.get(id, [id, id])
    return String(pair[0] if GameState.language == "id" else pair[1])


func _txt(id: String, en: String) -> String:
    return id if GameState.language == "id" else en
