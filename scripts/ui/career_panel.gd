class_name CareerPanel
extends Control

signal closed
signal start_requested
signal build_requested

var _money: Label
var _level: Label
var _rep: Label
var _jobs_box: VBoxContainer
var _upgrade: Button


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var bg := ColorRect.new()
    bg.color = Color(0.05, 0.07, 0.09, 0.97)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 40)
    margin.add_theme_constant_override("margin_right", 40)
    margin.add_theme_constant_override("margin_top", 24)
    margin.add_theme_constant_override("margin_bottom", 20)
    add_child(margin)

    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 10)
    margin.add_child(box)

    var title := Label.new()
    title.text = GameState.t("career_title")
    title.add_theme_font_size_override("font_size", 34)
    box.add_child(title)

    var stats := HBoxContainer.new()
    stats.add_theme_constant_override("separation", 28)
    _money = Label.new()
    _money.add_theme_font_size_override("font_size", 20)
    _level = Label.new()
    _level.add_theme_font_size_override("font_size", 20)
    _rep = Label.new()
    _rep.add_theme_font_size_override("font_size", 20)
    for label in [_money, _level, _rep]:
        label.add_theme_color_override("font_color", Color(0.95, 0.86, 0.55))
        stats.add_child(label)
    box.add_child(stats)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(scroll)

    _jobs_box = VBoxContainer.new()
    _jobs_box.add_theme_constant_override("separation", 8)
    _jobs_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(_jobs_box)

    var footer := HBoxContainer.new()
    footer.add_theme_constant_override("separation", 12)
    box.add_child(footer)

    var build_button := Button.new()
    build_button.text = GameState.t("garage_build")
    build_button.custom_minimum_size = Vector2(220.0, 48.0)
    build_button.add_theme_font_size_override("font_size", 18)
    build_button.pressed.connect(func():
        GameState.save_game()
        build_requested.emit())
    footer.add_child(build_button)

    _upgrade = Button.new()
    _upgrade.custom_minimum_size = Vector2(300.0, 48.0)
    _upgrade.add_theme_font_size_override("font_size", 18)
    _upgrade.pressed.connect(_on_upgrade)
    footer.add_child(_upgrade)

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer.add_child(spacer)

    var back := Button.new()
    back.text = GameState.t("back")
    back.custom_minimum_size = Vector2(160.0, 48.0)
    back.add_theme_font_size_override("font_size", 18)
    back.pressed.connect(func():
        GameState.save_game()
        closed.emit())
    footer.add_child(back)

    refresh()


func refresh() -> void:
    CareerSystem.ensure(GameState.progress)
    _money.text = "%s: Rp %d" % [GameState.t("money"), int(GameState.progress["money"])]
    _level.text = "%s: %d" % [GameState.t("garage_level"), int(GameState.progress["garage_level"])]
    _rep.text = "%s: %d" % [GameState.t("reputation"), int(GameState.progress["rep"])]
    for child in _jobs_box.get_children():
        child.queue_free()
    for entry in CareerSystem.jobs():
        _jobs_box.add_child(_job_row(entry))
    var cost := CareerSystem.upgrade_cost(GameState.progress)
    _upgrade.text = "%s (Rp %d)" % [GameState.t("upgrade_garage"), cost]
    _upgrade.disabled = int(GameState.progress["money"]) < cost


func _job_row(entry: Dictionary) -> Control:
    var panel := PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.10, 0.13, 0.17, 0.96)
    style.set_corner_radius_all(10)
    style.set_content_margin_all(12)
    panel.add_theme_stylebox_override("panel", style)

    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)
    panel.add_child(row)

    var text := VBoxContainer.new()
    text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(text)

    var title := Label.new()
    title.text = CareerSystem.job_title(entry)
    title.add_theme_font_size_override("font_size", 21)
    text.add_child(title)

    var desc := Label.new()
    desc.text = CareerSystem.job_desc(entry)
    desc.add_theme_font_size_override("font_size", 15)
    desc.add_theme_color_override("font_color", Color(0.72, 0.78, 0.85))
    desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    text.add_child(desc)

    var state := CareerSystem.job_state(GameState.progress, entry)
    var target := float(entry.get("target_km", 0.0))
    var limit := int(entry.get("time_s", 0))
    var reward := CareerSystem.payout(GameState.progress, entry)
    var info := Label.new()
    info.text = "%s %.1f km | %s %d s | %s Rp %d" % [
        GameState.t("target"), target, GameState.t("time_limit"), limit,
        GameState.t("payout"), reward]
    info.add_theme_font_size_override("font_size", 15)
    info.add_theme_color_override("font_color", Color(0.62, 0.85, 1.0))
    text.add_child(info)

    var status := Label.new()
    status.text = GameState.t("job_" + state)
    status.add_theme_font_size_override("font_size", 15)
    status.add_theme_color_override("font_color",
        Color(0.55, 1.0, 0.6) if state == "available"
        else Color(1.0, 0.7, 0.3) if state == "active"
        else Color(0.6, 0.62, 0.68))
    text.add_child(status)

    var button := Button.new()
    button.text = GameState.t("accept")
    button.custom_minimum_size = Vector2(130.0, 52.0)
    button.add_theme_font_size_override("font_size", 18)
    button.disabled = state != "available"
    button.pressed.connect(func():
        if CareerSystem.accept(GameState.progress, String(entry.get("id", ""))):
            GameState.save_game()
            start_requested.emit())
    row.add_child(button)
    return panel


func _on_upgrade() -> void:
    if CareerSystem.upgrade_garage(GameState.progress):
        GameState.save_game()
        refresh()
