class_name BuildMode
extends Node3D

## Assembly mode. Parts are data driven: geometry, material and profile decide
## mass, strength and centre of mass. The same maths runs on the driven car.

signal closed
signal test_drive_requested(blueprint: Dictionary)

const PROFILE_IDS := ["tube_round", "tube_square", "plate", "box", "shell"]
const MAX_VISUAL_PARTS := 400

var parts: Array = []
var chassis_id := "ladder_road"
var suspension_id := "macpherson"
var spring_rate_n_mm := 35.0
var damper_ns_mm := 100.0
var ride_height_m := 0.22
var arm_length_m := 0.35
var camber_deg := -0.5
var toe_deg := 0.05
var caster_deg := 3.0
var scrub_radius_m := 0.03
var ackermann_pct := 0.60
var differential_id := "open"
var _diff_option: OptionButton
var connections: Array = []
var _connect_start := ""
var _connection_label: Label
var _shape_working: Dictionary = {}
var _shape_mode: OptionButton
var _shape_vertex: OptionButton
var _shape_vertex_box: VBoxContainer
var _shape_add: Button
var _shape_apply: Button
var _shape_sliders: Dictionary = {}
var _shape_labels: Dictionary = {}
var _shape_vsliders: Dictionary = {}
var _shape_vlabels: Dictionary = {}
var rim_inch := 0.0

var _undo: Array = []
var _redo: Array = []
var _selected := -1
var _part_type := "chassis_ladder"
var _snap := true
var _measure := false
var _move_mode := false
var _measure_start := Vector3.ZERO
var _measure_label: Label
var _info: Label
var _camera: Camera3D
var _yaw := 0.7
var _pitch := 0.55
var _distance := 9.0
var _dragging := false
var _layer: CanvasLayer
var _palette: VBoxContainer
var _props: VBoxContainer
var _com_marker: MeshInstance3D
var _com_label: Label3D
var _part_list_label: Label
var _mass_label: Label
var _strength_label: Label
var _material_option: OptionButton
var paint_id := "merah"
var livery_id := "none"
var stickers: Array = []
var electrical_circuits: Dictionary = ElectricalSystem.default_wires()
var fluid_circuits: Dictionary = FluidSystem.default_circuits()
var ev_config: Dictionary = EVSystem.default_config()
var _paint_option: OptionButton
var _livery_option: OptionButton
var _sticker_option: OptionButton
var _sticker_label: Label
var _circuit_option: OptionButton
var _wire_gauge_option: OptionButton
var _wire_length_slider: HSlider
var _wire_length_label: Label
var _relay_check: CheckButton
var _fluid_option: OptionButton
var _fluid_pump: CheckButton
var _fluid_filter: CheckButton
var _fluid_diameter: OptionButton
var _fluid_length_slider: HSlider
var _fluid_route: OptionButton
var _fluid_leak: CheckButton
var _fluid_label: Label
var _ev_series_slider: HSlider
var _ev_parallel_slider: HSlider
var _ev_ah_slider: HSlider
var _ev_inverter_slider: HSlider
var _ev_charger_slider: HSlider
var _ev_bms: CheckButton
var _ev_cooling: CheckButton
var _ev_regen: CheckButton
var _ev_hybrid: CheckButton
var _ev_label: Label
var _interior_label: Label
var _elec_label: Label
var _profile_option: OptionButton
var _dim_sliders: Dictionary = {}
var _dim_labels: Dictionary = {}
var _dim_texts: Dictionary = {}
var _chassis_option: OptionButton
var _suspension_option: OptionButton
var _spring_slider: HSlider
var _damper_slider: HSlider
var _ride_slider: HSlider
var _susp_info: Label
var _rim_option: OptionButton
var _cost_label: Label
var economy_mode := false
var _bolt_label: Label
var _torque_slider: HSlider
var _tighten_button: Button
var _spec_button: Button
var _weld_method: OptionButton
var _weld_position: OptionButton
var _weld_current: HSlider
var _weld_speed: HSlider
var _weld_label: Label
var _weld_button: Button
var _test_button: Button
var _fabrication: FabricationPanel
var marks: Array[Dictionary] = []
var material_stock := {
    "steel_mild": 600.0, "steel_chromoly": 120.0, "aluminium": 300.0,
    "carbon_fiber": 30.0, "fiberglass": 80.0, "plastic_abs": 100.0,
    "foam": 300.0, "glass": 100.0, "wood_ply": 100.0,
}
var _mark_nodes: Array[Node3D] = []


func _ready() -> void:
    _build_environment()
    _build_grid()
    _camera = Camera3D.new()
    _camera.fov = 60.0
    _camera.current = true
    add_child(_camera)
    _build_com_marker()
    _build_ui()
    _load_existing()
    _sync_controls()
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


func _build_com_marker() -> void:
    _com_marker = MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.11
    sphere.height = 0.22
    _com_marker.mesh = sphere
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(1.0, 0.25, 0.2)
    mat.emission_enabled = true
    mat.emission = Color(1.0, 0.3, 0.2)
    _com_marker.material_override = mat
    _com_marker.position = Vector3(0.0, 0.6, 0.0)
    add_child(_com_marker)

    _com_label = Label3D.new()
    _com_label.font_size = 48
    _com_label.modulate = Color(1.0, 0.85, 0.4)
    _com_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    _com_label.position = Vector3(0.0, 0.28, 0.0)
    _com_marker.add_child(_com_label)


