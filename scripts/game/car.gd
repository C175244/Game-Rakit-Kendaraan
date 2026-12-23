class_name Car
extends VehicleBody3D

## Player vehicle. The engine, gearbox and cooling model are plain objects so
## the same code runs in tests without a physics world.

signal state_changed(state: Dictionary)

var engine: EngineModel
var drivetrain: Drivetrain
var thermal: ThermalModel
var vehicle_data: Dictionary = {}
var blueprint: Dictionary = {}

var wheel_nodes: Array[VehicleWheel3D] = []
var driven_wheels: Array[VehicleWheel3D] = []
var steer_wheels: Array[VehicleWheel3D] = []

var throttle := 0.0
var brake_input := 0.0
var steer_input := 0.0
var handbrake := false
var clutch_input := 0.0
var engine_rpm := 800.0
var lights_on := false
var signal_left := false
var signal_right := false
var hazards := false
var turn_timer := 0.0
var turn_phase := false
var wipers_on := false
var horn_on := false
var auto_gearbox := true
var ambient_c := 25.0
var weather_id := "clear"
var weather_grip := 1.0
var surface_grip := 1.0
var lubrication: LubricationSystem
var load_front := 1.0
var load_rear := 1.0
var downforce_n := 0.0
var long_accel := 0.0
var lat_accel := 0.0
var _load_state: Dictionary = {}
var _prev_load_speed := 0.0
var _prev_load_lat := 0.0
var _aero_area := 1.8
var sim_depth := "full"
var _deep_accum := 0.0
var weather_cooling := 1.0
var altitude_m := 150.0
var air_factor := 1.0
var _radiator_base_ua := 620.0
var fuel: FuelSystem
var electrical: ElectricalSystem
var air_brakes: AirBrakeSystem
var engine_running := true

signal start_warning(risks: Array)
const UNDO_INTERVAL := 0.5
const UNDO_MAX := 6
var _undo_buffer: Array[Dictionary] = []
var _undo_timer := 0.0
var _wheelbase := 2.6
var _track := 1.52
var _loose_parts: Array[Dictionary] = []
var _weld_fail_parts: Array[Dictionary] = []
var _bad_welds := 0
var _over_torque_parts := 0
var _detached_parts := 0
var _loose_timer := 0.0
var vibration := 0.0
var load_kg := 0.0
var load_z := 0.0
var tire_pressure_kpa := 220.0
var tire_target_kpa := 220.0
var tire_min_kpa := 120.0
var tire_max_kpa := 320.0
var distance_m := 0.0
var oil_life := 1.0
var fluids: FluidSystem
var ev: EVSystem
var interior: Dictionary = {}
var livery_id := "none"
var stickers: Array = []
var decals: Array[Node3D] = []
var suspension_geometry: Dictionary = {}
var differential: Dictionary = DifferentialSystem.normalize({})
var suspension_type := ""
var axle_count := 2
var connections: Array = []
var connection_strength_nm := 0.0
var fresh_water_l := 0.0
var water_level := 1.0
var cabin_c := 25.0
var brake_wear := 0.0
var tire_wear := 0.0
var body_damage := 0.0
var glass_damage := 0.0
var chassis_damage := 0.0
var crashes := 0
var punctured := false
var fuel_leak := false
var oil_leak := false
var coolant_leak := false
var engine_damage := 0.0
var engine_wear := 0.0
var fatigue := 0.0
var rust := 0.0
var short_circuit := false
var wiring_damaged := false
var knock_events := 0
var knock_severity := 0.0
var _knock_timer := 0.0
var on_fire := false
var fire_timer := 0.0
var _base_distance_km := 0.0
var _all_parts: Array[Dictionary] = []
var _broken_parts := 0
var _body_base_y := 0.0
var _fire_mesh: MeshInstance3D
var _smoke_mesh: MeshInstance3D
const BODY_BASE_COLOR := Color(0.72, 0.24, 0.18)
const GLASS_BASE_COLOR := Color(0.25, 0.35, 0.42, 0.75)
var _prev_speed := 0.0
var _impact_cooldown := 0.0
const IMPACT_MIN_DROP := 5.0

var _body_mesh: MeshInstance3D
var _cabin_mesh: MeshInstance3D
var _paint_meshes: Array[MeshInstance3D] = []
var _paint_home: Dictionary = {}
var _body_size := Vector3.ONE
var _crack_meshes: Array[MeshInstance3D] = []
var _glass_shards: Array[MeshInstance3D] = []
var _panel_lost := false
var spare_tire_available := true
var _spare_tire_mesh: MeshInstance3D
var _horn_player: AudioStreamPlayer3D
var _headlights: Array[SpotLight3D] = []
var _lamps: Array[Dictionary] = []
var _wiper: Node3D
var _wiper_angle := 0.0
var headlight_energy := 0.0
var brake_light_energy := 0.0
var tail_light_energy := 0.0
var reverse_light_energy := 0.0
var indicator_energy := 0.0
var wiper_speed := 0.0
var _last_pos := Vector3.ZERO
var _state_timer := 0.0
var _engine_force_scale := 1.0
var _base_grip := 1.0
var object_id := ""


func _ready() -> void:
    if object_id.is_empty():
        object_id = "car_%d" % get_instance_id()


## Every player action goes through a command dictionary so a future network
## layer can replay the same commands on another machine.
func apply_command(command: Dictionary) -> void:
    if command.has("throttle"):
        throttle = clampf(float(command["throttle"]), 0.0, 1.0)
    if command.has("brake"):
        brake_input = clampf(float(command["brake"]), 0.0, 1.0)
    if command.has("steer"):
        steer_input = clampf(float(command["steer"]), -1.0, 1.0)
    if command.has("clutch"):
        clutch_input = clampf(float(command["clutch"]), 0.0, 1.0)
    if command.has("handbrake"):
        handbrake = bool(command["handbrake"])
    if command.get("shift_up", false):
        shift_up()
    if command.get("shift_down", false):
        shift_down()
    if command.get("toggle_lights", false):
        toggle_lights()
    if command.get("toggle_left_signal", false):
        toggle_left_signal()
    if command.get("toggle_right_signal", false):
        toggle_right_signal()
    if command.get("toggle_hazards", false):
        toggle_hazards()
    if command.get("toggle_wipers", false):
        toggle_wipers()
    if command.has("horn"):
        set_horn(bool(command["horn"]))
    if command.get("refuel", false):
        refuel()
    if command.get("toggle_engine", false):
        toggle_engine()
    if command.get("toggle_low_range", false):
        toggle_low_range()
    if command.get("use_spare", false):
        use_spare_tire()
    if command.has("tire_pressure"):
        set_tire_pressure(float(command["tire_pressure"]))
    if command.get("inflate_tires", false):
        set_tire_pressure(tire_pressure_kpa + 20.0)
    if command.get("deflate_tires", false):
        set_tire_pressure(tire_pressure_kpa - 20.0)


func setup(vehicle: Dictionary, engine_data: Dictionary, p_blueprint: Dictionary = {}) -> void:
    vehicle_data = vehicle
    _load_maintenance()
    engine = EngineModel.new(engine_data)
    drivetrain = Drivetrain.new(vehicle.get("gearbox", {}))
    thermal = ThermalModel.new(engine)
    _radiator_base_ua = thermal.radiator_ua
    lubrication = LubricationSystem.new()
    var aero_dims: Dictionary = vehicle.get("dimensions", {})
    _aero_area = AeroSystem.frontal_area(float(aero_dims.get("width", 1.8)),
        float(aero_dims.get("height", 1.4)))
    blueprint = p_blueprint.duplicate(true) if not p_blueprint.is_empty() else GameState.blueprint.duplicate(true)
    differential = DifferentialSystem.normalize(blueprint.get("differential", {}))
    var finish := LiverySystem.normalize(blueprint)
    livery_id = String(finish["livery"])
    stickers = Array(finish["stickers"]).duplicate(true)
    var tires: Dictionary = vehicle.get("tires", {})
    tire_target_kpa = float(tires.get("pressure_kpa", 220.0))
    tire_min_kpa = float(tires.get("min_kpa", 120.0))
    tire_max_kpa = float(tires.get("max_kpa", 320.0))
    tire_pressure_kpa = tire_target_kpa
    fuel = FuelSystem.new()
    fuel.setup(_fuel_capacity())
    fuel.set_octane(float(vehicle.get("fuel", {}).get("octane", 95.0)))
    fluids = FluidSystem.new(blueprint.get("fluids", {}).get("circuits", {}))
    ev = EVSystem.new(blueprint.get("ev", {}))
    ev.ambient_c = ambient_c
    interior = InteriorSystem.analyze(blueprint)
    fresh_water_l = float(interior.get("water_l", 0.0))
    cabin_c = ambient_c
    electrical = ElectricalSystem.new()
    _install_wiring()
    _apply_wiring_damage()
    if thermal != null:
        thermal.radiator_ua *= fluids.cooling_factor()
    var brakes: Dictionary = vehicle.get("brakes", {})
    if String(brakes.get("type", "hydraulic")) == "air":
        air_brakes = AirBrakeSystem.new()
        air_brakes.setup(float(brakes.get("tank_l", 80.0)))
    var base_mass := VehiclePerf.mass_kg(vehicle, engine)
    if engine.is_electric() or ev.hybrid:
        base_mass += ev.pack_mass_kg()
    mass = maxf(60.0, base_mass + _blueprint_extra_mass() + load_kg)
    _build_body()
    _build_decals()
    _build_blueprint_parts()
    connections = ConnectionSystem.normalize(Array(blueprint.get("connections", [])),
        Array(blueprint.get("parts", [])))
    for connection in connections:
        connection_strength_nm += float(connection.get("strength_nm", 0.0))
    if not blueprint.get("parts", []).is_empty() \
            and livery_id == "none" and stickers.is_empty():
        _body_mesh.visible = false
        _cabin_mesh.visible = false
    _build_wheels(vehicle.get("wheels", {}))
    _build_lights()
    _build_wiper()
    _build_horn()
    _apply_center_of_mass(base_mass)
    _body_base_y = _body_mesh.position.y
    _build_fire_visual()
    _apply_damage_visuals()
    can_sleep = false
    engine_rpm = engine.idle_rpm()
    _last_pos = global_position
    set_sim_depth(String(GameState.settings.get("sim_depth", "full")))


func apply_weather(id: String) -> void:
    var data := WeatherSystem.profile(id)
    var old_grip := weather_grip
    weather_id = String(data["id"])
    ambient_c = float(data["ambient_c"])
    weather_grip = float(data["grip"])
    weather_cooling = float(data["cooling"])
    altitude_m = float(data["altitude_m"])
    air_factor = float(data["air_factor"])
    var scale := weather_grip / maxf(old_grip, 0.01)
    for wheel in wheel_nodes:
        wheel.wheel_friction_slip *= scale
    if thermal != null:
        thermal.ambient_c = ambient_c
        thermal.radiator_ua = _radiator_base_ua * weather_cooling
    if ev != null:
        ev.ambient_c = ambient_c
    cabin_c = ambient_c


