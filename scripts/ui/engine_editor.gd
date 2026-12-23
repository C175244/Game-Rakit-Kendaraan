class_name EngineEditor
extends Control

## Engine lab: edit engine parameters, see the dyno curve, warnings and the
## resulting vehicle performance.

signal closed

var _spec: Dictionary = {}
var _engine: EngineModel
var _graph: DynoGraph
var _peak_power: Label
var _peak_torque: Label
var _perf: Label
var _warnings: Label
var _stress: Label
var _template_select: OptionButton
var _vehicle_select: OptionButton
var _sliders: Dictionary = {}
var _options: Dictionary = {}
var _vehicle_id := "sedan_template"


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var bg := ColorRect.new()
    bg.color = Color(0.04, 0.06, 0.08)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    var root := HBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_theme_constant_override("separation", 12)
    root.offset_left = 12.0
    root.offset_top = 12.0
    root.offset_right = -12.0
    root.offset_bottom = -12.0
    add_child(root)

    var left_scroll := ScrollContainer.new()
    left_scroll.name = "OptionsScroll"
    left_scroll.custom_minimum_size = Vector2(420.0, 0.0)
    left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    root.add_child(left_scroll)

    var left := VBoxContainer.new()
    left.custom_minimum_size = Vector2(400.0, 0.0)
    left.add_theme_constant_override("separation", 8)
    left_scroll.add_child(left)

    var title := Label.new()
    title.text = GameState.t("dyno_title")
    title.add_theme_font_size_override("font_size", 24)
    left.add_child(title)

    _template_select = OptionButton.new()
    for id in PartDB.engine_ids():
        _template_select.add_item(PartDB.engine_name(String(id)))
    _template_select.item_selected.connect(_on_template_selected)
    _row(left, GameState.t("template"), _template_select)

    _vehicle_select = OptionButton.new()
    var vehicle_index := 0
    var index := 0
    for id in PartDB.vehicle_ids():
        _vehicle_select.add_item(PartDB.vehicle_name(String(id)))
        if String(id) == _vehicle_id:
            vehicle_index = index
        index += 1
    _vehicle_select.selected = vehicle_index
    _vehicle_select.item_selected.connect(_on_vehicle_selected)
    _row(left, GameState.t("vehicle"), _vehicle_select)

    _add_slider(left, "bore", 60.0, 120.0, 0.5, "bore_mm")
    _add_slider(left, "stroke", 40.0, 130.0, 0.5, "stroke_mm")
    _add_slider(left, "cylinders", 1.0, 12.0, 1.0, "cylinders")
    _add_slider(left, "cr", 6.0, 20.0, 0.1, "compression_ratio")
    _add_slider(left, "cam", 180.0, 300.0, 1.0, "cam_duration_deg")
    _add_slider(left, "lift", 5.0, 16.0, 0.1, "valve_lift_mm")
    _add_slider(left, "runner", 0.10, 1.50, 0.01, "intake_runner_m")
    _add_slider(left, "redline", 2000.0, 18000.0, 100.0, "redline_rpm")
    _add_slider(left, "spring", 5.0, 90.0, 1.0, "spring_rate_n_mm")
    _add_slider(left, "spring_force", 80.0, 700.0, 5.0, "installed_force_n")
    _add_slider(left, "radiator", 200.0, 3000.0, 10.0, "radiator_ua_w_per_k")
    _add_slider(left, "valves", 2.0, 5.0, 1.0, "valves_per_cylinder")
    _add_slider(left, "valve_dia", 20.0, 55.0, 0.5, "valve_diameter_mm")
    _add_slider(left, "port", 100.0, 400.0, 5.0, "head_port_cfm")
    _add_slider(left, "chamber", 30.0, 100.0, 1.0, "chamber_cc")
    _add_slider(left, "exhaust_d", 25.0, 80.0, 1.0, "exhaust_diameter_mm")
    _add_slider(left, "exhaust_l", 0.2, 2.0, 0.05, "exhaust_length_m")
    _add_slider(left, "carb_venturi", 20.0, 80.0, 1.0, "carb_venturi_mm")
    _add_slider(left, "ignition", 0.0, 45.0, 0.5, "ignition_timing_deg")
    _add_slider(left, "throttle_body", 30.0, 110.0, 1.0, "throttle_body_mm")
    _add_slider(left, "sc_boost", 0.0, 2.0, 0.05, "supercharger_boost_bar")
    _add_slider(left, "oil_pump", 2.0, 8.0, 0.1, "oil_pump_bar")

    _add_option(left, "cycle", ["4-tak", "2-tak", "Rotary"],
        ["four_stroke", "two_stroke", "rotary"], "cycle")
    _add_option(left, "piston_material", ["Cast", "Hypereutectic", "Forged"],
        ["cast", "hypereutectic", "forged"], "piston_material")
    _add_option(left, "rod_material", ["Cast steel", "Forged steel", "Titanium"],
        ["cast_steel", "forged_steel", "titanium"], "rod_material")
    _add_option(left, "cam_profile", ["Economy", "Street", "Race"],
        ["economy", "street", "race"], "cam_profile")
    _add_option(left, "turbo_size", ["Small", "Medium", "Large"],
        ["small", "medium", "large"], "turbo_size")
    _add_option(left, "fuel_system", ["Injection", "Carburetor"],
        ["injection", "carburetor"], "fuel_system")
    _add_option(left, "injection_mode", ["Port", "Direct"],
        ["port", "direct"], "injection_mode")
    _add_option(left, "air_filter", ["Stock", "Sport", "Race"],
        ["stock", "sport", "race"], "air_filter")
    _add_option(left, "forced_induction", ["None", "Turbo", "Supercharger"],
        ["none", "turbo", "supercharger"], "forced_induction")
    _add_option(left, "ecu", ["Stock", "Sport", "Race"],
        ["stock", "sport", "race"], "ecu_mode")
    _add_option(left, "oil_viscosity", ["0W-20", "5W-30", "10W-40", "15W-50"],
        ["0w20", "5w30", "10w40", "15w50"], "oil_viscosity")

    var buttons := HBoxContainer.new()
    buttons.add_theme_constant_override("separation", 8)
    left.add_child(buttons)
    var save_button := Button.new()
    save_button.text = GameState.t("save_blueprint")
    save_button.pressed.connect(_save_blueprint)
    buttons.add_child(save_button)
    var load_button := Button.new()
    load_button.text = GameState.t("load_blueprint")
    load_button.pressed.connect(_load_blueprint)
    buttons.add_child(load_button)
    var back_button := Button.new()
    back_button.text = GameState.t("back")
    back_button.pressed.connect(func(): closed.emit())
    buttons.add_child(back_button)

    var right := VBoxContainer.new()
    right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right.add_theme_constant_override("separation", 10)
    root.add_child(right)

    _graph = DynoGraph.new()
    _graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _graph.custom_minimum_size = Vector2(0.0, 380.0)
    right.add_child(_graph)

    _peak_power = _info_label(right)
    _peak_torque = _info_label(right)
    _perf = _info_label(right)
    _stress = _info_label(right)
    _warnings = _info_label(right)
    _warnings.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _warnings.add_theme_color_override("font_color", Color(1.0, 0.74, 0.32))

    _load_template("k20a")