func _build_ui() -> void:
    _layer = CanvasLayer.new()
    add_child(_layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _layer.add_child(root)

    var palette_panel := PanelContainer.new()
    palette_panel.position = Vector2(12.0, 12.0)
    palette_panel.size = Vector2(238.0, 640.0)
    root.add_child(palette_panel)
    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    palette_panel.add_child(scroll)
    _palette = VBoxContainer.new()
    _palette.add_theme_constant_override("separation", 4)
    scroll.add_child(_palette)

    var title := Label.new()
    title.text = GameState.t("build_title")
    title.add_theme_font_size_override("font_size", 22)
    _palette.add_child(title)

    _chassis_option = OptionButton.new()
    for id in PartDB.chassis_preset_ids():
        _chassis_option.add_item("%s (%.0f kg)" % [
            String(PartDB.chassis_preset(id).get("name", id)),
            float(PartDB.chassis_preset(id).get("base_mass_kg", 0.0))])
        _chassis_option.set_item_metadata(_chassis_option.item_count - 1, id)
    _chassis_option.item_selected.connect(_on_chassis_selected)
    _palette.add_child(_chassis_option)

    var part_title := Label.new()
    part_title.text = GameState.t("part_list")
    part_title.add_theme_font_size_override("font_size", 16)
    _palette.add_child(part_title)

    var type_ids := PartDB.part_ids()
    type_ids.sort_custom(_part_sort)
    for type_id in type_ids:
        var entry := PartDB.part_entry(type_id)
        var resolved := PartDB.resolve_part({
            "type": type_id, "dims": entry.get("dims", [1.0, 0.2, 0.2]),
            "thickness_m": entry.get("thickness_m", 0.002),
            "material": entry.get("material", "steel_mild"),
            "profile": entry.get("profile", "box")})
        var button := Button.new()
        button.text = "%s (%.1f kg)" % [String(entry.get("name", type_id)), float(resolved["mass_kg"])]
        button.custom_minimum_size = Vector2(210.0, 32.0)
        button.focus_mode = Control.FOCUS_NONE
        button.pressed.connect(func():
            _part_type = type_id
            _refresh())
        _palette.add_child(button)

    var props_panel := PanelContainer.new()
    props_panel.position = Vector2(920.0, 12.0)
    props_panel.size = Vector2(348.0, 640.0)
    root.add_child(props_panel)
    var props_scroll := ScrollContainer.new()
    props_scroll.name = "PropertiesScroll"
    props_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    props_panel.add_child(props_scroll)
    _props = VBoxContainer.new()
    _props.add_theme_constant_override("separation", 4)
    props_scroll.add_child(_props)

    var props_title := Label.new()
    props_title.text = GameState.t("properties")
    props_title.add_theme_font_size_override("font_size", 20)
    _props.add_child(props_title)

    _material_option = OptionButton.new()
    for id in PartDB.material_ids():
        _material_option.add_item(PartDB.material_name(id))
        _material_option.set_item_metadata(_material_option.item_count - 1, id)
    _material_option.item_selected.connect(_on_material_selected)
    _props.add_child(_label(GameState.t("material")))
    _props.add_child(_material_option)

    _profile_option = OptionButton.new()
    for id in PROFILE_IDS:
        _profile_option.add_item(id)
        _profile_option.set_item_metadata(_profile_option.item_count - 1, id)
    _profile_option.item_selected.connect(_on_profile_selected)
    _props.add_child(_label(GameState.t("profile")))
    _props.add_child(_profile_option)

    _paint_option = OptionButton.new()
    for id in ["merah", "biru", "hitam", "putih", "kuning", "hijau"]:
        _paint_option.add_item(id.capitalize())
        _paint_option.set_item_metadata(_paint_option.item_count - 1, id)
    _paint_option.item_selected.connect(_on_paint_selected)
    _props.add_child(_label(GameState.t("paint")))
    _props.add_child(_paint_option)

    _livery_option = OptionButton.new()
    for id in LiverySystem.livery_ids():
        _livery_option.add_item(GameState.t("livery_" + String(id)))
        _livery_option.set_item_metadata(_livery_option.item_count - 1, id)
    _livery_option.item_selected.connect(_on_livery_selected)
    _props.add_child(_label(GameState.t("livery")))
    _props.add_child(_livery_option)

    _sticker_option = OptionButton.new()
    for id in LiverySystem.sticker_ids():
        _sticker_option.add_item(GameState.t("sticker_" + String(id)))
        _sticker_option.set_item_metadata(_sticker_option.item_count - 1, id)
    _props.add_child(_label(GameState.t("sticker")))
    var sticker_row := HBoxContainer.new()
    sticker_row.add_theme_constant_override("separation", 6)
    sticker_row.add_child(_sticker_option)
    var add_sticker := Button.new()
    add_sticker.text = GameState.t("add_sticker")
    add_sticker.pressed.connect(_add_sticker)
    sticker_row.add_child(add_sticker)
    var remove_sticker := Button.new()
    remove_sticker.text = GameState.t("remove_sticker")
    remove_sticker.pressed.connect(_remove_sticker)
    sticker_row.add_child(remove_sticker)
    _props.add_child(sticker_row)
    _sticker_label = _label("")
    _props.add_child(_sticker_label)

    _dim_sliders["length"] = _dim_slider(_props, "length", GameState.t("length_m"), 0.1, 5.0, 0.01)
    _dim_sliders["width"] = _dim_slider(_props, "width", GameState.t("width_m"), 0.02, 2.5, 0.01)
    _dim_sliders["height"] = _dim_slider(_props, "height", GameState.t("height_m"), 0.02, 2.5, 0.01)
    _dim_sliders["thickness"] = _dim_slider(_props, "thickness", GameState.t("thickness_mm"), 0.5, 60.0, 0.5)
    for key in _dim_sliders.keys():
        var slider: HSlider = _dim_sliders[key]
        slider.value_changed.connect(_on_dim_changed)

    _part_list_label = _label("")
    _props.add_child(_part_list_label)
    _mass_label = _label("")
    _props.add_child(_mass_label)
    _connection_label = _label("")
    _connection_label.add_theme_font_size_override("font_size", 14)
    _props.add_child(_connection_label)
    _cost_label = _label("")
    _props.add_child(_cost_label)
    _strength_label = _label("")
    _props.add_child(_strength_label)

    _bolt_label = _label("")
    _props.add_child(_bolt_label)
    _torque_slider = HSlider.new()
    _torque_slider.min_value = 0.0
    _torque_slider.max_value = 160.0
    _torque_slider.step = 1.0
    _torque_slider.custom_minimum_size = Vector2(220.0, 24.0)
    _torque_slider.value_changed.connect(_on_torque_changed)
    _props.add_child(_torque_slider)
    var bolt_row := HBoxContainer.new()
    bolt_row.add_theme_constant_override("separation", 6)
    _tighten_button = Button.new()
    _tighten_button.text = GameState.t("tighten")
    _tighten_button.pressed.connect(_apply_torque)
    bolt_row.add_child(_tighten_button)
    _spec_button = Button.new()
    _spec_button.text = GameState.t("spec")
    _spec_button.pressed.connect(_apply_spec_torque)
    bolt_row.add_child(_spec_button)
    _props.add_child(bolt_row)

    _weld_button = Button.new()
    _weld_button.text = GameState.t("weld")
    _weld_button.pressed.connect(_apply_weld)
    bolt_row.add_child(_weld_button)
    _weld_label = _label("")
    _props.add_child(_weld_label)

    _weld_method = OptionButton.new()
    for method in ["mig", "tig", "arc"]:
        _weld_method.add_item(method.to_upper())
        _weld_method.set_item_metadata(_weld_method.item_count - 1, method)
    _weld_method.item_selected.connect(func(_i): _apply_weld())
    _row_control(_props, GameState.t("weld_method"), _weld_method)
    _weld_current = HSlider.new()
    _weld_current.min_value = 30.0
    _weld_current.max_value = 300.0
    _weld_current.step = 5.0
    _weld_current.value = 180.0
    _weld_current.custom_minimum_size = Vector2(200.0, 22.0)
    _row_control(_props, GameState.t("weld_current"), _weld_current)
    _weld_speed = HSlider.new()
    _weld_speed.min_value = 1.0
    _weld_speed.max_value = 15.0
    _weld_speed.step = 0.5
    _weld_speed.value = 4.0
    _weld_speed.custom_minimum_size = Vector2(200.0, 22.0)
    _row_control(_props, GameState.t("weld_speed"), _weld_speed)
    _weld_current.value_changed.connect(func(_v): _apply_weld())
    _weld_speed.value_changed.connect(func(_v): _apply_weld())
    _weld_position = OptionButton.new()
    for position in ["flat", "horizontal", "vertical", "overhead"]:
        _weld_position.add_item(GameState.t("weld_" + position))
        _weld_position.set_item_metadata(_weld_position.item_count - 1, position)
    _weld_position.item_selected.connect(func(_i): _apply_weld())
    _row_control(_props, GameState.t("weld_position"), _weld_position)
    _props.add_child(_label(GameState.t("rim")))
    _rim_option = OptionButton.new()
    _rim_option.add_item(GameState.t("rim_default"))
    _rim_option.set_item_metadata(0, 0.0)
    for inches in [12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0, 21.0, 22.0, 22.5]:
        _rim_option.add_item('%.1f"' % inches)
        _rim_option.set_item_metadata(_rim_option.item_count - 1, inches)
    _rim_option.item_selected.connect(_on_rim_selected)
    _props.add_child(_rim_option)

    var sep := HSeparator.new()
    _props.add_child(sep)

    var susp_title := Label.new()
    susp_title.text = GameState.t("suspension")
    susp_title.add_theme_font_size_override("font_size", 18)
    _props.add_child(susp_title)

    _suspension_option = OptionButton.new()
    for id in PartDB.suspension_ids():
        _suspension_option.add_item(String(PartDB.suspension_preset(id).get("name", id)))
        _suspension_option.set_item_metadata(_suspension_option.item_count - 1, id)
    _suspension_option.item_selected.connect(_on_suspension_selected)
    _props.add_child(_suspension_option)

    _spring_slider = _dim_slider(_props, "spring", GameState.t("spring_rate"), 15.0, 90.0, 1.0)
    _damper_slider = _dim_slider(_props, "damper", GameState.t("damper"), 40.0, 180.0, 5.0)
    _ride_slider = _dim_slider(_props, "ride", GameState.t("ride_height"), 15.0, 45.0, 1.0)
    _spring_slider.value_changed.connect(func(value: float): spring_rate_n_mm = value; _refresh())
    _damper_slider.value_changed.connect(func(value: float): damper_ns_mm = value; _refresh())
    _ride_slider.value_changed.connect(func(value: float): ride_height_m = value / 100.0; _refresh())
    var arm_slider := _dim_slider(_props, "arm", GameState.t("arm_length"), 0.2, 0.7, 0.01)
    var camber_slider := _dim_slider(_props, "camber", GameState.t("camber"), -4.0, 4.0, 0.1)
    var toe_slider := _dim_slider(_props, "toe", GameState.t("toe"), -0.6, 0.6, 0.02)
    var caster_slider := _dim_slider(_props, "caster", GameState.t("caster"), 0.0, 12.0, 0.1)
    var scrub_slider := _dim_slider(_props, "scrub", GameState.t("scrub_radius"), 0.0, 0.12, 0.002)
    var ackermann_slider := _dim_slider(_props, "ackermann", GameState.t("ackermann"), 0.0, 1.0, 0.05)
    arm_slider.value_changed.connect(func(value: float): arm_length_m = value; _refresh())
    camber_slider.value_changed.connect(func(value: float): camber_deg = value; _refresh())
    toe_slider.value_changed.connect(func(value: float): toe_deg = value; _refresh())
    caster_slider.value_changed.connect(func(value: float): caster_deg = value; _refresh())
    scrub_slider.value_changed.connect(func(value: float): scrub_radius_m = value; _refresh())
    ackermann_slider.value_changed.connect(func(value: float): ackermann_pct = value; _refresh())
    _susp_info = _label("")
    _props.add_child(_susp_info)
    var diff_title := Label.new()
    diff_title.text = GameState.t("differential")
    diff_title.add_theme_font_size_override("font_size", 18)
    _props.add_child(diff_title)
    _diff_option = OptionButton.new()
    for kind in DifferentialSystem.TYPES:
        _diff_option.add_item(DifferentialSystem.name(kind))
        _diff_option.set_item_metadata(_diff_option.item_count - 1, kind)
    _diff_option.item_selected.connect(_on_differential_selected)
    _props.add_child(_diff_option)
    var diff_help := _label(GameState.t("differential_help"))
    diff_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _props.add_child(diff_help)

    _props.add_child(HSeparator.new())
    var shape_title := Label.new()
    shape_title.text = GameState.t("shape_free")
    shape_title.add_theme_font_size_override("font_size", 18)
    _props.add_child(shape_title)
    _shape_add = Button.new()
    _shape_add.text = GameState.t("shape_add")
    _shape_add.pressed.connect(_add_shape_part)
    _props.add_child(_shape_add)
    _shape_mode = OptionButton.new()
    for mode in ShapeSystem.MODES:
        _shape_mode.add_item(ShapeSystem.mode_name(mode))
        _shape_mode.set_item_metadata(_shape_mode.item_count - 1, mode)
    _shape_mode.item_selected.connect(_on_shape_mode)
    _props.add_child(_shape_mode)
    _shape_slider(_props, "width_m", GameState.t("shape_width"), 0.05, 6.0, 0.05)
    _shape_slider(_props, "height_m", GameState.t("shape_height"), 0.02, 3.0, 0.02)
    _shape_slider(_props, "depth_m", GameState.t("shape_depth"), 0.05, 6.0, 0.05)
    _shape_slider(_props, "taper", GameState.t("shape_taper"), 0.0, 1.5, 0.05)
    _shape_slider(_props, "curve", GameState.t("shape_curve"), 0.0, 1.0, 0.05)
    _shape_slider(_props, "segments", GameState.t("shape_segments"), 4.0, 32.0, 1.0)
    _shape_vertex_box = VBoxContainer.new()
    _shape_vertex_box.add_theme_constant_override("separation", 2)
    _shape_vertex = OptionButton.new()
    for i in 8:
        _shape_vertex.add_item("Vertex %d" % i)
    _shape_vertex.item_selected.connect(_on_shape_vertex_selected)
    _shape_vertex_box.add_child(_shape_vertex)
    for axis in ["x", "y", "z"]:
        _shape_vslider(_shape_vertex_box, axis)
    _props.add_child(_shape_vertex_box)
    _shape_apply = Button.new()
    _shape_apply.text = GameState.t("shape_apply")
    _shape_apply.pressed.connect(_apply_shape)
    _props.add_child(_shape_apply)

    _props.add_child(HSeparator.new())
    var elec_title := Label.new()
    elec_title.text = GameState.t("wiring")
    elec_title.add_theme_font_size_override("font_size", 18)
    _props.add_child(elec_title)
    _circuit_option = OptionButton.new()
    for id in ElectricalSystem.CIRCUITS:
        _circuit_option.add_item(GameState.t("circuit_" + String(id)))
        _circuit_option.set_item_metadata(_circuit_option.item_count - 1, id)
    _circuit_option.item_selected.connect(_on_circuit_selected)
    _props.add_child(_circuit_option)
    _wire_gauge_option = OptionButton.new()
    for mm2 in [0.75, 1.0, 1.5, 2.5, 4.0, 6.0]:
        _wire_gauge_option.add_item("%.2f mm2" % mm2)
        _wire_gauge_option.set_item_metadata(_wire_gauge_option.item_count - 1, mm2)
    _wire_gauge_option.item_selected.connect(_on_wire_gauge_selected)
    _props.add_child(_label(GameState.t("wire_gauge")))
    _props.add_child(_wire_gauge_option)
    _wire_length_label = _label("%s: 3.0 m" % GameState.t("wire_length"))
    _props.add_child(_wire_length_label)
    _wire_length_slider = HSlider.new()
    _wire_length_slider.min_value = 0.5
    _wire_length_slider.max_value = 10.0
    _wire_length_slider.step = 0.5
    _wire_length_slider.value = 3.0
    _wire_length_slider.custom_minimum_size = Vector2(300.0, 24.0)
    _wire_length_slider.value_changed.connect(_on_wire_length_changed)
    _props.add_child(_wire_length_slider)
    _relay_check = CheckButton.new()
    _relay_check.text = GameState.t("relay")
    _relay_check.button_pressed = true
    _relay_check.toggled.connect(_on_relay_toggled)
    _props.add_child(_relay_check)
    _elec_label = _label("")
    _elec_label.add_theme_font_size_override("font_size", 14)
    _props.add_child(_elec_label)

    _props.add_child(HSeparator.new())
    var fluid_title := Label.new()
    fluid_title.text = GameState.t("fluids")
    fluid_title.add_theme_font_size_override("font_size", 18)
    _props.add_child(fluid_title)
    _fluid_option = OptionButton.new()
    for id in FluidSystem.CIRCUITS:
        _fluid_option.add_item(GameState.t("fluid_" + String(id)))
        _fluid_option.set_item_metadata(_fluid_option.item_count - 1, id)
    _fluid_option.item_selected.connect(func(_index: int): _sync_fluid_ui())
    _props.add_child(_fluid_option)
    var fluid_toggles := HBoxContainer.new()
    fluid_toggles.add_theme_constant_override("separation", 12)
    _props.add_child(fluid_toggles)
    _fluid_pump = CheckButton.new()
    _fluid_pump.text = GameState.t("pump")
    _fluid_pump.toggled.connect(_on_fluid_pump)
    fluid_toggles.add_child(_fluid_pump)
    _fluid_filter = CheckButton.new()
    _fluid_filter.text = GameState.t("filter")
    _fluid_filter.toggled.connect(_on_fluid_filter)
    fluid_toggles.add_child(_fluid_filter)
    _fluid_leak = CheckButton.new()
    _fluid_leak.text = GameState.t("leak")
    _fluid_leak.toggled.connect(_on_fluid_leak)
    fluid_toggles.add_child(_fluid_leak)
    _props.add_child(_label(GameState.t("hose_diameter")))
    _fluid_diameter = OptionButton.new()
    for mm in [4.0, 6.0, 8.0, 10.0, 12.0, 16.0, 20.0, 30.0, 50.0, 65.0, 80.0]:
        _fluid_diameter.add_item("%.0f mm" % mm)
        _fluid_diameter.set_item_metadata(_fluid_diameter.item_count - 1, mm)
    _fluid_diameter.item_selected.connect(_on_fluid_diameter)
    _props.add_child(_fluid_diameter)
    _fluid_length_slider = HSlider.new()
    _fluid_length_slider.min_value = 0.5
    _fluid_length_slider.max_value = 10.0
    _fluid_length_slider.step = 0.5
    _fluid_length_slider.custom_minimum_size = Vector2(300.0, 24.0)
    _fluid_length_slider.value_changed.connect(_on_fluid_length)
    _props.add_child(_fluid_length_slider)
    _fluid_route = OptionButton.new()
    for route in ["short", "long", "near_exhaust"]:
        _fluid_route.add_item(GameState.t("route_" + String(route)))
        _fluid_route.set_item_metadata(_fluid_route.item_count - 1, route)
    _fluid_route.item_selected.connect(_on_fluid_route)
    _props.add_child(_fluid_route)
    var auto_route := Button.new()
    auto_route.text = GameState.t("auto_route")
    auto_route.pressed.connect(func():
        var helper := FluidSystem.new(fluid_circuits)
        for id in FluidSystem.CIRCUITS:
            helper.auto_route(String(id))
            fluid_circuits[String(id)] = helper.circuit(String(id))
        _sync_fluid_ui())
    _props.add_child(auto_route)
    _fluid_label = _label("")
    _fluid_label.add_theme_font_size_override("font_size", 14)
    _props.add_child(_fluid_label)

    _props.add_child(HSeparator.new())
    var ev_title := Label.new()
    ev_title.text = GameState.t("ev_hybrid")
    ev_title.add_theme_font_size_override("font_size", 18)
    _props.add_child(ev_title)
    _ev_series_slider = _dim_slider(_props, "ev_series", GameState.t("ev_series"), 60.0, 120.0, 4.0)
    _ev_parallel_slider = _dim_slider(_props, "ev_parallel", GameState.t("ev_parallel"), 1.0, 8.0, 1.0)
    _ev_ah_slider = _dim_slider(_props, "ev_ah", GameState.t("ev_cell_ah"), 20.0, 120.0, 5.0)
    _ev_inverter_slider = _dim_slider(_props, "ev_inverter", GameState.t("ev_inverter"), 50.0, 300.0, 10.0)
    _ev_charger_slider = _dim_slider(_props, "ev_charger", GameState.t("ev_charger"), 3.0, 150.0, 1.0)
    _ev_series_slider.value_changed.connect(func(value: float):
        ev_config["cells_series"] = int(value); _sync_ev_ui())
    _ev_parallel_slider.value_changed.connect(func(value: float):
        ev_config["cells_parallel"] = int(value); _sync_ev_ui())
    _ev_ah_slider.value_changed.connect(func(value: float):
        ev_config["cell_ah"] = value; _sync_ev_ui())
    _ev_inverter_slider.value_changed.connect(func(value: float):
        ev_config["inverter_max_kw"] = value; _sync_ev_ui())
    _ev_charger_slider.value_changed.connect(func(value: float):
        ev_config["charger_kw"] = value; _sync_ev_ui())
    var ev_toggles := GridContainer.new()
    ev_toggles.columns = 2
    ev_toggles.add_theme_constant_override("h_separation", 12)
    ev_toggles.add_theme_constant_override("v_separation", 2)
    _props.add_child(ev_toggles)
    _ev_bms = CheckButton.new()
    _ev_bms.text = "BMS"
    _ev_bms.toggled.connect(func(pressed: bool): ev_config["bms"] = pressed; _sync_ev_ui())
    ev_toggles.add_child(_ev_bms)
    _ev_cooling = CheckButton.new()
    _ev_cooling.text = GameState.t("ev_cooling")
    _ev_cooling.toggled.connect(func(pressed: bool): ev_config["cooling"] = pressed; _sync_ev_ui())
    ev_toggles.add_child(_ev_cooling)
    _ev_regen = CheckButton.new()
    _ev_regen.text = GameState.t("regen")
    _ev_regen.toggled.connect(func(pressed: bool): ev_config["regen"] = pressed; _sync_ev_ui())
    ev_toggles.add_child(_ev_regen)
    _ev_hybrid = CheckButton.new()
    _ev_hybrid.text = GameState.t("hybrid")
    _ev_hybrid.toggled.connect(func(pressed: bool): ev_config["hybrid"] = pressed; _sync_ev_ui())
    ev_toggles.add_child(_ev_hybrid)
    _ev_label = _label("")
    _ev_label.add_theme_font_size_override("font_size", 14)
    _ev_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _ev_label.custom_minimum_size = Vector2(300.0, 0.0)
    _props.add_child(_ev_label)

    _props.add_child(HSeparator.new())
    var interior_title := Label.new()
    interior_title.text = GameState.t("interior_camper")
    interior_title.add_theme_font_size_override("font_size", 18)
    _props.add_child(interior_title)
    var auto_interior := Button.new()
    auto_interior.text = GameState.t("auto_interior")
    auto_interior.pressed.connect(_auto_camper)
    _props.add_child(auto_interior)
    _interior_label = _label("")
    _interior_label.add_theme_font_size_override("font_size", 14)
    _interior_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _interior_label.custom_minimum_size = Vector2(300.0, 0.0)
    _props.add_child(_interior_label)
    var bottom_pad := Control.new()
    bottom_pad.custom_minimum_size = Vector2(0.0, 120.0)
    _props.add_child(bottom_pad)

    var actions := HBoxContainer.new()
    actions.position = Vector2(12.0, 672.0)
    actions.add_theme_constant_override("separation", 5)
    root.add_child(actions)
    _action_button(actions, GameState.t("rotate"), _rotate_selected)
    _action_button(actions, GameState.t("move"), _toggle_move)
    _action_button(actions, GameState.t("delete"), _delete_selected)
    _action_button(actions, GameState.t("undo"), _undo_last)
    _action_button(actions, GameState.t("redo"), _redo_last)
    _action_button(actions, GameState.t("measure"), _toggle_measure)
    _action_button(actions, GameState.t("fabrication"), _open_fabrication)
    _action_button(actions, GameState.t("snap"), _toggle_snap)
    _action_button(actions, GameState.t("connect"), _start_connection)
    _action_button(actions, GameState.t("save"), _save)
    _action_button(actions, GameState.t("tighten_all"), _tighten_all)
    _test_button = _action_button(actions,
        GameState.t("buy_and_test") if economy_mode else GameState.t("test_drive"),
        _test_drive)
    _action_button(actions, GameState.t("back"), func(): closed.emit())

    _info = Label.new()
    _info.position = Vector2(262.0, 600.0)
    _info.add_theme_font_size_override("font_size", 16)
    root.add_child(_info)

    _measure_label = Label.new()
    _measure_label.position = Vector2(262.0, 622.0)
    _measure_label.add_theme_font_size_override("font_size", 16)
    _measure_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.35))
    root.add_child(_measure_label)