func set_sim_depth(value: String) -> void:
    sim_depth = "basic" if value == "basic" else "full"
    _deep_accum = 0.0


func deep_update_interval() -> float:
    return 0.1 if sim_depth == "basic" else 0.0


func apply_surface(grip: float) -> void:
    var target := clampf(grip, 0.2, 1.2)
    var scale := target / maxf(surface_grip, 0.01)
    surface_grip = target
    for wheel in wheel_nodes:
        wheel.wheel_friction_slip = maxf(0.1, wheel.wheel_friction_slip * scale)


func _fuel_capacity() -> float:
    var capacity := float(vehicle_data.get("fuel_capacity_l", 45.0))
    for part in blueprint.get("parts", []):
        var entry := PartDB.part_entry(String(part.get("type", "")))
        capacity += float(entry.get("capacity_l", 0.0))
    return clampf(capacity, 5.0, 600.0)


func request_start() -> void:
    if engine_running:
        toggle_engine()
        return
    var risks := start_risks()
    if risks.is_empty():
        toggle_engine()
    else:
        start_warning.emit(risks)


func force_start() -> bool:
    return toggle_engine()


func start_risks() -> Array:
    var risks: Array = []
    var en := GameState.language == "en"
    if engine_damage >= 1.0:
        risks.append({"title": "Engine seized" if en else "Mesin jebol",
            "detail": "The engine is locked and cannot turn." if en else "Mesin terkunci dan tidak bisa berputar.",
            "advice": "Rebuild the engine in Service." if en else "Rebuild mesin di Servis.",
            "fatal": true})
    elif on_fire:
        risks.append({"title": "Engine fire" if en else "Api mesin",
            "detail": "Fuel is still burning." if en else "Bahan bakar masih terbakar.",
            "advice": "Wait for the fire to go out, then repair." if en else "Tunggu api padam, lalu perbaiki.",
            "fatal": true})
    elif short_circuit:
        risks.append({"title": "Short circuit" if en else "Korsleting",
            "detail": "The starter has no power." if en else "Starter tidak mendapat listrik.",
            "advice": "Repair the electrics in Service." if en else "Perbaiki kelistrikan di Servis.",
            "fatal": true})
    elif engine_damage >= 0.5:
        risks.append({"title": "Heavy engine damage" if en else "Mesin rusak berat",
            "detail": "Clearance and compression are out of spec." if en else "Kelengasan dan kompresi sudah di luar spesifikasi.",
            "advice": "Repair before pushing the engine." if en else "Perbaiki sebelum mesin dipacu.",
            "fatal": false})
    if thermal != null and thermal.coolant_c >= 108.0:
        risks.append({"title": "Engine hot" if en else "Mesin panas",
            "detail": "Coolant is %.0f C." % thermal.coolant_c if en else "Coolant %.0f C." % thermal.coolant_c,
            "advice": "Let it cool and check the radiator." if en else "Biarkan dingin dan periksa radiator.",
            "fatal": false})
    if oil_life < 0.2:
        risks.append({"title": "Oil worn out" if en else "Oli aus",
            "detail": "Oil life is %.0f%%." % (oil_life * 100.0) if en else "Sisa oli %.0f%%." % (oil_life * 100.0),
            "advice": "Change the oil in Service." if en else "Ganti oli di Servis.",
            "fatal": false})
    if electrical != null and electrical.charge < 0.2:
        risks.append({"title": "Weak battery" if en else "Aki lemah",
            "detail": "Battery is %.0f%%." % (electrical.charge * 100.0) if en else "Aki tinggal %.0f%%." % (electrical.charge * 100.0),
            "advice": "Charge or replace the battery." if en else "Isi atau ganti aki.",
            "fatal": false})
    if not _loose_parts.is_empty() or _bad_welds > 0:
        risks.append({"title": "Loose joints" if en else "Sambungan longgar",
            "detail": "%d loose parts, %d bad welds." % [_loose_parts.size(), _bad_welds] if en else "%d part longgar, %d las buruk." % [_loose_parts.size(), _bad_welds],
            "advice": "Tighten bolts and redo bad welds." if en else "Kencangkan baut dan ulangi las yang buruk.",
            "fatal": false})
    if engine != null and ValveTrain.report(engine)["collision_risk"]:
        risks.append({"title": "Valve float" if en else "Klep mengambang",
            "detail": "A valve can hit the piston at high rpm." if en else "Klep bisa menabrak piston di RPM tinggi.",
            "advice": "Fit stiffer springs or lower the redline." if en else "Pakai pegas lebih kaku atau turunkan redline.",
            "fatal": false})
    if fuel != null and fuel.fuel_l < 2.0:
        risks.append({"title": "Low fuel" if en else "Bahan bakar rendah",
            "detail": "Only %.1f L left." % fuel.fuel_l if en else "Sisa %.1f L." % fuel.fuel_l,
            "advice": "Refuel before driving far." if en else "Isi bahan bakar sebelum perjalanan jauh.",
            "fatal": false})
    return risks


func record_undo_snapshot() -> void:
    _undo_buffer.append({
        "transform": global_transform,
        "velocity": linear_velocity,
    })
    if _undo_buffer.size() > UNDO_MAX:
        _undo_buffer.pop_front()


func has_undo() -> bool:
    return not _undo_buffer.is_empty()


func undo_drive() -> bool:
    if _undo_buffer.is_empty():
        return false
    var snap: Dictionary = _undo_buffer.pop_back()
    var target: Transform3D = snap["transform"]
    global_transform = target
    linear_velocity = Vector3.ZERO
    angular_velocity = Vector3.ZERO
    _prev_speed = 0.0
    _impact_cooldown = 0.5
    return true


func toggle_engine() -> bool:
    if engine_running:
        engine_running = false
    elif engine_damage >= 1.0 or on_fire or short_circuit:
        engine_running = false
    elif electrical != null and electrical.try_start():
        engine_running = true
    return engine_running


func loose_parts() -> int:
    return _loose_parts.size() + _weld_fail_parts.size()


func bad_welds() -> int:
    return _bad_welds


func detach_loose_part() -> bool:
    var entry: Dictionary = {}
    if not _loose_parts.is_empty():
        entry = _loose_parts.pop_front()
    elif not _weld_fail_parts.is_empty():
        entry = _weld_fail_parts.pop_front()
    else:
        return false
    var node: Node = entry.get("node")
    if node != null and is_instance_valid(node):
        node.queue_free()
    mass = maxf(100.0, mass - float(entry.get("mass_kg", 0.0)))
    _detached_parts += 1
    return true


func tighten_bolts() -> void:
    _loose_parts.clear()
    _weld_fail_parts.clear()
    _over_torque_parts = 0
    _bad_welds = 0


func refuel() -> void:
    if ev != null and (engine.is_electric() or ev.hybrid):
        ev.charge_full()
    if engine != null and not engine.is_electric() and fuel != null:
        fuel.refuel(fuel.capacity_l)


func charge_battery(dt: float, kw: float = -1.0) -> float:
    if ev == null or not (engine.is_electric() or ev.hybrid):
        return 0.0
    return ev.charge(dt, kw)


func set_tire_pressure(kpa: float) -> void:
    tire_pressure_kpa = clampf(kpa, tire_min_kpa, tire_max_kpa)
    _apply_wear_grip()


func _tire_factor() -> float:
    var factor := lerpf(1.0, 0.70, clampf(tire_wear, 0.0, 1.0))
    if punctured:
        factor *= 0.5
    return factor


func _apply_wear_grip() -> void:
    var factor := VehiclePerf.tire_grip_factor(tire_pressure_kpa, tire_target_kpa)
    for wheel in wheel_nodes:
        wheel.wheel_friction_slip = _base_grip * 2.0 * factor * _tire_factor()


func _load_maintenance() -> void:
    var d := MaintenanceSystem.ensure(GameState.progress)
    oil_life = clampf(float(d["oil_life"]), 0.0, 1.0)
    brake_wear = clampf(float(d["brake_wear"]), 0.0, 1.0)
    tire_wear = clampf(float(d["tire_wear"]), 0.0, 1.0)
    body_damage = clampf(float(d.get("body_damage", 0.0)), 0.0, 1.0)
    glass_damage = clampf(float(d.get("glass_damage", 0.0)), 0.0, 1.0)
    chassis_damage = clampf(float(d.get("chassis_damage", 0.0)), 0.0, 1.0)
    crashes = int(d.get("crashes", 0))
    punctured = bool(d.get("punctured", false))
    fuel_leak = bool(d.get("fuel_leak", false))
    oil_leak = bool(d.get("oil_leak", false))
    coolant_leak = bool(d.get("coolant_leak", false))
    engine_damage = clampf(float(d.get("engine_damage", 0.0)), 0.0, 1.0)
    engine_wear = clampf(float(d.get("engine_wear", 0.0)), 0.0, 1.0)
    fatigue = clampf(float(d.get("fatigue", 0.0)), 0.0, 1.0)
    rust = clampf(float(d.get("rust", 0.0)), 0.0, 1.0)
    short_circuit = bool(d.get("short_circuit", false))
    wiring_damaged = short_circuit
    on_fire = bool(d.get("on_fire", false))
    fire_timer = 8.0 if on_fire else 0.0
    _base_distance_km = float(d["distance_km"])


func wear_for_distance(km: float, brake_usage: float = 0.0) -> void:
    if km <= 0.0:
        return
    oil_life = clampf(oil_life - km / MaintenanceSystem.OIL_INTERVAL_KM, 0.0, 1.0)
    brake_wear = clampf(brake_wear + km / MaintenanceSystem.BRAKE_INTERVAL_KM
        + clampf(brake_usage, 0.0, 1.0) * km / 400.0, 0.0, 1.0)
    tire_wear = clampf(tire_wear + km / MaintenanceSystem.TIRE_INTERVAL_KM, 0.0, 1.0)
    engine_wear = clampf(engine_wear + km / 10000.0, 0.0, 1.0)
    fatigue = clampf(fatigue + km / 20000.0, 0.0, 1.0)
    var wet := weather_id in ["rain", "storm", "snow", "wet"]
    rust = clampf(rust + km * (0.0008 if wet else 0.00015), 0.0, 1.0)
    _apply_wear_grip()


