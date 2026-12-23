class_name Arena
extends Node3D

## Test world. Maps are simple for now; weather, career and more maps are on
## the roadmap in PROGRESS.md.

var car: Car
var camera_rig: CameraRig
var map_name := "arena"
var spawn_transform := Transform3D(Basis.IDENTITY, Vector3(0.0, 1.1, 0.0))
var weather := "clear"
var weather_profile: Dictionary = WeatherSystem.profile("clear")
var ambient_c := 25.0
var blueprint: Dictionary = {}
var mission_job: Dictionary = {}
var mission_distance_m := 0.0
var mission_time_s := 0.0
var mission_done := false
var mission_success := false
var mission_message := ""
var lap_timer: LapTimer
var lap_message := ""
var traffic: TrafficSystem
var _last_mission_pos := Vector3.ZERO


func _ready() -> void:
    _build_environment()
    _build_ground()
    _build_props()
    _spawn_car()
    camera_rig = CameraRig.new()
    add_child(camera_rig)
    camera_rig.target = car
    var length := float(car.vehicle_data.get("dimensions", {}).get("length", 4.4))
    camera_rig.distance = clampf(length * 1.7, 4.5, 18.0)
    camera_rig.height = clampf(length * 0.55, 1.6, 5.0)
    camera_rig.drone_distance = clampf(length * 2.2, 6.0, 26.0)
    mission_job = CareerSystem.active_job(GameState.progress)
    _last_mission_pos = car.global_position
    if map_name == "sirkuit":
        lap_timer = LapTimer.new(Vector2.ZERO, 12.0, 45.0)
        lap_timer.reset(car.global_position)


func _physics_process(dt: float) -> void:
    if car == null:
        return
    _update_lap(dt)
    if mission_done or mission_job.is_empty():
        return
    mission_time_s += dt
    var pos := car.global_position
    mission_distance_m += Vector2(pos.x - _last_mission_pos.x, pos.z - _last_mission_pos.z).length()
    _last_mission_pos = pos
    check_mission()


func _update_lap(dt: float) -> void:
    if lap_timer == null:
        return
    if lap_timer.step(car.global_position, dt):
        lap_message = "%s %d: %s" % [GameState.t("lap"), lap_timer.lap_count,
            LapTimer.format_time(lap_timer.last_lap_s)]


func lap_status() -> Dictionary:
    if lap_timer == null:
        return {}
    return {
        "lap": lap_timer.lap_number(), "lap_count": lap_timer.lap_count,
        "time_s": lap_timer.lap_time_s, "last_s": lap_timer.last_lap_s,
        "best_s": lap_timer.best_lap_s, "message": lap_message,
    }


func check_mission() -> void:
    if mission_done or mission_job.is_empty():
        return
    var target_m := float(mission_job.get("target_km", 0.0)) * 1000.0
    var limit := float(mission_job.get("time_s", 0.0))
    if mission_distance_m >= target_m:
        complete_mission()
    elif limit > 0.0 and mission_time_s >= limit:
        fail_mission()


func complete_mission() -> void:
    mission_done = true
    mission_success = true
    var result := CareerSystem.complete_active(GameState.progress)
    mission_message = "%s +Rp %d" % [GameState.t("mission_done"), int(result.get("payout", 0))]
    GameState.save_game()


func fail_mission() -> void:
    mission_done = true
    mission_success = false
    CareerSystem.fail_active(GameState.progress)
    mission_message = GameState.t("mission_failed")
    GameState.save_game()


func _build_environment() -> void:
    weather_profile = WeatherSystem.profile(weather)
    ambient_c = float(weather_profile.get("ambient_c", 25.0))
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(String(weather_profile.get("sky_top", "#476f9f")))
    sky_mat.sky_horizon_color = Color(0.72, 0.78, 0.84)
    sky_mat.ground_horizon_color = Color(0.45, 0.42, 0.38)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy = 0.85
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.fog_enabled = true
    env.fog_density = float(weather_profile.get("fog", 0.0015))
    world_env.environment = env
    add_child(world_env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48.0, -35.0, 0.0)
    sun.light_energy = float(weather_profile.get("sun_energy", 1.15))
    sun.shadow_enabled = true
    add_child(sun)


func _build_ground() -> void:
    var body := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(500.0, 1.0, 500.0)
    shape.shape = box
    shape.position = Vector3(0.0, -0.5, 0.0)
    body.add_child(shape)

    var mesh_instance := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(500.0, 500.0)
    mesh_instance.mesh = plane
    var mat := StandardMaterial3D.new()
    var colors := {
        "arena": Color(0.30, 0.32, 0.30),
        "track": Color(0.16, 0.17, 0.18),
        "highway": Color(0.22, 0.22, 0.24),
        "sirkuit": Color(0.14, 0.15, 0.16),
        "kota": Color(0.24, 0.24, 0.26),
    }
    var ground := Color(String(weather_profile.get("ground", "#3f4640")))
    mat.albedo_color = colors.get(map_name, colors["arena"]).lerp(ground, 0.55)
    mat.roughness = 0.95
    mesh_instance.material_override = mat
    body.add_child(mesh_instance)
    add_child(body)

    if map_name == "sirkuit":
        _build_circuit()
        return
    if map_name == "kota":
        _build_city()
        return
    for i in range(-6, 7):
        var line := MeshInstance3D.new()
        var line_mesh := BoxMesh.new()
        line_mesh.size = Vector3(0.18, 0.02, 500.0)
        line.mesh = line_mesh
        var line_mat := StandardMaterial3D.new()
        line_mat.albedo_color = Color(0.85, 0.85, 0.8)
        line.material_override = line_mat
        line.position = Vector3(i * 8.0, 0.02, 0.0)
        add_child(line)