func _label(text: String) -> Label:
    var label := Label.new()
    label.text = text
    label.add_theme_font_size_override("font_size", 15)
    return label


func _dim_slider(parent: Node, key: String, text: String, minimum: float, maximum: float,
        step: float) -> HSlider:
    var row := VBoxContainer.new()
    row.add_theme_constant_override("separation", 0)
    var label := _label("%s: %.2f" % [text, minimum])
    row.add_child(label)
    var slider := HSlider.new()
    slider.min_value = minimum
    slider.max_value = maximum
    slider.step = step
    slider.value = minimum
    slider.custom_minimum_size = Vector2(300.0, 22.0)
    row.add_child(slider)
    parent.add_child(row)
    var update := func(value: float) -> void:
        label.text = "%s: %.2f" % [text, value]
    slider.value_changed.connect(update)
    _dim_labels[key] = label
    _dim_texts[key] = text
    return slider


func _part_sort(a: String, b: String) -> bool:
    var order := {"chassis": 0, "body": 1, "interior": 2, "accessory": 3}
    var ca := int(order.get(String(PartDB.part_entry(a).get("category", "body")), 9))
    var cb := int(order.get(String(PartDB.part_entry(b).get("category", "body")), 9))
    if ca != cb:
        return ca < cb
    return String(PartDB.part_entry(a).get("name", a)) < String(PartDB.part_entry(b).get("name", b))


func _action_button(parent: Node, text: String, callback: Callable) -> Button:
    var button := Button.new()
    button.text = text
    button.custom_minimum_size = Vector2(78.0, 42.0)
    button.focus_mode = Control.FOCUS_NONE
    button.pressed.connect(callback)
    parent.add_child(button)
    return button


func _load_existing() -> void:
    var data: Dictionary = GameState.blueprint
    if data.is_empty():
        return
    if data.has("paint"):
        paint_id = String(data.get("paint", "merah"))
    var finish := LiverySystem.normalize(data)
    livery_id = String(finish["livery"])
    stickers = Array(finish["stickers"]).duplicate(true)
    var saved_circuits: Dictionary = data.get("electrical", {}).get("circuits", {})
    for circuit in saved_circuits:
        var wire: Dictionary = saved_circuits[circuit]
        electrical_circuits[String(circuit)] = {
            "mm2": float(wire.get("mm2", 1.5)),
            "length_m": float(wire.get("length_m", 3.0)),
            "relay": bool(wire.get("relay", true)),
        }
    var saved_fluids: Dictionary = data.get("fluids", {}).get("circuits", {})
    if not saved_fluids.is_empty():
        fluid_circuits = FluidSystem.new(saved_fluids).circuits
    var saved_ev: Dictionary = data.get("ev", {})
    if not saved_ev.is_empty():
        ev_config = EVSystem.new(saved_ev).config()
    if data.has("chassis"):
        var preset := String(data.get("chassis", {}).get("preset", ""))
        if not preset.is_empty():
            chassis_id = preset
    if data.has("suspension"):
        var susp: Dictionary = data.get("suspension", {})
        suspension_id = String(susp.get("preset", suspension_id))
        spring_rate_n_mm = float(susp.get("spring_rate_n_mm", spring_rate_n_mm))
        damper_ns_mm = float(susp.get("damper_ns_mm", damper_ns_mm))
        ride_height_m = float(susp.get("ride_height_m", ride_height_m))
        arm_length_m = float(susp.get("arm_length_m", arm_length_m))
        camber_deg = float(susp.get("camber_deg", camber_deg))
        toe_deg = float(susp.get("toe_deg", toe_deg))
        caster_deg = float(susp.get("caster_deg", caster_deg))
        scrub_radius_m = float(susp.get("scrub_radius_m", scrub_radius_m))
        ackermann_pct = float(susp.get("ackermann_pct", ackermann_pct))
    if data.has("differential"):
        differential_id = String(data["differential"].get("type", differential_id))
    if data.has("wheels"):
        rim_inch = float(data.get("wheels", {}).get("rim_inch", 0.0))
    if data.has("parts"):
        for raw in data["parts"]:
            var part := _migrate_part(raw)
            _add_part_node(part)
    connections = ConnectionSystem.normalize(Array(data.get("connections", [])), parts)
    _sync_controls()


