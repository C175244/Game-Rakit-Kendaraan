class_name ServicePanel
extends Control

signal closed

var _money: Label
var _next: Label
var _rows: VBoxContainer
var _scroll: ScrollContainer
var _all_button: Button


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var bg := ColorRect.new()
    bg.color = Color(0.05, 0.07, 0.09, 0.97)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 60)
    margin.add_theme_constant_override("margin_right", 60)
    margin.add_theme_constant_override("margin_top", 30)
    margin.add_theme_constant_override("margin_bottom", 24)
    add_child(margin)

    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 12)
    margin.add_child(box)

    var title := Label.new()
    title.text = GameState.t("service_title")
    title.add_theme_font_size_override("font_size", 34)
    box.add_child(title)

    _money = Label.new()
    _money.add_theme_font_size_override("font_size", 20)
    _money.add_theme_color_override("font_color", Color(0.95, 0.86, 0.55))
    box.add_child(_money)

    _next = Label.new()
    _next.add_theme_font_size_override("font_size", 16)
    _next.add_theme_color_override("font_color", Color(0.65, 0.85, 1.0))
    box.add_child(_next)

    _scroll = ScrollContainer.new()
    _scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(_scroll)
    _rows = VBoxContainer.new()
    _rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _rows.add_theme_constant_override("separation", 6)
    _scroll.add_child(_rows)

    var footer := HBoxContainer.new()
    footer.add_theme_constant_override("separation", 12)
    box.add_child(footer)

    _all_button = Button.new()
    _all_button.custom_minimum_size = Vector2(300.0, 50.0)
    _all_button.add_theme_font_size_override("font_size", 18)
    _all_button.pressed.connect(_on_service_all)
    footer.add_child(_all_button)

    var filler := Control.new()
    filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer.add_child(filler)

    var back := Button.new()
    back.text = GameState.t("back")
    back.custom_minimum_size = Vector2(160.0, 50.0)
    back.add_theme_font_size_override("font_size", 18)
    back.pressed.connect(func():
        GameState.save_game()
        closed.emit())
    footer.add_child(back)

    refresh()


func refresh() -> void:
    var state := MaintenanceSystem.ensure(GameState.progress)
    _money.text = "%s: Rp %d" % [GameState.t("money"), int(GameState.progress.get("money", 0))]
    var next := MaintenanceSystem.next_service(state)
    _next.text = "%s: %.0f km (%s, ~%.0f %s)" % [GameState.t("next_service"),
        float(next["due_km"]), GameState.t("service_" + String(next["kind"])),
        float(next["days"]), GameState.t("days")]
    for child in _rows.get_children():
        child.queue_free()
    for kind in ["oil", "brakes", "tires", "body", "glass", "chassis", "leak",
            "engine", "electrical", "fatigue", "rust"]:
        _rows.add_child(_row(state, kind))
    var cost := MaintenanceSystem.service_cost(GameState.progress)
    _all_button.text = "%s (Rp %d)" % [GameState.t("service_all"), cost]
    _all_button.disabled = cost <= 0 or int(GameState.progress.get("money", 0)) < cost


func _row(state: Dictionary, kind: String) -> Control:
    var panel := PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.10, 0.13, 0.17, 0.96)
    style.set_corner_radius_all(10)
    style.set_content_margin_all(9)
    panel.add_theme_stylebox_override("panel", style)

    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 14)
    panel.add_child(row)

    var name_label := Label.new()
    name_label.text = GameState.t("service_" + kind)
    name_label.custom_minimum_size = Vector2(220.0, 0.0)
    name_label.add_theme_font_size_override("font_size", 20)
    row.add_child(name_label)

    var bar := ProgressBar.new()
    bar.custom_minimum_size = Vector2(320.0, 24.0)
    bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    bar.max_value = 100.0
    bar.value = MaintenanceSystem.condition(state, kind) * 100.0
    bar.show_percentage = false
    row.add_child(bar)

    var value := MaintenanceSystem.condition(state, kind)
    var status := MaintenanceSystem.status(value)
    var status_label := Label.new()
    status_label.text = "%s %.0f%% (%s)" % [
        GameState.t("condition"), value * 100.0, GameState.t("status_" + status)]
    status_label.custom_minimum_size = Vector2(260.0, 0.0)
    status_label.add_theme_font_size_override("font_size", 16)
    status_label.add_theme_color_override("font_color",
        Color(0.6, 1.0, 0.65) if status == "ok"
        else Color(1.0, 0.8, 0.35) if status == "worn"
        else Color(1.0, 0.45, 0.4))
    row.add_child(status_label)

    var button := Button.new()
    button.text = "%s (Rp %d)" % [GameState.t("repair"),
        MaintenanceSystem.repair_cost(kind)]
    button.custom_minimum_size = Vector2(200.0, 42.0)
    button.add_theme_font_size_override("font_size", 16)
    var needed := MaintenanceSystem.needs_service(state, kind)
    button.disabled = not needed or int(GameState.progress.get("money", 0)) \
        < MaintenanceSystem.repair_cost(kind)
    button.pressed.connect(func():
        if MaintenanceSystem.repair(GameState.progress, kind):
            GameState.save_game()
            refresh())
    row.add_child(button)
    return panel


func _on_service_all() -> void:
    if MaintenanceSystem.service_all(GameState.progress):
        GameState.save_game()
        refresh()