func apply_impact(kmh: float) -> void:
    if kmh < 18.0:
        return
    crashes += 1
    body_damage = clampf(body_damage + (kmh - 18.0) / 120.0, 0.0, 1.0)
    if kmh > 35.0:
        glass_damage = clampf(glass_damage + (kmh - 35.0) / 150.0, 0.0, 1.0)
    if kmh > 55.0:
        chassis_damage = clampf(chassis_damage + (kmh - 55.0) / 200.0, 0.0, 1.0)
    vibration = maxf(vibration, clampf(kmh / 60.0, 0.0, 1.0))
    if kmh > 40.0 and not short_circuit:
        short_circuit = true
        wiring_damaged = true
        engine_running = false
        lights_on = false
        _apply_wiring_damage()
    if kmh > 80.0 and not on_fire:
        on_fire = true
        fire_timer = 8.0
        engine_running = false
    if kmh > 45.0 and not punctured:
        puncture_tire()
    if kmh > 60.0 and not fuel_leak:
        fuel_leak = true
    if kmh > 50.0 and not oil_leak:
        oil_leak = true
    if kmh > 65.0 and not coolant_leak:
        coolant_leak = true
    if kmh > 70.0 and detach_crash_part():
        pass
    _apply_damage_visuals()
    _update_engine_health(0.0)


func _install_wiring() -> void:
    electrical.setup(vehicle_data.get("battery", {}))
    for circuit in ElectricalSystem.CIRCUITS:
        electrical.allow_relay(circuit, true)
    var wiring: Dictionary = blueprint.get("electrical", {}).get("circuits", {})
    for circuit in wiring:
        var wire: Dictionary = wiring[circuit]
        electrical.set_wire(String(circuit), float(wire.get("mm2", 1.5)),
            float(wire.get("length_m", 3.0)))
        electrical.allow_relay(String(circuit), bool(wire.get("relay", true)))


func _apply_wiring_damage() -> void:
    if not wiring_damaged or electrical == null:
        return
    for circuit in ElectricalSystem.CIRCUITS:
        electrical.allow_relay(circuit, false)


func repair_wiring() -> bool:
    if not wiring_damaged:
        return false
    wiring_damaged = false
    short_circuit = false
    _install_wiring()
    return true


func update_knock(dt: float) -> void:
    if dt <= 0.0:
        return
    var load := clampf(throttle, 0.0, 1.0)
    var k := 0.0
    if engine != null and engine_running and not engine.is_electric() \
            and not engine.is_diesel() and load > 0.35 and engine_rpm > 1200.0:
        k = engine.knock_index(engine_rpm, load, fuel.octane if fuel != null else 95.0)
    if k > 0.0:
        knock_severity = clampf(knock_severity + dt * (0.5 + k), 0.0, 1.0)
        _knock_timer += dt
        if _knock_timer >= 0.5:
            _knock_timer = 0.0
            knock_events += 1
            engine_damage = clampf(engine_damage + 0.003 + k * 0.015, 0.0, 1.0)
    else:
        knock_severity = maxf(0.0, knock_severity - dt * 0.25)


func _update_engine_health(dt: float) -> void:
    update_knock(dt)
    if thermal != null and thermal.is_overheating():
        engine_damage = clampf(engine_damage + dt * 0.03, 0.0, 1.0)
        if engine_damage > 0.85 and not on_fire:
            on_fire = true
            fire_timer = 8.0
            engine_running = false
    if short_circuit and engine_running:
        engine_running = false
    if on_fire:
        fire_timer = maxf(0.0, fire_timer - dt)
        if fire_timer <= 0.0:
            on_fire = false
    if engine != null and engine_running:
        var oil_pressure := engine.oil_pressure_bar(engine_rpm) * fluids.flow_factor("oil")
        if oil_pressure < 1.0:
            engine_damage = clampf(engine_damage + dt * 0.02 * (1.0 - oil_pressure), 0.0, 1.0)
    if engine_damage >= 1.0:
        engine_running = false
    if _fire_mesh != null:
        _fire_mesh.visible = on_fire
        if on_fire:
            var flicker := 0.8 + 0.25 * sin(Time.get_ticks_msec() * 0.03)
            _fire_mesh.scale = Vector3(flicker, flicker * 1.4, flicker)
    if _smoke_mesh != null:
        _smoke_mesh.visible = on_fire
        if on_fire:
            var drift := 1.0 + 0.18 * sin(Time.get_ticks_msec() * 0.005)
            _smoke_mesh.scale = Vector3(drift, drift * 1.3, drift)


func puncture_tire() -> void:
    punctured = true
    tire_pressure_kpa = minf(tire_pressure_kpa, 90.0)
    for wheel in wheel_nodes:
        wheel.scale = Vector3(1.0, 0.72, 1.0)
    if _spare_tire_mesh != null:
        _spare_tire_mesh.visible = spare_tire_available
    _apply_wear_grip()


func use_spare_tire() -> bool:
    if not punctured or not spare_tire_available:
        return false
    punctured = false
    spare_tire_available = false
    tire_pressure_kpa = tire_target_kpa
    for wheel in wheel_nodes:
        wheel.scale = Vector3.ONE
    if _spare_tire_mesh != null:
        _spare_tire_mesh.visible = false
    _apply_wear_grip()
    return true


func detach_crash_part() -> bool:
    while not _all_parts.is_empty():
        var entry: Dictionary = _all_parts.pop_front()
        var node: Node = entry.get("node")
        if node == null or not is_instance_valid(node):
            continue
        node.queue_free()
        mass = maxf(100.0, mass - float(entry.get("mass_kg", 0.0)))
        _detached_parts += 1
        _broken_parts += 1
        return true
    return false


func _apply_damage_visuals() -> void:
    if _body_mesh != null:
        _body_mesh.rotation.z = body_damage * 0.05
        _body_mesh.rotation.x = body_damage * 0.03 + chassis_damage * 0.02
        _body_mesh.position.y = _body_base_y - body_damage * 0.05
        for i in range(_paint_meshes.size()):
            var paint_mesh := _paint_meshes[i]
            var body_mat := paint_mesh.material_override as StandardMaterial3D
            if body_mat != null:
                body_mat.albedo_color = paint_color().lerp(
                    Color(0.32, 0.18, 0.14), maxf(body_damage, rust * 0.55))
            if i == 0:
                continue
            var home: Dictionary = _paint_home.get(paint_mesh, {})
            if home.is_empty():
                continue
            var dent := body_damage * body_damage
            var phase := float(i) * 2.3
            paint_mesh.position = Vector3(home["pos"]) + Vector3(
                sin(phase) * dent * 0.11, -dent * 0.035 * (1.0 + float(i % 3)),
                cos(phase * 1.7) * dent * 0.08)
            paint_mesh.rotation = Vector3(home["rot"]) + Vector3(
                sin(phase) * dent * 0.16, 0.0, cos(phase) * dent * 0.2)
    _panel_lost = body_damage >= 0.92
    if _paint_meshes.size() > 1 and _paint_meshes[1] != null:
        _paint_meshes[1].visible = not _panel_lost
    for crack in _crack_meshes:
        crack.visible = body_damage > 0.18
    if _cabin_mesh != null:
        _cabin_mesh.rotation.z = -glass_damage * 0.04
        var glass_mat := _cabin_mesh.material_override as StandardMaterial3D
        if glass_mat != null:
            glass_mat.albedo_color = GLASS_BASE_COLOR.lerp(
                Color(0.86, 0.88, 0.90, 0.96), glass_damage)
            glass_mat.roughness = lerpf(0.1, 0.75, glass_damage)
    for shard in _glass_shards:
        shard.visible = glass_damage > 0.42
    if _spare_tire_mesh != null:
        _spare_tire_mesh.visible = spare_tire_available
    for wheel in wheel_nodes:
        wheel.scale = Vector3(1.0, 0.72, 1.0) if punctured else Vector3.ONE


func register_speed_drop(drop_mps: float) -> float:
    if drop_mps < IMPACT_MIN_DROP:
        return 0.0
    var kmh := drop_mps * 3.6
    apply_impact(kmh)
    return kmh


func save_maintenance() -> void:
    var d := MaintenanceSystem.ensure(GameState.progress)
    d["oil_life"] = oil_life
    d["brake_wear"] = brake_wear
    d["tire_wear"] = tire_wear
    d["distance_km"] = _base_distance_km + distance_m / 1000.0
    d["body_damage"] = body_damage
    d["glass_damage"] = glass_damage
    d["chassis_damage"] = chassis_damage
    d["crashes"] = crashes
    d["punctured"] = punctured
    d["spare_tire_available"] = spare_tire_available
    d["fuel_leak"] = fuel_leak
    d["oil_leak"] = oil_leak
    d["coolant_leak"] = coolant_leak
    d["engine_damage"] = engine_damage
    d["engine_wear"] = engine_wear
    d["fatigue"] = fatigue
    d["rust"] = rust
    d["short_circuit"] = short_circuit
    d["wiring_damaged"] = wiring_damaged
    d["on_fire"] = on_fire


func toggle_low_range() -> bool:
    return drivetrain.toggle_low_range() if drivetrain != null else false


func _blueprint_extra_mass() -> float:
    var stock := float(vehicle_data.get("chassis_mass_kg", 220.0))
    var extra := 0.0
    var preset := PartDB.chassis_preset(String(blueprint.get("chassis", {}).get("preset", "")))
    if not preset.is_empty():
        extra += float(preset.get("base_mass_kg", stock)) - stock
    extra += PartDB.blueprint_mass(blueprint)
    return extra


func _apply_center_of_mass(base_mass: float) -> void:
    var stock := float(vehicle_data.get("chassis_mass_kg", 220.0))
    var chassis_mass := stock
    var preset := PartDB.chassis_preset(String(blueprint.get("chassis", {}).get("preset", "")))
    if not preset.is_empty():
        chassis_mass = float(preset.get("base_mass_kg", stock))
    var engine_mass := float(engine.spec.get("mass_kg", 150.0))
    var entries: Array = [
        {"mass_kg": chassis_mass, "pos": [0.0, 0.45, 0.0]},
        {"mass_kg": engine_mass, "pos": [0.0, 0.35, -1.1]},
        {"mass_kg": maxf(0.0, base_mass - stock - engine_mass), "pos": [0.0, 0.6, 0.15]},
    ]
    if load_kg > 0.0:
        entries.append({"mass_kg": load_kg, "pos": [0.0, 0.6, load_z]})
    var result := PartPhysics.blueprint_com(blueprint, PartDB.catalog, PartDB.materials, entries)
    var com: Array = result.get("com", [0.0, 0.45, 0.0])
    center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
    center_of_mass = Vector3(
        clampf(float(com[0]), -0.9, 0.9),
        clampf(float(com[1]) - 0.45, -0.55, 0.85),
        clampf(float(com[2]), -2.0, 2.0))