func _migrate_part(raw: Variant) -> Dictionary:
    var part: Dictionary = raw if raw is Dictionary else {}
    var type_id := String(part.get("type", "body_panel"))
    var legacy := {
        "chassis_rail": "chassis_ladder",
        "fuel_tank": "fuel_tank",
        "seat": "seat",
        "roll_cage": "roll_cage",
        "engine_mount": "engine_mount",
        "body_panel": "body_panel",
    }
    if legacy.has(type_id):
        type_id = String(legacy[type_id])
    if not PartDB.catalog.has(type_id):
        type_id = "body_panel"
    var entry := PartDB.part_entry(type_id)
    var part_dims: Array = part.get("dims", entry.get("dims", [1.0, 0.2, 0.2]))
    return {
        "id": String(part.get("id", "part_%d" % Time.get_ticks_usec())),
        "type": type_id,
        "material": String(part.get("material", entry.get("material", "steel_mild"))),
        "profile": String(part.get("profile", entry.get("profile", "box"))),
        "dims": part_dims,
        "thickness_m": float(part.get("thickness_m", entry.get("thickness_m", 0.002))),
        "pos": part.get("pos", [0.0, 0.0, 0.0]),
        "rot_y": float(part.get("rot_y", 0.0)),
        "fabrication": part.get("fabrication", {}),
        "shape": part.get("shape", {}),
    }


func _sync_controls() -> void:
    for i in _chassis_option.item_count:
        if String(_chassis_option.get_item_metadata(i)) == chassis_id:
            _chassis_option.select(i)
    for i in _suspension_option.item_count:
        if String(_suspension_option.get_item_metadata(i)) == suspension_id:
            _suspension_option.select(i)
    var preset := PartDB.suspension_preset(suspension_id)
    if not preset.is_empty():
        _spring_slider.set_value_no_signal(spring_rate_n_mm)
        _damper_slider.set_value_no_signal(damper_ns_mm)
        _ride_slider.set_value_no_signal(ride_height_m * 100.0)
        _dim_sliders_value("arm", arm_length_m)
        _dim_sliders_value("camber", camber_deg)
        _dim_sliders_value("toe", toe_deg)
        _dim_sliders_value("caster", caster_deg)
        _dim_sliders_value("scrub", scrub_radius_m)
        _dim_sliders_value("ackermann", ackermann_pct)
    _sync_suspension_labels()
    for i in _rim_option.item_count:
        if is_equal_approx(float(_rim_option.get_item_metadata(i)), rim_inch):
            _rim_option.select(i)
    for i in _paint_option.item_count:
        if String(_paint_option.get_item_metadata(i)) == paint_id:
            _paint_option.select(i)
    for i in _livery_option.item_count:
        if String(_livery_option.get_item_metadata(i)) == livery_id:
            _livery_option.select(i)


func _row_control(parent: Node, text: String, control: Control) -> void:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    var label := _label(text)
    label.custom_minimum_size = Vector2(110.0, 0.0)
    row.add_child(label)
    row.add_child(control)
    parent.add_child(row)


func set_weld(index: int, method: String, current_a: float, speed_mm_s: float,
        position: String) -> void:
    if index < 0 or index >= parts.size():
        return
    var part: Dictionary = parts[index]
    var thickness_mm := float(part.get("thickness_m", 0.002)) * 1000.0
    var quality := PartPhysics.weld_quality(method, current_a, speed_mm_s, position, thickness_mm)
    var clamped := bool(part.get("fabrication", {}).get("clamped", false))
    if not clamped:
        quality *= 0.8
    part["weld"] = {"method": method, "current_a": current_a,
        "speed_mm_s": speed_mm_s, "position": position, "quality": quality,
        "clamped": clamped}
    if index == _selected:
        _update_weld_label(part)


func weld_quality(index: int) -> float:
    if index < 0 or index >= parts.size():
        return 0.0
    return float(parts[index].get("weld", {}).get("quality", 0.0))


func _apply_weld() -> void:
    var part := _selected_part()
    if part.is_empty():
        return
    set_weld(_selected, String(_weld_method.get_item_metadata(_weld_method.selected)),
        _weld_current.value, _weld_speed.value,
        String(_weld_position.get_item_metadata(_weld_position.selected)))
    _update_weld_label(part)


func _update_weld_label(part: Dictionary) -> void:
    if part.is_empty() or not part.has("weld"):
        _weld_label.text = GameState.t("weld_none")
        _weld_label.modulate = Color(0.8, 0.8, 0.8)
        return
    var weld: Dictionary = part.get("weld", {})
    var quality := float(weld.get("quality", 0.0))
    var status := PartPhysics.weld_status(quality)
    var suffix := GameState.t("weld_good")
    if status == "bad":
        suffix = GameState.t("weld_bad")
        _weld_label.modulate = Color(1.0, 0.3, 0.3)
    elif status == "weak":
        suffix = GameState.t("weld_weak")
        _weld_label.modulate = Color(1.0, 0.65, 0.3)
    else:
        _weld_label.modulate = Color(0.55, 1.0, 0.6)
    _weld_label.text = "%s %.0f%%  %s" % [GameState.t("weld_quality"), quality * 100.0, suffix]


func _on_torque_changed(value: float) -> void:
    var part := _selected_part()
    if part.is_empty():
        return
    part["torque_nm"] = value
    _update_bolt_label(part)


func _apply_torque() -> void:
    _on_torque_changed(_torque_slider.value)


func _apply_spec_torque() -> void:
    var part := _selected_part()
    if part.is_empty():
        return
    var spec := PartPhysics.bolt_spec(PartDB.part_entry(String(part.get("type", ""))))
    _set_torque(_selected, float(spec["torque_nm"]))


func set_torque(index: int, torque_nm: float) -> void:
    if index < 0 or index >= parts.size():
        return
    var part: Dictionary = parts[index]
    var spec := PartPhysics.bolt_spec(PartDB.part_entry(String(part.get("type", ""))))
    part["torque_nm"] = clampf(torque_nm, 0.0, float(spec["torque_nm"]) * 1.6)
    if index == _selected:
        _torque_slider.set_value_no_signal(float(part["torque_nm"]))
        _update_bolt_label(part)


func _set_torque(index: int, torque_nm: float) -> void:
    set_torque(index, torque_nm)
    _refresh()


func torque_status(index: int) -> String:
    if index < 0 or index >= parts.size():
        return ""
    var part: Dictionary = parts[index]
    var spec := PartPhysics.bolt_spec(PartDB.part_entry(String(part.get("type", ""))))
    return PartPhysics.torque_status(float(part.get("torque_nm", 0.0)), float(spec["torque_nm"]))


func tighten_all() -> void:
    for i in parts.size():
        var part: Dictionary = parts[i]
        var spec := PartPhysics.bolt_spec(PartDB.part_entry(String(part.get("type", ""))))
        part["torque_nm"] = float(spec["torque_nm"])
    _refresh()


func _tighten_all() -> void:
    _push_undo()
    tighten_all()


func _update_bolt_label(part: Dictionary) -> void:
    if part.is_empty():
        _bolt_label.text = GameState.t("no_part_selected")
        return
    var spec := PartPhysics.bolt_spec(PartDB.part_entry(String(part.get("type", ""))))
    var torque := float(part.get("torque_nm", 0.0))
    var status := PartPhysics.torque_status(torque, float(spec["torque_nm"]))
    var text := "%s %dx %s %s | %.0f / %.0f Nm" % [
        GameState.t("bolts"), int(spec["count"]), String(spec["size"]),
        String(spec["grade"]), torque, float(spec["torque_nm"])]
    if status == "loose":
        text += "  " + GameState.t("bolt_loose")
        _bolt_label.modulate = Color(1.0, 0.55, 0.3)
    elif status == "over":
        text += "  " + GameState.t("bolt_over")
        _bolt_label.modulate = Color(1.0, 0.3, 0.3)
    else:
        _bolt_label.modulate = Color(0.55, 1.0, 0.6)
    _bolt_label.text = text


func _on_paint_selected(index: int) -> void:
    paint_id = String(_paint_option.get_item_metadata(index))
    _refresh()


func _on_livery_selected(index: int) -> void:
    livery_id = String(_livery_option.get_item_metadata(index))
    _sync_livery_ui()


func _add_sticker() -> void:
    if _sticker_option.selected < 0 or stickers.size() >= LiverySystem.MAX_STICKERS:
        return
    var id := String(_sticker_option.get_item_metadata(_sticker_option.selected))
    stickers = LiverySystem.add_sticker(stickers, id)
    _sync_livery_ui()


func _remove_sticker() -> void:
    if not stickers.is_empty():
        stickers.pop_back()
    _sync_livery_ui()


func _sync_livery_ui() -> void:
    if _sticker_label == null:
        return
    if _livery_option != null:
        for i in _livery_option.item_count:
            if String(_livery_option.get_item_metadata(i)) == livery_id:
                _livery_option.select(i)
    var names: Array[String] = []
    for item in stickers:
        names.append(GameState.t("sticker_" + String(item.get("id", ""))))
    var text := "%s: %s" % [GameState.t("livery"),
        GameState.t("livery_" + livery_id)]
    if names.is_empty():
        text += " | " + GameState.t("no_stickers")
    else:
        text += " | %d: %s" % [names.size(), ", ".join(names)]
    _sticker_label.text = text


func _current_circuit() -> String:
    if _circuit_option == null or _circuit_option.selected < 0:
        return "lights"
    return String(_circuit_option.get_item_metadata(_circuit_option.selected))


func _on_circuit_selected(_index: int) -> void:
    _sync_electrical_ui()


func _on_wire_gauge_selected(index: int) -> void:
    var circuit := _current_circuit()
    var wire: Dictionary = electrical_circuits.get(circuit, {"mm2": 1.5, "length_m": 3.0, "relay": true})
    wire["mm2"] = float(_wire_gauge_option.get_item_metadata(index))
    electrical_circuits[circuit] = wire
    _sync_electrical_ui()


func _on_wire_length_changed(value: float) -> void:
    var circuit := _current_circuit()
    var wire: Dictionary = electrical_circuits.get(circuit, {"mm2": 1.5, "length_m": 3.0, "relay": true})
    wire["length_m"] = value
    electrical_circuits[circuit] = wire
    _sync_electrical_ui()


func _on_relay_toggled(pressed: bool) -> void:
    var circuit := _current_circuit()
    var wire: Dictionary = electrical_circuits.get(circuit, {"mm2": 1.5, "length_m": 3.0, "relay": true})
    wire["relay"] = pressed
    electrical_circuits[circuit] = wire
    _sync_electrical_ui()


