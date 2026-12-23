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
var map_features := 0
var map_feature_kind := ""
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
    var map_sky := Color(String(MapSystem.profile(map_name).get("sky", "#476f9f")))
    sky_mat.sky_top_color = Color(String(weather_profile.get("sky_top", "#476f9f"))).lerp(map_sky, 0.35)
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
    var base := colors.get(map_name, MapSystem.ground_color(map_name))
    var custom_map := not colors.has(map_name)
    mat.albedo_color = base.lerp(ground, 0.25 if custom_map else 0.55)
    mat.roughness = 0.95
    var noise := FastNoiseLite.new()
    noise.frequency = 0.09
    noise.fractal_octaves = 3
    var texture := NoiseTexture2D.new()
    texture.width = 128
    texture.height = 128
    texture.seamless = true
    texture.noise = noise
    var ramp := Gradient.new()
    ramp.set_color(0, Color(0.88, 0.88, 0.88))
    ramp.set_color(1, Color(1.0, 1.0, 1.0))
    texture.color_ramp = ramp
    mat.albedo_texture = texture
    mat.uv1_scale = Vector3(25.0, 25.0, 1.0)
    mesh_instance.material_override = mat
    body.add_child(mesh_instance)
    add_child(body)

    if map_name == "sirkuit":
        _build_circuit()
        return
    if map_name == "kota":
        _build_city()
        return
    match map_name:
        "bengkel":
            _build_workshop()
            return
        "gurun":
            _build_desert()
            return
        "tropis":
            _build_tropical()
            return
        "salju":
            _build_snow_forest()
            return
        "gunung":
            _build_mountains()
            return
        "bebatuan":
            _build_rocks_and_mud()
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


func _build_workshop() -> void:
    map_feature_kind = "bengkel"
    spawn_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.1, 7.0))
    _static_box(Vector3(22.0, 4.0, 0.4), Vector3(0.0, 2.0, -9.0), Color(0.42, 0.44, 0.46))
    _static_box(Vector3(0.4, 4.0, 18.0), Vector3(-11.0, 2.0, 0.0), Color(0.38, 0.40, 0.42))
    _static_box(Vector3(0.4, 4.0, 18.0), Vector3(11.0, 2.0, 0.0), Color(0.38, 0.40, 0.42))
    _static_box(Vector3(6.0, 1.1, 1.2), Vector3(-4.0, 0.55, -6.5), Color(0.38, 0.24, 0.14))
    _static_box(Vector3(4.4, 0.3, 7.0), Vector3(0.0, 0.15, 0.0), Color(0.85, 0.65, 0.12))
    _static_box(Vector3(1.4, 1.8, 1.4), Vector3(8.0, 0.9, -7.0), Color(0.55, 0.12, 0.10))
    _static_box(Vector3(2.8, 0.8, 2.8), Vector3(-8.0, 0.4, 5.5), Color(0.08, 0.08, 0.09))
    var tire_mesh := CylinderMesh.new()
    tire_mesh.top_radius = 0.42
    tire_mesh.bottom_radius = 0.42
    tire_mesh.height = 0.3
    var tire_mat := _mat(Color(0.06, 0.06, 0.06))
    for i in range(4):
        var tire := MeshInstance3D.new()
        tire.mesh = tire_mesh
        tire.material_override = tire_mat
        tire.rotation_degrees.z = 90.0
        tire.position = Vector3(8.0, 0.42, 4.0 + i * 0.45)
        add_child(tire)
    _static_box(Vector3(3.0, 1.6, 0.5), Vector3(4.0, 0.8, -6.5), Color(0.25, 0.28, 0.32))


func _build_desert() -> void:
    map_feature_kind = "gurun"
    spawn_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.1, 8.0))
    _add_dune(Vector3(-48.0, 0.0, -38.0), 16.0)
    _add_dune(Vector3(52.0, 0.0, -24.0), 20.0)
    _add_dune(Vector3(-34.0, 0.0, 46.0), 13.0)
    _add_dune(Vector3(40.0, 0.0, 55.0), 17.0)
    for i in range(8):
        var angle := TAU * float(i) / 8.0
        _add_cactus(Vector3(cos(angle) * (24.0 + i * 2.0), 0.0,
            sin(angle) * (26.0 + i * 2.0)))
    for i in range(10):
        var angle := TAU * float(i) / 10.0
        _add_rock(Vector3(cos(angle) * (18.0 + i * 4.0), 0.0,
            sin(angle) * (20.0 + i * 3.0)), 0.9 + float(i % 3) * 0.5)