func _build_blueprint_parts() -> void:
    var parts: Array = blueprint.get("parts", [])
    var limit := mini(parts.size(), 250)
    for i in range(limit):
        var part: Dictionary = parts[i]
        var resolved := PartDB.resolve_part(part)
        var size: Vector3 = resolved.get("size", Vector3.ONE)
        var mesh_instance := MeshInstance3D.new()
        var custom := part.has("shape") and not Dictionary(part.get("shape", {})).is_empty()
        if custom:
            mesh_instance.mesh = ShapeSystem.mesh(part["shape"])
        else:
            var box := BoxMesh.new()
            box.size = size
            mesh_instance.mesh = box
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(String(resolved.get("color", "#8a8f96")))
        mat.metallic = 0.45
        mat.roughness = 0.5
        if custom:
            mat.cull_mode = BaseMaterial3D.CULL_DISABLED
        mesh_instance.material_override = mat
        var pos: Array = part.get("pos", [0.0, 0.0, 0.0])
        mesh_instance.position = Vector3(
            float(pos[0]) if pos.size() > 0 else 0.0,
            (float(pos[1]) if pos.size() > 1 else 0.0) + size.y * 0.5 - 0.45,
            float(pos[2]) if pos.size() > 2 else 0.0)
        mesh_instance.rotation.y = deg_to_rad(float(part.get("rot_y", 0.0)))
        add_child(mesh_instance)
        _all_parts.append({"index": i, "node": mesh_instance,
            "mass_kg": float(resolved.get("mass_kg", 0.0))})
        var spec := PartPhysics.bolt_spec(PartDB.part_entry(String(part.get("type", ""))))
        var status := PartPhysics.torque_status(float(part.get("torque_nm", 0.0)),
            float(spec["torque_nm"]))
        if status == "loose":
            _loose_parts.append({"index": i, "node": mesh_instance,
                "mass_kg": float(resolved.get("mass_kg", 0.0))})
        elif status == "over":
            _over_torque_parts += 1
        var weld_quality := float(part.get("weld", {}).get("quality", -1.0))
        if weld_quality >= 0.0 and PartPhysics.weld_status(weld_quality) == "bad":
            _bad_welds += 1
            if status != "loose":
                _weld_fail_parts.append({"index": i, "node": mesh_instance,
                    "mass_kg": float(resolved.get("mass_kg", 0.0))})


func paint_color() -> Color:
    var palette := {
        "merah": Color(0.72, 0.24, 0.18), "biru": Color(0.18, 0.38, 0.68),
        "hitam": Color(0.10, 0.11, 0.13), "putih": Color(0.88, 0.90, 0.92),
        "kuning": Color(0.88, 0.72, 0.16), "hijau": Color(0.20, 0.55, 0.32),
    }
    return palette.get(String(blueprint.get("paint", "merah")), palette["merah"])


func _build_body() -> void:
    var dims: Dictionary = vehicle_data.get("dimensions", {})
    var size := Vector3(
        float(dims.get("width", 1.8)),
        float(dims.get("height", 1.35)),
        float(dims.get("length", 4.4)))
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(size.x * 0.9, size.y * 0.65, size.z)
    shape.shape = box
    shape.position = Vector3(0.0, size.y * 0.25, 0.0)
    add_child(shape)

    var mesh_instance := MeshInstance3D.new()
    var track := float(dims.get("track", 1.52))
    var body_w := minf(size.x, track * 0.78)
    _body_size = Vector3(body_w, size.y * 0.56, size.z)
    mesh_instance.mesh = RoundedBoxMesh.make(_body_size, 0.11, 4)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = paint_color()
    mat.metallic = 0.35
    mat.roughness = 0.35
    mat.clearcoat_enabled = true
    mat.clearcoat = 0.45
    mat.clearcoat_roughness = 0.18
    mesh_instance.material_override = mat
    mesh_instance.position = Vector3(0.0, size.y * 0.28, 0.0)
    add_child(mesh_instance)
    _body_mesh = mesh_instance
    _paint_meshes = [mesh_instance]
    _paint_home[mesh_instance] = {"pos": mesh_instance.position, "rot": mesh_instance.rotation}
    _build_body_details(size, body_w, track)
    _build_type_details(String(vehicle_data.get("type", "sedan")), size, body_w)
    _build_spare_tire(size, body_w)

    var cabin := MeshInstance3D.new()
    cabin.mesh = RoundedBoxMesh.make(Vector3(
        minf(size.x, track * 0.78) * 0.9, size.y * 0.42, size.z * 0.42), 0.20, 4)
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.25, 0.35, 0.42, 0.75)
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glass.metallic = 0.6
    glass.roughness = 0.1
    cabin.material_override = glass
    cabin.position = Vector3(0.0, size.y * 0.62, -size.z * 0.05)
    add_child(cabin)
    _cabin_mesh = cabin
    _build_crash_details(body_w, size.z, size.y * 0.56)


func _build_body_details(size: Vector3, body_w: float, track: float) -> void:
    var body_l := size.z
    var body_h := size.y * 0.56
    _paint_part(Vector3(body_w * 0.96, body_h * 0.30, body_l * 0.28),
        Vector3(0.0, body_h * 0.38, -body_l * 0.30))
    _paint_part(Vector3(body_w * 0.94, body_h * 0.26, body_l * 0.24),
        Vector3(0.0, body_h * 0.34, body_l * 0.32))
    _paint_part(Vector3(body_w * 0.72, body_h * 0.10, body_l * 0.34),
        Vector3(0.0, body_h * 0.82, body_l * 0.02))
    _paint_part(Vector3(body_w * 0.52, body_h * 0.16, body_l * 0.20),
        Vector3(0.0, body_h * 0.55, -body_l * 0.34))
    var dark := Color(0.10, 0.11, 0.12)
    _body_detail(Vector3(body_w * 1.02, body_h * 0.18, 0.10),
        Vector3(0.0, body_h * -0.20, -body_l * 0.50), dark)
    _body_detail(Vector3(body_w * 1.02, body_h * 0.18, 0.10),
        Vector3(0.0, body_h * -0.20, body_l * 0.50), dark)
    _body_detail(Vector3(body_w * 0.48, body_h * 0.18, 0.04),
        Vector3(0.0, body_h * 0.16, -body_l * 0.508), Color(0.16, 0.17, 0.18))
    for side in [-1.0, 1.0]:
        _body_detail(Vector3(0.06, body_h * 0.14, body_l * 0.48),
            Vector3(side * body_w * 0.50, body_h * -0.28, 0.0), dark)
        _paint_part(Vector3(0.14, body_h * 0.10, 0.07),
            Vector3(side * body_w * 0.54, body_h * 0.48, -body_l * 0.10))
        _body_detail(Vector3(0.05, body_h * 0.12, 0.24),
            Vector3(side * body_w * 0.50, body_h * 0.10, body_l * 0.28), dark)
    var exhaust := MeshInstance3D.new()
    var pipe := CylinderMesh.new()
    pipe.top_radius = 0.045
    pipe.bottom_radius = 0.05
    pipe.height = 0.18
    pipe.radial_segments = 10
    exhaust.mesh = pipe
    exhaust.rotation.x = PI / 2.0
    exhaust.position = Vector3(body_w * 0.22, body_h * -0.32, body_l * 0.52)
    var pipe_mat := StandardMaterial3D.new()
    pipe_mat.albedo_color = Color(0.55, 0.57, 0.60)
    pipe_mat.metallic = 0.85
    pipe_mat.roughness = 0.25
    exhaust.material_override = pipe_mat
    _body_mesh.add_child(exhaust)


func _paint_part(part_size: Vector3, pos: Vector3) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = part_size
    node.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = paint_color()
    mat.metallic = 0.35
    mat.roughness = 0.32
    mat.clearcoat_enabled = true
    mat.clearcoat = 0.45
    mat.clearcoat_roughness = 0.18
    node.material_override = mat
    node.position = pos
    _body_mesh.add_child(node)
    _paint_meshes.append(node)
    _paint_home[node] = {"pos": pos, "rot": node.rotation}
    return node


func _build_type_details(kind: String, size: Vector3, body_w: float) -> void:
    var dark := Color(0.09, 0.10, 0.12)
    if kind == "bus":
        var windows := _body_detail(Vector3(body_w * 1.01, size.y * 0.18, size.z * 0.72),
            Vector3(0.0, size.y * 0.30, 0.0), Color(0.18, 0.25, 0.31))
        windows.name = "BusWindowStrip"
        _body_detail(Vector3(body_w * 0.5, size.y * 0.06, size.z * 0.08),
            Vector3(0.0, size.y * 0.47, -size.z * 0.40), dark).name = "BusRoofVent"
    elif kind == "pickup":
        _body_detail(Vector3(0.08, size.y * 0.16, size.z * 0.42),
            Vector3(-body_w * 0.46, size.y * 0.12, size.z * 0.28), dark).name = "BedRailLeft"
        _body_detail(Vector3(0.08, size.y * 0.16, size.z * 0.42),
            Vector3(body_w * 0.46, size.y * 0.12, size.z * 0.28), dark).name = "BedRailRight"
    elif kind == "van":
        _body_detail(Vector3(body_w * 0.86, size.y * 0.30, 0.05),
            Vector3(0.0, size.y * 0.08, size.z * 0.505), dark).name = "VanRearDoor"
    elif kind == "camper" or kind == "campervan":
        var roof := _body_detail(Vector3(body_w * 0.9, size.y * 0.14, size.z * 0.55),
            Vector3(0.0, size.y * 0.56, 0.0), Color(0.86, 0.84, 0.76))
        roof.name = "CamperRoofBox"


func _build_spare_tire(size: Vector3, body_w: float) -> void:
    var spare := MeshInstance3D.new()
    var tire := CylinderMesh.new()
    tire.top_radius = 0.30
    tire.bottom_radius = 0.30
    tire.height = 0.18
    tire.radial_segments = 14
    spare.mesh = tire
    spare.rotation.x = PI / 2.0
    spare.position = Vector3(0.0, size.y * 0.22, size.z * 0.48)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.07, 0.07, 0.08)
    mat.roughness = 0.85
    spare.material_override = mat
    spare.visible = false
    add_child(spare)
    _spare_tire_mesh = spare