func _auto_camper() -> void:
    var current := InteriorSystem.analyze(blueprint())
    var counts: Dictionary = current.get("counts", {})
    for entry in InteriorSystem.auto_layout_positions():
        var part_id := String(entry[0])
        if int(counts.get(part_id, 0)) > 0:
            continue
        if add_part(part_id, entry[1]) >= 0:
            counts[part_id] = 1
    _sync_interior_ui()


func _sync_interior_ui() -> void:
    if _interior_label == null:
        return
    var data := InteriorSystem.analyze(blueprint())
    var bits: Array[String] = []
    bits.append("%s %d" % [GameState.t("seats"), int(data.get("seats", 0))])
    if bool(data.get("dashboard", false)):
        bits.append(GameState.t("dashboard"))
    if int(data.get("glass", 0)) > 0:
        bits.append("%s %d" % [GameState.t("glass"), int(data.get("glass", 0))])
    if float(data.get("water_l", 0.0)) > 0.0:
        bits.append("%s %.0f L" % [GameState.t("water"), float(data.get("water_l", 0.0))])
    for key in ["bed", "toilet", "stove", "fridge", "ac"]:
        if int(data.get(key, 0)) > 0:
            bits.append(GameState.t("interior_" + String(key)))
    if int(data.get("solar", 0)) > 0:
        bits.append("%s %.1f kW" % [GameState.t("solar"), float(data.get("solar_kw", 0.0))])
    if int(data.get("inverter", 0)) > 0:
        bits.append("%s %.1f kW" % [GameState.t("inverter"),
            float(data.get("inverter_kw", 0.0))])
    var state := GameState.t("camper_ready") if bool(data.get("camper_ready", false)) \
        else GameState.t("camper_not_ready")
    var lines: Array[String] = []
    var row: Array[String] = []
    for bit in bits:
        row.append(bit)
        if row.size() >= 4:
            lines.append(" | ".join(row))
            row = []
    if not row.is_empty():
        lines.append(" | ".join(row))
    lines.append(state)
    _interior_label.text = "\n".join(lines)
    _interior_label.modulate = Color(0.55, 0.95, 0.65) \
        if bool(data.get("camper_ready", false)) else Color(0.9, 0.85, 0.65)


func _sync_ev_ui() -> void:
    if _ev_series_slider == null:
        return
    var ev := EVSystem.new(ev_config)
    _ev_series_slider.set_value_no_signal(float(ev.cells_series))
    _ev_parallel_slider.set_value_no_signal(float(ev.cells_parallel))
    _ev_ah_slider.set_value_no_signal(ev.cell_ah)
    _ev_inverter_slider.set_value_no_signal(ev.inverter_max_kw)
    _ev_charger_slider.set_value_no_signal(ev.charger_kw)
    _dim_labels["ev_series"].text = "%s: %d" % [GameState.t("ev_series"), ev.cells_series]
    _dim_labels["ev_parallel"].text = "%s: %d" % [GameState.t("ev_parallel"), ev.cells_parallel]
    _dim_labels["ev_ah"].text = "%s: %.0f Ah" % [GameState.t("ev_cell_ah"), ev.cell_ah]
    _dim_labels["ev_inverter"].text = "%s: %.0f kW" % [GameState.t("ev_inverter"), ev.inverter_max_kw]
    _dim_labels["ev_charger"].text = "%s: %.0f kW" % [GameState.t("ev_charger"), ev.charger_kw]
    _ev_bms.set_pressed_no_signal(ev.bms_enabled)
    _ev_cooling.set_pressed_no_signal(ev.cooling_on)
    _ev_regen.set_pressed_no_signal(ev.regen_enabled)
    _ev_hybrid.set_pressed_no_signal(ev.hybrid)
    _ev_label.text = "%s: %.1f kWh | %s: %.0f V\n%s: %.0f kW | %s: %.0f kg" % [
        GameState.t("ev_pack"), ev.energy_kwh(), GameState.t("ev_voltage"),
        ev.pack_voltage(), GameState.t("ev_power_limit"), ev.available_power_kw(),
        GameState.t("ev_mass"), ev.pack_mass_kg()]
    _ev_label.modulate = Color(1.0, 0.75, 0.35) if not ev.bms_enabled \
        else Color(0.55, 0.95, 0.65)


func set_ev_config(data: Dictionary) -> void:
    ev_config = EVSystem.new(data).config()
    _sync_ev_ui()


func _current_fluid() -> String:
    if _fluid_option == null or _fluid_option.selected < 0:
        return "fuel"
    return String(_fluid_option.get_item_metadata(_fluid_option.selected))


func _fluid_write(patch: Dictionary) -> void:
    var id := _current_fluid()
    var helper := FluidSystem.new(fluid_circuits)
    helper.set_circuit(id, patch)
    fluid_circuits[id] = helper.circuit(id)
    _sync_fluid_ui()


func _on_fluid_pump(pressed: bool) -> void:
    _fluid_write({"pump": pressed})


func _on_fluid_filter(pressed: bool) -> void:
    _fluid_write({"filter": pressed})


func _on_fluid_leak(pressed: bool) -> void:
    _fluid_write({"leak": pressed})


func _on_fluid_diameter(index: int) -> void:
    _fluid_write({"diameter_mm": float(_fluid_diameter.get_item_metadata(index))})


func _on_fluid_length(value: float) -> void:
    _fluid_write({"length_m": value})


func _on_fluid_route(index: int) -> void:
    _fluid_write({"route": String(_fluid_route.get_item_metadata(index))})


func set_fluid(circuit: String, data: Dictionary) -> void:
    if not FluidSystem.CIRCUITS.has(circuit):
        return
    var helper := FluidSystem.new(fluid_circuits)
    helper.set_circuit(circuit, data)
    fluid_circuits[circuit] = helper.circuit(circuit)
    _sync_fluid_ui()


func fluid_for(circuit: String) -> Dictionary:
    return FluidSystem.new(fluid_circuits).circuit(circuit)


func _sync_fluid_ui() -> void:
    if _fluid_option == null or _fluid_diameter == null:
        return
    var helper := FluidSystem.new(fluid_circuits)
    var id := _current_fluid()
    var c := helper.circuit(id)
    _fluid_pump.set_pressed_no_signal(bool(c.get("pump", true)))
    _fluid_filter.set_pressed_no_signal(bool(c.get("filter", true)))
    _fluid_leak.set_pressed_no_signal(bool(c.get("leak", false)))
    var diameter := float(c.get("diameter_mm", 8.0))
    var best := 0
    var best_delta := 999.0
    for i in _fluid_diameter.item_count:
        var delta := absf(float(_fluid_diameter.get_item_metadata(i)) - diameter)
        if delta < best_delta:
            best_delta = delta
            best = i
    _fluid_diameter.select(best)
    _fluid_length_slider.set_value_no_signal(float(c.get("length_m", 2.5)))
    for i in _fluid_route.item_count:
        if String(_fluid_route.get_item_metadata(i)) == String(c.get("route", "short")):
            _fluid_route.select(i)
    var flow := helper.flow_factor(id)
    var status := helper.status(id)
    _fluid_label.text = "%s: %.0f%% | %s: %.1f m | %s" % [
        GameState.t("flow"), flow * 100.0, GameState.t("hose_length"),
        float(c.get("length_m", 2.5)), GameState.t(helper.warning_key(id))]
    var color := Color(0.55, 0.95, 0.65)
    if status == "leak" or status == "pump_off":
        color = Color(1.0, 0.45, 0.35)
    elif status == "restricted" or status == "heat":
        color = Color(1.0, 0.75, 0.35)
    _fluid_label.modulate = color


func set_wiring(circuit: String, mm2: float, length_m: float, relay: bool) -> void:
    if not ElectricalSystem.CIRCUITS.has(circuit):
        return
    electrical_circuits[circuit] = {"mm2": clampf(mm2, 0.5, 10.0),
        "length_m": clampf(length_m, 0.2, 20.0), "relay": relay}
    _sync_electrical_ui()


func wiring_for(circuit: String) -> Dictionary:
    return electrical_circuits.get(circuit, {"mm2": 1.5, "length_m": 3.0, "relay": true})


func _sync_electrical_ui() -> void:
    if _circuit_option == null or _wire_gauge_option == null:
        return
    var circuit := _current_circuit()
    var wire := wiring_for(circuit)
    var mm2 := float(wire.get("mm2", 1.5))
    var length_m := float(wire.get("length_m", 3.0))
    for i in _wire_gauge_option.item_count:
        if is_equal_approx(float(_wire_gauge_option.get_item_metadata(i)), mm2):
            _wire_gauge_option.select(i)
    _wire_length_slider.set_value_no_signal(length_m)
    _wire_length_label.text = "%s: %.1f m" % [GameState.t("wire_length"), length_m]
    _relay_check.set_pressed_no_signal(bool(wire.get("relay", true)))
    var load := float(ElectricalSystem.CIRCUIT_LOADS.get(circuit, 5.0))
    var resistance := ElectricalSystem.COPPER_RESISTIVITY * length_m / maxf(0.05, mm2)
    var drop := load * resistance
    var rating := ElectricalSystem.ampacity_a(mm2)
    var status := "ok"
    if not bool(wire.get("relay", true)):
        status = "relay"
    elif load > rating * 1.4:
        status = "hot"
    elif drop > 1.8:
        status = "dim"
    _elec_label.text = "%s %.0f A | %.0f A | %.2f V" % [
        GameState.t("wire_gauge"), load, rating, drop]
    _elec_label.modulate = Color(1.0, 0.45, 0.35) if status == "hot" \
        else (Color(1.0, 0.75, 0.35) if status == "dim" or status == "relay" \
        else Color(0.55, 0.95, 0.65))


func _on_rim_selected(index: int) -> void:
    rim_inch = float(_rim_option.get_item_metadata(index))
    _refresh()


func _dim_sliders_value(key: String, value: float) -> void:
    var slider := _dim_sliders.get(key) as HSlider
    if slider != null:
        slider.set_value_no_signal(value)


func _shape_slider(parent: Node, key: String, text: String, minimum: float,
        maximum: float, step: float) -> HSlider:
    var row := VBoxContainer.new()
    row.add_theme_constant_override("separation", 0)
    var label := _label("%s: %.2f" % [text, minimum])
    row.add_child(label)
    var slider := HSlider.new()
    slider.min_value = minimum
    slider.max_value = maximum
    slider.step = step
    slider.custom_minimum_size = Vector2(300.0, 22.0)
    slider.value_changed.connect(func(value: float):
        if _shape_working.is_empty():
            return
        _on_shape_value(key, value, text))
    row.add_child(slider)
    parent.add_child(row)
    _shape_sliders[key] = slider
    _shape_labels[key] = label
    return slider


func _on_shape_value(key: String, value: float, text: String) -> void:
    _shape_working = ShapeSystem.resize(_shape_working, key, value)
    _shape_labels[key].text = "%s: %.2f" % [text, value]
    _set_shape_vertex_values()


func _set_shape_vertex_values() -> void:
    var vertices: Array = _shape_working.get("vertices", [])
    var index := _shape_vertex.selected
    if index < 0 or index >= vertices.size():
        return
    var vertex: Array = vertices[index]
    for axis in ["x", "y", "z"]:
        var slider: HSlider = _shape_vsliders[axis]
        var value := float(vertex[{"x": 0, "y": 1, "z": 2}.get(axis, 0)])
        slider.set_value_no_signal(value)
        _shape_vlabels[axis].text = "Vertex %s: %.2f" % [axis.to_upper(), value]