func _info_label(parent: Node) -> Label:
    var label := Label.new()
    label.add_theme_font_size_override("font_size", 16)
    label.add_theme_color_override("font_color", Color(0.9, 0.94, 1.0))
    parent.add_child(label)
    return label


func _row(parent: Node, text: String, control: Control) -> void:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    var label := Label.new()
    label.text = text
    label.custom_minimum_size = Vector2(150.0, 0.0)
    row.add_child(label)
    row.add_child(control)
    parent.add_child(row)


func _add_option(parent: Node, key: String, labels: Array, values: Array,
        spec_key: String) -> void:
    var option := OptionButton.new()
    for i in labels.size():
        option.add_item(String(labels[i]))
        option.set_item_metadata(i, String(values[i]))
    option.item_selected.connect(func(index: int):
        _spec[spec_key] = String(option.get_item_metadata(index))
        _rebuild())
    _row(parent, GameState.t(key), option)
    _options[spec_key] = {"option": option, "values": values}


func _add_slider(parent: Node, key: String, min_value: float, max_value: float,
        step: float, spec_key: String) -> void:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    var label := Label.new()
    label.text = GameState.t(key)
    label.custom_minimum_size = Vector2(150.0, 0.0)
    row.add_child(label)
    var slider := HSlider.new()
    slider.min_value = min_value
    slider.max_value = max_value
    slider.step = step
    slider.custom_minimum_size = Vector2(170.0, 24.0)
    row.add_child(slider)
    var value_label := Label.new()
    value_label.custom_minimum_size = Vector2(62.0, 0.0)
    row.add_child(value_label)
    slider.value_changed.connect(func(value: float):
        _spec[spec_key] = value
        if spec_key == "spring_rate_n_mm" or spec_key == "installed_force_n":
            var vt: Dictionary = _spec.get("valve_train", {})
            vt[spec_key] = value
            _spec["valve_train"] = vt
        elif spec_key == "radiator_ua_w_per_k":
            var cooling: Dictionary = _spec.get("cooling", {})
            cooling["radiator_ua_w_per_k"] = value
            _spec["cooling"] = cooling
        value_label.text = "%.2f" % value
        _rebuild())
    parent.add_child(row)
    _sliders[spec_key] = {"slider": slider, "label": value_label}