func _build_crash_details(body_w: float, body_l: float, body_h: float) -> void:
    var crack_mat := StandardMaterial3D.new()
    crack_mat.albedo_color = Color(0.08, 0.07, 0.06)
    crack_mat.roughness = 0.9
    var crack_specs := [
        {"pos": Vector3(0.0, body_h * 0.52, -body_l * 0.25), "size": Vector3(0.03, 0.02, 0.5), "rot": 0.3},
        {"pos": Vector3(body_w * 0.28, body_h * 0.08, body_l * 0.2), "size": Vector3(0.02, 0.35, 0.03), "rot": -0.2},
        {"pos": Vector3(-body_w * 0.3, body_h * 0.06, -body_l * 0.2), "size": Vector3(0.02, 0.3, 0.03), "rot": 0.5},
    ]
    for spec in crack_specs:
        var crack := MeshInstance3D.new()
        var box := BoxMesh.new()
        box.size = spec["size"]
        crack.mesh = box
        crack.material_override = crack_mat
        crack.position = spec["pos"]
        crack.rotation.z = float(spec["rot"])
        crack.visible = false
        _body_mesh.add_child(crack)
        _crack_meshes.append(crack)
    var shard_mat := StandardMaterial3D.new()
    shard_mat.albedo_color = Color(0.78, 0.88, 0.94, 0.9)
    shard_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    shard_mat.metallic = 0.4
    shard_mat.roughness = 0.2
    for i in range(6):
        var shard := MeshInstance3D.new()
        var piece := BoxMesh.new()
        piece.size = Vector3(0.09, 0.09, 0.012)
        shard.mesh = piece
        shard.material_override = shard_mat
        shard.position = Vector3(
            body_w * (0.18 + 0.1 * float(i % 3)),
            body_h * (0.45 + 0.08 * float(i % 2)),
            -body_l * 0.04 + 0.05 * float(i))
        shard.rotation = Vector3(float(i) * 0.4, float(i) * 0.7, float(i) * 0.3)
        shard.visible = false
        _cabin_mesh.add_child(shard)
        _glass_shards.append(shard)


func _body_detail(part_size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = part_size
    node.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.metallic = 0.25
    mat.roughness = 0.55
    node.material_override = mat
    node.position = pos
    _body_mesh.add_child(node)
    return node


func _build_fire_visual() -> void:
    _fire_mesh = MeshInstance3D.new()
    var cone := CylinderMesh.new()
    cone.top_radius = 0.05
    cone.bottom_radius = 0.32
    cone.height = 0.7
    _fire_mesh.mesh = cone
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(1.0, 0.55, 0.12)
    mat.emission_enabled = true
    mat.emission = Color(1.0, 0.35, 0.05)
    mat.emission_energy_multiplier = 2.5
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.albedo_color.a = 0.85
    _fire_mesh.material_override = mat
    _fire_mesh.position = Vector3(0.0, 1.5, -0.9)
    _fire_mesh.visible = on_fire
    add_child(_fire_mesh)
    _smoke_mesh = MeshInstance3D.new()
    var smoke := SphereMesh.new()
    smoke.radius = 0.38
    smoke.height = 0.7
    _smoke_mesh.mesh = smoke
    var smoke_mat := StandardMaterial3D.new()
    smoke_mat.albedo_color = Color(0.16, 0.16, 0.17, 0.45)
    smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    smoke_mat.roughness = 1.0
    _smoke_mesh.material_override = smoke_mat
    _smoke_mesh.position = Vector3(0.0, 2.0, -0.9)
    _smoke_mesh.visible = on_fire
    add_child(_smoke_mesh)


func _decal_material(color: Color) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.metallic = 0.15
    mat.roughness = 0.45
    return mat


func _decal_plate(parent: Node3D, pos: Vector3, plate_size: Vector3,
        color: Color) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = plate_size
    node.mesh = mesh
    node.material_override = _decal_material(color)
    node.position = pos
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(node)
    decals.append(node)
    return node


func _side_decal(color: Color, y_frac: float, height_frac: float,
        length_frac: float, width: float, height: float, length: float) -> void:
    for side in [-1.0, 1.0]:
        _decal_plate(_body_mesh,
            Vector3(side * (width * 0.5 + 0.006), height * y_frac, 0.0),
            Vector3(0.012, height * height_frac, length * length_frac), color)


func _build_decals() -> void:
    if _body_mesh == null:
        return
    var width := _body_size.x
    var height := _body_size.y
    var length := _body_size.z
    var accent := LiverySystem.accent_color(livery_id)
    var secondary := LiverySystem.secondary_color(livery_id)
    match livery_id:
        "stripes":
            _side_decal(accent, -0.02, 0.10, 0.82, width, height, length)
            _side_decal(secondary, -0.22, 0.04, 0.70, width, height, length)
        "rally":
            _side_decal(accent, 0.05, 0.16, 0.86, width, height, length)
            _side_decal(secondary, -0.20, 0.05, 0.80, width, height, length)
            _decal_plate(_body_mesh, Vector3(0.0, height * 0.5 + 0.007, 0.0),
                Vector3(width * 0.18, 0.014, length * 0.78), accent)
            _decal_plate(_body_mesh, Vector3(0.0, height * 0.5 + 0.009, length * 0.10),
                Vector3(width * 0.62, 0.012, length * 0.24), secondary)
        "flames":
            _side_decal(accent, -0.02, 0.09, 0.55, width, height, length)
            for i in 3:
                var w := width * (0.30 - float(i) * 0.06)
                var z := -length * 0.22 + float(i) * length * 0.14
                _decal_plate(_body_mesh, Vector3(0.0, height * 0.5 + 0.008, z),
                    Vector3(w, 0.012, length * 0.17),
                    accent if i % 2 == 0 else secondary)
        "camper":
            _side_decal(accent, 0.10, 0.11, 0.80, width, height, length)
            _side_decal(secondary, -0.12, 0.04, 0.76, width, height, length)
            _decal_plate(_body_mesh, Vector3(0.0, height * 0.5 + 0.008, 0.0),
                Vector3(width * 0.55, 0.012, length * 0.34), accent)
        "two_tone":
            _decal_plate(_body_mesh, Vector3(0.0, height * 0.5 + 0.008, 0.0),
                Vector3(width * 0.96, 0.014, length * 0.94), accent)
            _side_decal(accent, 0.30, 0.20, 0.9, width, height, length)
    var font := ThemeDB.fallback_font
    for index in range(mini(stickers.size(), LiverySystem.MAX_STICKERS)):
        var sticker: Dictionary = stickers[index]
        var color := LiverySystem.sticker_color(String(sticker.get("id", "nomor")))
        var y := float(sticker.get("y", 0.0)) * height * 0.30
        var z := float(sticker.get("z", 0.0)) * length * 0.38
        for side in [-1.0, 1.0]:
            _decal_plate(_body_mesh,
                Vector3(side * (width * 0.5 + 0.014), y, z),
                Vector3(0.014, minf(0.24, height * 0.20),
                    minf(0.42, length * 0.10)), color)
            if String(sticker.get("id", "")) == "nomor":
                var label := Label3D.new()
                label.text = "7"
                label.font = font
                label.font_size = 64
                label.pixel_size = 0.0024
                label.modulate = Color(0.08, 0.09, 0.11)
                label.position = Vector3(side * (width * 0.5 + 0.025), y, z)
                label.rotation.y = PI * 0.5 * side
                label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _body_mesh.add_child(label)
                decals.append(label)


func _build_wheels(wheels: Dictionary) -> void:
    var count := int(wheels.get("count", 4))
    var radius := float(wheels.get("radius_m", 0.32))
    var width := float(wheels.get("width_m", 0.205))
    var rim_inch := float(wheels.get("rim_inch", 0.0))
    var tire_profile := float(wheels.get("tire_profile_pct", 60.0))
    var bp_wheels: Dictionary = blueprint.get("wheels", {})
    if bp_wheels.has("rim_inch"):
        rim_inch = float(bp_wheels["rim_inch"])
    if bp_wheels.has("tire_profile_pct"):
        tire_profile = float(bp_wheels["tire_profile_pct"])
    if rim_inch > 0.0:
        radius = VehiclePerf.wheel_radius(rim_inch, width * 1000.0, tire_profile)
    var dims: Dictionary = vehicle_data.get("dimensions", {})
    var wheelbase := float(dims.get("wheelbase", 2.6))
    var track := float(dims.get("track", 1.52))
    _wheelbase = wheelbase
    _track = track
    var suspension: Dictionary = wheels.get("suspension", {})
    var stiffness := float(suspension.get("stiffness", 32.0))
    var damping := float(suspension.get("damping", 2.4))
    var travel := float(suspension.get("travel_m", 0.22))
    var override: Dictionary = blueprint.get("suspension", {})
    if override.has("spring_rate_n_mm"):
        stiffness = PartPhysics.suspension_stiffness(float(override["spring_rate_n_mm"]))
    if override.has("damper_ns_mm"):
        damping = PartPhysics.suspension_damping(float(override["damper_ns_mm"]))
    if override.has("travel_m"):
        travel = clampf(float(override["travel_m"]), 0.08, 0.5)
    stiffness += PartPhysics.anti_roll_stiffness(float(override.get("arb_n_m_deg",
        suspension.get("arb_n_m_deg", 0.0))))
    var rest_length := clampf(float(override.get("ride_height_m", travel)), 0.08, 0.5)
    var driven_type := String(wheels.get("driven", "rwd"))
    suspension_type = String(override.get("preset", "macpherson"))
    var susp_preset := PartDB.suspension_preset(suspension_type)
    suspension_geometry = SuspensionGeometry.analyze(
        SuspensionGeometry.config(blueprint, susp_preset))

    var positions: Array[Vector3] = []
    if count >= 4:
        var z_front := -wheelbase * 0.5
        var z_rear := wheelbase * 0.5
        positions.append(Vector3(-track * 0.5, 0.0, z_front))
        positions.append(Vector3(track * 0.5, 0.0, z_front))
        positions.append(Vector3(-track * 0.5, 0.0, z_rear))
        positions.append(Vector3(track * 0.5, 0.0, z_rear))
        var extra_axles := maxi(0, count / 2 - 2)
        var axle_spacing := float(wheels.get("rear_axle_spacing_m", wheelbase * 0.45))
        for axle in extra_axles:
            var z_extra := z_rear + axle_spacing * float(axle + 1)
            positions.append(Vector3(-track * 0.5, 0.0, z_extra))
            positions.append(Vector3(track * 0.5, 0.0, z_extra))
    else:
        positions.append(Vector3(0.0, 0.0, -wheelbase * 0.5))
        positions.append(Vector3(0.0, 0.0, wheelbase * 0.5))

    axle_count = 2 if count < 4 else maxi(1, positions.size() / 2)
    for i in positions.size():
        var wheel := VehicleWheel3D.new()
        wheel.position = positions[i]
        wheel.wheel_radius = radius
        _base_grip = float(wheels.get("grip", 1.0))
        wheel.wheel_friction_slip = _base_grip * 2.0 * VehiclePerf.tire_grip_factor(
            tire_pressure_kpa, tire_target_kpa) * _tire_factor() \
            * float(suspension_geometry.get("grip", 1.0)) \
            * DifferentialSystem.corner_factor(String(differential.get("type", "open")))
        wheel.suspension_stiffness = stiffness
        wheel.damping_compression = damping
        wheel.damping_relaxation = damping * 1.4
        wheel.suspension_travel = travel
        wheel.wheel_rest_length = rest_length
        wheel.suspension_max_force = 12000.0
        var is_front := positions[i].z < 0.0
        var is_driven := false
        match driven_type:
            "fwd":
                is_driven = is_front
            "rwd":
                is_driven = not is_front
            "4wd", "awd":
                is_driven = true
        wheel.use_as_steering = is_front
        wheel.use_as_traction = is_driven
        add_child(wheel)
        wheel_nodes.append(wheel)
        if is_driven:
            driven_wheels.append(wheel)
        if wheel.use_as_steering:
            steer_wheels.append(wheel)
        _add_wheel_mesh(wheel, radius, width)


func _add_wheel_mesh(wheel: VehicleWheel3D, radius: float, width: float) -> void:
    var mesh_instance := MeshInstance3D.new()
    var cyl := CylinderMesh.new()
    cyl.top_radius = radius
    cyl.bottom_radius = radius
    cyl.height = width * 1.15
    cyl.radial_segments = 16
    mesh_instance.mesh = cyl
    mesh_instance.rotation = Vector3(0.0, 0.0, PI / 2.0)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.09, 0.09, 0.1)
    mat.roughness = 0.9
    mesh_instance.material_override = mat
    wheel.add_child(mesh_instance)
    var rim := MeshInstance3D.new()
    var rim_mesh := CylinderMesh.new()
    rim_mesh.top_radius = radius * 0.56
    rim_mesh.bottom_radius = radius * 0.56
    rim_mesh.height = width * 1.18
    rim_mesh.radial_segments = 12
    rim.mesh = rim_mesh
    rim.rotation = Vector3(0.0, 0.0, PI / 2.0)
    var rim_mat := StandardMaterial3D.new()
    rim_mat.albedo_color = Color(0.62, 0.64, 0.67)
    rim_mat.metallic = 0.9
    rim_mat.roughness = 0.25
    rim.material_override = rim_mat
    wheel.add_child(rim)
    for i in range(5):
        var spoke := MeshInstance3D.new()
        var spoke_mesh := BoxMesh.new()
        spoke_mesh.size = Vector3(width * 0.22, radius * 0.82, radius * 0.09)
        spoke.mesh = spoke_mesh
        spoke.material_override = rim_mat
        spoke.position = Vector3(0.0, 0.0, 0.0)
        spoke.rotation.x = TAU * float(i) / 5.0
        wheel.add_child(spoke)


