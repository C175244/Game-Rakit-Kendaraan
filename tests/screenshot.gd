extends Node

## Renders the main screens and saves screenshots for visual QA.

func _ready() -> void:
    GameState.save_enabled = false
    await get_tree().process_frame
    var menu := MainMenu.new()
    get_tree().root.add_child(menu)
    await _settle()
    _save("res://build/shot_menu.png")
    var tutorial := TutorialOverlay.new()
    tutorial.pause_game = false
    get_tree().root.add_child(tutorial)
    await _settle()
    _save("res://build/shot_tutorial.png")
    tutorial.queue_free()
    var help := HelpPanel.new()
    help.pause_game = false
    get_tree().root.add_child(help)
    await _settle()
    _save("res://build/shot_help.png")
    help.queue_free()
    var settings := SettingsPanel.new()
    get_tree().root.add_child(settings)
    await _settle()
    _save("res://build/shot_settings.png")
    settings.queue_free()
    var warning := StartWarningPanel.new()
    warning.pause_game = false
    warning.risks = [
        {"title": "Oli aus", "detail": "Sisa oli 12%.", "advice": "Ganti oli di Servis.", "fatal": false},
        {"title": "Mesin panas", "detail": "Coolant 112 C.", "advice": "Biarkan dingin dan periksa radiator.", "fatal": false},
        {"title": "Sambungan longgar", "detail": "2 part longgar, 1 las buruk.", "advice": "Kencangkan baut dan ulangi las.", "fatal": false},
        {"title": "Klep mengambang", "detail": "Klep bisa menabrak piston di RPM tinggi.", "advice": "Pakai pegas lebih kaku atau turunkan redline.", "fatal": false},
    ]
    get_tree().root.add_child(warning)
    await _settle()
    _save("res://build/shot_start_warning.png")
    warning.queue_free()
    menu.queue_free()
    var saved_progress: Dictionary = GameState.progress.duplicate(true)
    GameState.progress = {"money": 3500, "jobs_done": 0, "unlocked": [],
        "completed": [], "garage_level": 1, "rep": 0, "active": {}}
    var career := CareerPanel.new()
    get_tree().root.add_child(career)
    await _settle()
    _save("res://build/shot_career.png")
    career.queue_free()
    GameState.progress["maintenance"] = {"oil_life": 0.18, "brake_wear": 0.86,
        "tire_wear": 0.64, "distance_km": 2240.0,
        "body_damage": 0.45, "glass_damage": 0.7, "chassis_damage": 0.2, "crashes": 3,
        "punctured": true, "fuel_leak": true,
        "engine_damage": 0.65, "short_circuit": true, "on_fire": false}
    var service := ServicePanel.new()
    get_tree().root.add_child(service)
    await _settle()
    _save("res://build/shot_service.png")
    service._scroll.scroll_vertical = 500
    await _settle()
    _save("res://build/shot_service_bottom.png")
    service.queue_free()
    var legal := LegalPanel.new()
    get_tree().root.add_child(legal)
    await _settle()
    _save("res://build/shot_legal.png")
    legal.queue_free()
    GameState.progress["maintenance"] = {"oil_life": 1.0, "brake_wear": 0.0,
        "tire_wear": 0.0, "distance_km": 0.0, "body_damage": 0.0,
        "glass_damage": 0.0, "chassis_damage": 0.0, "crashes": 0}
    CareerSystem.accept(GameState.progress, "sayur")
    var arena := Arena.new()
    get_tree().root.add_child(arena)
    await _settle()
    arena.car.set_inputs(0.0, 0.0, 0.0, false, 0.0)
    await _settle()
    _save("res://build/shot_arena.png")
    var hud := Hud.new()
    hud.setup(arena.car, arena)
    get_tree().root.add_child(hud)
    var controls := TouchControls.new()
    controls.car = arena.car
    controls.camera_rig = arena.camera_rig
    get_tree().root.add_child(controls)
    await _settle()
    _save("res://build/shot_hud.png")
    arena.car.toggle_lights()
    arena.car.toggle_left_signal()
    arena.car.set_inputs(0.0, 1.0, 0.0, false, 0.0)
    arena.car._update_lights(0.0)
    await _settle()
    _save("res://build/shot_lights.png")
    arena.car.toggle_left_signal()
    arena.car.toggle_lights()
    arena.car.set_inputs(0.0, 0.0, 0.0, false, 0.0)
    await _settle()
    _save("res://build/shot_mission.png")
    arena.car.body_damage = 0.55
    arena.car.glass_damage = 0.55
    arena.car._apply_damage_visuals()
    await _settle()
    _save("res://build/shot_crash.png")

    arena.queue_free()
    hud.queue_free()
    controls.queue_free()
    GameState.progress = saved_progress
    var editor := EngineEditor.new()
    get_tree().root.add_child(editor)
    await _settle()
    _save("res://build/shot_engine_lab.png")
    var options_scroll := editor.find_child("OptionsScroll", true, false) as ScrollContainer
    if options_scroll != null:
        editor._load_template("tpl_v8_sc")
        options_scroll.scroll_vertical = 2200
        await _settle()
        _save("res://build/shot_engine_options.png")
    editor.queue_free()
    await get_tree().process_frame
    var test_lab := TestLab.new()
    get_tree().root.add_child(test_lab)
    await _settle()
    _save("res://build/shot_test_lab.png")
    test_lab.queue_free()
    await get_tree().process_frame

    GameState.blueprint = {}
    var build := BuildMode.new()
    get_tree().root.add_child(build)
    await _settle()
    build.add_part("chassis_ladder", Vector3(0.0, 0.0, 0.0))
    build.add_part("body_panel", Vector3(0.0, 0.0, 1.4))
    build.add_part("seat", Vector3(-0.35, 0.0, 0.2))
    build.add_part("seat", Vector3(0.35, 0.0, 0.2))
    build.add_part("fuel_tank", Vector3(0.0, 0.0, 2.4))
    build.add_part("roll_cage", Vector3(0.0, 0.0, 0.4))
    build.add_part("body_pipe", Vector3(0.0, 0.0, -1.2))
    build.select_part(2)
    await _settle()
    _save("res://build/shot_build.png")
    var fluid_scroll := build.find_child("PropertiesScroll", true, false) as ScrollContainer
    if fluid_scroll != null:
        build.set_fluid("brake", {"diameter_mm": 4.0, "length_m": 7.0, "leak": true})
        build._fluid_option.select(3)
        build._sync_fluid_ui()
        fluid_scroll.scroll_vertical = 99999
        await _settle()
        _save("res://build/shot_fluids.png")
        build.set_ev_config({"cells_series": 120, "cells_parallel": 8, "cell_ah": 100,
            "inverter_max_kw": 300, "charger_kw": 150, "hybrid": true,
            "bms": true, "cooling": true, "regen": true})
        fluid_scroll.scroll_vertical = 99999
        await _settle()
        _save("res://build/shot_ev.png")
        build._auto_camper()
        fluid_scroll.scroll_vertical = 99999
        await _settle()
        _save("res://build/shot_interior.png")
    var props_scroll := build._props.get_parent() as ScrollContainer
    if props_scroll != null:
        props_scroll.scroll_vertical = 1000
        await _settle()
        _save("res://build/shot_build_electrical.png")
        props_scroll.scroll_vertical = 0
    build.livery_id = "rally"
    build._sticker_option.select(0)
    build._add_sticker()
    build._sticker_option.select(1)
    build._add_sticker()
    build._sync_livery_ui()
    if props_scroll != null:
        props_scroll.scroll_vertical = 0
    await _settle()
    _save("res://build/shot_livery_panel.png")
    if props_scroll != null:
        props_scroll.scroll_vertical = 760
        await _settle()
        _save("res://build/shot_suspension_geometry.png")
    build.add_material("steel_mild", 5000.0)
    var shape_index := build.add_custom_part(ShapeSystem.default_shape())
    if shape_index >= 0:
        build.parts[shape_index]["pos"] = [1.4, 0.0, 1.2]
        build.select_part(shape_index)
        build._shape_working["mode"] = "curve"
        build._shape_working["width_m"] = 0.9
        build._shape_working["height_m"] = 0.5
        build._shape_working["depth_m"] = 0.8
        build._shape_working["curve"] = 1.0
        build._shape_working["segments"] = 16
        build._apply_shape()
        if props_scroll != null:
            props_scroll.scroll_vertical = 1250
        await _settle()
        _save("res://build/shot_freeform.png")
        if props_scroll != null:
            props_scroll.scroll_vertical = 0
    build.select_part(6)
    build._open_fabrication()
    await _settle()
    build._fabrication._select_mode("drill")
    await _settle()
    _save("res://build/shot_fabrication.png")

    var blueprint := build.blueprint()
    build.queue_free()
    await get_tree().process_frame
    GameState.progress["money"] = 3500
    var shop := BuildMode.new()
    shop.economy_mode = true
    get_tree().root.add_child(shop)
    await _settle()
    shop.add_part("chassis_ladder", Vector3(0.0, 0.0, 0.0))
    shop.add_part("seat", Vector3(-0.35, 0.0, 0.2))
    shop.add_part("roll_cage", Vector3(0.0, 0.0, 0.4))
    shop.select_part(2)
    await _settle()
    _save("res://build/shot_build_economy.png")
    shop.queue_free()
    await get_tree().process_frame
    await get_tree().process_frame
    var built_car := Arena.new()
    built_car.blueprint = blueprint
    get_tree().root.add_child(built_car)
    await _settle()
    built_car.car.set_inputs(0.0, 0.0, 0.0, false, 0.0)
    built_car.camera_rig.mode = 2
    built_car.camera_rig.drone_yaw = 2.5
    built_car.camera_rig.drone_pitch = 0.35
    built_car.camera_rig.drone_distance = 9.0
    built_car.camera_rig.drone_yaw = 2.2
    built_car.camera_rig.drone_pitch = 0.25
    built_car.camera_rig.drone_distance = 7.0
    await _settle()
    _save("res://build/shot_livery.png")
    built_car.camera_rig.drone_yaw = 2.5
    built_car.camera_rig.drone_pitch = 0.35
    built_car.camera_rig.drone_distance = 9.0
    await _settle()
    _save("res://build/shot_build_drive.png")
    built_car.queue_free()
    await get_tree().process_frame
    var damaged := Arena.new()
    get_tree().root.add_child(damaged)
    await _settle()
    damaged.car.body_damage = 0.55
    damaged.car.glass_damage = 0.75
    damaged.car.chassis_damage = 0.3
    damaged.car._apply_damage_visuals()
    damaged.car.set_inputs(0.0, 0.0, 0.0, false, 0.0)
    damaged.camera_rig.mode = 1
    damaged.camera_rig.distance = 6.0
    damaged.camera_rig.height = 2.2
    await _settle()
    _save("res://build/shot_damage.png")
    damaged.car.on_fire = true
    damaged.car.fire_timer = 8.0
    damaged.car._update_engine_health(0.0)
    await _settle()
    _save("res://build/shot_fire.png")
    damaged.car.on_fire = false
    damaged.car.fire_timer = 0.0
    damaged.car.puncture_tire()
    damaged.car._apply_damage_visuals()
    damaged.camera_rig.mode = 1
    damaged.camera_rig.distance = 5.2
    damaged.camera_rig.height = 1.6
    await _settle()
    _save("res://build/shot_spare.png")
    damaged.car.short_circuit = true
    damaged.car.wiring_damaged = true
    damaged.car._apply_wiring_damage()
    var damaged_hud := Hud.new()
    damaged_hud.setup(damaged.car)
    get_tree().root.add_child(damaged_hud)
    damaged_hud._on_state(damaged.car.state())
    await _settle()
    _save("res://build/shot_wiring.png")
    damaged_hud.queue_free()
    damaged.queue_free()
    GameState.blueprint = {}
    GameState.selected_vehicle = "bus_template"
    var bus := Arena.new()
    get_tree().root.add_child(bus)
    await _settle()
    bus.car.set_inputs(0.0, 0.0, 0.0, false, 0.0)
    var bus_hud := Hud.new()
    bus_hud.setup(bus.car)
    get_tree().root.add_child(bus_hud)
    await _settle()
    _save("res://build/shot_bus_hud.png")
    bus.queue_free()
    bus_hud.queue_free()
    await get_tree().process_frame
    GameState.selected_vehicle = "van_template"
    var van := Arena.new()
    get_tree().root.add_child(van)
    await _settle()
    van.car.set_inputs(0.0, 0.0, 0.0, false, 0.0)
    van.camera_rig.mode = 2
    van.camera_rig.drone_yaw = 2.3
    van.camera_rig.drone_pitch = 0.3
    van.camera_rig.drone_distance = 8.0
    await _settle()
    _save("res://build/shot_van.png")
    van.queue_free()
    await get_tree().process_frame
    GameState.selected_vehicle = "sedan_template"
    var circuit := Arena.new()
    circuit.map_name = "sirkuit"
    get_tree().root.add_child(circuit)
    await _settle()
    circuit.car.set_inputs(0.0, 0.0, 0.0, false, 0.0)
    circuit.camera_rig.mode = 2
    circuit.camera_rig.drone_yaw = 0.8
    circuit.camera_rig.drone_pitch = 0.45
    circuit.camera_rig.drone_distance = 40.0
    await _settle()
    _save("res://build/shot_map_sirkuit.png")
    circuit.lap_timer.lap_count = 2
    circuit.lap_timer.last_lap_s = 77.8
    circuit.lap_timer.best_lap_s = 75.2
    circuit.lap_timer.lap_time_s = 12.3
    circuit.lap_message = GameState.t("lap") + " 2: 01:17.8"
    var circuit_hud := Hud.new()
    circuit_hud.setup(circuit.car, circuit)
    get_tree().root.add_child(circuit_hud)
    await _settle()
    _save("res://build/shot_lap.png")
    circuit_hud.queue_free()
    circuit.queue_free()
    await get_tree().process_frame
    var city := Arena.new()
    city.map_name = "kota"
    get_tree().root.add_child(city)
    await _settle()
    city.car.set_inputs(0.0, 0.0, 0.0, false, 0.0)
    city.camera_rig.mode = 2
    city.camera_rig.drone_yaw = 0.5
    city.camera_rig.drone_pitch = 0.5
    city.camera_rig.drone_distance = 30.0
    await _settle()
    _save("res://build/shot_map_kota.png")
    city.queue_free()
    await get_tree().process_frame
    for map_name in ["bengkel", "gurun", "tropis", "salju", "gunung", "bebatuan"]:
        var terrain := Arena.new()
        terrain.map_name = map_name
        get_tree().root.add_child(terrain)
        await _settle()
        terrain.car.set_inputs(0.0, 0.0, 0.0, false, 0.0)
        terrain.camera_rig.mode = 2
        terrain.camera_rig.drone_yaw = 0.7
        terrain.camera_rig.drone_pitch = 0.42
        terrain.camera_rig.drone_distance = 20.0 if map_name == "bengkel" else 34.0
        await _settle()
        _save("res://build/shot_map_%s.png" % map_name)
        terrain.queue_free()
        await get_tree().process_frame
    var snow := Arena.new()
    snow.map_name = "kota"
    snow.weather = "snow"
    get_tree().root.add_child(snow)
    await _settle()
    snow.car.set_inputs(0.0, 0.0, 0.0, false, 0.0)
    snow.camera_rig.mode = 2
    snow.camera_rig.drone_yaw = 0.5
    snow.camera_rig.drone_pitch = 0.5
    snow.camera_rig.drone_distance = 30.0
    var snow_hud := Hud.new()
    snow_hud.setup(snow.car, snow)
    get_tree().root.add_child(snow_hud)
    await _settle()
    _save("res://build/shot_weather.png")
    snow.queue_free()
    snow_hud.queue_free()
    GameState.selected_vehicle = "sedan_template"
    get_tree().quit()


func _settle() -> void:
    for i in range(20):
        await get_tree().process_frame
    await RenderingServer.frame_post_draw


func _save(path: String) -> void:
    var image := get_tree().root.get_texture().get_image()
    var error := image.save_png(path)
    print("screenshot ", path, " ", image.get_size(), " error=", error)