func _build_circuit() -> void:
    for radius in [22.0, 34.0]:
        var ring := MeshInstance3D.new()
        var torus := TorusMesh.new()
        torus.inner_radius = radius - 0.15
        torus.outer_radius = radius + 0.15
        ring.mesh = torus
        ring.position.y = 0.03
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(0.92, 0.92, 0.88)
        ring.material_override = mat
        add_child(ring)
    var start_line := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(8.0, 0.03, 1.2)
    start_line.mesh = box
    start_line.position = Vector3(28.0, 0.04, 0.0)
    start_line.rotation_degrees.y = 90.0
    var start_mat := StandardMaterial3D.new()
    start_mat.albedo_color = Color(0.95, 0.95, 0.95)
    start_line.material_override = start_mat
    add_child(start_line)
    spawn_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(28.0, 1.1, 0.0))


func _build_city() -> void:
    _add_road(Vector3(14.0, 0.03, 260.0), Vector3(0.0, 0.02, 0.0))
    _add_road(Vector3(260.0, 0.03, 14.0), Vector3(0.0, 0.025, 0.0))
    var dash_mat := StandardMaterial3D.new()
    dash_mat.albedo_color = Color(0.92, 0.9, 0.72)
    for i in range(-11, 12):
        if absi(i) % 2 == 0:
            _add_mark(Vector3(0.18, 0.02, 3.6), Vector3(0.0, 0.05, i * 10.0), dash_mat)
            _add_mark(Vector3(3.6, 0.02, 0.18), Vector3(i * 10.0, 0.05, 0.0), dash_mat)
    spawn_transform = Transform3D(Basis.IDENTITY, Vector3(10.0, 1.1, 10.0))
    traffic = TrafficSystem.new()
    add_child(traffic)
    var concrete := StandardMaterial3D.new()
    concrete.albedo_color = Color(0.55, 0.54, 0.50)
    concrete.roughness = 0.9
    for side in [-1.0, 1.0]:
        for i in range(5):
            if i == 2:
                continue
            for height in [8.0, 14.0, 20.0]:
                var building := StaticBody3D.new()
                building.position = Vector3(side * (26.0 + height * 0.4), height * 0.5,
                    -60.0 + i * 30.0)
                var shape := CollisionShape3D.new()
                var body_box := BoxShape3D.new()
                body_box.size = Vector3(10.0, height, 14.0)
                shape.shape = body_box
                building.add_child(shape)
                var mesh := MeshInstance3D.new()
                var mesh_box := BoxMesh.new()
                mesh_box.size = Vector3(10.0, height, 14.0)
                mesh.mesh = mesh_box
                mesh.material_override = concrete
                building.add_child(mesh)
                add_child(building)


func _add_road(size: Vector3, at: Vector3) -> void:
    var mesh_instance := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh_instance.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.10, 0.10, 0.11)
    mat.roughness = 0.98
    mesh_instance.material_override = mat
    mesh_instance.position = at
    add_child(mesh_instance)


func _add_mark(size: Vector3, at: Vector3, mat: StandardMaterial3D) -> void:
    var mesh_instance := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh_instance.mesh = box
    mesh_instance.material_override = mat
    mesh_instance.position = at
    add_child(mesh_instance)


func _build_props() -> void:
    var cone_mesh := CylinderMesh.new()
    cone_mesh.top_radius = 0.02
    cone_mesh.bottom_radius = 0.22
    cone_mesh.height = 0.7
    var cone_mat := StandardMaterial3D.new()
    cone_mat.albedo_color = Color(0.95, 0.42, 0.12)
    for i in range(12):
        var angle := TAU * float(i) / 12.0
        var body := StaticBody3D.new()
        body.position = Vector3(cos(angle) * 24.0, 0.35, sin(angle) * 24.0)
        var shape := CollisionShape3D.new()
        var cyl := CylinderShape3D.new()
        cyl.radius = 0.22
        cyl.height = 0.7
        shape.shape = cyl
        body.add_child(shape)
        var mesh_instance := MeshInstance3D.new()
        mesh_instance.mesh = cone_mesh
        mesh_instance.material_override = cone_mat
        body.add_child(mesh_instance)
        add_child(body)


func _spawn_car() -> void:
    car = Car.new()
    add_child(car)
    car.global_transform = spawn_transform
    car.apply_weather(weather)
    var vehicle_id := GameState.selected_vehicle
    var vehicle: Dictionary = PartDB.vehicle(vehicle_id)
    if vehicle.is_empty():
        vehicle = PartDB.vehicle("sedan_template")
    var engine_id := String(vehicle.get("engine_id", "k20a"))
    var engine_data: Dictionary = PartDB.engines.get(engine_id, {})
    var job := CareerSystem.active_job(GameState.progress)
    car.load_kg = float(job.get("cargo_kg", 0.0))
    car.load_z = float(job.get("cargo_z", 0.8))
    car.setup(vehicle, engine_data, blueprint)
    car.ambient_c = ambient_c
    car.state_changed.connect(_on_car_state)


var last_state: Dictionary = {}


func _on_car_state(state: Dictionary) -> void:
    last_state = state


func reset_car() -> void:
    if car != null:
        car.reset_to(spawn_transform)