func _build_lights() -> void:
    var dims: Dictionary = vehicle_data.get("dimensions", {})
    var width := float(dims.get("width", 1.8))
    var length := float(dims.get("length", 4.4))
    for side in [-1.0, 1.0]:
        var light := SpotLight3D.new()
        light.position = Vector3(side * width * 0.32, 0.15, -length * 0.5)
        light.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
        light.light_energy = 0.0
        light.spot_range = 45.0
        light.spot_angle = 32.0
        add_child(light)
        _headlights.append(light)
    _build_lamp(Vector3(-width * 0.34, 0.18, length * 0.5), Color(1.0, 0.12, 0.08), "tail")
    _build_lamp(Vector3(width * 0.34, 0.18, length * 0.5), Color(1.0, 0.12, 0.08), "tail")
    _build_lamp(Vector3(-width * 0.38, 0.18, length * 0.5), Color(1.0, 0.62, 0.08), "left")
    _build_lamp(Vector3(width * 0.38, 0.18, length * 0.5), Color(1.0, 0.62, 0.08), "right")
    _build_lamp(Vector3(-width * 0.34, 0.18, -length * 0.5), Color(1.0, 0.62, 0.08), "left")
    _build_lamp(Vector3(width * 0.34, 0.18, -length * 0.5), Color(1.0, 0.62, 0.08), "right")
    _build_lamp(Vector3(-width * 0.22, 0.18, length * 0.5), Color(0.9, 0.95, 1.0), "reverse")
    _build_lamp(Vector3(width * 0.22, 0.18, length * 0.5), Color(0.9, 0.95, 1.0), "reverse")


func _build_lamp(pos: Vector3, color: Color, kind: String) -> void:
    var light := OmniLight3D.new()
    light.position = pos
    light.light_color = color
    light.omni_range = 5.0
    light.light_energy = 0.0
    light.shadow_enabled = false
    add_child(light)
    var mesh_instance := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(0.22, 0.12, 0.05)
    mesh_instance.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.emission_enabled = true
    mat.emission = color
    mat.emission_energy_multiplier = 0.0
    mesh_instance.material_override = mat
    light.add_child(mesh_instance)
    _lamps.append({"light": light, "material": mat, "kind": kind})


func _build_wiper() -> void:
    _wiper = Node3D.new()
    _wiper.position = Vector3(0.35, 0.42, -1.1)
    var blade := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(0.02, 0.55, 0.02)
    blade.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.05, 0.05, 0.05)
    blade.material_override = mat
    blade.position = Vector3(0.0, 0.27, 0.0)
    _wiper.add_child(blade)
    add_child(_wiper)
    _wiper.visible = false


func _build_horn() -> void:
    _horn_player = AudioStreamPlayer3D.new()
    var stream := load("res://assets/horn.wav")
    if stream != null:
        _horn_player.stream = stream
    _horn_player.unit_size = 8.0
    _horn_player.position = Vector3(0.0, 0.2, -1.6)
    add_child(_horn_player)


func set_inputs(p_throttle: float, p_brake: float, p_steer: float, p_handbrake: bool,
        p_clutch: float) -> void:
    throttle = clampf(p_throttle, 0.0, 1.0)
    brake_input = clampf(p_brake, 0.0, 1.0)
    steer_input = clampf(p_steer, -1.0, 1.0)
    handbrake = p_handbrake
    clutch_input = clampf(p_clutch, 0.0, 1.0)


func shift_up() -> void:
    drivetrain.shift_up()


func shift_down() -> void:
    drivetrain.shift_down()


func _circuit_load(circuit: String) -> float:
    match circuit:
        "lights":
            return 8.0 if lights_on else 0.0
        "wipers":
            return 10.0 if wipers_on else 0.0
        "horn":
            return 5.0 if horn_on else 0.0
    return 0.0


func _apply_electrical() -> void:
    if electrical == null:
        headlight_energy = 3.0 if lights_on else 0.0
        wiper_speed = 6.0 if wipers_on else 0.0
    else:
        electrical.set_relay("lights", lights_on)
        electrical.set_relay("wipers", wipers_on)
        electrical.set_relay("horn", horn_on)
        var light_status := electrical.circuit_status("lights", _circuit_load("lights"))
        headlight_energy = 3.0 if light_status == "ok" else (1.1 if light_status == "overload" else 0.0)
        var wiper_status := electrical.circuit_status("wipers", _circuit_load("wipers"))
        wiper_speed = 6.0 if wiper_status == "ok" else (3.0 if wiper_status == "overload" else 0.0)
    for light in _headlights:
        light.light_energy = headlight_energy
    _update_lights(0.0)


func toggle_lights() -> void:
    lights_on = not lights_on
    _apply_electrical()


func toggle_left_signal() -> void:
    signal_left = not signal_left
    if signal_left:
        signal_right = false
        hazards = false
    turn_timer = 0.0
    turn_phase = true


func toggle_right_signal() -> void:
    signal_right = not signal_right
    if signal_right:
        signal_left = false
        hazards = false
    turn_timer = 0.0
    turn_phase = true


func toggle_hazards() -> void:
    hazards = not hazards
    if hazards:
        signal_left = false
        signal_right = false
    turn_timer = 0.0
    turn_phase = true


func _update_lights(dt: float) -> void:
    var turn_active := signal_left or signal_right or hazards
    if turn_active:
        turn_timer += dt
        if turn_timer >= 0.45:
            turn_timer = 0.0
            turn_phase = not turn_phase
    else:
        turn_timer = 0.0
        turn_phase = false
    brake_light_energy = 1.8 if brake_input > 0.08 or handbrake else 0.0
    tail_light_energy = brake_light_energy if brake_light_energy > 0.0 \
        else (0.45 if lights_on else 0.0)
    reverse_light_energy = 1.1 if drivetrain != null and drivetrain.gear < 0 else 0.0
    indicator_energy = 1.25 if turn_active and turn_phase else 0.0
    for lamp in _lamps:
        var energy := 0.0
        match String(lamp.get("kind", "")):
            "tail":
                energy = tail_light_energy
            "left":
                energy = indicator_energy if signal_left or hazards else 0.0
            "right":
                energy = indicator_energy if signal_right or hazards else 0.0
            "reverse":
                energy = reverse_light_energy
        var light: OmniLight3D = lamp["light"]
        var material: StandardMaterial3D = lamp["material"]
        light.light_energy = energy
        material.emission_energy_multiplier = energy * 1.3


func toggle_wipers() -> void:
    wipers_on = not wipers_on
    _apply_electrical()
    _wiper.visible = wipers_on


func set_horn(on: bool) -> void:
    horn_on = on
    _apply_electrical()
    if _horn_player == null or _horn_player.stream == null:
        return
    if on and not _horn_player.playing:
        _horn_player.play()
    elif not on and _horn_player.playing:
        _horn_player.stop()


func _physics_process(dt: float) -> void:
    if engine == null:
        return
    _update_load_transfer(dt)
    _update_engine(dt)
    _apply_wheel_forces()
    _apply_steering(dt)
    if sim_depth == "basic":
        _deep_accum += dt
        if _deep_accum >= 0.1:
            _update_thermal(_deep_accum)
            _deep_accum = 0.0
    else:
        _update_thermal(dt)
    _update_engine_health(dt)
    var moved := global_position.distance_to(_last_pos)
    distance_m += moved
    _last_pos = global_position
    wear_for_distance(moved / 1000.0, brake_input)
    _impact_cooldown = maxf(0.0, _impact_cooldown - dt)
    var speed_now := linear_velocity.length()
    if _impact_cooldown <= 0.0:
        var hit := register_speed_drop(_prev_speed - speed_now)
        if hit > 0.0:
            _impact_cooldown = 1.0
    _prev_speed = speed_now
    _undo_timer += dt
    if _undo_timer >= UNDO_INTERVAL:
        _undo_timer = 0.0
        record_undo_snapshot()
    _state_timer += dt
    if _state_timer >= 0.1:
        _state_timer = 0.0
        state_changed.emit(state())