func _shape_vslider(parent: Node, axis: String) -> HSlider:
    var row := VBoxContainer.new()
    row.add_theme_constant_override("separation", 0)
    var label := _label("Vertex %s: 0.00" % axis.to_upper())
    row.add_child(label)
    var slider := HSlider.new()
    slider.min_value = -3.0 if axis != "y" else -1.5
    slider.max_value = 3.0 if axis != "y" else 1.5
    slider.step = 0.01
    slider.custom_minimum_size = Vector2(300.0, 22.0)
    slider.value_changed.connect(func(value: float):
        _on_shape_vertex_value(axis, value))
    row.add_child(slider)
    parent.add_child(row)
    _shape_vsliders[axis] = slider
    _shape_vlabels[axis] = label
    return slider


func _on_shape_vertex_value(axis: String, value: float) -> void:
    if _shape_working.is_empty() or _shape_vertex.selected < 0:
        return
    var vertices: Array = _shape_working.get("vertices", [])
    var index := _shape_vertex.selected
    if index < 0 or index >= vertices.size():
        return
    var vertex: Array = vertices[index]
    var slot := {"x": 0, "y": 1, "z": 2}.get(axis, 0)
    if vertex.size() < 3:
        return
    vertex[slot] = value
    _shape_working["vertices"] = vertices
    _shape_vlabels[axis].text = "Vertex %s: %.2f" % [axis.to_upper(), value]


func _on_shape_vertex_selected(_index: int) -> void:
    _set_shape_vertex_values()


func _on_shape_mode(_index: int) -> void:
    if _shape_working.is_empty():
        return
    _shape_working["mode"] = String(_shape_mode.get_item_metadata(_shape_mode.selected))
    _shape_vertex_box.visible = String(_shape_working["mode"]) == "vertex"


func _sync_shape_visibility() -> void:
    if _shape_vertex_box == null:
        return
    _shape_vertex_box.visible = String(_shape_working.get("mode", "vertex")) == "vertex"


func _sync_differential_ui() -> void:
    if _diff_option == null:
        return
    for i in _diff_option.item_count:
        if String(_diff_option.get_item_metadata(i)) == differential_id:
            _diff_option.select(i)
            return


func _on_differential_selected(index: int) -> void:
    differential_id = String(_diff_option.get_item_metadata(index))
    _refresh()


func _sync_shape_ui(part: Dictionary) -> void:
    var is_custom := String(part.get("type", "")) == "custom_shape" and part.has("shape")
    if _shape_mode == null:
        return
    _shape_add.disabled = false
    _shape_mode.disabled = not is_custom
    _shape_apply.disabled = not is_custom
    for key in _shape_sliders:
        (_shape_sliders[key] as HSlider).editable = is_custom
    for key in _shape_vsliders:
        (_shape_vsliders[key] as HSlider).editable = is_custom
    _shape_vertex.disabled = not is_custom
    if not is_custom:
        _shape_vertex_box.visible = false
        return
    var shape := ShapeSystem.normalize(part["shape"])
    _shape_working = shape.duplicate(true)
    for i in _shape_mode.item_count:
        if String(_shape_mode.get_item_metadata(i)) == String(shape["mode"]):
            _shape_mode.select(i)
    for key in ["width_m", "height_m", "depth_m", "taper", "curve", "segments"]:
        var slider: HSlider = _shape_sliders[key]
        var value := float(shape.get(key, 0.0))
        slider.set_value_no_signal(value)
        _shape_labels[key].text = "%s: %.2f" % [String(_shape_labels[key].text).get_slice(":", 0), value]
    var vertices: Array = shape["vertices"]
    _shape_vertex.select(0)
    _on_shape_vertex_selected(0)
    _sync_shape_visibility()


func _add_shape_part() -> void:
    var index := add_custom_part(ShapeSystem.default_shape())
    if index >= 0:
        select_part(index)


func add_custom_part(shape: Dictionary) -> int:
    var data := ShapeSystem.rebuild(shape)
    var size := ShapeSystem.size(data)
    var entry := PartDB.part_entry("custom_shape")
    var material_id := String(entry.get("material", "steel_mild"))
    var density := float(PartDB.materials.get(material_id, {}).get("density_kg_m3", 7850.0))
    var mass := ShapeSystem.mass(data, density)
    if not take_material(material_id, mass):
        _info.text = GameState.t("stock_empty")
        return -1
    _add_part_node({
        "id": "part_%d_%d" % [Time.get_ticks_usec(), parts.size()],
        "type": "custom_shape",
        "material": material_id,
        "profile": "box",
        "dims": [size.z, size.x, size.y],
        "thickness_m": 0.004,
        "shape": data,
        "torque_nm": 0.0,
        "pos": [0.0, 0.0, 0.0],
        "rot_y": 0.0,
        "fabrication": {},
    })
    _refresh()
    return parts.size() - 1


func _apply_shape() -> void:
    var part := _selected_part()
    if part.is_empty() or String(part.get("type", "")) != "custom_shape":
        return
    var data := ShapeSystem.rebuild(_shape_working)
    var size := ShapeSystem.size(data)
    var material_id := String(part.get("material", "steel_mild"))
    var density := float(PartDB.materials.get(material_id, {}).get("density_kg_m3", 7850.0))
    var old_mass := float(PartDB.resolve_part(part).get("mass_kg", 0.0))
    var new_mass := ShapeSystem.mass(data, density)
    if new_mass > old_mass and not take_material(material_id, new_mass - old_mass):
        _info.text = GameState.t("stock_empty")
        return
    if new_mass < old_mass:
        add_material(material_id, old_mass - new_mass)
    part["shape"] = data
    part["dims"] = [size.z, size.x, size.y]
    _refresh_part(_selected)
    _shape_working = data.duplicate(true)
    _sync_shape_ui(part)
    _refresh()


func _sync_suspension_labels() -> void:
    _dim_labels["spring"].text = "%s: %.0f" % [GameState.t("spring_rate"), _spring_slider.value]
    _dim_labels["damper"].text = "%s: %.0f" % [GameState.t("damper"), _damper_slider.value]
    _dim_labels["ride"].text = "%s: %.0f" % [GameState.t("ride_height"), _ride_slider.value]
    _dim_labels["arm"].text = "%s: %.2f" % [GameState.t("arm_length"), arm_length_m]
    _dim_labels["camber"].text = "%s: %.1f" % [GameState.t("camber"), camber_deg]
    _dim_labels["toe"].text = "%s: %.2f" % [GameState.t("toe"), toe_deg]
    _dim_labels["caster"].text = "%s: %.1f" % [GameState.t("caster"), caster_deg]
    _dim_labels["scrub"].text = "%s: %.3f" % [GameState.t("scrub_radius"), scrub_radius_m]
    _dim_labels["ackermann"].text = "%s: %.0f%%" % [GameState.t("ackermann"), ackermann_pct * 100.0]


func _on_chassis_selected(index: int) -> void:
    chassis_id = String(_chassis_option.get_item_metadata(index))
    var preset := PartDB.chassis_preset(chassis_id)
    if preset.has("suspension"):
        _on_suspension_selected(_suspension_index(String(preset["suspension"])))
    _refresh()


func _suspension_index(id: String) -> int:
    for i in _suspension_option.item_count:
        if String(_suspension_option.get_item_metadata(i)) == id:
            return i
    return 0


func _on_suspension_selected(index: int) -> void:
    suspension_id = String(_suspension_option.get_item_metadata(index))
    var preset := PartDB.suspension_preset(suspension_id)
    spring_rate_n_mm = float(preset.get("spring_rate_n_mm", 35.0))
    damper_ns_mm = float(preset.get("damper_ns_mm", 100.0))
    ride_height_m = float(preset.get("ride_height_m", 0.22))
    arm_length_m = float(preset.get("arm_length_m", 0.4))
    camber_deg = float(preset.get("camber_deg", -0.8))
    toe_deg = float(preset.get("toe_deg", 0.05))
    caster_deg = float(preset.get("caster_deg", 4.0))
    scrub_radius_m = float(preset.get("scrub_radius_m", 0.03))
    ackermann_pct = float(preset.get("ackermann_pct", 0.65))
    _spring_slider.set_value_no_signal(spring_rate_n_mm)
    _damper_slider.set_value_no_signal(damper_ns_mm)
    _ride_slider.set_value_no_signal(ride_height_m * 100.0)
    _dim_sliders_value("arm", arm_length_m)
    _dim_sliders_value("camber", camber_deg)
    _dim_sliders_value("toe", toe_deg)
    _dim_sliders_value("caster", caster_deg)
    _dim_sliders_value("scrub", scrub_radius_m)
    _dim_sliders_value("ackermann", ackermann_pct)
    _sync_suspension_labels()
    _refresh()


func _on_material_selected(index: int) -> void:
    var part := _selected_part()
    if part.is_empty():
        return
    _push_undo()
    part["material"] = String(_material_option.get_item_metadata(index))
    _refresh_part(_selected)
    _refresh()


func _on_profile_selected(index: int) -> void:
    var part := _selected_part()
    if part.is_empty():
        return
    _push_undo()
    part["profile"] = String(_profile_option.get_item_metadata(index))
    _refresh_part(_selected)
    _refresh()


func _on_dim_changed(_value: float) -> void:
    var part := _selected_part()
    if part.is_empty():
        return
    var dims: Array = part.get("dims", [1.0, 0.2, 0.2])
    dims[0] = float(_dim_sliders["length"].value)
    dims[1] = float(_dim_sliders["width"].value)
    dims[2] = float(_dim_sliders["height"].value)
    part["dims"] = dims
    part["thickness_m"] = float(_dim_sliders["thickness"].value) / 1000.0
    _refresh_part(_selected)
    _refresh()


func _add_part_node(part: Dictionary) -> void:
    var node := MeshInstance3D.new()
    node.mesh = BoxMesh.new()
    add_child(node)
    part["node"] = node
    parts.append(part)
    _refresh_part(parts.size() - 1)


func _refresh_part(index: int) -> void:
    if index < 0 or index >= parts.size():
        return
    var part: Dictionary = parts[index]
    var resolved := PartDB.resolve_part(part)
    var node: MeshInstance3D = part.get("node")
    if node == null:
        return
    var custom := part.has("shape") and not Dictionary(part.get("shape", {})).is_empty()
    if custom:
        node.mesh = ShapeSystem.mesh(part["shape"])
    else:
        var box := node.mesh as BoxMesh
        if box == null:
            box = BoxMesh.new()
            node.mesh = box
        box.size = resolved["size"]
    var pos: Array = part.get("pos", [0.0, 0.0, 0.0])
    var size: Vector3 = resolved["size"]
    node.position = Vector3(float(pos[0]), float(pos[1]) + size.y * 0.5, float(pos[2]))
    node.rotation.y = deg_to_rad(float(part.get("rot_y", 0.0)))
    var color := Color(String(resolved["color"]))
    if index == _selected:
        color = color.lightened(0.35)
    var fab: Dictionary = part.get("fabrication", {})
    if bool(fab.get("clamped", false)):
        color = color.lerp(Color(0.55, 0.85, 0.6), 0.25)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.metallic = 0.4
    mat.roughness = 0.55
    if custom:
        mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    node.material_override = mat