func _build_tropical() -> void:
    map_feature_kind = "tropis"
    spawn_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.1, 8.0))
    var rng := RandomNumberGenerator.new()
    rng.seed = 4021
    for i in range(30):
        var angle := rng.randf() * TAU
        var radius := 13.0 + rng.randf() * 52.0
        _add_tree(Vector3(cos(angle) * radius, 0.0, sin(angle) * radius),
            6.0 + rng.randf() * 5.0, false)
    for i in range(10):
        var angle := TAU * float(i) / 10.0
        _add_rock(Vector3(cos(angle) * (17.0 + i * 2.5), 0.0,
            sin(angle) * (18.0 + i * 2.0)), 0.6 + float(i % 2) * 0.4)


func _build_snow_forest() -> void:
    map_feature_kind = "salju"
    spawn_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.1, 8.0))
    var rng := RandomNumberGenerator.new()
    rng.seed = 1187
    for i in range(24):
        var angle := rng.randf() * TAU
        var radius := 14.0 + rng.randf() * 50.0
        _add_tree(Vector3(cos(angle) * radius, 0.0, sin(angle) * radius),
            5.0 + rng.randf() * 4.0, true)
    for i in range(8):
        var angle := TAU * float(i) / 8.0
        _add_rock(Vector3(cos(angle) * (20.0 + i * 3.0), 0.0,
            sin(angle) * (19.0 + i * 2.0)), 0.8 + float(i % 3) * 0.3)


func _build_mountains() -> void:
    map_feature_kind = "gunung"
    spawn_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.1, 11.0))
    _add_mountain(Vector3(-54.0, 0.0, -50.0), 20.0, 34.0)
    _add_mountain(Vector3(48.0, 0.0, -64.0), 24.0, 42.0)
    _add_mountain(Vector3(58.0, 0.0, 34.0), 18.0, 30.0)
    _add_mountain(Vector3(-48.0, 0.0, 42.0), 16.0, 28.0)
    _add_rock(Vector3(-20.0, 0.0, 18.0), 1.4)
    _add_rock(Vector3(23.0, 0.0, 14.0), 1.1)
    for i in range(12):
        _add_rock(Vector3(-65.0 + float(i) * 11.0, 0.0, -16.0), 0.5 + float(i % 3) * 0.2)


func _build_rocks_and_mud() -> void:
    map_feature_kind = "bebatuan"
    spawn_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.1, 9.0))
    var rng := RandomNumberGenerator.new()
    rng.seed = 7301
    for i in range(22):
        var angle := rng.randf() * TAU
        var radius := 14.0 + rng.randf() * 48.0
        _add_rock(Vector3(cos(angle) * radius, 0.0, sin(angle) * radius),
            0.7 + rng.randf() * 1.8)
    for i in range(8):
        var angle := TAU * float(i) / 8.0
        _add_mud(Vector3(cos(angle) * (18.0 + i * 3.0), 0.0,
            sin(angle) * (19.0 + i * 2.5)), 3.0 + float(i % 3))


func _static_box(size: Vector3, at: Vector3, color: Color) -> void:
    var body := StaticBody3D.new()
    body.position = at
    body.collision_layer = 1
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    shape.shape = box
    body.add_child(shape)
    var mesh := MeshInstance3D.new()
    var mesh_box := BoxMesh.new()
    mesh_box.size = size
    mesh.mesh = mesh_box
    mesh.material_override = _mat(color)
    body.add_child(mesh)
    add_child(body)
    map_features += 1


func _add_tree(at: Vector3, height: float, pine: bool) -> void:
    var body := StaticBody3D.new()
    body.position = at
    body.collision_layer = 1
    var shape := CollisionShape3D.new()
    var trunk_shape := CylinderShape3D.new()
    trunk_shape.radius = 0.32
    trunk_shape.height = height * 0.65
    shape.shape = trunk_shape
    shape.position.y = height * 0.325
    body.add_child(shape)
    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.22
    trunk_mesh.bottom_radius = 0.36
    trunk_mesh.height = height * 0.7
    trunk.mesh = trunk_mesh
    trunk.position.y = height * 0.35
    trunk.material_override = _mat(Color(0.30, 0.19, 0.12))
    body.add_child(trunk)
    var leaf_color := Color(0.16, 0.34, 0.18) if not pine else Color(0.16, 0.28, 0.22)
    if pine:
        for i in range(3):
            var cone := MeshInstance3D.new()
            var cone_mesh := CylinderMesh.new()
            cone_mesh.top_radius = 0.0
            cone_mesh.bottom_radius = 2.6 - float(i) * 0.55
            cone_mesh.height = 3.2
            cone.mesh = cone_mesh
            cone.position.y = height * 0.55 + float(i) * 1.8
            cone.material_override = _mat(leaf_color)
            body.add_child(cone)
    else:
        var crown := MeshInstance3D.new()
        var crown_mesh := SphereMesh.new()
        crown_mesh.radius = 2.6
        crown_mesh.height = 3.6
        crown.mesh = crown_mesh
        crown.position.y = height * 0.82
        crown.material_override = _mat(leaf_color)
        body.add_child(crown)
    add_child(body)
    map_features += 1