func _update_engine(dt: float) -> void:
    var wheel_rpm := 0.0
    for wheel in driven_wheels:
        wheel_rpm += absf(wheel.get_rpm())
    if not driven_wheels.is_empty():
        wheel_rpm /= float(driven_wheels.size())
    var ratio := absf(drivetrain.total_ratio())
    var target := engine.idle_rpm()
    if drivetrain.gear != 0 and ratio > 0.01:
        target = clampf(wheel_rpm * ratio, engine.idle_rpm(), engine.rev_limit_rpm() * 1.04)
        if clutch_input > 0.6 or (auto_gearbox and wheel_rpm < 5.0 and throttle > 0.1):
            target = maxf(target, engine.idle_rpm() + throttle * 1200.0)
    else:
        target = engine.idle_rpm() + throttle * (engine.rev_limit_rpm() - engine.idle_rpm()) * 0.55
    engine_rpm = lerpf(engine_rpm, target, clampf(dt * 9.0, 0.0, 1.0))

    if auto_gearbox and throttle > 0.05:
        if drivetrain.auto_shift(engine_rpm, throttle, engine.rev_limit_rpm()):
            engine_rpm = maxf(engine.idle_rpm(), engine_rpm * 0.7)

    if not engine_running:
        engine_rpm = maxf(0.0, engine_rpm - 900.0 * dt)
        _wheel_torque = 0.0
        return

    if engine_rpm > engine.rev_limit_rpm():
        engine_rpm = engine.rev_limit_rpm()
        _engine_force_scale = 0.0
    else:
        _engine_force_scale = 1.0

    var derate := thermal.power_derate()
    var fluid_power := clampf(
        pow(fluids.flow_factor("fuel"), 0.6) * pow(fluids.flow_factor("air"), 0.35), 0.25, 1.1)
    var ev_factor := 1.0
    if engine.is_electric():
        ev_factor = ev.power_factor(engine.brake_power_kw(engine_rpm, throttle * derate))
    var torque := engine.brake_torque_nm(engine_rpm, throttle * derate) \
        * _engine_force_scale * fluid_power * ev_factor \
        * (1.0 - engine_wear * 0.30) * (1.0 - fatigue * 0.12)
    if ev.hybrid and not engine.is_electric():
        torque += ev.assist_torque_nm(engine_rpm, throttle * derate) * _engine_force_scale
    if not engine.is_electric():
        torque *= air_factor
    if throttle < 0.03 and drivetrain.gear != 0:
        torque = -minf(60.0, engine_rpm * 0.012)
    if fuel != null and fuel.fuel_l <= 0.0:
        torque = 0.0
    _wheel_torque = drivetrain.transmit_torque(torque, clutch_input, dt)


var _wheel_torque := 0.0


func _apply_wheel_forces() -> void:
    if driven_wheels.is_empty():
        return
    var radius := wheel_nodes[0].wheel_radius if not wheel_nodes.is_empty() else 0.32
    var oil_factor := lerpf(1.0, 0.85, 1.0 - oil_life) * lerpf(1.0, 0.6, engine_damage) \
        * (lubrication.power_factor() if lubrication != null else 1.0)
    var rpms: Array = []
    for wheel in driven_wheels:
        rpms.append(wheel.get_rpm())
    var diff_eff := DifferentialSystem.traction_efficiency(
        String(differential.get("type", "open")), rpms)
    var diff_grip := DifferentialSystem.grip_factor(String(differential.get("type", "open")))
    var total_force := _wheel_torque * absf(drivetrain.total_ratio()) \
        * drivetrain.efficiency / radius * oil_factor * diff_eff * diff_grip
    var per_wheel := total_force / float(driven_wheels.size())
    var speed := linear_velocity.length()
    for wheel in driven_wheels:
        var factor := LoadTransfer.wheel_factor(_load_state, wheel.position.z < 0.0,
            wheel.position.x < 0.0)
        var load_n := maxf(1.0, mass * 9.81 * 0.25 * factor)
        var surface_speed := wheel.get_rpm() * TAU / 60.0 * radius
        var slip := absf(TireModel.slip_ratio(surface_speed, speed))
        var limit := TireModel.force(maxf(slip, TireModel.peak_slip()), 1.0, load_n) * 1.6
        # Godot drives +Z with a positive force; the vehicle model points -Z.
        wheel.engine_force = clampf(-per_wheel * factor, -limit, limit)
    var air_factor := air_brakes.brake_factor() if air_brakes != null else 1.0
    var brake_force := brake_input * 90.0 * air_factor * lerpf(1.0, 0.55, brake_wear) \
        * fluids.flow_factor("brake")
    for wheel in wheel_nodes:
        var factor := LoadTransfer.wheel_factor(_load_state, wheel.position.z < 0.0,
            wheel.position.x < 0.0)
        var force := brake_force * factor
        if handbrake and not wheel.use_as_steering:
            force += 120.0
        var load_n := maxf(1.0, mass * 9.81 * 0.25 * factor)
        var cap := TireModel.force(TireModel.peak_slip(), 1.0, load_n) * 1.2
        wheel.brake = minf(force, cap)


func _apply_steering(dt: float) -> void:
    var angles := VehiclePerf.ackermann_angles(steer_input * 0.55, _wheelbase, _track)
    var pct := float(suspension_geometry.get("ackermann_pct", 0.65))
    var toe := float(suspension_geometry.get("toe_rad", 0.0))
    var center := float(suspension_geometry.get("self_center", 1.0))
    for wheel in steer_wheels:
        var inner_side := (wheel.position.x < 0.0) if steer_input >= 0.0 else (wheel.position.x > 0.0)
        var ack := float(angles["inner"] if inner_side else angles["outer"])
        var target_angle := lerpf(steer_input * 0.55, ack, pct)
        target_angle += toe * (1.0 if wheel.position.x < 0.0 else -1.0)
        var rate := 8.0 * (center if absf(steer_input) < 0.01 else 1.0)
        wheel.steering = lerpf(wheel.steering, target_angle, clampf(dt * rate, 0.0, 1.0))


func _update_load_transfer(dt: float) -> void:
    var speed := linear_velocity.length()
    var step := maxf(dt, 0.001)
    var instant_long := (speed - _prev_load_speed) / step
    _prev_load_speed = speed
    var local := global_transform.basis.inverse() * linear_velocity
    var instant_lat := (local.x - _prev_load_lat) / step
    _prev_load_lat = local.x
    long_accel = lerpf(long_accel, clampf(instant_long, -15.0, 15.0), clampf(dt * 6.0, 0.0, 1.0))
    lat_accel = lerpf(lat_accel, clampf(instant_lat, -18.0, 18.0), clampf(dt * 6.0, 0.0, 1.0))
    var rho := AeroSystem.air_density(altitude_m, ambient_c)
    downforce_n = AeroSystem.downforce(rho, 0.35, _aero_area, speed)
    _load_state = LoadTransfer.factors(mass, _wheelbase, center_of_mass.z,
        long_accel, lat_accel, _track, 0.55, downforce_n)
    load_front = float(_load_state["front"])
    load_rear = float(_load_state["rear"])


func _update_thermal(dt: float) -> void:
    var heat := engine.heat_to_coolant_w(engine_rpm, throttle)
    thermal.ambient_c = ambient_c
    thermal.step(dt, heat, linear_velocity.length())
    if lubrication != null:
        lubrication.step(dt, engine_rpm, throttle, oil_life, thermal.coolant_c,
            fluids.flow_factor("oil"))
    if oil_leak:
        oil_life = maxf(0.0, oil_life - dt * 0.01)
    if coolant_leak:
        thermal.coolant_c = minf(135.0, thermal.coolant_c + dt * 0.45)
    if engine.is_electric() or ev.hybrid:
        var ev_power := maxf(0.0, engine.brake_power_kw(engine_rpm, throttle)) \
            * (ev.power_factor(engine.brake_power_kw(engine_rpm, throttle)) \
            if engine.is_electric() else 1.0)
        if ev.hybrid and not engine.is_electric():
            ev_power += ev.hybrid_draw_kw(engine_rpm, throttle)
        ev.step(dt, ev_power, linear_velocity.length(), fluids.flow_factor("coolant"))
        ev.regen(dt, brake_input, linear_velocity.length())
    _update_interior(dt)
    _update_cabin(dt)
    if fuel != null and engine_running:
        fuel.step(dt, engine.fuel_flow_kg_s(engine_rpm, throttle))
        if fuel_leak:
            fuel.fuel_l = maxf(0.0, fuel.fuel_l - dt * 0.02)
    if electrical != null:
        var load := 0.0
        var loads := {}
        for circuit in ElectricalSystem.CIRCUITS:
            loads[circuit] = _circuit_load(circuit)
            load += _circuit_load(circuit)
        electrical.step(dt, engine_rpm, engine_running, load)
        electrical.step_wires(dt, loads)
        _apply_electrical()
    if air_brakes != null:
        air_brakes.step(dt, engine_running, brake_input)
    var speed := linear_velocity.length()
    vibration = clampf(_loose_parts.size() * speed / 40.0, 0.0, 1.0)
    if engine != null:
        vibration = clampf(vibration + engine.layout_vibration(engine_rpm) * 0.25, 0.0, 1.0)
    if not _loose_parts.is_empty() and speed > 12.0:
        _loose_timer += dt
        if _loose_timer >= 6.0:
            _loose_timer = 0.0
            detach_loose_part()
    else:
        _loose_timer = maxf(0.0, _loose_timer - dt)


func _process(dt: float) -> void:
    _update_lights(dt)
    if wipers_on and _wiper != null:
        _wiper_angle += dt * wiper_speed
        _wiper.rotation.z = sin(_wiper_angle) * 0.9


func _consumption() -> float:
    var base := float(vehicle_data.get("fuel_l_100km", 8.0))
    if fuel == null:
        return base
    var measured := fuel.consumption_l_per_100km(distance_m)
    return measured if measured > 0.5 else base


func emissions() -> Dictionary:
    if engine == null:
        return EmissionsSystem.estimate("petrol", float(vehicle_data.get("fuel_l_100km", 8.0)))
    var fuel_type := String(engine.spec.get("fuel", "petrol"))
    var rev_limit := maxf(engine.rev_limit_rpm(), 1.0)
    var load := clampf(throttle * 0.75 + engine_rpm / rev_limit * 0.25, 0.0, 1.0)
    var catalyst := clampf(1.0 - engine_damage * 0.8, 0.2, 1.0)
    return EmissionsSystem.estimate(fuel_type, _consumption(), load,
        clampf(1.0 - engine_damage, 0.0, 1.0), catalyst, altitude_m)


func _range_km() -> float:
    if fuel == null:
        return 0.0
    return fuel.range_km(_consumption())