func _refresh() -> void:
    for i in parts.size():
        _refresh_part(i)
    var totals := center_of_mass()
    var com: Array = totals.get("com", [0.0, 0.0, 0.0])
    _com_marker.position = Vector3(float(com[0]), float(com[1]), float(com[2]))
    _com_label.text = "CoM %.0f kg" % float(totals.get("mass_kg", 0.0))
    _update_com_line()

    var total := total_mass()
    _info.text = "%s: %s | %s %d | %s %.1f kg | %s %s" % [
        GameState.t("part_list"), PartDB.part_name(_part_type),
        GameState.t("selected"), _selected,
        GameState.t("mass"), total,
        GameState.t("snap"), "on" if _snap else "off"]

    var preset := PartDB.chassis_preset(chassis_id)
    _part_list_label.text = "%s: %s (%.0f kg, %.0f Nm)" % [
        GameState.t("chassis"), String(preset.get("name", chassis_id)),
        float(preset.get("base_mass_kg", 0.0)), float(preset.get("strength_nm", 0.0))]
    _mass_label.text = "%s: %.1f kg" % [GameState.t("total_mass"), total]
    if _connection_label != null:
        _connection_label.text = ConnectionSystem.summary(connections)
    var cost_text := "%s: Rp %d" % [GameState.t("build_cost"), purchase_cost()]
    if economy_mode:
        cost_text += " | %s: Rp %d" % [GameState.t("money"), int(GameState.progress.get("money", 0))]
    _cost_label.text = cost_text
    _cost_label.modulate = Color(1.0, 0.65, 0.35) if economy_mode and not can_afford() \
        else Color(0.85, 0.9, 0.95)
    var susp := PartDB.suspension_preset(suspension_id)
    _susp_info.text = "%s: %s | %s %.0f N/mm | %s %.0f Ns/mm | %s %.0f mm" % [
        GameState.t("suspension"), String(susp.get("name", suspension_id)),
        GameState.t("spring_rate"), spring_rate_n_mm,
        GameState.t("damper"), damper_ns_mm,
        GameState.t("ride_height"), ride_height_m * 1000.0]
    _susp_info.text += "\n" + SuspensionGeometry.summary(SuspensionGeometry.analyze(
        SuspensionGeometry.config(blueprint(), susp)))
    _sync_properties()
    _sync_electrical_ui()
    _sync_fluid_ui()
    _sync_ev_ui()
    _sync_interior_ui()
    _sync_livery_ui()
    _sync_differential_ui()


func _update_com_line() -> void:
    var totals := center_of_mass()
    var com: Array = totals.get("com", [0.0, 0.0, 0.0])
    _mass_label.text = "%s: %.1f kg | CoM x %.2f z %.2f" % [
        GameState.t("total_mass"), total_mass(), float(com[0]), float(com[2])]


func _sync_properties() -> void:
    var part := _selected_part()
    var has_part := not part.is_empty()
    _sync_shape_ui(part)
    for control in [_material_option, _profile_option]:
        control.disabled = not has_part
    for key in _dim_sliders.keys():
        var slider: HSlider = _dim_sliders[key]
        slider.editable = has_part
    if not has_part:
        _strength_label.text = GameState.t("no_part_selected")
        _bolt_label.text = GameState.t("no_part_selected")
        _torque_slider.editable = false
        _tighten_button.disabled = true
        _spec_button.disabled = true
        _weld_button.disabled = true
        _weld_label.text = GameState.t("no_part_selected")
        return
    var resolved := PartDB.resolve_part(part)
    for i in _material_option.item_count:
        if String(_material_option.get_item_metadata(i)) == String(part.get("material", "")):
            _material_option.select(i)
    for i in _profile_option.item_count:
        if String(_profile_option.get_item_metadata(i)) == String(part.get("profile", "")):
            _profile_option.select(i)
    var dims: Array = part.get("dims", [1.0, 0.2, 0.2])
    _dim_sliders["length"].set_value_no_signal(float(dims[0]))
    _dim_sliders["width"].set_value_no_signal(float(dims[1]))
    _dim_sliders["height"].set_value_no_signal(float(dims[2]))
    _dim_sliders["thickness"].set_value_no_signal(float(part.get("thickness_m", 0.002)) * 1000.0)
    for key in _dim_sliders.keys():
        var slider: HSlider = _dim_sliders[key]
        var label: Label = _dim_labels[key]
        label.text = "%s: %.2f" % [String(_dim_texts[key]), slider.value]
    _strength_label.text = "%s: %.1f kg | %s: %.0f Nm | %.1f" % [
        GameState.t("mass"), float(resolved["mass_kg"]),
        GameState.t("strength"), float(resolved["strength_nm"]),
        float(resolved["cost"])]
    var bolt_spec := PartPhysics.bolt_spec(PartDB.part_entry(String(part.get("type", ""))))
    _torque_slider.editable = true
    _torque_slider.max_value = float(bolt_spec["torque_nm"]) * 1.6
    _torque_slider.set_value_no_signal(float(part.get("torque_nm", 0.0)))
    _tighten_button.disabled = false
    _spec_button.disabled = false
    _update_bolt_label(part)
    _weld_button.disabled = false
    if part.has("weld"):
        var weld: Dictionary = part["weld"]
        _weld_current.set_value_no_signal(float(weld.get("current_a", 180.0)))
        _weld_speed.set_value_no_signal(float(weld.get("speed_mm_s", 4.0)))
        for i in _weld_method.item_count:
            if String(_weld_method.get_item_metadata(i)) == String(weld.get("method", "mig")):
                _weld_method.select(i)
        for i in _weld_position.item_count:
            if String(_weld_position.get_item_metadata(i)) == String(weld.get("position", "flat")):
                _weld_position.select(i)
    _update_weld_label(part)


func _selected_part() -> Dictionary:
    if _selected < 0 or _selected >= parts.size():
        return {}
    return parts[_selected]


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
    elif event is InputEventMagnifyGesture:
        _distance = clampf(_distance / maxf(event.factor, 0.2), 3.0, 30.0)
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
    var snapped := _snap_point(point)
    var nearest := _nearest_part(snapped)
    if _move_mode:
        if _selected >= 0 and _selected < parts.size():
            _push_undo()
            move_part(_selected, snapped)
            _move_mode = false
        return
    if nearest >= 0 and snapped.distance_to(_part_position(nearest)) < 0.45:
        select_part(nearest)
        return
    _push_undo()
    add_part(_part_type, Vector3(snapped.x, 0.0, snapped.z))
    _selected = parts.size() - 1
    _refresh()


func _snap_point(point: Vector3) -> Vector3:
    if not _snap:
        return Vector3(point.x, 0.0, point.z)
    return Vector3(roundf(point.x * 2.0) * 0.5, 0.0, roundf(point.z * 2.0) * 0.5)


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


func add_part(type_id: String, pos: Vector3, rot_y: float = 0.0) -> int:
    var entry := PartDB.part_entry(type_id)
    if entry.is_empty():
        type_id = "body_panel"
        entry = PartDB.part_entry(type_id)
    var material_id := String(entry.get("material", "steel_mild"))
    var mass_kg := _mass_for(type_id, entry.get("dims", [1.0, 0.2, 0.2]),
        material_id, String(entry.get("profile", "box")),
        float(entry.get("thickness_m", 0.002)))
    if not take_material(material_id, mass_kg):
        _info.text = GameState.t("stock_empty")
        return -1
    _add_part_node({
        "id": "part_%d_%d" % [Time.get_ticks_usec(), parts.size()],
        "type": type_id,
        "material": String(entry.get("material", "steel_mild")),
        "profile": String(entry.get("profile", "box")),
        "dims": entry.get("dims", [1.0, 0.2, 0.2]).duplicate(),
        "thickness_m": float(entry.get("thickness_m", 0.002)),
        "torque_nm": 0.0,
        "pos": [pos.x, 0.0, pos.z],
        "rot_y": rot_y,
        "fabrication": {},
    })
    return parts.size() - 1


func _mass_for(type_id: String, dims: Array, material: String, profile: String,
        thickness: float) -> float:
    var resolved := PartDB.resolve_part({"type": type_id, "dims": dims,
        "material": material, "profile": profile, "thickness_m": thickness})
    return maxf(0.0, float(resolved.get("mass_kg", 0.0)))


func stock_of(material_id: String) -> float:
    return float(material_stock.get(material_id, 0.0))


func take_material(material_id: String, mass_kg: float) -> bool:
    if mass_kg <= 0.0:
        return true
    if stock_of(material_id) + 0.001 < mass_kg:
        return false
    material_stock[material_id] = stock_of(material_id) - mass_kg
    return true


func add_material(material_id: String, mass_kg: float) -> void:
    material_stock[material_id] = stock_of(material_id) + maxf(0.0, mass_kg)


func restock_selected(mass_kg: float = 20.0) -> bool:
    var part := _selected_part()
    var material_id := String(part.get("material", "steel_mild"))
    var data: Dictionary = PartDB.materials.get(material_id, {})
    var cost := int(round(mass_kg * float(data.get("cost_per_kg", 2.0)) * 5.0))
    if economy_mode and int(GameState.progress.get("money", 0)) < cost:
        return false
    if economy_mode:
        GameState.progress["money"] = int(GameState.progress.get("money", 0)) - cost
    add_material(material_id, mass_kg)
    _refresh()
    return true


func cut_selected(length_cm: float) -> Dictionary:
    var part := _selected_part()
    if part.is_empty():
        return {"ok": false, "reason": "no_part"}
    var dims := PartPhysics.dims_of(part)
    var new_length := clampf(length_cm / 100.0, 0.05, dims.x)
    if dims.x - new_length < 0.005:
        return {"ok": false, "reason": "too_short"}
    var material_id := String(part.get("material", "steel_mild"))
    var old_mass := _mass_for(String(part.get("type", "")), [dims.x, dims.y, dims.z], material_id,
        String(part.get("profile", "box")), float(part.get("thickness_m", 0.002)))
    var new_dims := [new_length, dims.y, dims.z]
    var new_mass := _mass_for(String(part.get("type", "")), new_dims, material_id,
        String(part.get("profile", "box")), float(part.get("thickness_m", 0.002)))
    _push_undo()
    part["dims"] = new_dims
    var fab: Dictionary = part.get("fabrication", {})
    fab["cut_length_m"] = new_length
    part["fabrication"] = fab
    add_material(material_id, maxf(0.0, old_mass - new_mass))
    _refresh()
    return {"ok": true, "length_m": new_length, "offcut_kg": maxf(0.0, old_mass - new_mass)}


func drill_selected(diameter_mm: float, count: int) -> Dictionary:
    var part := _selected_part()
    if part.is_empty():
        return {"ok": false, "reason": "no_part"}
    var dims := PartPhysics.dims_of(part)
    var limit_mm := minf(dims.y, dims.z) * 1000.0 * 0.6
    if diameter_mm <= 0.0 or diameter_mm > limit_mm:
        return {"ok": false, "reason": "too_big"}
    var fab: Dictionary = part.get("fabrication", {})
    var total := int(fab.get("holes", 0)) + count
    if total > 8:
        return {"ok": false, "reason": "too_many"}
    var removed := PI * pow(diameter_mm / 2000.0, 2.0) * float(part.get("thickness_m", 0.002))         * 7850.0 * count
    _push_undo()
    fab["holes"] = total
    fab["hole_mm"] = diameter_mm
    fab["drill_quality"] = clampf(0.95 - maxf(0.0, diameter_mm - limit_mm * 0.7) / maxf(1.0, limit_mm), 0.2, 1.0)
    part["fabrication"] = fab
    add_material(String(part.get("material", "steel_mild")), maxf(0.0, removed))
    _refresh()
    return {"ok": true, "holes": total, "removed_kg": removed,
        "quality": float(fab["drill_quality"])}


