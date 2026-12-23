class_name TestLab
extends Control

signal closed

const SURFACES := [
    {"name_id": "Aspal kering", "name_en": "Dry asphalt", "mu": 1.0},
    {"name_id": "Aspal basah", "name_en": "Wet asphalt", "mu": 0.72},
    {"name_id": "Lumpur", "name_en": "Mud", "mu": 0.55},
    {"name_id": "Salju", "name_en": "Snow", "mu": 0.35},
]

var _vehicle_select: OptionButton
var _speed: HSlider
var _grade: HSlider
var _load: HSlider
var _surface: OptionButton
var _stats: Label
var _wind_graph: PerfGraph
var _brake_graph: PerfGraph
var _labels: Dictionary = {}


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var bg := ColorRect.new()
    bg.color = Color(0.04, 0.06, 0.08)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)
    var root := HBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.offset_left = 18.0
    root.offset_top = 14.0
    root.offset_right = -18.0
    root.offset_bottom = -14.0
    root.add_theme_constant_override("separation", 18)
    add_child(root)

    var left := VBoxContainer.new()
    left.custom_minimum_size = Vector2(310.0, 0.0)
    left.add_theme_constant_override("separation", 8)
    root.add_child(left)
    var title := Label.new()
    title.text = GameState.t("test_title")
    title.add_theme_font_size_override("font_size", 24)
    title.add_theme_color_override("font_color", Color(0.96, 0.90, 0.72))
    left.add_child(title)

    _vehicle_select = OptionButton.new()
    var index := 0
    var selected := 0
    for id in PartDB.vehicle_ids():
        _vehicle_select.add_item(PartDB.vehicle_name(String(id)))
        if String(id) == GameState.selected_vehicle:
            selected = index
        index += 1
    _vehicle_select.selected = selected
    _vehicle_select.item_selected.connect(func(_i: int): _refresh())
    _row(left, GameState.t("vehicle"), _vehicle_select)

    _speed = _slider(left, GameState.t("speed_kmh"), 20.0, 220.0, 5.0, 120.0)
    _grade = _slider(left, GameState.t("grade_pct"), 0.0, 35.0, 1.0, 8.0)
    _load = _slider(left, GameState.t("load_kg"), 0.0, 1500.0, 50.0, 200.0)
    _surface = OptionButton.new()
    for i in SURFACES.size():
        _surface.add_item(String(SURFACES[i]["name_id"]) if GameState.language == "id"
            else String(SURFACES[i]["name_en"]))
    _surface.selected = 0
    _surface.item_selected.connect(func(_i: int): _refresh())
    _row(left, GameState.t("surface"), _surface)

    var close := Button.new()
    close.text = GameState.t("back")
    close.custom_minimum_size = Vector2(150.0, 44.0)
    close.focus_mode = Control.FOCUS_NONE
    close.pressed.connect(func(): closed.emit())
    left.add_child(close)

    var right := VBoxContainer.new()
    right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right.add_theme_constant_override("separation", 8)
    root.add_child(right)
    _stats = Label.new()
    _stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _stats.add_theme_font_size_override("font_size", 15)
    _stats.add_theme_color_override("font_color", Color(0.86, 0.90, 0.94))
    _stats.custom_minimum_size = Vector2(0.0, 176.0)
    right.add_child(_stats)
    _wind_graph = PerfGraph.new()
    _wind_graph.custom_minimum_size = Vector2(0.0, 218.0)
    right.add_child(_wind_graph)
    _brake_graph = PerfGraph.new()
    _brake_graph.custom_minimum_size = Vector2(0.0, 218.0)
    right.add_child(_brake_graph)
    _refresh()


func _slider(parent: VBoxContainer, text: String, min_v: float, max_v: float,
        step: float, value: float) -> HSlider:
    var row := HBoxContainer.new()
    var label := Label.new()
    label.text = text
    label.custom_minimum_size = Vector2(150.0, 0.0)
    label.add_theme_font_size_override("font_size", 14)
    row.add_child(label)
    var slider := HSlider.new()
    slider.min_value = min_v
    slider.max_value = max_v
    slider.step = step
    slider.value = value
    slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    slider.custom_minimum_size = Vector2(140.0, 28.0)
    slider.value_changed.connect(func(_v: float): _refresh())
    row.add_child(slider)
    parent.add_child(row)
    return slider


func _row(parent: VBoxContainer, text: String, control: Control) -> void:
    var row := HBoxContainer.new()
    var label := Label.new()
    label.text = text
    label.custom_minimum_size = Vector2(150.0, 0.0)
    label.add_theme_font_size_override("font_size", 14)
    row.add_child(label)
    control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(control)
    parent.add_child(row)


