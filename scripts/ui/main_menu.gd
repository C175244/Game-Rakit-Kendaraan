class_name MainMenu
extends Control

signal drive_requested
signal career_requested
signal service_requested
signal legal_requested
signal engine_lab_requested
signal test_lab_requested
signal build_requested
signal settings_requested
signal help_requested
signal quit_requested


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var bg := ColorRect.new()
    bg.color = Color(0.06, 0.08, 0.11)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    var glow := ColorRect.new()
    glow.color = Color(0.10, 0.16, 0.22)
    glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    glow.modulate = Color(1, 1, 1, 0.55)
    add_child(glow)

    var title := Label.new()
    title.text = GameState.t("app_title")
    title.add_theme_font_size_override("font_size", 54)
    title.add_theme_color_override("font_color", Color(0.96, 0.90, 0.72))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    title.offset_top = 90.0
    title.offset_bottom = 170.0
    add_child(title)

    var subtitle := Label.new()
    subtitle.text = "Sandbox dan karier merakit kendaraan" if GameState.language == "id" \
        else "Vehicle building sandbox and career"
    subtitle.add_theme_font_size_override("font_size", 18)
    subtitle.add_theme_color_override("font_color", Color(0.72, 0.78, 0.86))
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    subtitle.offset_top = 168.0
    subtitle.offset_bottom = 200.0
    add_child(subtitle)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    center.offset_top = 205.0
    center.offset_bottom = -30.0
    add_child(center)

    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 4)
    box.custom_minimum_size = Vector2(320.0, 0.0)
    center.add_child(box)

    _menu_button(box, GameState.t("menu_drive"), drive_requested)
    _menu_button(box, GameState.t("menu_career"), career_requested)
    _menu_button(box, GameState.t("menu_service"), service_requested)
    _menu_button(box, GameState.t("menu_legal"), legal_requested)
    _menu_button(box, GameState.t("menu_engine"), engine_lab_requested)
    _menu_button(box, GameState.t("menu_test"), test_lab_requested)
    _menu_button(box, GameState.t("menu_build"), build_requested)
    _menu_button(box, GameState.t("menu_settings"), settings_requested)
    _menu_button(box, GameState.t("help"), help_requested)
    _menu_button(box, GameState.t("menu_quit"), quit_requested)

    var footer := Label.new()
    footer.text = "v0.1.0 - " + GameState.t("not_tested")
    footer.add_theme_font_size_override("font_size", 13)
    footer.add_theme_color_override("font_color", Color(0.55, 0.6, 0.66))
    footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    footer.offset_top = -34.0
    footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(footer)


func _menu_button(parent: Node, text: String, sig: Signal) -> void:
    var button := Button.new()
    button.text = text
    button.custom_minimum_size = Vector2(320.0, 44.0)
    button.focus_mode = Control.FOCUS_NONE
    button.add_theme_font_size_override("font_size", 20)
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.13, 0.17, 0.22, 0.95)
    normal.border_color = Color(0.35, 0.45, 0.56)
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(12)
    var hover := normal.duplicate()
    hover.bg_color = Color(0.20, 0.26, 0.33, 0.98)
    hover.border_color = Color(0.95, 0.72, 0.28)
    var pressed := normal.duplicate()
    pressed.bg_color = Color(0.95, 0.72, 0.28, 0.95)
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
    button.add_theme_color_override("font_pressed_color", Color(0.08, 0.08, 0.1))
    button.pressed.connect(func(): sig.emit())
    parent.add_child(button)