func bend_selected(angle_deg: float) -> Dictionary:
    var part := _selected_part()
    if part.is_empty():
        return {"ok": false, "reason": "no_part"}
    var profile := String(part.get("profile", "box"))
    if profile != "tube_round" and profile != "tube_square":
        return {"ok": false, "reason": "not_tube"}
    var angle := clampf(angle_deg, 0.0, 120.0)
    if angle < 1.0:
        return {"ok": false, "reason": "too_small"}
    var quality := clampf(1.0 - maxf(0.0, angle - 45.0) / 150.0, 0.2, 1.0)
    var fab: Dictionary = part.get("fabrication", {})
    _push_undo()
    fab["bend_deg"] = angle
    fab["bend_quality"] = quality
    fab["bend_cracked"] = angle > 90.0 and quality < 0.7
    part["fabrication"] = fab
    _refresh()
    return {"ok": true, "angle_deg": angle, "quality": quality,
        "cracked": bool(fab["bend_cracked"])}


func toggle_clamp_selected() -> Dictionary:
    var part := _selected_part()
    if part.is_empty():
        return {"ok": false, "reason": "no_part"}
    var fab: Dictionary = part.get("fabrication", {})
    fab["clamped"] = not bool(fab.get("clamped", false))
    part["fabrication"] = fab
    _refresh()
    return {"ok": true, "clamped": bool(fab["clamped"])}


func add_mark() -> Dictionary:
    var part := _selected_part()
    if part.is_empty():
        return {"ok": false, "reason": "no_part"}
    var pos: Array = part.get("pos", [0.0, 0.0, 0.0])
    var dims := PartPhysics.dims_of(part)
    var mark := {"pos": Vector3(float(pos[0]), 0.05, float(pos[2])),
        "length_m": dims.x, "part_id": String(part.get("id", ""))}
    marks.append(mark)
    _spawn_mark(mark)
    return {"ok": true, "marks": marks.size(), "length_m": dims.x}


func _spawn_mark(mark: Dictionary) -> void:
    var marker := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.04
    sphere.height = 0.08
    marker.mesh = sphere
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(1.0, 0.8, 0.2)
    mat.emission_enabled = true
    mat.emission = Color(1.0, 0.6, 0.1)
    marker.material_override = mat
    marker.position = mark["pos"]
    add_child(marker)
    _mark_nodes.append(marker)


func clear_marks() -> void:
    marks.clear()
    for node in _mark_nodes:
        if is_instance_valid(node):
            node.queue_free()
    _mark_nodes.clear()


func selected_info() -> Dictionary:
    var part := _selected_part()
    if part.is_empty():
        return {}
    var dims := PartPhysics.dims_of(part)
    var material_id := String(part.get("material", "steel_mild"))
    return {
        "name": PartDB.part_name(String(part.get("type", ""))),
        "length_cm": dims.x * 100.0,
        "width_mm": dims.y * 1000.0,
        "clamped": bool(part.get("fabrication", {}).get("clamped", false)),
        "stock_kg": stock_of(material_id),
        "material": PartDB.material_name(material_id),
        "material_id": material_id,
    }


func _open_fabrication() -> void:
    if _selected_part().is_empty():
        _info.text = GameState.t("no_part_selected")
        return
    if _fabrication != null:
        return
    _fabrication = FabricationPanel.new()
    _fabrication.build = self
    _fabrication.closed.connect(func(): _fabrication = null)
    _layer.add_child(_fabrication)


func move_part(index: int, pos: Vector3) -> void:
    if index < 0 or index >= parts.size():
        return
    parts[index]["pos"] = [pos.x, 0.0, pos.z]
    _refresh()


func select_part(index: int) -> void:
    _selected = index if index >= 0 and index < parts.size() else -1
    _refresh()


func _rotate_selected() -> void:
    var part := _selected_part()
    if part.is_empty():
        return
    _push_undo()
    part["rot_y"] = fmod(float(part.get("rot_y", 0.0)) + 90.0, 360.0)
    _refresh()


func _delete_selected() -> void:
    var part := _selected_part()
    if part.is_empty():
        return
    _push_undo()
    var node: Node = part.get("node")
    if node != null:
        node.queue_free()
    parts.remove_at(_selected)
    connections = ConnectionSystem.normalize(connections, parts)
    _selected = -1
    _refresh()


func _start_connection() -> void:
    var part := _selected_part()
    if part.is_empty():
        _info.text = GameState.t("no_part_selected")
        return
    var part_id := String(part.get("id", ""))
    if _connect_start.is_empty():
        _connect_start = part_id
        _info.text = "%s: %s" % [GameState.t("connect"), GameState.t("connect_second")]
        return
    var outcome := connect_parts(_connect_start, part_id)
    _connect_start = ""
    if bool(outcome.get("ok", false)):
        _info.text = "%s: %s" % [GameState.t("connect"), ConnectionSystem.summary(connections)]
    else:
        _info.text = "%s: %s" % [GameState.t("connect"), String(outcome.get("error", ""))]
    _refresh()


func connect_parts(a: String, b: String, kind: String = "bolt") -> Dictionary:
    var outcome := ConnectionSystem.link(connections, parts, a, b, kind)
    if bool(outcome.get("ok", false)):
        connections = Array(outcome["connections"])
        _refresh()
    return outcome


func remove_connections_for(part_id: String) -> void:
    var kept: Array = []
    for connection in connections:
        if String(connection.get("a", "")) != part_id \
                and String(connection.get("b", "")) != part_id:
            kept.append(connection)
    connections = kept


func _push_undo() -> void:
    _undo.append(_snapshot())
    if _undo.size() > 50:
        _undo.pop_front()
    _redo.clear()


func _snapshot() -> Array:
    var copy: Array = []
    for part in parts:
        var copy_part := {
            "fabrication": part.get("fabrication", {}),
            "id": part.get("id", "part_%d" % Time.get_ticks_usec()),
            "type": part.get("type"),
            "material": part.get("material"),
            "profile": part.get("profile"),
            "dims": part.get("dims", [1.0, 0.2, 0.2]),
            "thickness_m": part.get("thickness_m", 0.002),
            "torque_nm": part.get("torque_nm", 0.0),
            "weld": part.get("weld", {}),
            "pos": part.get("pos"),
            "rot_y": part.get("rot_y", 0.0),
        }
        if part.has("shape") and not Dictionary(part.get("shape", {})).is_empty():
            copy_part["shape"] = part["shape"].duplicate(true)
        copy.append(copy_part)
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


func _toggle_move() -> void:
    _move_mode = not _move_mode


func _toggle_snap() -> void:
    _snap = not _snap
    _refresh()


func blueprint() -> Dictionary:
    var susp := PartDB.suspension_preset(suspension_id)
    return {
        "version": 2,
        "vehicle_id": GameState.selected_vehicle,
        "chassis": {"preset": chassis_id},
        "suspension": {
            "preset": suspension_id,
            "spring_rate_n_mm": spring_rate_n_mm,
            "damper_ns_mm": damper_ns_mm,
            "travel_m": float(susp.get("travel_m", 0.22)),
            "ride_height_m": ride_height_m,
            "arb_n_m_deg": float(susp.get("arb_n_m_deg", 0.0)),
            "arm_length_m": arm_length_m,
            "camber_deg": camber_deg,
            "toe_deg": toe_deg,
            "caster_deg": caster_deg,
            "scrub_radius_m": scrub_radius_m,
            "ackermann_pct": ackermann_pct,
        },
        "differential": {"type": differential_id, "bias": 0.35},
        "wheels": {"rim_inch": rim_inch} if rim_inch > 0.0 else {},
        "paint": paint_id,
        "livery": livery_id,
        "stickers": stickers.duplicate(true),
        "electrical": {"circuits": electrical_circuits.duplicate(true)},
        "fluids": {"circuits": FluidSystem.new(fluid_circuits).circuits},
        "ev": EVSystem.new(ev_config).config(),
        "parts": _snapshot(),
        "connections": connections.duplicate(true),
    }


func total_mass() -> float:
    var vehicle := PartDB.vehicle(GameState.selected_vehicle)
    var base := float(vehicle.get("mass_kg", 1200.0))
    var engine_id := String(vehicle.get("engine_id", ""))
    var engine_mass := float(PartDB.engines.get(engine_id, {}).get("mass_kg", 150.0))
    var stock := float(vehicle.get("chassis_mass_kg", 220.0))
    var preset := PartDB.chassis_preset(chassis_id)
    var chassis_mass := float(preset.get("base_mass_kg", stock))
    return maxf(60.0, base + engine_mass - stock + chassis_mass + PartDB.blueprint_mass(blueprint()))


func center_of_mass() -> Dictionary:
    var vehicle := PartDB.vehicle(GameState.selected_vehicle)
    var base := float(vehicle.get("mass_kg", 1200.0))
    var engine_id := String(vehicle.get("engine_id", ""))
    var engine_mass := float(PartDB.engines.get(engine_id, {}).get("mass_kg", 150.0))
    var stock := float(vehicle.get("chassis_mass_kg", 220.0))
    var preset := PartDB.chassis_preset(chassis_id)
    var chassis_mass := float(preset.get("base_mass_kg", stock))
    var entries: Array = [
        {"mass_kg": chassis_mass, "pos": [0.0, 0.45, 0.0]},
        {"mass_kg": engine_mass, "pos": [0.0, 0.35, -1.1]},
        {"mass_kg": maxf(0.0, base + engine_mass - stock - engine_mass), "pos": [0.0, 0.6, 0.15]},
    ]
    var result := PartPhysics.blueprint_com(blueprint(), PartDB.catalog, PartDB.materials, entries)
    result["mass_kg"] = total_mass()
    return result


func _save() -> void:
    GameState.blueprint = blueprint()
    GameState.save_blueprint("user://blueprint.json", GameState.blueprint)
    GameState.save_game()
    _info.text = "%s: %s (%d)" % [GameState.t("save"), GameState.t("saved"), parts.size()]


func total_cost() -> float:
    var parts_cost := 0.0
    for part in parts:
        parts_cost += float(PartDB.resolve_part(part).get("cost", 0.0))
    var total := parts_cost * 10.0 + 500.0
    total += float(PartDB.suspension_preset(suspension_id).get("cost", 0.0))
    if rim_inch > 0.0:
        total += 800.0 + maxf(0.0, rim_inch - 12.0) * 120.0
    return total


func purchase_cost() -> int:
    return int(round(total_cost()))


func can_afford() -> bool:
    return not economy_mode or int(GameState.progress.get("money", 0)) >= purchase_cost()


func purchase() -> bool:
    if not economy_mode:
        return true
    var cost := purchase_cost()
    if int(GameState.progress.get("money", 0)) < cost:
        return false
    GameState.progress["money"] = int(GameState.progress["money"]) - cost
    GameState.save_game()
    return true


func _test_drive() -> void:
    if economy_mode and not can_afford():
        _info.text = "%s: Rp %d" % [GameState.t("not_enough_money"), purchase_cost()]
        return
    purchase()
    var data := blueprint()
    GameState.blueprint = data
    GameState.save_blueprint("user://blueprint.json", data)
    GameState.save_game()
    test_drive_requested.emit(data)