func _refresh() -> void:
    if _stats == null:
        return
    var selected := _vehicle_select.get_item_text(maxi(0, _vehicle_select.selected))
    var ids := PartDB.vehicle_ids()
    var vehicle_id := String(ids[maxi(0, _vehicle_select.selected)]) if not ids.is_empty() else "sedan_template"
    GameState.selected_vehicle = vehicle_id
    var data: Dictionary = PartDB.vehicle(vehicle_id)
    var dims: Dictionary = data.get("dimensions", {})
    var width := float(dims.get("width", 1.8))
    var height := float(dims.get("height", 1.4))
    var area := AeroSystem.frontal_area(width, height)
    var mass := float(data.get("mass_kg", 1200.0)) + float(_load.value)
    var surface: Dictionary = SURFACES[maxi(0, _surface.selected)]
    var mu := float(surface["mu"])
    var rho := AeroSystem.air_density(0.0, 25.0)
    var speed_ms := float(_speed.value) / 3.6
    var drag := AeroSystem.drag_force(rho, 0.32, area, speed_ms)
    var down := AeroSystem.downforce(rho, 0.35, area, speed_ms)
    var engine := PartDB.engine_model(String(data.get("engine_id", "k20a")))
    var peak := engine.peak_power()
    var power_kw := float(peak.get("kw", 90.0)) * 0.85
    var rolling := 0.015 * mass * AeroSystem.GRAVITY
    var vmax := AeroSystem.top_speed(power_kw * 1000.0, rho, 0.32, area, rolling)
    var grade_force := AeroSystem.grade_force(mass, float(_grade.value))
    var traction := mu * mass * AeroSystem.GRAVITY
    var max_grade := AeroSystem.max_grade(mass, traction, rolling)
    var brake_distance := AeroSystem.braking_distance(100.0, mu)
    var can_climb := grade_force + rolling <= traction
    _stats.text = "%s: %s | %s: %s\n%s: %.0f kW (%d rpm)\n%s: %.2f m2 | %s: %.0f kg\n\n" % [
        GameState.t("vehicle"), selected, GameState.t("surface"),
        String(surface["name_id"] if GameState.language == "id" else surface["name_en"]),
        GameState.t("power"), power_kw, int(peak.get("rpm", 0.0)),
        GameState.t("aero_area"), area, GameState.t("mass"), mass]
    _stats.text += "%s: %.0f N | %s: %.0f N\n%s: %.0f km/j | %s: %.1f m/s2\n" % [
        GameState.t("drag_force"), drag, GameState.t("downforce"), down,
        GameState.t("top_speed"), vmax, GameState.t("braking"), mu * AeroSystem.GRAVITY]
    _stats.text += "%s: %.0f N | %s: %.0f%% | %s\n%s: %.1f m (100-0)" % [
        GameState.t("grade_force"), grade_force, GameState.t("max_grade"), max_grade,
        GameState.t("can_climb") if can_climb else GameState.t("cannot_climb"),
        GameState.t("brake_distance"), brake_distance]
    _build_graphs(rho, area, mu, mass, rolling)


func _build_graphs(rho: float, area: float, mu: float, mass: float, rolling: float) -> void:
    var drag_points: Array = []
    var down_points: Array = []
    var max_force := 1.0
    for kmh in range(0, 221, 10):
        var speed := float(kmh) / 3.6
        var drag := AeroSystem.drag_force(rho, 0.32, area, speed)
        var down := AeroSystem.downforce(rho, 0.35, area, speed)
        drag_points.append(Vector2(float(kmh), drag))
        down_points.append(Vector2(float(kmh), down))
        max_force = maxf(max_force, maxf(drag, down))
    _wind_graph.set_data(GameState.t("wind_tunnel"), GameState.t("speed_kmh"),
        "N", 220.0, max_force, [
            {"points": drag_points, "color": Color(0.95, 0.45, 0.30), "label": GameState.t("drag_force")},
            {"points": down_points, "color": Color(0.35, 0.75, 1.0), "label": GameState.t("downforce")},
        ])
    var brake_points: Array = []
    var max_distance := 1.0
    for kmh in range(0, 161, 10):
        var distance := AeroSystem.braking_distance(float(kmh), mu)
        brake_points.append(Vector2(float(kmh), distance))
        max_distance = maxf(max_distance, distance)
    _brake_graph.set_data(GameState.t("braking"), GameState.t("speed_kmh"), "m",
        160.0, max_distance, [
            {"points": brake_points, "color": Color(0.55, 0.95, 0.55), "label": GameState.t("brake_distance")},
        ])
