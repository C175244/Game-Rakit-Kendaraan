class_name StartWarningPanel
extends Control

## Shows why starting the engine is risky and what to fix.

signal cancelled
signal confirmed

var risks: Array = []
var pause_game := true

var _confirm: Button
var _paused_here := false


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _build()
    if pause_game and not get_tree().paused:
        get_tree().paused = true
        _paused_here = true


func has_fatal() -> bool:
    for risk in risks:
        if bool(risk.get("fatal", false)):
            return true
    return false


func cancel() -> void:
    _restore()
    cancelled.emit()
    queue_free.call_deferred()


func confirm() -> void:
    _restore()
    confirmed.emit()
    queue_free.call_deferred()


func _restore() -> void:
    if _paused_here:
        get_tree().paused = false
        _paused_here = false


func _exit_tree() -> void:
    _restore()


func _build() -> void:
    var shade := ColorRect.new()
    shade.color = Color(0.03, 0.04, 0.06, 0.86)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(shade)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(660.0, 500.0)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.09, 0.10, 0.13, 0.99)
    style.border_color = Color(0.95, 0.55, 0.25)
    style.set_border_width_all(2)
    style.set_corner_radius_all(16)
    style.set_content_margin_all(26)
    panel.add_theme_stylebox_override("panel", style)
    center.add_child(panel)

    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 10)
    panel.add_child(box)

    var title := Label.new()
    title.text = "Peringatan sebelum menyalakan mesin" if GameState.language == "id" \
        else "Warning before starting the engine"
    title.add_theme_font_size_override("font_size", 26)
    title.add_theme_color_override("font_color", Color(1.0, 0.72, 0.32))
    box.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "Mesin punya risiko. Baca penjelasan dan saran dulu." if GameState.language == "id" \
        else "The engine has risks. Read the explanation and advice first."
    subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    subtitle.add_theme_font_size_override("font_size", 16)
    subtitle.add_theme_color_override("font_color", Color(0.80, 0.84, 0.90))
    box.add_child(subtitle)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(scroll)

    var list := VBoxContainer.new()
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    list.add_theme_constant_override("separation", 8)
    scroll.add_child(list)

    for risk in risks:
        list.add_child(_risk_box(risk))

    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)
    box.add_child(row)

    var cancel_button := Button.new()
    cancel_button.text = "Batal" if not has_fatal() else "Mengerti"
    if GameState.language == "en":
        cancel_button.text = "Cancel" if not has_fatal() else "Understood"
    cancel_button.custom_minimum_size = Vector2(160.0, 48.0)
    cancel_button.focus_mode = Control.FOCUS_NONE
    cancel_button.add_theme_font_size_override("font_size", 18)
    cancel_button.pressed.connect(cancel)
    row.add_child(cancel_button)

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(spacer)

    _confirm = Button.new()
    _confirm.text = "Nyalakan juga" if GameState.language == "id" else "Start anyway"
    _confirm.custom_minimum_size = Vector2(210.0, 48.0)
    _confirm.focus_mode = Control.FOCUS_NONE
    _confirm.add_theme_font_size_override("font_size", 18)
    _confirm.visible = not has_fatal()
    _confirm.pressed.connect(confirm)
    row.add_child(_confirm)


func _risk_box(risk: Dictionary) -> Control:
    var panel := PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.13, 0.10, 0.09) if bool(risk.get("fatal", false)) else Color(0.12, 0.15, 0.19)
    style.border_color = Color(0.95, 0.35, 0.25) if bool(risk.get("fatal", false)) else Color(0.55, 0.58, 0.35)
    style.set_border_width_all(1)
    style.set_corner_radius_all(8)
    style.set_content_margin_all(10)
    panel.add_theme_stylebox_override("panel", style)

    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 2)
    panel.add_child(box)

    var title := Label.new()
    title.text = String(risk.get("title", ""))
    title.add_theme_font_size_override("font_size", 18)
    title.add_theme_color_override("font_color",
        Color(1.0, 0.45, 0.35) if bool(risk.get("fatal", false)) else Color(0.95, 0.78, 0.40))
    box.add_child(title)

    var detail := Label.new()
    detail.text = String(risk.get("detail", ""))
    detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    detail.add_theme_font_size_override("font_size", 15)
    detail.add_theme_color_override("font_color", Color(0.88, 0.91, 0.95))
    box.add_child(detail)

    var advice := Label.new()
    advice.text = ("Saran: " if GameState.language == "id" else "Advice: ") + String(risk.get("advice", ""))
    advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    advice.add_theme_font_size_override("font_size", 14)
    advice.add_theme_color_override("font_color", Color(0.62, 0.78, 0.90))
    box.add_child(advice)
    return panel