func _add_cactus(at: Vector3) -> void:
    var body := StaticBody3D.new()
    body.position = at
    body.collision_layer = 1
    var shape := CollisionShape3D.new()
    var cyl := CylinderShape3D.new()
    cyl.radius = 0.55
    cyl.height = 3.4
    shape.shape = cyl
    shape.position.y = 1.7
    body.add_child(shape)
    var mesh := MeshInstance3D.new()
    var mesh_cyl := CylinderMesh.new()
    mesh_cyl.top_radius = 0.35
    mesh_cyl.bottom_radius = 0.55
    mesh_cyl.height = 3.4
    mesh.mesh = mesh_cyl
    mesh.position.y = 1.7
    mesh.material_override = _mat(Color(0.24, 0.40, 0.19))
    body.add_child(mesh)
    for side in [-1.0, 1.0]:
        var arm := MeshInstance3D.new()
        var arm_mesh := CylinderMesh.new()
        arm_mesh.top_radius = 0.28
        arm_mesh.bottom_radius = 0.32
        arm_mesh.height = 1.2
        arm.mesh = arm_mesh
        arm.rotation_degrees.z = 65.0 * side
        arm.position = Vector3(0.55 * side, 2.1, 0.0)
        arm.material_override = _mat(Color(0.24, 0.40, 0.19))
        body.add_child(arm)
    add_child(body)
    map_features += 1


func _add_rock(at: Vector3, size: float) -> void:
    var body := StaticBody3D.new()
    body.position = at
    body.collision_layer = 1
    var shape := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = size
    shape.shape = sphere
    shape.position.y = size * 0.7
    body.add_child(shape)
    var mesh := MeshInstance3D.new()
    var mesh_sphere := SphereMesh.new()
    mesh_sphere.radius = size
    mesh_sphere.height = size * 1.7
    mesh.mesh = mesh_sphere
    mesh.position.y = size * 0.7
    mesh.scale = Vector3(1.0, 0.85, 1.25)
    mesh.material_override = _mat(Color(0.35, 0.35, 0.33))
    body.add_child(mesh)
    add_child(body)
    map_features += 1


func _add_dune(at: Vector3, radius: float) -> void:
    var body := StaticBody3D.new()
    body.position = at
    body.collision_layer = 1
    var shape := CollisionShape3D.new()
    var cyl := CylinderShape3D.new()
    cyl.radius = radius
    cyl.height = radius * 0.56
    shape.shape = cyl
    shape.position.y = radius * 0.28
    body.add_child(shape)
    var mesh := MeshInstance3D.new()
    var mesh_sphere := SphereMesh.new()
    mesh_sphere.radius = radius
    mesh_sphere.height = radius * 2.0
    mesh.mesh = mesh_sphere
    mesh.scale = Vector3(1.0, 0.28, 1.0)
    mesh.material_override = _mat(Color(0.80, 0.62, 0.35))
    body.add_child(mesh)
    add_child(body)
    map_features += 1


func _add_mountain(at: Vector3, radius: float, height: float) -> void:
    var body := StaticBody3D.new()
    body.position = at
    body.collision_layer = 1
    var shape := CollisionShape3D.new()
    var cyl := CylinderShape3D.new()
    cyl.radius = radius * 0.82
    cyl.height = height
    shape.shape = cyl
    shape.position.y = height * 0.5
    body.add_child(shape)
    var mesh := MeshInstance3D.new()
    var cone := CylinderMesh.new()
    cone.top_radius = 0.0
    cone.bottom_radius = radius
    cone.height = height
    mesh.mesh = cone
    mesh.position.y = height * 0.5
    mesh.material_override = _mat(Color(0.38, 0.42, 0.36))
    body.add_child(mesh)
    add_child(body)
    map_features += 1


func _add_mud(at: Vector3, size: float) -> void:
    var patch := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(size * 2.0, size * 2.0)
    patch.mesh = plane
    patch.position = at + Vector3(0.0, 0.04, 0.0)
    patch.material_override = _mat(Color(0.18, 0.15, 0.10))
    add_child(patch)
    map_features += 1


func _mat(color: Color) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.9
    return mat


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
    car.apply_surface(MapSystem.grip(map_name))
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