func state() -> Dictionary:
    var speed_kmh := linear_velocity.length() * 3.6
    var gear_text := "N"
    if drivetrain.gear < 0:
        gear_text = "R"
    elif drivetrain.gear > 0:
        gear_text = str(drivetrain.gear)
    var warnings: Array[String] = []
    if engine != null:
        var vt := ValveTrain.report(engine)
        if vt["floats"]:
            warnings.append("valve_float")
        if vt["collision_risk"]:
            warnings.append("collision")
        if engine.knock_index(engine_rpm, throttle,
                fuel.octane if fuel != null else 95.0) > 0.0 and throttle > 0.5:
            warnings.append("knock")
    if thermal != null and thermal.is_overheating():
        warnings.append("overheat")
    if electrical != null and electrical.fuse_blown:
        warnings.append("fuse")
    if electrical != null:
        for circuit in ElectricalSystem.CIRCUITS:
            var wire_warning := electrical.circuit_warning(circuit, _circuit_load(circuit))
            if not wire_warning.is_empty() and not warnings.has(wire_warning):
                warnings.append(wire_warning)
    if air_brakes != null and air_brakes.low_pressure():
        warnings.append("air_low")
    if not _loose_parts.is_empty():
        warnings.append("bolt_loose")
    if _over_torque_parts > 0:
        warnings.append("bolt_over")
    if _bad_welds > 0:
        warnings.append("weld_bad")
    if int(interior.get("ac", 0)) > 0 and not camper_power_ok():
        warnings.append("camper_no_power")
    if fresh_water_l > 0.0 and water_level <= 0.02:
        warnings.append("water_empty")
    if ev != null and (engine.is_electric() or ev.hybrid):
        if ev.is_empty():
            warnings.append("ev_empty")
        elif ev.soc < 0.15:
            warnings.append("ev_low")
        if ev.is_hot():
            warnings.append("ev_hot")
        if not ev.bms_enabled:
            warnings.append("ev_bms_off")
    if oil_life < 0.2:
        warnings.append("oil_low")
    if engine != null and engine_running and \
            engine.oil_pressure_bar(engine_rpm) * fluids.flow_factor("oil") < 1.5:
        warnings.append("oil_pressure")
    for id in FluidSystem.CIRCUITS:
        var fluid_status: String = fluids.status(String(id))
        if fluid_status != "ok":
            warnings.append(fluids.warning_key(String(id)))
    if brake_wear > 0.8:
        warnings.append("brake_worn")
    if tire_wear > 0.8:
        warnings.append("tire_worn")
    if body_damage > 0.1:
        warnings.append("body_dent")
    if glass_damage > 0.1:
        warnings.append("glass_crack")
    if chassis_damage > 0.1:
        warnings.append("chassis_crack")
    if _broken_parts > 0:
        warnings.append("part_broken")
    if punctured:
        warnings.append("tire_flat")
    if fuel_leak:
        warnings.append("fuel_leak")
    if oil_leak:
        warnings.append("oil_leak")
    if coolant_leak:
        warnings.append("coolant_leak")
    if engine_wear > 0.7:
        warnings.append("engine_worn")
    if fatigue > 0.7:
        warnings.append("fatigue_high")
    if rust > 0.6:
        warnings.append("rust")
    if engine_damage > 0.3:
        warnings.append("engine_damage")
    if engine_damage >= 1.0:
        warnings.append("engine_seized")
    if short_circuit:
        warnings.append("short_circuit")
    if on_fire:
        warnings.append("engine_fire")
    return {
        "speed_kmh": speed_kmh,
        "rpm": engine_rpm,
        "gear": gear_text,
        "gear_index": drivetrain.gear,
        "coolant_c": thermal.coolant_c if thermal != null else 0.0,
        "fuel_kg": fuel.fuel_l * FuelSystem.DENSITY_KG_L if fuel != null else 0.0,
        "fuel_l": fuel.fuel_l if fuel != null else 0.0,
        "fuel_capacity_l": fuel.capacity_l if fuel != null else 0.0,
        "fuel_fraction": fuel.level_fraction() if fuel != null else 0.0,
        "range_km": _range_km(),
        "consumption_l_100km": _consumption(),
        "tire_pressure_kpa": tire_pressure_kpa,
        "tire_target_kpa": tire_target_kpa,
        "low_range": drivetrain.low_range,
        "has_transfer": drivetrain.has_transfer,
        "clutch_wear": drivetrain.clutch_wear,
        "oil_life": oil_life,
        "oil_pressure_kpa": lubrication.oil_pressure_kpa if lubrication != null else 0.0,
        "oil_temp_c": lubrication.oil_temp_c if lubrication != null else 0.0,
        "oil_film": lubrication.film_strength if lubrication != null else 1.0,
        "wire_temps": electrical.wire_temps.duplicate() if electrical != null else {},
        "load_front": load_front,
        "load_rear": load_rear,
        "downforce_n": downforce_n,
        "tire_peak": TireModel.peak_factor(),
        "long_accel": long_accel,
        "brake_wear": brake_wear,
        "tire_wear": tire_wear,
        "body_damage": body_damage,
        "glass_damage": glass_damage,
        "chassis_damage": chassis_damage,
        "crashes": crashes,
        "punctured": punctured,
        "spare_tire_available": spare_tire_available,
        "fuel_leak": fuel_leak,
        "engine_damage": engine_damage,
        "short_circuit": short_circuit,
        "wiring_damaged": wiring_damaged,
        "knock_severity": knock_severity,
        "knock_events": knock_events,
        "on_fire": on_fire,
        "next_service_km": MaintenanceSystem.next_oil_service_km(
            {"oil_life": oil_life}),
        "clutch_slip": drivetrain.clutch_slip,
        "engine_running": engine_running,
        "rev_limit_rpm": engine.rev_limit_rpm() if engine != null else 0.0,
        "oil_pressure_bar": engine.oil_pressure_bar(engine_rpm) * fluids.flow_factor("oil") \
            if engine != null else 0.0,
        "cabin_c": cabin_c,
        "ev_soc": ev.soc * 100.0 if ev != null else 0.0,
        "electric": engine.is_electric(),
        "hybrid": ev.hybrid if ev != null else false,
        "ev_temp_c": ev.temp_c if ev != null else 0.0,
        "ev_power_kw": ev.available_power_kw() if ev != null else 0.0,
        "ev_regen_kw": ev.regen_kw_now if ev != null else 0.0,
        "seats": interior.get("seats", 0),
        "water_l": fresh_water_l * water_level,
        "water_pct": water_level * 100.0,
        "solar_kw": interior.get("solar_kw", 0.0),
        "suspension_grip": suspension_geometry.get("grip", 1.0),
        "suspension_stability": suspension_geometry.get("stability", 1.0),
        "camber_deg": suspension_geometry.get("camber_deg", 0.0),
        "toe_deg": suspension_geometry.get("config", {}).get("toe_deg", 0.0),
        "caster_deg": suspension_geometry.get("caster_deg", 0.0),
        "ackermann_pct": suspension_geometry.get("ackermann_pct", 0.0),
        "camper_ready": interior.get("camper_ready", false),
        "battery_pct": electrical.charge * 100.0 if electrical != null else 0.0,
        "volts": electrical.voltage if electrical != null else 0.0,
        "fuse_blown": electrical.fuse_blown if electrical != null else false,
        "air_bar": air_brakes.tank_bar if air_brakes != null else 0.0,
        "has_air_brakes": air_brakes != null,
        "air_warning": air_brakes.low_pressure() if air_brakes != null else false,
        "wheel_radius_m": wheel_nodes[0].wheel_radius if not wheel_nodes.is_empty() else 0.0,
        "drive_type": drivetrain.drive_type,
        "load_kg": load_kg,
        "loose_parts": _loose_parts.size() + _weld_fail_parts.size(),
        "bad_welds": _bad_welds,
        "over_torque_parts": _over_torque_parts,
        "detached_parts": _detached_parts,
        "broken_parts": _broken_parts,
        "vibration": vibration,
        "arb_stiffness": PartPhysics.anti_roll_stiffness(
            float(blueprint.get("suspension", {}).get("arb_n_m_deg", 0.0))),
        "throttle": throttle,
        "brake": brake_input,
        "distance_m": distance_m,
        "warnings": warnings,
        "engine_name": String(engine.spec.get("name", "")) if engine != null else "",
        "power_kw": engine.brake_power_kw(engine_rpm, throttle) if engine != null else 0.0,
        "torque_nm": engine.brake_torque_nm(engine_rpm, throttle) if engine != null else 0.0,
        "co2_g_km": emissions().get("co2_g_km", 0.0),
        "weather": weather_id,
        "ambient_c": ambient_c,
        "altitude_m": altitude_m,
        "air_factor": air_factor,
        "lights": lights_on,
        "differential_type": String(differential.get("type", "open")),
        "suspension_type": suspension_type,
        "axle_count": axle_count,
        "connections": connections.size(),
        "connection_strength_nm": connection_strength_nm,
        "signal_left": signal_left,
        "signal_right": signal_right,
        "hazards": hazards,
        "wipers": wipers_on,
        "headlight_energy": headlight_energy,
        "brake_light_energy": brake_light_energy,
        "tail_light_energy": tail_light_energy,
        "reverse_light_energy": reverse_light_energy,
        "indicator_energy": indicator_energy,
        "wiper_speed": wiper_speed,
        "wire_status": electrical.circuit_status("lights", _circuit_load("lights")) \
            if electrical != null else "off",
        "mass_kg": mass,
        "com_x": center_of_mass.x,
        "com_z": center_of_mass.z,
    }


func cabin_target_c() -> float:
    if int(interior.get("ac", 0)) > 0 and camper_power_ok():
        return 22.0
    var ac := fluids.circuit("ac")
    if bool(ac.get("pump", true)) and fluids.status("ac") != "leak":
        return 22.0
    return ambient_c


func camper_power_ok() -> bool:
    if not bool(interior.get("power_ok", true)):
        return false
    var load := float(interior.get("load_kw", 0.0))
    if load <= 0.0:
        return true
    var supply := float(interior.get("solar_kw", 0.0))
    if engine_running:
        supply += 1.0
    if ev != null and (engine.is_electric() or ev.hybrid) and ev.soc > 0.15:
        supply += minf(2.0, ev.available_power_kw() * 0.02)
    return supply + 0.001 >= load


func use_water(liters: float) -> float:
    if liters <= 0.0 or fresh_water_l <= 0.0:
        return 0.0
    var used := minf(liters, fresh_water_l * water_level)
    if fresh_water_l > 0.0:
        water_level = clampf(water_level - used / fresh_water_l, 0.0, 1.0)
    return used


func refill_water() -> void:
    water_level = 1.0


func _update_interior(dt: float) -> void:
    var solar_kw := float(interior.get("solar_kw", 0.0))
    if solar_kw <= 0.0 or dt <= 0.0:
        return
    if engine != null and (engine.is_electric() or ev.hybrid):
        ev.charge(dt, solar_kw)
    elif electrical != null:
        electrical.charge = clampf(electrical.charge + solar_kw * dt / 1.2, 0.0, 1.0)


func _update_cabin(dt: float) -> void:
    var target := cabin_target_c()
    var rate := 0.08 if target < ambient_c else 0.03
    cabin_c = move_toward(cabin_c, target, dt * rate * absf(target - cabin_c))


func reset_to(transform_value: Transform3D) -> void:
    global_transform = transform_value
    linear_velocity = Vector3.ZERO
    angular_velocity = Vector3.ZERO
    _undo_buffer.clear()
    _undo_timer = 0.0
    engine_rpm = engine.idle_rpm() if engine != null else 800.0
    thermal.reset(ambient_c)