func _on_template_selected(index: int) -> void:
    var ids := PartDB.engine_ids()
    if index >= 0 and index < ids.size():
        _load_template(String(ids[index]))


func _on_vehicle_selected(index: int) -> void:
    var ids := PartDB.vehicle_ids()
    if index >= 0 and index < ids.size():
        _vehicle_id = String(ids[index])
        _rebuild()


func _load_template(id: String) -> void:
    _spec = PartDB.engines.get(id, {}).duplicate(true)
    var ids := PartDB.engine_ids()
    var template_index := ids.find(id)
    if template_index >= 0 and _template_select != null:
        _template_select.select(template_index)
    if _spec.is_empty():
        _spec = {"id": "custom", "name": "Custom", "fuel": "petrol", "bore_mm": 86.0,
            "stroke_mm": 86.0, "cylinders": 4, "compression_ratio": 10.0,
            "cam_duration_deg": 230.0, "valve_lift_mm": 9.0, "intake_runner_m": 0.3,
            "redline_rpm": 7000.0, "idle_rpm": 800.0,
            "valve_train": {"spring_rate_n_mm": 35.0, "installed_force_n": 300.0,
                "moving_mass_g": 90.0, "piston_to_valve_clearance_mm": 2.0},
            "cooling": {"radiator_ua_w_per_k": 620.0, "coolant_mass_kg": 6.0},
            "boost_curve": []}
    _fill_defaults()
    _sync_sliders()
    _rebuild()


func _fill_defaults() -> void:
    var engine := EngineModel.new(_spec)
    var defaults := {
        "cycle": engine.cycle(), "piston_material": engine.piston_material(),
        "rod_material": engine.rod_material(), "cam_profile": engine.cam_profile(),
        "turbo_size": engine.turbo_size(), "forced_induction": engine.forced_induction(),
        "fuel_system": engine.fuel_system(), "injection_mode": engine.injection_mode(),
        "air_filter": engine.air_filter(), "ecu_mode": engine.ecu_mode(),
        "oil_viscosity": engine.oil_viscosity(),
        "valves_per_cylinder": engine.valve_count(),
        "valve_diameter_mm": engine.valve_diameter_mm(),
        "head_port_cfm": engine.head_port_cfm(), "chamber_cc": engine.chamber_cc(),
        "exhaust_diameter_mm": engine.exhaust_diameter_mm(),
        "exhaust_length_m": engine.exhaust_length_m(),
        "carb_venturi_mm": engine.carb_venturi_mm(),
        "ignition_timing_deg": engine.ignition_timing_deg(),
        "throttle_body_mm": engine.throttle_body_mm(),
        "supercharger_boost_bar": engine.supercharger_boost_bar(),
        "oil_pump_bar": engine.oil_pump_bar(),
    }
    for key in defaults:
        if not _spec.has(key):
            _spec[key] = defaults[key]


func _sync_sliders() -> void:
    for spec_key in _sliders.keys():
        var entry: Dictionary = _sliders[spec_key]
        var value := 0.0
        if spec_key == "spring_rate_n_mm" or spec_key == "installed_force_n":
            value = float(_spec.get("valve_train", {}).get(spec_key, 35.0))
        elif spec_key == "radiator_ua_w_per_k":
            value = float(_spec.get("cooling", {}).get("radiator_ua_w_per_k", 620.0))
        else:
            value = float(_spec.get(spec_key, 0.0))
        entry["slider"].set_value_no_signal(value)
        entry["label"].text = "%.2f" % value
    for spec_key in _options.keys():
        var option: OptionButton = _options[spec_key]["option"]
        var current := String(_spec.get(spec_key, _options[spec_key]["values"][0]))
        for i in option.item_count:
            if String(option.get_item_metadata(i)) == current:
                option.select(i)


func _rebuild() -> void:
    _engine = EngineModel.new(_spec)
    var curve := _engine.dyno_curve(100.0)
    _graph.set_curve(curve)
    var pk := _engine.peak_power()
    var tq := _engine.peak_torque()
    _peak_power.text = "%s: %.1f kW @ %.0f rpm" % [GameState.t("peak_power"), pk["kw"], pk["rpm"]]
    _peak_torque.text = "%s: %.1f Nm @ %.0f rpm" % [GameState.t("peak_torque"), tq["nm"], tq["rpm"]]

    var vehicle: Dictionary = PartDB.vehicle(_vehicle_id)
    var summary := VehiclePerf.summary(_engine, vehicle)
    _perf.text = "%s %.0f km/j | %s %.1f s | %s %.1f m | %s %.0f kg" % [
        GameState.t("top_speed"), summary["top_speed_kmh"],
        GameState.t("accel"), summary["accel_0_100_s"],
        GameState.t("braking"), summary["braking_100_0_m"],
        GameState.t("mass"), summary["mass_kg"]]

    var stress := EngineStress.report(_engine)
    _stress.text = "%s: %.1f bar | %.0f N | SF rod/bolt %.2f / %.2f" % [
        GameState.t("stress"), stress["peak_pressure_bar"], stress["piston_force_n"],
        stress["rod_safety"], stress["bolt_safety"]]

    var warnings: Array[String] = []
    var vt := ValveTrain.report(_engine)
    if vt["floats"]:
        warnings.append("%s (%.0f rpm < %.0f rpm)" % [
            GameState.t("valve_float"), vt["float_rpm"], vt["redline_rpm"]])
    if vt["collision_risk"]:
        warnings.append(GameState.t("collision"))
    var piston_limit := _engine.redline_rpm() * _engine.piston_rpm_factor()
    if float(_engine.peak_power()["rpm"]) > piston_limit:
        warnings.append("%s (%.0f < %.0f rpm)" % [
            GameState.t("piston_limit"), piston_limit, float(_engine.peak_power()["rpm"])])
    var oil_pressure := _engine.oil_pressure_bar(float(_engine.peak_power()["rpm"]))
    if oil_pressure < 1.5:
        warnings.append("%s %.2f bar" % [GameState.t("oil_pressure"), oil_pressure])
    if _engine.knock_index(_engine.peak_torque()["rpm"], 1.0) > 0.0:
        warnings.append(GameState.t("knock"))
    var thermal := ThermalModel.new(_engine)
    var heat := _engine.heat_to_coolant_w(float(_engine.peak_power()["rpm"]), 1.0)
    for i in range(1200):
        thermal.step(0.5, heat, 20.0)
    if thermal.is_overheating():
        warnings.append("%s (%.0f C)" % [GameState.t("overheat"), thermal.coolant_c])
    _warnings.text = "%s: %s" % [GameState.t("warnings"),
        GameState.t("no_warnings") if warnings.is_empty() else " | ".join(warnings)]


func _save_blueprint() -> void:
    GameState.blueprint = {"engine": _spec, "vehicle_id": _vehicle_id}
    GameState.save_blueprint("user://engine_blueprint.json", GameState.blueprint)
    _warnings.text = "%s: %s" % [GameState.t("save_blueprint"), GameState.t("saved")]


func _load_blueprint() -> void:
    var data := GameState.load_blueprint("user://engine_blueprint.json")
    if data.has("engine"):
        _spec = data["engine"]
        _vehicle_id = String(data.get("vehicle_id", _vehicle_id))
        _sync_sliders()
        _rebuild()
        _warnings.text = "%s: %s" % [GameState.t("load_blueprint"), GameState.t("loaded")]
    else:
        _warnings.text = "%s: %s" % [GameState.t("load_blueprint"), GameState.t("failed")]
