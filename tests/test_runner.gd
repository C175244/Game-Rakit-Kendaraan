extends Node

## Headless test runner. Run with:
##   godot --headless --path . tests/test_scene.tscn
## Exit code 0 means every test passed.

var passed := 0
var failed := 0
var failures: Array[String] = []


func _ready() -> void:
    GameState.save_enabled = false
    print("=== Rakit Kendaraan test suite ===")
    _test_data_integrity()
    _test_geometry()
    _test_reference_engines()
    _test_brake_torque_curve()
    _test_bsfc_and_heat()
    _test_drivetrain()
    _test_vehicle_performance()
    _test_example_bore_loads()
    _test_example_valve_float()
    _test_example_cooling()
    _test_knock()
    _test_rounded_box()
    _test_crank_cycle()
    _test_realtime_knock_and_wiring()
    _test_extremes()
    _test_save_load()
    _test_build_physics()
    _test_fuel_clutch_tires()
    _test_electrical()
    _test_handling_systems()
    _test_bolts_and_torque()
    _test_maintenance()
    await _test_help()
    _test_electrical_paint_accessories()
    _test_engine_build_options()
    _test_engine_management()
    _test_fluids()
    _test_ev_hybrid()
    _test_interior_camper()
    _test_livery_stickers()
    _test_suspension_geometry()
    _test_freeform_shapes()
    _test_differential_multi_axle_suspension()
    _test_connections()
    _test_weather()
    _test_emissions_and_legal()
    _test_lap_timer()
    _test_city_traffic()
    _test_terrain_maps()
    _test_aero_bench()
    _test_lights_wipers_depth()
    _test_lubrication_load_transfer()
    _test_wear_fatigue_rust_leaks()
    _test_wire_heat_connections()
    _test_tire_pacejka_schedule()
    await _test_network()
    _test_performance_guard()
    _test_touch_targets()
    await _test_career()
    await _test_maps()
    await _test_build_integration()
    await _test_fabrication()
    await _test_integration_drive()
    print("")
    print("=== %d passed, %d failed ===" % [passed, failed])
    for failure in failures:
        print("FAILED: " + failure)
    get_tree().quit(1 if failed > 0 else 0)


func check(condition: bool, message: String) -> void:
    if condition:
        passed += 1
    else:
        failed += 1
        failures.append(message)
        push_error("FAIL: " + message)


func check_near(value: float, expected: float, tolerance: float, message: String) -> void:
    var ok := is_finite(value) and absf(value - expected) <= tolerance
    check(ok, "%s (got %.3f, expected %.3f +/- %.3f)" % [message, value, expected, tolerance])


func check_relative(value: float, expected: float, max_error: float, message: String) -> void:
    var error := absf(value - expected) / maxf(0.001, absf(expected))
    check(is_finite(value) and error <= max_error,
        "%s (got %.2f, expected %.2f, error %.1f%%)" % [message, value, expected, error * 100.0])


func _engine(id: String) -> EngineModel:
    return PartDB.engine_model(id)


func _test_data_integrity() -> void:
    print("-- data integrity")
    check(PartDB.load_errors.is_empty(), "part database has no load errors: " + str(PartDB.load_errors))
    check(PartDB.engines.size() >= 15, "at least 15 engines available (%d)" % PartDB.engines.size())
    check(PartDB.vehicles.size() >= 6, "at least 6 vehicles available (%d)" % PartDB.vehicles.size())
    for id in PartDB.engine_ids():
        var spec: Dictionary = PartDB.engines[id]
        for key in ["bore_mm", "stroke_mm", "cylinders", "compression_ratio", "redline_rpm",
                "cam_duration_deg", "valve_lift_mm", "intake_runner_m", "valve_train", "cooling"]:
            check(spec.has(key), "engine %s has key %s" % [id, key])
        var curve: Array = spec.get("boost_curve", [])
        var last_rpm := 0.0
        for point in curve:
            check(float(point[0]) > last_rpm, "engine %s boost curve is ascending" % id)
            last_rpm = float(point[0])
    for id in PartDB.vehicle_ids():
        var vehicle: Dictionary = PartDB.vehicles[id]
        check(PartDB.engines.has(String(vehicle.get("engine_id", ""))),
            "vehicle %s references a known engine" % id)
        check(not vehicle.get("gearbox", {}).get("ratios", []).is_empty(),
            "vehicle %s has gear ratios" % id)


func _test_geometry() -> void:
    print("-- geometry")
    var k20a := _engine("k20a")
    check_near(k20a.displacement(), 1.997e-3, 0.02e-3, "K20A displacement")
    check_near(k20a.bore(), 0.086, 1e-6, "K20A bore")
    check_near(k20a.compression_ratio(), 11.5, 1e-6, "K20A compression ratio")
    var v8 := _engine("coyote_50")
    check_near(v8.displacement(), 4.952e-3, 0.03e-3, "Coyote displacement")
    check(k20a.volumetric_efficiency(k20a.ve_peak_rpm()) > 0.9, "VE near peak is above 0.9")
    check(k20a.volumetric_efficiency(k20a.redline_rpm() * 1.5) <
        k20a.volumetric_efficiency(k20a.ve_peak_rpm()), "VE falls beyond the tuned rpm")


func _test_reference_engines() -> void:
    print("-- reference engines (max 15% peak error)")
    var validation := ["s54b32", "2jz_gte", "ej257", "2kd_ftv", "coyote_50"]
    for id in validation:
        var engine := _engine(id)
        var ref: Dictionary = engine.spec.get("reference", {})
        var peak_kw := engine.peak_power()
        var peak_nm := engine.peak_torque()
        check_relative(peak_kw["kw"], float(ref.get("peak_power_kw", 1.0)), 0.15,
            "%s peak power" % id)
        check_relative(peak_nm["nm"], float(ref.get("peak_torque_nm", 1.0)), 0.15,
            "%s peak torque" % id)
    var training := ["k20a", "1nz_fe", "ea888_18tsi", "cummins_6bt", "yzf_r6"]
    for id in training:
        var engine := _engine(id)
        var ref: Dictionary = engine.spec.get("reference", {})
        check_relative(engine.peak_power()["kw"], float(ref.get("peak_power_kw", 1.0)), 0.15,
            "%s peak power" % id)
        check_relative(engine.peak_torque()["nm"], float(ref.get("peak_torque_nm", 1.0)), 0.15,
            "%s peak torque" % id)


func _test_brake_torque_curve() -> void:
    print("-- torque curve shape")
    var engine := _engine("k20a")
    var low := engine.brake_torque_nm(1500.0)
    var mid := engine.brake_torque_nm(4000.0)
    var peak: float = engine.peak_torque()["nm"]
    check(low > 0.0 and low < peak, "torque rises from idle to peak")
    check(mid > low, "torque at 4000 rpm is higher than at 1500 rpm")
    check(engine.brake_power_kw(engine.redline_rpm()) < engine.peak_power()["kw"],
        "power falls before the rev limit")
    check(engine.brake_torque_nm(engine.idle_rpm(), 0.0) < engine.brake_torque_nm(engine.idle_rpm()),
        "closed throttle reduces torque")


func _test_bsfc_and_heat() -> void:
    print("-- fuel and heat")
    var engine := _engine("k20a")
    var bsfc := engine.bsfc_g_kwh(3000.0)
    check(bsfc > 200.0 and bsfc < 600.0, "BSFC is in a realistic range (%.0f g/kWh)" % bsfc)
    var heat := engine.heat_to_coolant_w(engine.peak_power()["rpm"], 1.0)
    check(heat > 10000.0 and heat < 300000.0, "coolant heat rejection is realistic (%.0f W)" % heat)
    var diesel := _engine("cummins_6bt")
    check(diesel.exhaust_temperature_c(diesel.peak_power()["rpm"], 1.0) > 300.0,
        "exhaust temperature rises under load")


func _test_drivetrain() -> void:
    print("-- drivetrain")
    var dt := Drivetrain.new({"ratios": [3.0, 2.0, 1.0], "final_drive": 4.0, "reverse": 3.5})
    check_near(dt.total_ratio(1), 12.0, 1e-6, "first gear total ratio")
    check_near(dt.engine_rpm(1000.0, 1), 12000.0, 1e-6, "engine rpm from wheel rpm")
    check_near(dt.wheel_torque(100.0, 1), 100.0 * 12.0 * 0.92, 1e-6, "wheel torque")
    dt.gear = 1
    dt.auto_shift(5000.0, 1.0, 5000.0)
    check(dt.gear == 2, "automatic gearbox upshifts at the limiter")
    dt.gear = 3
    dt.auto_shift(1500.0, 0.2, 6000.0)
    check(dt.gear == 2, "automatic gearbox downshifts at low rpm")


func _test_vehicle_performance() -> void:
    print("-- vehicle performance")
    var engine := _engine("k20a")
    var vehicle: Dictionary = PartDB.vehicle("sedan_template")
    var summary := VehiclePerf.summary(engine, vehicle)
    check(is_finite(summary["top_speed_kmh"]), "top speed is finite")
    check(summary["top_speed_kmh"] > 150.0 and summary["top_speed_kmh"] < 300.0,
        "top speed is realistic (%.0f km/h)" % summary["top_speed_kmh"])
    check(summary["accel_0_100_s"] > 3.0 and summary["accel_0_100_s"] < 20.0,
        "0-100 km/h is realistic (%.1f s)" % summary["accel_0_100_s"])
    check(summary["braking_100_0_m"] > 30.0 and summary["braking_100_0_m"] < 90.0,
        "braking distance is realistic (%.1f m)" % summary["braking_100_0_m"])
    check_near(summary["mass_kg"], 1328.0, 30.0, "vehicle plus engine mass")


func _test_example_bore_loads() -> void:
    print("-- mandatory example: bigger bore means bigger loads")
    var base := _engine("k20a").spec.duplicate(true)
    var bigger := base.duplicate(true)
    bigger["bore_mm"] = 96.0
    var small_engine := EngineModel.new(base)
    var big_engine := EngineModel.new(bigger)
    var rpm := 5000.0
    var small_force := EngineStress.peak_gas_force_n(small_engine, rpm)
    var big_force := EngineStress.peak_gas_force_n(big_engine, rpm)
    check(big_force > small_force * 1.15, "piston force grows with bore (%.0f N -> %.0f N)"
        % [small_force, big_force])
    check(EngineStress.rod_force_n(big_engine, rpm) > EngineStress.rod_force_n(small_engine, rpm),
        "connecting rod load grows with bore")
    check(EngineStress.head_bolt_load_n(big_engine, rpm) >
        EngineStress.head_bolt_load_n(small_engine, rpm), "head bolt load grows with bore")
    check(EngineStress.rod_safety_factor(big_engine, rpm) <
        EngineStress.rod_safety_factor(small_engine, rpm), "rod safety factor drops with bore")
    var big_displacement := big_engine.displacement()
    check(big_displacement > small_engine.displacement() * 1.2, "displacement grows with bore")


func _test_example_valve_float() -> void:
    print("-- mandatory example: weak springs float valves")
    var strong := _engine("k20a")
    var strong_report := ValveTrain.report(strong)
    check(strong_report["float_rpm"] > strong.redline_rpm(),
        "stock springs do not float before the limiter")
    var weak_spec := strong.spec.duplicate(true)
    weak_spec["valve_train"] = strong.spec["valve_train"].duplicate(true)
    weak_spec["valve_train"]["spring_rate_n_mm"] = 8.0
    weak_spec["valve_train"]["installed_force_n"] = 120.0
    weak_spec["valve_train"]["piston_to_valve_clearance_mm"] = 0.6
    var weak := EngineModel.new(weak_spec)
    var weak_report := ValveTrain.report(weak)
    check(weak_report["float_rpm"] < weak.redline_rpm(), "weak springs float below the limiter")
    check(weak_report["collision_risk"], "valve float with small clearance risks piston contact")
    var stronger_spec := weak_spec.duplicate(true)
    stronger_spec["valve_train"]["spring_rate_n_mm"] = 55.0
    stronger_spec["valve_train"]["installed_force_n"] = 380.0
    var stronger := EngineModel.new(stronger_spec)
    check(not ValveTrain.report(stronger)["floats"], "stiffer springs raise the float limit")


func _test_example_cooling() -> void:
    print("-- mandatory example: big engine with a small radiator overheats")
    var engine := _engine("cummins_6bt")
    var rpm: float = engine.peak_power()["rpm"]
    var heat := engine.heat_to_coolant_w(rpm, 1.0)
    var weak_spec := engine.spec.duplicate(true)
    weak_spec["cooling"] = {"radiator_ua_w_per_k": 320.0, "coolant_mass_kg": 8.0}
    var weak_engine := EngineModel.new(weak_spec)
    var weak_thermal := ThermalModel.new(weak_engine)
    for i in range(1200):
        weak_thermal.step(0.5, heat, 8.0)
    check(weak_thermal.coolant_c > 108.0, "small radiator overheats (%.1f C)" % weak_thermal.coolant_c)

    var good_spec := engine.spec.duplicate(true)
    good_spec["cooling"] = {"radiator_ua_w_per_k": 2600.0, "coolant_mass_kg": 8.0}
    var good_engine := EngineModel.new(good_spec)
    var good_thermal := ThermalModel.new(good_engine)
    for i in range(1200):
        good_thermal.step(0.5, heat, 8.0)
    check(good_thermal.coolant_c < 105.0, "bigger radiator keeps it cool (%.1f C)" % good_thermal.coolant_c)
    check(good_thermal.coolant_c < weak_thermal.coolant_c, "better cooling lowers the temperature")


func _test_knock() -> void:
    print("-- knock")
    var low_octane_spec := _engine("k20a").spec.duplicate(true)
    low_octane_spec["compression_ratio"] = 13.5
    var engine := EngineModel.new(low_octane_spec)
    check(engine.knock_index(4000.0, 1.0, 90.0) > 0.0, "high compression on 90 RON knocks")
    check(engine.knock_index(4000.0, 1.0, 100.0) <
        engine.knock_index(4000.0, 1.0, 90.0), "higher octane reduces knock")


func _test_rounded_box() -> void:
    print("-- rounded box mesh")
    var mesh := RoundedBoxMesh.make(Vector3(2.0, 1.0, 4.0), 0.15, 4)
    var aabb := mesh.get_aabb()
    check_near(aabb.size.x, 2.0, 0.01, "rounded box keeps width")
    check_near(aabb.size.y, 1.0, 0.01, "rounded box keeps height")
    check_near(aabb.size.z, 4.0, 0.01, "rounded box keeps length")
    var flat := RoundedBoxMesh.make(Vector3(1.0, 1.0, 1.0), 0.0, 2)
    check(flat.get_surface_count() == 1, "flat rounded box builds one surface")
    check(mesh.get_surface_count() == 1, "rounded box builds one surface")


func _test_crank_cycle() -> void:
    print("-- crank-angle cycle")
    var engine := _engine("k20a")
    var samples := engine.crank_cycle_samples(3000.0, 1.0, 10.0)
    check(samples.size() == 72, "720 degree cycle has 72 samples at 10 degrees")
    var peak_angle := 0.0
    var peak_pressure := 0.0
    for sample in samples:
        if float(sample["pressure_bar"]) > peak_pressure:
            peak_pressure = float(sample["pressure_bar"])
            peak_angle = float(sample["angle_deg"])
    check(peak_angle >= 0.0 and peak_angle < 180.0, "peak pressure occurs after TDC on the power stroke")
    check(peak_pressure > engine.peak_cylinder_pressure_bar(3000.0, 1.0) * 0.6,
        "cycle peak matches the 0D peak-pressure model")
    check(float(samples[0]["volume_cc"]) < float(samples[18]["volume_cc"]),
        "cylinder volume grows during the power stroke")
    check(engine.indicated_work_j(3000.0, 1.0) > 0.0, "indicated work over 720 degrees is positive")
    check(engine.indicated_work_j(3000.0, 0.15) < engine.indicated_work_j(3000.0, 1.0),
        "part throttle does less indicated work")
    check(engine.crank_pressure_bar(3000.0, 1.0, 0.0) ==
        engine.crank_pressure_bar(3000.0, 1.0, 720.0), "cycle pressure repeats at 720 degrees")
    var ev := EngineModel.new({"fuel": "electric", "cylinders": 1, "bore_mm": 80.0,
        "stroke_mm": 80.0, "compression_ratio": 10.0})
    check_near(ev.crank_pressure_bar(3000.0, 1.0, 90.0), 0.0, 0.001,
        "electric motor has no cylinder pressure")


func _test_realtime_knock_and_wiring() -> void:
    print("-- realtime knock and wiring damage")
    var vehicle := PartDB.vehicle("sedan_template")
    var spec: Dictionary = PartDB.engines["k20a"].duplicate(true)
    spec["compression_ratio"] = 14.0
    var car := Car.new()
    car.setup(vehicle, spec, {"version": 2, "parts": []})
    car.fuel.set_octane(90.0)
    car.throttle = 1.0
    car.engine_rpm = 4200.0
    for i in range(30):
        car.update_knock(0.1)
    check(car.knock_events > 0, "sustained knock is counted in real time")
    check(car.knock_severity > 0.5, "sustained knock builds severity")
    check(car.engine_damage > 0.0, "sustained knock damages the engine")
    var calm := Car.new()
    calm.setup(vehicle, PartDB.engines["k20a"].duplicate(true), {"version": 2, "parts": []})
    calm.fuel.set_octane(100.0)
    calm.throttle = 1.0
    calm.engine_rpm = 4200.0
    for i in range(30):
        calm.update_knock(0.1)
    check(calm.knock_events == 0, "premium fuel avoids knock")
    car.free()
    calm.free()

    var crashed := Car.new()
    crashed.setup(vehicle, PartDB.engines["k20a"].duplicate(true), {"version": 2, "parts": []})
    crashed.apply_impact(45.0)
    check(crashed.short_circuit and crashed.wiring_damaged,
        "a 45 km/h impact damages the wiring harness")
    check(not crashed.electrical.relay_on("lights"),
        "damaged wiring disables the light circuit")
    check(crashed.repair_wiring(), "wiring harness can be repaired")
    check(not crashed.short_circuit and not crashed.wiring_damaged,
        "wiring repair clears the short circuit")
    check(crashed.electrical.relay_on("lights"),
        "wiring repair restores the light circuit")
    crashed.free()


func _test_extremes() -> void:
    print("-- extreme values")
    var zero := EngineModel.new({"bore_mm": 0.0, "stroke_mm": 0.0, "cylinders": 0,
        "compression_ratio": 1.0, "redline_rpm": 0.0})
    check(is_finite(zero.brake_torque_nm(1000.0)), "zero-size engine returns a finite torque")
    check(is_finite(zero.peak_power()["kw"]), "zero-size engine returns finite peak power")
    var negative := EngineModel.new({"bore_mm": -86.0, "stroke_mm": -86.0, "cylinders": -4,
        "compression_ratio": -10.0, "redline_rpm": -100.0})
    check(is_finite(negative.brake_torque_nm(3000.0)), "negative dimensions stay finite")
    var huge := EngineModel.new({"bore_mm": 1.0e6, "stroke_mm": 1.0e6, "cylinders": 1000,
        "compression_ratio": 1.0e3, "redline_rpm": 1.0e7})
    check(is_finite(huge.brake_power_kw(1.0e6)), "huge engine stays finite")
    check(not is_nan(huge.peak_torque()["nm"]), "huge engine peak torque is not NaN")
    var plain := EngineModel.new({})
    check(is_finite(plain.brake_torque_nm(3000.0)), "empty spec falls back to defaults")
    var thermal := ThermalModel.new(plain)
    thermal.step(1.0, 0.0, 0.0)
    check(is_finite(thermal.coolant_c), "thermal model handles zero heat")
    var dt := Drivetrain.new({})
    check(is_finite(dt.engine_rpm(0.0, 0)), "neutral gear does not divide by zero")
    var perf := VehiclePerf.summary(plain, {})
    check(is_finite(perf["top_speed_kmh"]), "performance summary with an empty vehicle is finite")


func _test_save_load() -> void:
    print("-- save and load")
    var path := "user://test_blueprint.json"
    var payload := {"parts": [{"type": "seat", "pos": [0, 0, 0], "mass_kg": 8.0}], "version": 1}
    check(GameState.save_blueprint(path, payload), "blueprint saved")
    var loaded := GameState.load_blueprint(path)
    check(int(loaded.get("parts", []).size()) == 1, "blueprint round trip keeps parts")
    check(GameState.save_game("user://test_save.json"), "save game written")
    check(GameState.load_game("user://test_save.json"), "save game read")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_save.json"))


func _test_fabrication() -> void:
    print("-- fabrication: stock, mark, cut, drill, bend, clamp")
    GameState.blueprint = {}
    var build := BuildMode.new()
    get_tree().root.add_child.call_deferred(build)
    await get_tree().process_frame
    await get_tree().process_frame
    var stock_before := build.stock_of("aluminium")
    var pipe := build.add_part("body_pipe", Vector3(0.0, 0.0, 0.0))
    check(pipe == 0, "tube part is placed from stock")
    check(build.stock_of("aluminium") < stock_before, "placing a part uses material stock")
    build.select_part(pipe)
    var length_before := PartPhysics.dims_of(build.parts[pipe]).x
    var cut := build.cut_selected(100.0)
    check(bool(cut.get("ok", false)), "tube can be cut")
    check_near(PartPhysics.dims_of(build.parts[pipe]).x, 1.0, 0.01, "cut sets the new length")
    check(float(cut.get("offcut_kg", 0.0)) > 0.0, "cut returns an offcut")
    check(build.stock_of("aluminium") > stock_before - 1.0, "offcut goes back to stock")
    check(PartPhysics.dims_of(build.parts[pipe]).x < length_before, "cut shortens the part")
    var drill := build.drill_selected(6.0, 2)
    check(bool(drill.get("ok", false)), "part can be drilled")
    check(int(build.parts[pipe]["fabrication"]["holes"]) == 2, "drill stores the hole count")
    check(not bool(build.drill_selected(200.0, 1).get("ok", true)), "oversized hole is rejected")
    var bend := build.bend_selected(60.0)
    check(bool(bend.get("ok", false)), "tube can be bent")
    check_near(float(build.parts[pipe]["fabrication"]["bend_deg"]), 60.0, 0.01,
        "bend stores the angle")
    var hot_bend := build.bend_selected(120.0)
    check(bool(hot_bend.get("ok", false)), "tube can be bent past 90 degrees")
    check(bool(hot_bend.get("cracked", false)), "a sharp bend can crack the tube")
    var clamp := build.toggle_clamp_selected()
    check(bool(clamp.get("clamped", false)), "part can be clamped")
    check(bool(build.selected_info()["clamped"]), "clamp state reaches the part info")
    var second := build.add_part("body_pipe", Vector3(1.0, 0.0, 0.0))
    build.set_weld(pipe, "mig", 180.0, 4.0, "flat")
    build.set_weld(second, "mig", 180.0, 4.0, "flat")
    check(build.weld_quality(pipe) > build.weld_quality(second),
        "clamped weld is stronger than an unclamped weld")
    var mark := build.add_mark()
    check(bool(mark.get("ok", false)) and build.marks.size() == 1, "part can be marked")
    var stock_restock := build.stock_of("aluminium")
    check(build.restock_selected(20.0), "material can be restocked")
    check(build.stock_of("aluminium") > stock_restock, "restock adds material")
    build.material_stock["aluminium"] = 0.0
    check(build.add_part("body_pipe", Vector3(2.0, 0.0, 0.0)) == -1,
        "empty stock blocks a new part")
    var panel := FabricationPanel.new()
    panel.build = build
    add_child(panel)
    panel._select_mode("cut")
    check(panel._controls.get_child_count() > 0, "fabrication panel builds tool controls")
    panel.queue_free()
    build.queue_free()
    await get_tree().process_frame


func _test_integration_drive() -> void:
    print("-- integration: spawn, drive, save, load")
    var arena := Arena.new()
    get_tree().root.add_child.call_deferred(arena)
    await get_tree().process_frame
    await get_tree().process_frame
    await get_tree().physics_frame
    check(arena.car != null, "car spawned")
    if arena.car == null:
        return
    check(arena.car.mass > 500.0, "car mass includes engine and body (%.0f kg)" % arena.car.mass)
    check(arena.car.drivetrain.gear_count() >= 5, "car has a gearbox")
    var start := arena.car.global_position
    arena.car.auto_gearbox = true
    for i in range(240):
        arena.car.set_inputs(1.0, 0.0, 0.0, false, 0.0)
        await get_tree().physics_frame
    var distance := arena.car.global_position.distance_to(start)
    var speed := arena.car.linear_velocity.length() * 3.6
    check(speed > 5.0, "car accelerates (%.1f km/h, %.1f m)" % [speed, distance])
    check(is_finite(speed), "car speed is finite")
    var state := arena.car.state()
    check(is_finite(state["rpm"]), "engine rpm is finite")
    check(state["gear"] != "N", "gearbox engaged while driving")
    check(float(state["fuel_l"]) > 0.0, "car reports fuel level")
    check(float(state["fuel_fraction"]) > 0.0 and float(state["fuel_fraction"]) <= 1.0,
        "fuel fraction is in range")
    check(float(state["range_km"]) > 0.0, "car reports range")
    check_near(float(state["tire_pressure_kpa"]), float(state["tire_target_kpa"]), 0.01,
        "tires start at target pressure")
    var grip_at_target := arena.car.wheel_nodes[0].wheel_friction_slip
    arena.car.set_tire_pressure(150.0)
    check(arena.car.wheel_nodes[0].wheel_friction_slip < grip_at_target,
        "lower tire pressure reduces grip on the wheels")
    arena.car.fuel.fuel_l = 3.0
    arena.car.apply_command({"refuel": true})
    check(arena.car.fuel.fuel_l > 40.0, "refuel command fills the tank")
    arena.car.apply_command({"deflate_tires": true})
    check_near(arena.car.tire_pressure_kpa, 130.0, 0.01, "deflate button lowers pressure")
    arena.car.apply_command({"inflate_tires": true})
    check_near(arena.car.tire_pressure_kpa, 150.0, 0.01, "inflate button raises pressure")
    var electric_state := arena.car.state()
    check(bool(electric_state["engine_running"]), "engine runs by default")
    check(float(electric_state["battery_pct"]) > 50.0, "battery reports charge")
    check(float(electric_state["volts"]) > 8.0, "battery reports voltage")
    arena.car.apply_command({"toggle_engine": true})
    check(not arena.car.engine_running, "engine button stops the engine")
    var speed_before_stop := arena.car.linear_velocity.length()
    for i in range(60):
        arena.car.set_inputs(1.0, 0.0, 0.0, false, 0.0)
        await get_tree().physics_frame
    check(arena.car.linear_velocity.length() <= speed_before_stop + 0.6,
        "stopped engine gives no drive torque")
    arena.car.apply_command({"toggle_engine": true})
    check(arena.car.engine_running, "charged battery restarts the engine")
    arena.car.set_inputs(0.0, 0.0, 1.0, false, 0.0)
    for i in range(40):
        await get_tree().physics_frame
    var front_left: VehicleWheel3D = arena.car.steer_wheels[0]
    var front_right: VehicleWheel3D = arena.car.steer_wheels[1]
    check(absf(front_left.steering - front_right.steering) > 0.005,
        "front wheels use different Ackermann angles")
    arena.queue_free()
    await get_tree().process_frame


func _test_build_physics() -> void:
    print("-- build parts: mass, strength, centre of mass")
    check(PartDB.materials.size() >= 8, "materials loaded (%d)" % PartDB.materials.size())
    check(PartDB.catalog.size() >= 15, "part catalog loaded (%d)" % PartDB.catalog.size())
    check(PartDB.suspensions.size() >= 5, "suspension presets loaded (%d)" % PartDB.suspensions.size())
    check(PartDB.chassis_presets.size() >= 6, "chassis presets loaded (%d)" % PartDB.chassis_presets.size())

    var ladder := PartPhysics.resolve({
        "type": "chassis_ladder", "material": "steel_mild", "profile": "tube_square",
        "dims": [2.4, 0.12, 0.12], "thickness_m": 0.004}, PartDB.catalog, PartDB.materials)
    check_near(float(ladder["mass_kg"]), 34.97, 0.4, "square tube 0.12 m, 4 mm, 2.4 m steel mass")
    check(float(ladder["strength_nm"]) > 1000.0, "ladder has usable bending strength")

    var panel := PartPhysics.resolve({
        "type": "body_panel", "material": "fiberglass", "profile": "plate",
        "dims": [1.2, 1.2, 0.0015], "thickness_m": 0.0015}, PartDB.catalog, PartDB.materials)
    check_near(float(panel["mass_kg"]), 4.104, 0.05, "fibreglass panel mass")

    var alloy := PartPhysics.resolve({
        "type": "chassis_ladder", "material": "aluminium", "profile": "tube_square",
        "dims": [2.4, 0.12, 0.12], "thickness_m": 0.004}, PartDB.catalog, PartDB.materials)
    var ratio := float(alloy["mass_kg"]) / maxf(0.001, float(ladder["mass_kg"]))
    check_near(ratio, 2700.0 / 7850.0, 0.02, "aluminium is lighter than steel by density ratio")

    var thick := PartPhysics.resolve({
        "type": "chassis_ladder", "material": "steel_mild", "profile": "tube_square",
        "dims": [2.4, 0.12, 0.12], "thickness_m": 0.008}, PartDB.catalog, PartDB.materials)
    check(float(thick["strength_nm"]) > float(ladder["strength_nm"]) * 1.5,
        "thicker wall raises bending strength")
    check(float(thick["mass_kg"]) > float(ladder["mass_kg"]), "thicker wall adds mass")

    var left := {"mass_kg": 100.0, "pos": [-1.0, 0.5, 0.0]}
    var right := {"mass_kg": 100.0, "pos": [1.0, 0.5, 0.0]}
    var symmetric := PartPhysics.center_of_mass([left, right])
    check_near(float(symmetric["com"][0]), 0.0, 0.001, "symmetric parts put CoM on the centreline")
    check_near(float(symmetric["mass_kg"]), 200.0, 0.001, "centre of mass sums the mass")

    var heavy_rear := PartPhysics.center_of_mass([
        {"mass_kg": 150.0, "pos": [0.0, 0.4, -1.1]},
        {"mass_kg": 900.0, "pos": [0.0, 0.6, 0.1]},
        {"mass_kg": 200.0, "pos": [0.0, 0.5, 2.2]},
    ])
    check(float(heavy_rear["com"][2]) > 0.2, "rear weight moves the CoM backwards")

    var preset := PartDB.suspension_preset("macpherson")
    check_near(PartPhysics.suspension_stiffness(float(preset["spring_rate_n_mm"])), 31.85, 0.02,
        "spring rate converts to Godot stiffness")
    check_near(PartPhysics.suspension_damping(float(preset["damper_ns_mm"])), 2.4, 0.01,
        "damper converts to Godot damping")
    check(PartPhysics.suspension_stiffness(80.0) > PartPhysics.suspension_stiffness(30.0),
        "stiffer spring gives higher stiffness")
    check(is_finite(PartPhysics.suspension_stiffness(1.0e9)), "extreme spring rate is clamped")

    var weird := PartPhysics.resolve({
        "type": "does_not_exist", "material": "unobtainium", "profile": "nope",
        "dims": [-5.0, -2.0, -1.0], "thickness_m": -3.0}, PartDB.catalog, PartDB.materials)
    check(is_finite(float(weird["mass_kg"])) and float(weird["mass_kg"]) >= 0.0,
        "unknown material and negative dims stay finite")
    check(is_finite(float(weird["strength_nm"])), "unknown part strength is finite")

    var many: Array = []
    for i in range(4000):
        many.append({"type": "body_panel", "dims": [1.2, 1.2, 0.0015], "thickness_m": 0.0015})
    var many_mass := PartPhysics.blueprint_mass({"parts": many}, PartDB.catalog, PartDB.materials)
    check(is_finite(many_mass) and many_mass > 0.0, "four thousand parts give a finite mass")

    var zero_entries := PartPhysics.center_of_mass([{"mass_kg": 0.0, "pos": [1.0, 0.0, 0.0]}])
    check(float(zero_entries["mass_kg"]) == 0.0, "zero mass entries do not divide by zero")

    for type_id in PartDB.part_ids():
        var entry := PartDB.part_entry(type_id)
        var catalog_resolved := PartPhysics.resolve({
            "type": type_id, "dims": entry.get("dims", [1.0, 0.2, 0.2]),
            "thickness_m": entry.get("thickness_m", 0.002),
            "material": entry.get("material", "steel_mild"),
            "profile": entry.get("profile", "box")}, PartDB.catalog, PartDB.materials)
        check(is_finite(float(catalog_resolved["mass_kg"])) and float(catalog_resolved["mass_kg"]) > 0.0,
            "catalog part %s has a positive mass" % type_id)
        check(float(catalog_resolved["strength_nm"]) >= 0.0, "catalog part %s has strength" % type_id)

    for chassis_id in PartDB.chassis_preset_ids():
        var chassis_entry := PartDB.chassis_preset(chassis_id)
        check(PartDB.catalog.has(String(chassis_entry.get("default_part", ""))),
            "chassis preset %s points at a real part" % chassis_id)
        check(PartDB.suspensions.has(String(chassis_entry.get("suspension", ""))),
            "chassis preset %s points at a real suspension" % chassis_id)
        check(float(chassis_entry.get("base_mass_kg", 0.0)) > 0.0,
            "chassis preset %s has mass" % chassis_id)

    for susp_id in PartDB.suspension_ids():
        var susp_entry := PartDB.suspension_preset(susp_id)
        check(is_finite(PartPhysics.suspension_stiffness(float(susp_entry.get("spring_rate_n_mm", 0.0)))),
            "suspension preset %s maps to a finite stiffness" % susp_id)
        check(is_finite(float(susp_entry.get("travel_m", 0.0))) and float(susp_entry.get("travel_m", 0.0)) > 0.0,
            "suspension preset %s has travel" % susp_id)


func _test_fuel_clutch_tires() -> void:
    print("-- fuel tank, clutch, tires, transfer case")
    var tank := FuelSystem.new()
    tank.setup(50.0)
    check_near(tank.capacity_l, 50.0, 0.001, "tank capacity is stored")
    check_near(tank.level_fraction(), 1.0, 0.001, "tank starts full")
    tank.step(100.0, 0.00745)
    check_near(tank.fuel_l, 49.0, 0.002, "0.745 kg of fuel is one litre")
    check_near(tank.range_km(8.0), 612.5, 0.1, "range from litres and consumption")
    check_near(tank.consumption_l_per_100km(1000.0), 100.0, 0.1, "consumption per 100 km")
    tank.step(10.0, 1000.0)
    check_near(tank.fuel_l, 0.0, 0.0001, "tank cannot go below empty")
    check_near(tank.range_km(8.0), 0.0, 0.001, "empty tank has no range")
    tank.refuel(10.0)
    check_near(tank.fuel_l, 10.0, 0.001, "refuel adds litres")
    tank.refuel(500.0)
    check_near(tank.fuel_l, 50.0, 0.001, "refuel stops at capacity")

    var drive := Drivetrain.new({"ratios": [3.0], "final_drive": 4.0,
        "clutch_capacity_nm": 200.0, "transfer_low": 2.0})
    check_near(drive.total_ratio(1), 12.0, 0.001, "total ratio without low range")
    check(drive.toggle_low_range(), "transfer case can shift to low range")
    check_near(drive.total_ratio(1), 24.0, 0.001, "low range doubles the ratio")
    drive.toggle_low_range()
    check_near(drive.total_ratio(1), 12.0, 0.001, "high range restores the ratio")

    var transmitted := drive.transmit_torque(400.0, 0.0, 1.0)
    check_near(transmitted, 200.0, 0.01, "clutch clamps torque above its capacity")
    check(drive.clutch_wear > 0.0, "slipping clutch wears")
    var wear_before := drive.clutch_wear
    drive.transmit_torque(400.0, 0.0, 1.0)
    check(drive.clutch_wear > wear_before, "wear keeps rising while slipping")
    check_near(drive.transmit_torque(50.0, 0.0, 1.0), 50.0, 0.001,
        "clutch passes torque below capacity")
    check_near(drive.transmit_torque(50.0, 1.0, 1.0), 0.0, 0.001,
        "pressed clutch sends no torque")
    var plain := Drivetrain.new({"ratios": [3.0]})
    check(not plain.toggle_low_range(), "cars without a transfer case cannot shift low")

    check_near(VehiclePerf.tire_grip_factor(220.0, 220.0), 1.0, 0.001,
        "tires at target pressure have full grip")
    check(VehiclePerf.tire_grip_factor(150.0, 220.0) < 0.95,
        "low pressure loses grip")
    check(VehiclePerf.tire_grip_factor(500.0, 220.0) <= 1.05,
        "over-pressure grip is capped")
    check(VehiclePerf.tire_grip_factor(0.0, 220.0) >= 0.5,
        "grip never falls below half")
    check(is_finite(VehiclePerf.tire_grip_factor(-50.0, 0.0)),
        "tire pressure maths stays finite without a target")

    for vehicle_id in PartDB.vehicle_ids():
        var vehicle: Dictionary = PartDB.vehicles[vehicle_id]
        check(float(vehicle.get("fuel_capacity_l", 0.0)) > 0.0,
            "vehicle %s has a fuel tank" % vehicle_id)
        check(vehicle.get("tires", {}).has("pressure_kpa"),
            "vehicle %s has tire pressure" % vehicle_id)


func _test_electrical() -> void:
    print("-- electrical: battery, alternator, starter, fuse")
    var battery := ElectricalSystem.new()
    battery.setup({"ah": 60.0, "alternator_a": 90.0, "fuse_a": 120.0, "starter_a": 160.0})
    check_near(battery.charge, 1.0, 0.001, "battery starts full")
    check_near(battery.voltage, 12.6, 0.01, "resting voltage is 12.6 V")
    battery.step(3600.0, 3000.0, false, 60.0)
    check_near(battery.charge, 0.0, 0.001, "60 A for one hour empties a 60 Ah battery")
    check(not battery.powered(), "empty battery has no power")
    check(not battery.try_start(), "empty battery cannot start the engine")
    battery.setup({"ah": 60.0, "alternator_a": 90.0, "fuse_a": 120.0, "starter_a": 160.0})
    battery.step(60.0, 3000.0, true, 0.0)
    check(battery.voltage > 13.5, "alternator raises voltage")
    check_near(battery.charge, 1.0, 0.001, "alternator keeps a full battery full")
    battery.step(3600.0, 3000.0, true, 30.0)
    check_near(battery.charge, 1.0, 0.001, "alternator covers a 30 A load")
    battery.step(3600.0, 3000.0, false, 30.0)
    check_near(battery.charge, 0.5, 0.002, "30 A load for an hour uses half the battery")
    check(battery.voltage < 14.8 and battery.voltage >= 8.0, "voltage stays in a safe range")
    battery.setup({"fuse_a": 15.0})
    battery.step(1.0, 3000.0, false, 30.0)
    check(battery.fuse_blown, "current above the fuse rating blows it")
    check(not battery.powered(), "blown fuse cuts power")
    check(not battery.try_start(), "blown fuse blocks the starter")
    battery.setup({"ah": 60.0, "starter_a": 160.0})
    check(battery.try_start(), "charged battery starts the engine")
    check(battery.charge < 1.0, "starter draws charge from the battery")


func _test_handling_systems() -> void:
    print("-- steering geometry, rims, anti-roll, air brakes, drive types")
    var ack := VehiclePerf.ackermann_angles(0.5, 2.6, 1.52)
    check(float(ack["inner"]) > float(ack["outer"]), "inner wheel steers more than outer")
    check(float(ack["outer"]) > 0.0, "outer wheel still steers")
    var straight := VehiclePerf.ackermann_angles(0.0, 2.6, 1.52)
    check_near(float(straight["inner"]), 0.0, 0.001, "straight steering has no angle")
    var left := VehiclePerf.ackermann_angles(-0.4, 2.6, 1.52)
    check(float(left["inner"]) < 0.0 and float(left["outer"]) < 0.0,
        "negative steer mirrors the angles")
    check(float(ack["inner"]) < 0.9 and float(ack["outer"]) < 0.9,
        "Ackermann angles stay bounded")

    check_near(VehiclePerf.wheel_radius(16.0, 205.0, 55.0), 0.31595, 0.002,
        "16 inch rim with 205/55 tire")
    check_near(VehiclePerf.wheel_radius(22.5, 280.0, 76.5), 0.5, 0.01,
        "22.5 inch bus wheel")
    check(VehiclePerf.wheel_radius(19.0, 205.0, 55.0) >
        VehiclePerf.wheel_radius(16.0, 205.0, 55.0), "bigger rim gives a bigger wheel")
    check(is_finite(VehiclePerf.wheel_radius(-4.0, -100.0, -20.0)),
        "invalid rim values stay finite")

    check_near(PartPhysics.anti_roll_stiffness(0.0), 0.0, 0.001, "no ARB adds no stiffness")
    check(PartPhysics.anti_roll_stiffness(20.0) > PartPhysics.anti_roll_stiffness(10.0),
        "stiffer ARB adds more stiffness")
    check(PartPhysics.anti_roll_stiffness(1.0e6) <= 40.0, "ARB stiffness is capped")

    var air := AirBrakeSystem.new()
    air.setup(120.0)
    check(air.max_bar > 8.0, "big tank holds more pressure")
    check_near(air.tank_bar, air.max_bar, 0.001, "tank starts full")
    check_near(air.brake_factor(), 0.0, 0.001, "brakes do nothing before the pedal")
    air.step(2.0, false, 1.0)
    check(air.brake_factor() > 0.5, "air pressure builds after the pedal")
    var tank_after_brake := air.tank_bar
    check(tank_after_brake < air.max_bar, "braking uses air")
    air.step(60.0, false, 1.0)
    check(air.low_pressure(), "long braking drops air pressure")
    check_near(air.brake_factor(), 0.0, 0.001, "empty tank means no brakes")
    air.step(30.0, true, 0.0)
    check(air.tank_bar > 1.5, "compressor refills the tank while the engine runs")
    check(not air.low_pressure(), "refilled tank clears the warning")

    var chain := Drivetrain.new({"ratios": [1.0], "final_drive_type": "chain"})
    var belt := Drivetrain.new({"ratios": [1.0], "final_drive_type": "belt"})
    var shaft := Drivetrain.new({"ratios": [1.0]})
    check_near(chain.efficiency, 0.96, 0.001, "chain drive efficiency")
    check_near(belt.efficiency, 0.94, 0.001, "belt drive efficiency")
    check_near(shaft.efficiency, 0.92, 0.001, "shaft drive efficiency")
    check(String(chain.drive_type) == "chain" and String(belt.drive_type) == "belt",
        "drive types are reported")
    var explicit := Drivetrain.new({"ratios": [1.0], "final_drive_type": "chain", "efficiency": 0.85})
    check_near(explicit.efficiency, 0.85, 0.001, "explicit efficiency wins")

    var motor: Dictionary = PartDB.vehicles.get("motor_template", {})
    var scooter: Dictionary = PartDB.vehicles.get("scooter_template", {})
    check(String(motor.get("gearbox", {}).get("final_drive_type", "")) == "chain",
        "motorcycle uses a chain")
    check(String(scooter.get("gearbox", {}).get("final_drive_type", "")) == "belt",
        "scooter uses a belt")
    check(PartDB.engines.has(String(scooter.get("engine_id", ""))), "scooter has a known engine")
    var bus: Dictionary = PartDB.vehicles.get("bus_template", {})
    check(String(bus.get("brakes", {}).get("type", "")) == "air", "bus uses air brakes")
    check(float(bus.get("wheels", {}).get("rim_inch", 0.0)) > 20.0, "bus has 22.5 inch rims")


func _test_bolts_and_torque() -> void:
    print("-- bolts, torque spec and over/under torque")
    check_near(PartPhysics.bolt_torque_nm("M8", "8.8"), 25.0, 0.001, "M8 8.8 torque")
    check_near(PartPhysics.bolt_torque_nm("M10", "10.9"), 70.0, 0.001, "M10 10.9 torque")
    check_near(PartPhysics.bolt_torque_nm("M12", "10.9"), 126.0, 0.001, "M12 10.9 torque")
    check_near(PartPhysics.bolt_torque_nm("M99", "8.8"), 25.0, 0.001,
        "unknown bolt size falls back to M8")
    var spec := PartPhysics.bolt_spec({"bolts": {"count": 4, "size": "M10", "grade": "10.9"}})
    check(int(spec["count"]) == 4, "bolt count comes from the part")
    check_near(float(spec["torque_nm"]), 70.0, 0.001, "bolt spec torque")
    var fallback := PartPhysics.bolt_spec({})
    check(int(fallback["count"]) == 2 and String(fallback["size"]) == "M8",
        "parts without bolts data use two M8 bolts")
    check(PartPhysics.torque_status(0.0, 25.0) == "loose", "zero torque is loose")
    check(PartPhysics.torque_status(15.0, 25.0) == "spec", "60 percent is at spec")
    check(PartPhysics.torque_status(30.0, 25.0) == "spec", "120 percent is still at spec")
    check(PartPhysics.torque_status(40.0, 25.0) == "over", "160 percent is over torque")
    check(PartPhysics.torque_status(10.0, 0.0) == "spec", "zero spec cannot be loose")
    var cage: Dictionary = PartDB.part_entry("roll_cage")
    check_near(float(PartPhysics.bolt_spec(cage)["torque_nm"]), 70.0, 0.001,
        "roll cage uses 70 Nm bolts")
    var mount: Dictionary = PartDB.part_entry("engine_mount")
    check_near(float(PartPhysics.bolt_spec(mount)["torque_nm"]), 126.0, 0.001,
        "engine mount uses 126 Nm bolts")
    check_near(PartPhysics.weld_quality("mig", 180.0, 4.0, "flat", 3.0), 1.0, 0.01,
        "ideal MIG weld is perfect")
    check(PartPhysics.weld_quality("mig", 180.0, 4.0, "overhead", 3.0) <
        PartPhysics.weld_quality("mig", 180.0, 4.0, "flat", 3.0),
        "overhead welding is harder")
    check(PartPhysics.weld_quality("mig", 20.0, 4.0, "flat", 3.0) < 0.4,
        "too little current is a bad weld")
    check(PartPhysics.weld_quality("mig", 180.0, 14.0, "flat", 3.0) < 0.8,
        "too fast travel lowers quality")
    check(PartPhysics.weld_quality("mig", 300.0, 4.0, "flat", 1.0) < 0.5,
        "too much current burns thin metal")
    check(PartPhysics.weld_status(0.2) == "bad", "weld status bad")
    check(PartPhysics.weld_status(0.55) == "weak", "weld status weak")
    check(PartPhysics.weld_status(0.9) == "good", "weld status good")


func _test_maintenance() -> void:
    print("-- maintenance: oil, brakes, tires, service prices")
    var prog := {"money": 5000}
    var state := MaintenanceSystem.ensure(prog)
    check_near(MaintenanceSystem.condition(state, "oil"), 1.0, 0.001, "oil starts full")
    check(MaintenanceSystem.status_for(state, "brakes") == "ok", "new brakes are good")
    check_near(MaintenanceSystem.next_oil_service_km(state), 500.0, 0.1,
        "oil service interval starts at 500 km")
    check(not MaintenanceSystem.needs_service(state, "oil"), "full oil needs no service")
    check(not MaintenanceSystem.repair(prog, "oil"), "servicing good oil is rejected")
    state["oil_life"] = 0.1
    state["brake_wear"] = 0.9
    state["tire_wear"] = 0.95
    check(MaintenanceSystem.status_for(state, "oil") == "critical", "low oil is critical")
    check(MaintenanceSystem.status_for(state, "brakes") == "critical", "worn brakes are critical")
    check(MaintenanceSystem.status_for(state, "tires") == "critical", "worn tires are critical")
    check(MaintenanceSystem.repair_cost("oil") == 350, "oil service price")
    check(MaintenanceSystem.repair_cost("brakes") == 1200, "brake service price")
    check(MaintenanceSystem.repair_cost("tires") == 1800, "tire service price")
    check(MaintenanceSystem.repair_cost("body") == 2500, "body repair price")
    check(MaintenanceSystem.repair_cost("glass") == 1200, "glass repair price")
    check(MaintenanceSystem.repair_cost("chassis") == 4000, "chassis repair price")
    check(MaintenanceSystem.repair_cost("leak") == 900, "leak repair price")
    check(MaintenanceSystem.repair_cost("engine") == 5000, "engine repair price")
    check(MaintenanceSystem.repair_cost("electrical") == 800, "electrical repair price")
    check_near(MaintenanceSystem.condition(state, "leak"), 1.0, 0.001, "new car has no leak")
    check(MaintenanceSystem.repair(prog, "oil"), "oil can be changed")
    check_near(MaintenanceSystem.condition(state, "oil"), 1.0, 0.001, "oil is refilled")
    check(int(prog["money"]) == 4650, "oil change deducts money")
    check(not MaintenanceSystem.repair(prog, "oil"), "fresh oil cannot be changed again")
    check(MaintenanceSystem.service_cost(prog) == 3000, "remaining service total")
    check(MaintenanceSystem.service_all(prog), "service all repairs everything")
    check(int(prog["money"]) == 1650, "service all deducts the total")
    check(MaintenanceSystem.service_cost(prog) == 0, "nothing left to service")
    state["body_damage"] = 0.4
    state["glass_damage"] = 0.8
    state["chassis_damage"] = 0.2
    check(MaintenanceSystem.status_for(state, "body") == "worn", "dented body is worn")
    check(MaintenanceSystem.status_for(state, "glass") == "critical", "cracked glass is critical")
    check(MaintenanceSystem.service_cost(prog) == 7700, "damage adds to service cost")
    prog["money"] = 20000
    check(MaintenanceSystem.repair(prog, "body"), "body can be repaired")
    check_near(MaintenanceSystem.condition(state, "body"), 1.0, 0.001, "body is straight again")
    check(MaintenanceSystem.repair(prog, "glass"), "glass can be replaced")
    state["fuel_leak"] = true
    state["punctured"] = true
    check(MaintenanceSystem.status_for(state, "leak") == "critical", "leak is critical")
    check(MaintenanceSystem.repair(prog, "leak"), "leak can be repaired")
    check_near(MaintenanceSystem.condition(state, "leak"), 1.0, 0.001, "leak is sealed")
    check(MaintenanceSystem.repair(prog, "tires"), "tires can be replaced")
    check(not bool(state["punctured"]), "new tires are not punctured")
    state["engine_damage"] = 0.9
    state["on_fire"] = true
    state["short_circuit"] = true
    check(MaintenanceSystem.status_for(state, "engine") == "critical", "fire is critical")
    check(MaintenanceSystem.status_for(state, "electrical") == "critical",
        "short circuit is critical")
    check(MaintenanceSystem.service_cost(prog) == 9800,
        "engine, electrical and chassis service cost")
    check(MaintenanceSystem.repair(prog, "engine"), "engine can be rebuilt")
    check(MaintenanceSystem.repair(prog, "electrical"), "electrical fault can be fixed")
    check_near(MaintenanceSystem.condition(state, "engine"), 1.0, 0.001, "engine is healthy")
    check(not bool(state["on_fire"]), "fire is out")
    check_near(MaintenanceSystem.condition(state, "electrical"), 1.0, 0.001,
        "electrical system is healthy")
    check(MaintenanceSystem.repair(prog, "chassis"), "chassis can be repaired")
    check_near(MaintenanceSystem.condition(state, "chassis"), 1.0, 0.001, "chassis is sound again")
    state["oil_life"] = 0.5
    prog["money"] = 100
    check(not MaintenanceSystem.repair(prog, "oil"), "service needs money")
    check_near(MaintenanceSystem.condition(state, "oil"), 0.5, 0.001,
        "failed service keeps the oil")

    var saved_maint: Variant = GameState.progress.get("maintenance")
    var saved_blueprint: Dictionary = GameState.blueprint.duplicate(true)
    GameState.blueprint = {}
    GameState.progress["maintenance"] = {"oil_life": 0.5, "brake_wear": 0.2,
        "tire_wear": 0.3, "distance_km": 10.0}
    var vehicle := PartDB.vehicle("sedan_template")
    var engine_data: Dictionary = PartDB.engines.get(String(vehicle.get("engine_id", "")), {})
    var car := Car.new()
    car.setup(vehicle, engine_data)
    check_near(car.oil_life, 0.5, 0.001, "car loads saved oil life")
    check_near(car.brake_wear, 0.2, 0.001, "car loads saved brake wear")
    car.wear_for_distance(100.0, 0.5)
    check_near(car.oil_life, 0.3, 0.001, "100 km uses 20% oil")
    check_near(car.brake_wear, 0.2 + 100.0 / 1200.0 + 0.125, 0.002,
        "braking wears the pads faster")
    check_near(car.tire_wear, 0.3 + 100.0 / 900.0, 0.002, "distance wears the tires")
    car.wear_for_distance(400.0, 1.0)
    check_near(car.oil_life, 0.0, 0.001, "oil life reaches zero")
    check_near(car.brake_wear, 1.0, 0.001, "brake wear is clamped")
    var worn_state := car.state()
    check(Array(worn_state["warnings"]).has("oil_low"), "HUD warns about old oil")
    check(Array(worn_state["warnings"]).has("brake_worn"), "HUD warns about worn brakes")
    car.wear_for_distance(400.0, 0.0)
    check(Array(car.state()["warnings"]).has("tire_worn"), "HUD warns about worn tires")
    check_near(car.register_speed_drop(2.0), 0.0, 0.001, "small bumps do not damage")
    check_near(car.register_speed_drop(6.0), 21.6, 0.01, "hard impact returns its speed")
    check(car.body_damage > 0.0, "hard impact dents the body")
    check_near(car.glass_damage, 0.0, 0.001, "mild impact keeps the glass")
    check_near(car.chassis_damage, 0.0, 0.001, "mild impact keeps the chassis")
    check(int(car.crashes) == 1, "impact counts as a crash")
    car.register_speed_drop(30.0)
    check(car.punctured, "severe impact punctures a tire")
    check(car.tire_pressure_kpa <= 90.0, "punctured tire loses pressure")
    var spare_car := Car.new()
    spare_car.setup(vehicle, engine_data)
    spare_car.puncture_tire()
    check(spare_car._spare_tire_mesh != null and spare_car._spare_tire_mesh.visible,
        "punctured car shows its spare tire")
    check(spare_car.wheel_nodes[0].scale.y < 0.9, "flat tire is visibly squashed")
    check(spare_car.use_spare_tire(), "driver can fit the spare tire")
    check(not spare_car.punctured and spare_car.tire_pressure_kpa == spare_car.tire_target_kpa,
        "spare restores tire pressure")
    check(not spare_car.spare_tire_available and not spare_car._spare_tire_mesh.visible,
        "spare is consumed and hidden")
    check_near(spare_car.wheel_nodes[0].scale.y, 1.0, 0.001, "wheel returns to round")
    check(not spare_car.use_spare_tire(), "spare cannot be used twice")
    spare_car.free()
    check(car.fuel_leak, "severe impact starts a fuel leak")
    check(car.glass_damage > 0.0, "severe impact cracks the glass")
    check(car.chassis_damage > 0.0, "severe impact cracks the chassis")
    var crash_state := car.state()
    check(Array(crash_state["warnings"]).has("body_dent"), "HUD warns about dents")
    check(Array(crash_state["warnings"]).has("glass_crack"), "HUD warns about cracked glass")
    check(Array(crash_state["warnings"]).has("tire_flat"), "HUD warns about the flat tire")
    check(Array(crash_state["warnings"]).has("fuel_leak"), "HUD warns about the fuel leak")
    check(car.short_circuit, "severe impact shorts the electrical system")
    check(car.on_fire, "severe impact starts an engine fire")
    check(Array(crash_state["warnings"]).has("short_circuit"), "HUD warns about the short")
    check(Array(crash_state["warnings"]).has("engine_fire"), "HUD warns about the fire")
    check(not car.engine_running, "fire stops the engine")
    check(not car.toggle_engine(), "engine cannot restart while damaged")
    check(car._fire_mesh != null and car._fire_mesh.visible, "fire is visible on the car")
    check(car._smoke_mesh != null and car._smoke_mesh.visible, "fire produces visible smoke")
    car._update_engine_health(9.0)
    check(not car.on_fire, "fire burns out after a while")
    car.short_circuit = false
    car.engine_damage = 0.0
    car.thermal.coolant_c = 130.0
    check(car.thermal.is_overheating(), "test engine is overheating")
    for i in range(40):
        car._update_engine_health(1.0)
    check_near(car.engine_damage, 1.0, 0.01, "overheating destroys the engine")
    check(Array(car.state()["warnings"]).has("engine_seized"), "HUD warns about a seized engine")
    check(not car.toggle_engine(), "seized engine cannot start")
    check(Array(crash_state["warnings"]).has("chassis_crack"), "HUD warns about a cracked chassis")
    check(car._body_mesh.rotation.z > 0.0, "dented body is visibly tilted")
    var glass_mat := car._cabin_mesh.material_override as StandardMaterial3D
    check(glass_mat != null and glass_mat.roughness > 0.1, "cracked glass looks rough")
    check(car._crack_meshes.size() >= 3, "body has crack meshes")
    check(car._crack_meshes[0].visible, "dents reveal visible cracks")
    check(car._glass_shards.size() >= 4, "broken glass has shard meshes")
    check(car._glass_shards[0].visible, "cracked glass shows shards")
    var panel_home: Dictionary = car._paint_home.get(car._paint_meshes[1], {})
    check(not panel_home.is_empty() and car._paint_meshes[1].position != Vector3(panel_home["pos"]),
        "body panels deform independently")
    car.body_damage = 0.95
    car._apply_damage_visuals()
    check(car._panel_lost and not car._paint_meshes[1].visible,
        "a destroyed panel can fall away")

    var crash_blueprint := {"version": 2, "parts": [
        {"type": "seat", "pos": [0, 0, 0], "mass_kg": 8.0}]}
    var crash_car := Car.new()
    crash_car.setup(vehicle, engine_data, crash_blueprint)
    var crash_mass := crash_car.mass
    crash_car.apply_impact(80.0)
    check(int(crash_car.state()["broken_parts"]) == 1, "severe crash breaks a part")
    check(crash_car.mass < crash_mass, "broken part leaves the car")
    check(Array(crash_car.state()["warnings"]).has("part_broken"),
        "HUD warns about a broken part")
    check(not crash_car.detach_crash_part(), "no parts left to break")
    crash_car.free()
    car.distance_m = 2500.0
    car.save_maintenance()
    var saved := MaintenanceSystem.ensure(GameState.progress)
    check_near(float(saved["distance_km"]), 12.5, 0.01, "maintenance saves total distance")
    check(float(saved["body_damage"]) > 0.0, "maintenance saves body damage")
    check(int(saved["crashes"]) == 2, "maintenance saves the crash count")
    check(bool(saved["punctured"]), "maintenance saves the puncture")
    check(bool(saved["fuel_leak"]), "maintenance saves the fuel leak")
    check_near(float(saved["engine_damage"]), 1.0, 0.01, "maintenance saves engine damage")

    var risk_car := Car.new()
    risk_car.setup(vehicle, engine_data)
    risk_car.engine_running = false
    risk_car.engine_damage = 0.0
    risk_car.short_circuit = false
    risk_car.on_fire = false
    risk_car.oil_life = 0.1
    risk_car.freeze = true
    risk_car.gravity_scale = 0.0
    var warnings: Array = []
    risk_car.start_warning.connect(func(risks: Array): warnings.append(risks))
    risk_car.request_start()
    check(warnings.size() == 1, "low oil warns before start")
    check(not risk_car.engine_running, "warning does not start the engine")
    check(risk_car.start_risks().any(func(r): return String(r["title"]).to_lower().contains("oli")),
        "oil risk explains the cause")
    check(risk_car.force_start(), "driver can force a start with a warning")
    risk_car.engine_running = false
    risk_car.engine_damage = 1.0
    var fatal_risks := risk_car.start_risks()
    check(fatal_risks.any(func(r): return bool(r["fatal"])), "seized engine is a fatal risk")
    check(not risk_car.force_start(), "seized engine cannot be force started")

    risk_car.set_physics_process(false)
    add_child(risk_car)
    risk_car.global_transform = Transform3D(Basis(), Vector3(1.0, 2.0, 3.0))
    risk_car.record_undo_snapshot()
    risk_car.global_transform = Transform3D(Basis(), Vector3(9.0, 9.0, 9.0))
    check(risk_car.has_undo(), "driving undo has a snapshot")
    check(risk_car.undo_drive(), "driving undo restores a snapshot")
    check(risk_car.global_position.distance_to(Vector3(1.0, 2.0, 3.0)) < 0.01,
        "driving undo returns the car to the saved position")
    check(not risk_car.has_undo(), "driving undo consumes the snapshot")
    risk_car.free()

    var block_panel := StartWarningPanel.new()
    block_panel.pause_game = false
    block_panel.risks = [{"title": "Mesin jebol", "detail": "x", "advice": "y", "fatal": true}]
    add_child(block_panel)
    check(block_panel.has_fatal(), "warning panel detects a fatal risk")
    check(not block_panel._confirm.visible, "fatal risk hides the force start button")
    block_panel.cancel()

    var warn_panel := StartWarningPanel.new()
    warn_panel.pause_game = false
    warn_panel.risks = [{"title": "Oli aus", "detail": "x", "advice": "y", "fatal": false}]
    add_child(warn_panel)
    check(not warn_panel.has_fatal(), "warning panel detects a soft risk")
    check(warn_panel._confirm.visible, "soft risk allows starting anyway")
    warn_panel.cancel()

    car.free()
    GameState.progress["maintenance"] = saved_maint if saved_maint != null else null
    if saved_maint == null:
        GameState.progress.erase("maintenance")
    GameState.blueprint = saved_blueprint


func _test_electrical_paint_accessories() -> void:
    print("-- electrical relays, wiring, lights, wipers, paint, accessories")
    var elec := ElectricalSystem.new()
    elec.setup({})
    check_near(float(elec.wire_of("lights")["mm2"]), 1.5, 0.001, "lights use 1.5 mm2 wire")
    check(elec.circuit_status("lights", 8.0) == "ok", "default light wire is healthy")
    elec.set_wire("lights", 0.75, 8.0)
    check(elec.circuit_status("lights", 8.0) == "hot", "small long wire overheats")
    check(elec.wire_heat_c("lights", 8.0) > 25.0, "hot wire reports temperature")
    elec.set_wire("lights", 6.0, 1.0)
    check(elec.circuit_status("lights", 8.0) == "ok", "thick short wire is healthy")
    elec.set_relay("lights", false)
    check(elec.circuit_status("lights", 8.0) == "dead", "open relay kills the circuit")
    check(elec.circuit_voltage("lights", 8.0) == 0.0, "open relay has no voltage")
    elec.set_relay("lights", true)
    elec.allow_relay("lights", false)
    check(elec.circuit_status("lights", 8.0) == "relay_off", "disabled relay is reported")
    check(elec.circuit_warning("lights", 8.0) == "circuit_dead", "disabled relay warns")
    elec.allow_relay("lights", true)
    check_near(float(elec.wire_resistance("lights")), 0.0029, 0.001,
        "wire resistance follows length and area")

    var vehicle := PartDB.vehicle("sedan_template")
    var engine_data: Dictionary = PartDB.engines.get(String(vehicle.get("engine_id", "")), {})
    var good_car := Car.new()
    good_car.setup(vehicle, engine_data, {"version": 2, "parts": []})
    good_car.toggle_lights()
    check(good_car.headlight_energy > 0.0, "good wiring lights the headlights")
    check(good_car._headlights[0].light_energy > 0.0, "headlight node emits light")
    good_car._update_lights(0.0)
    check(good_car.tail_light_energy > 0.0, "tail lights follow the headlight switch")
    good_car.set_inputs(0.0, 1.0, 0.0, false, 0.0)
    good_car._update_lights(0.0)
    check(good_car.brake_light_energy > good_car.tail_light_energy * 0.5,
        "brake lights get brighter than tail lights")
    good_car.set_inputs(0.0, 0.0, 0.0, false, 0.0)
    good_car.toggle_left_signal()
    good_car._update_lights(0.0)
    check(good_car.signal_left and not good_car.signal_right, "left signal cancels right")
    check(good_car.indicator_energy > 0.0, "turn signal blinks on")
    check(good_car._lamps.filter(func(lamp): return String(lamp["kind"]) == "left").all(
        func(lamp): return float(lamp["light"].light_energy) > 0.0),
        "left lamps emit light")
    good_car.toggle_right_signal()
    good_car._update_lights(0.0)
    check(good_car.signal_right and not good_car.signal_left, "right signal cancels left")
    good_car.toggle_hazards()
    good_car._update_lights(0.0)
    check(good_car.hazards and not good_car.signal_left, "hazards clear the turn signal")
    check(good_car._lamps.filter(func(lamp): return String(lamp["kind"]) == "left").all(
        func(lamp): return float(lamp["light"].light_energy) > 0.0),
        "hazards blink both sides")
    good_car.drivetrain.gear = -1
    good_car._update_lights(0.0)
    check(good_car.reverse_light_energy > 0.0, "reverse lights turn on in reverse")
    good_car.drivetrain.gear = 0
    good_car.toggle_wipers()
    check(good_car._wiper.visible and good_car.wiper_speed > 0.0, "good wiring moves the wiper")
    good_car._process(0.2)
    check(absf(good_car._wiper.rotation.z) > 0.0, "wiper blade animates")
    good_car.free()

    var bad_blueprint := {"version": 2, "parts": [], "electrical": {"circuits": {
        "lights": {"mm2": 0.75, "length_m": 8.0, "relay": true},
        "wipers": {"mm2": 0.75, "length_m": 8.0, "relay": true}}}}
    var bad_car := Car.new()
    bad_car.setup(vehicle, engine_data, bad_blueprint)
    check_near(float(bad_car.electrical.wire_of("lights")["mm2"]), 0.75, 0.001,
        "blueprint wiring reaches the car")
    bad_car.toggle_lights()
    check_near(bad_car.headlight_energy, 0.0, 0.001, "small wire kills the headlights")
    check(Array(bad_car.state()["warnings"]).has("wire_hot"), "HUD warns about hot wiring")
    bad_car.toggle_wipers()
    check_near(bad_car.wiper_speed, 0.0, 0.001, "small wire stops the wiper")
    bad_car.free()

    var build := BuildMode.new()
    build.set_wiring("lights", 2.5, 2.0, true)
    build.paint_id = "biru"
    var blueprint := build.blueprint()
    check_near(float(blueprint["electrical"]["circuits"]["lights"]["mm2"]), 2.5, 0.001,
        "build mode stores the wire gauge")
    check(String(blueprint.get("paint", "")) == "biru", "blueprint stores the paint")
    var blue_car := Car.new()
    blue_car.setup(vehicle, engine_data, blueprint)
    var paint := blue_car._body_mesh.material_override as StandardMaterial3D
    check(paint.albedo_color.b > paint.albedo_color.r, "blue paint reaches the car body")
    blue_car.free()

    check(PartDB.catalog.has("bumper"), "bumper part exists")
    check(PartDB.catalog.has("mirror"), "mirror part exists")
    check(PartDB.catalog.has("roof_rack"), "roof rack part exists")
    var accessory_build := BuildMode.new()
    accessory_build.add_part("bumper", Vector3(0.0, 0.0, -1.0))
    accessory_build.add_part("mirror", Vector3(0.8, 0.0, -0.5))
    accessory_build.add_part("roof_rack", Vector3(0.0, 0.0, 0.0))
    check(accessory_build.parts.size() == 3, "accessories can be placed")
    var acc_types: Array = []
    for part in accessory_build.blueprint()["parts"]:
        acc_types.append(String(part.get("type", "")))
    check(acc_types.has("bumper") and acc_types.has("mirror") and acc_types.has("roof_rack"),
        "accessories survive the blueprint")
    build.free()
    accessory_build.free()


func _test_engine_build_options() -> void:
    print("-- engine cycles, materials, head, cam, exhaust, turbo")
    var base: Dictionary = PartDB.engines.get("tpl_i4_2000_sport", {}).duplicate(true)
    check(not base.is_empty(), "sport engine template exists")
    var four := EngineModel.new(base)
    var two_spec := base.duplicate(true)
    two_spec["cycle"] = "two_stroke"
    var two := EngineModel.new(two_spec)
    check(two.is_two_stroke() and two.flow_divisor() == 60.0, "two-stroke breathes every turn")
    check(two.brake_power_kw(6000.0) > four.brake_power_kw(6000.0) * 1.2,
        "two-stroke makes more power at the same size")
    var rotary_spec := base.duplicate(true)
    rotary_spec["cycle"] = "rotary"
    rotary_spec["displacement_cc"] = 1308.0
    var rotary := EngineModel.new(rotary_spec)
    check(rotary.is_rotary() and rotary.flow_divisor() == 60.0, "rotary breathes every turn")
    check(rotary.brake_power_kw(5000.0) > 10.0, "rotary makes usable power")

    var cast_spec := base.duplicate(true)
    cast_spec["piston_material"] = "cast"
    var forged_spec := base.duplicate(true)
    forged_spec["piston_material"] = "forged"
    var cast_engine := EngineModel.new(cast_spec)
    var forged_engine := EngineModel.new(forged_spec)
    check(forged_engine.piston_mass_kg() < cast_engine.piston_mass_kg(),
        "forged piston is lighter")
    check(EngineStress.inertia_force_n(forged_engine, 7000.0) <
        EngineStress.inertia_force_n(cast_engine, 7000.0),
        "lighter piston lowers inertia force")

    var cast_rod_spec := base.duplicate(true)
    cast_rod_spec["rod_material"] = "cast_steel"
    var ti_rod_spec := base.duplicate(true)
    ti_rod_spec["rod_material"] = "titanium"
    var cast_rod := EngineModel.new(cast_rod_spec)
    var ti_rod := EngineModel.new(ti_rod_spec)
    check(ti_rod.rod_yield_mpa() > cast_rod.rod_yield_mpa(), "titanium rod is stronger")
    check(EngineStress.rod_safety_factor(ti_rod, 7000.0) >
        EngineStress.rod_safety_factor(cast_rod, 7000.0),
        "stronger rod raises safety factor")

    var two_valve_spec := base.duplicate(true)
    two_valve_spec["valves_per_cylinder"] = 2
    two_valve_spec["valve_diameter_mm"] = 32.0
    var four_valve_spec := base.duplicate(true)
    four_valve_spec["valves_per_cylinder"] = 4
    four_valve_spec["valve_diameter_mm"] = 32.0
    var two_valve := EngineModel.new(two_valve_spec)
    var four_valve := EngineModel.new(four_valve_spec)
    check(four_valve.valve_count() == 4, "valve count is configurable")
    check(four_valve.brake_power_kw(6500.0) > two_valve.brake_power_kw(6500.0),
        "more valve area increases high-rpm power")

    var economy_spec := base.duplicate(true)
    economy_spec["cam_profile"] = "economy"
    var race_spec := base.duplicate(true)
    race_spec["cam_profile"] = "race"
    var economy_cam := EngineModel.new(economy_spec)
    var race_cam := EngineModel.new(race_spec)
    check(race_cam.peak_power()["kw"] > economy_cam.peak_power()["kw"],
        "race cam raises peak power")

    var small_port_spec := base.duplicate(true)
    small_port_spec["head_port_cfm"] = 110.0
    var big_port_spec := base.duplicate(true)
    big_port_spec["head_port_cfm"] = 350.0
    var small_port := EngineModel.new(small_port_spec)
    var big_port := EngineModel.new(big_port_spec)
    check(big_port.brake_power_kw(6500.0) > small_port.brake_power_kw(6500.0),
        "bigger head port flows more air")

    var small_exhaust_spec := base.duplicate(true)
    small_exhaust_spec["exhaust_diameter_mm"] = 30.0
    var big_exhaust_spec := base.duplicate(true)
    big_exhaust_spec["exhaust_diameter_mm"] = 70.0
    var small_exhaust := EngineModel.new(small_exhaust_spec)
    var big_exhaust := EngineModel.new(big_exhaust_spec)
    check(big_exhaust.exhaust_backpressure_bar(7000.0) <
        small_exhaust.exhaust_backpressure_bar(7000.0),
        "bigger exhaust lowers backpressure")
    check(big_exhaust.brake_power_kw(7000.0) > small_exhaust.brake_power_kw(7000.0),
        "free-flowing exhaust makes more power")

    var turbo_base: Dictionary = PartDB.engines.get("tpl_i4_turbo_20", {}).duplicate(true)
    var small_turbo_spec := turbo_base.duplicate(true)
    small_turbo_spec["turbo_size"] = "small"
    var large_turbo_spec := turbo_base.duplicate(true)
    large_turbo_spec["turbo_size"] = "large"
    var small_turbo := EngineModel.new(small_turbo_spec)
    var large_turbo := EngineModel.new(large_turbo_spec)
    check(large_turbo.boost_at(4000.0) > small_turbo.boost_at(4000.0),
        "large turbo makes more boost")
    check(large_turbo.peak_power()["kw"] > small_turbo.peak_power()["kw"],
        "large turbo raises peak power")
    check(PartDB.engines.has("tpl_2t_125"), "two-stroke template is loaded")
    check(PartDB.engines.has("tpl_rotary_13b"), "rotary template is loaded")


func _test_engine_management() -> void:
    print("-- fuel system, ignition, ECU, oil, intake, supercharger, layout")
    var base: Dictionary = PartDB.engines.get("tpl_i4_2000_sport", {}).duplicate(true)
    var injection := EngineModel.new(base)
    var carb_spec := base.duplicate(true)
    carb_spec["fuel_system"] = "carburetor"
    var carb := EngineModel.new(carb_spec)
    check(carb.fuel_system() == "carburetor", "carburetor can be selected")
    check(carb.brake_power_kw(5000.0) < injection.brake_power_kw(5000.0),
        "carburetor makes less power than injection")
    check(carb.fuel_flow_kg_s(5000.0) > injection.fuel_flow_kg_s(5000.0),
        "carburetor uses more fuel")
    var direct_spec := base.duplicate(true)
    direct_spec["injection_mode"] = "direct"
    var direct := EngineModel.new(direct_spec)
    check(direct.brake_power_kw(5000.0) > injection.brake_power_kw(5000.0),
        "direct injection makes more power")
    check(direct.fuel_flow_kg_s(5000.0) < injection.fuel_flow_kg_s(5000.0),
        "direct injection uses less fuel")

    var optimal_spec := base.duplicate(true)
    optimal_spec["ignition_timing_deg"] = EngineModel.new(base).optimal_timing_deg(6000.0)
    var optimal := EngineModel.new(optimal_spec)
    var retarded_spec := base.duplicate(true)
    retarded_spec["ignition_timing_deg"] = 0.0
    var retarded := EngineModel.new(retarded_spec)
    var advanced_spec := base.duplicate(true)
    advanced_spec["ignition_timing_deg"] = 45.0
    var advanced := EngineModel.new(advanced_spec)
    check(optimal.brake_power_kw(6000.0) > retarded.brake_power_kw(6000.0),
        "correct ignition timing restores power")
    check(optimal.brake_power_kw(6000.0) > advanced.brake_power_kw(6000.0),
        "over-advanced ignition loses power")
    check(advanced.knock_index(6000.0, 1.0) > 0.0, "over-advanced timing knocks")

    var race_ecu_spec := base.duplicate(true)
    race_ecu_spec["ecu_mode"] = "race"
    var race_ecu := EngineModel.new(race_ecu_spec)
    check(race_ecu.rev_limit_rpm() > injection.rev_limit_rpm(), "race ECU raises the rev limit")
    check(race_ecu.peak_power()["kw"] > injection.peak_power()["kw"],
        "race ECU raises peak power")

    var thin_oil_spec := base.duplicate(true)
    thin_oil_spec["oil_viscosity"] = "0w20"
    thin_oil_spec["oil_pump_bar"] = 2.0
    var thin_oil := EngineModel.new(thin_oil_spec)
    var thick_oil_spec := base.duplicate(true)
    thick_oil_spec["oil_viscosity"] = "15w50"
    var thick_oil := EngineModel.new(thick_oil_spec)
    check(thin_oil.oil_pressure_bar(6000.0) < thick_oil.oil_pressure_bar(6000.0),
        "thin oil gives lower pressure")
    check(thin_oil.oil_pressure_bar(6000.0) < 1.5, "weak pump with thin oil starves")
    check(thin_oil.oil_friction_penalty(6000.0) > 1.0, "oil starvation adds friction")
    check(thin_oil.oil_friction_penalty(6000.0) > thick_oil.oil_friction_penalty(6000.0),
        "healthy oil has no starvation penalty")

    var restricted_spec := base.duplicate(true)
    restricted_spec["throttle_body_mm"] = 40.0
    restricted_spec["air_filter"] = "stock"
    var free_spec := base.duplicate(true)
    free_spec["throttle_body_mm"] = 95.0
    free_spec["air_filter"] = "race"
    var restricted := EngineModel.new(restricted_spec)
    var free_flow := EngineModel.new(free_spec)
    check(free_flow.intake_flow_scale() > restricted.intake_flow_scale(),
        "bigger throttle body and filter flow more")
    check(free_flow.brake_power_kw(6500.0) > restricted.brake_power_kw(6500.0),
        "free-flow intake makes more power")

    var sc_spec := base.duplicate(true)
    sc_spec["forced_induction"] = "supercharger"
    sc_spec["supercharger_boost_bar"] = 0.8
    var sc := EngineModel.new(sc_spec)
    check(sc.is_supercharged(), "supercharger can be selected")
    check(sc.boost_at(3000.0) > 0.2, "supercharger makes boost at low rpm")
    check(sc.brake_power_kw(4000.0) > injection.brake_power_kw(4000.0),
        "supercharger raises power")
    check(PartDB.engines.has("tpl_v8_sc"), "supercharged template is loaded")

    var v90_spec := base.duplicate(true)
    v90_spec["layout"] = "v"
    v90_spec["v_angle_deg"] = 90.0
    var v60_spec := base.duplicate(true)
    v60_spec["layout"] = "v"
    v60_spec["v_angle_deg"] = 60.0
    var boxer_spec := base.duplicate(true)
    boxer_spec["layout"] = "boxer"
    var v90 := EngineModel.new(v90_spec)
    var v60 := EngineModel.new(v60_spec)
    var boxer := EngineModel.new(boxer_spec)
    check(v60.layout_vibration(6000.0) > v90.layout_vibration(6000.0),
        "narrow V angle vibrates more than 90 degrees")
    check(boxer.layout_vibration(6000.0) < injection.layout_vibration(6000.0),
        "boxer is smoother than inline")


func _test_fluids() -> void:
    print("-- fluid circuits: pump, filter, hose, route, leak, AC")
    var fluids := FluidSystem.new()
    for id in FluidSystem.CIRCUITS:
        check_near(fluids.flow_factor(String(id)), 1.0, 0.01,
            "default %s circuit flows fully" % id)
    check(fluids.status("fuel") == "ok", "default fuel circuit is healthy")
    check_near(fluids.cooling_factor(), 1.0, 0.01, "default cooling is full")

    fluids.set_circuit("fuel", {"diameter_mm": 4.0, "length_m": 8.0})
    check(fluids.flow_factor("fuel") < 0.75, "small long fuel hose restricts flow")
    check(fluids.status("fuel") == "restricted", "small fuel hose is reported")
    fluids.auto_route("fuel")
    check_near(fluids.flow_factor("fuel"), 1.0, 0.01, "auto route restores fuel flow")

    fluids.set_circuit("fuel", {"pump": false})
    check(fluids.flow_factor("fuel") < 0.2, "dead fuel pump stops flow")
    check(fluids.status("fuel") == "pump_off", "dead pump is reported")
    fluids.auto_route("fuel")

    fluids.set_circuit("oil", {"leak": true})
    check(fluids.flow_factor("oil") < 0.6, "oil leak loses pressure")
    check(fluids.status("oil") == "leak", "oil leak is reported")
    check(fluids.warning_key("oil") == "fluid_leak", "leak has a warning key")
    fluids.auto_route("oil")

    fluids.set_circuit("fuel", {"filter": false})
    check(fluids.flow_factor("fuel") > 1.0, "removing the filter flows more")
    check_near(fluids.contamination_risk("fuel"), 1.0, 0.001,
        "no filter means contamination risk")
    fluids.auto_route("fuel")

    fluids.set_circuit("coolant", {"diameter_mm": 6.0, "length_m": 9.0})
    check(fluids.cooling_factor() < 0.6, "small coolant hose cuts cooling")
    fluids.set_circuit("coolant", {"route": "near_exhaust"})
    check(fluids.heat_factor("coolant") > 1.2, "coolant near exhaust picks up heat")
    check(fluids.cooling_factor() < 0.85, "heat near exhaust cuts cooling")
    fluids.auto_route("coolant")

    fluids.set_circuit("brake", {"diameter_mm": 4.0, "length_m": 6.0})
    check(fluids.flow_factor("brake") < 0.6, "small brake line loses brake force")
    fluids.set_circuit("brake", {"leak": true})
    check(fluids.flow_factor("brake") < 0.3, "brake leak loses most brake force")
    fluids.auto_route("brake")

    var vehicle := PartDB.vehicle("sedan_template")
    var engine_data: Dictionary = PartDB.engines.get(String(vehicle.get("engine_id", "")), {})
    var normal_car := Car.new()
    normal_car.setup(vehicle, engine_data, {"version": 2, "parts": []})
    check_near(normal_car.cabin_target_c(), 22.0, 0.001, "working AC targets 22 C")
    normal_car.free()

    var leak_blueprint := {"version": 2, "parts": [], "fluids": {"circuits": {
        "brake": {"diameter_mm": 4.0, "length_m": 7.0, "leak": true},
        "ac": {"pump": false}}}}
    var leak_car := Car.new()
    leak_car.setup(vehicle, engine_data, leak_blueprint)
    check_near(leak_car.fluids.flow_factor("brake"), 0.207, 0.12,
        "blueprint fluid leak reaches the car")
    check_near(leak_car.cabin_target_c(), leak_car.ambient_c, 0.001,
        "dead AC does not cool the cabin")
    check(Array(leak_car.state()["warnings"]).has("fluid_leak"),
        "HUD warns about the fluid leak")
    check(Array(leak_car.state()["warnings"]).has("fluid_pump_off"),
        "HUD warns about the dead pump")
    leak_car.free()

    var build := BuildMode.new()
    build.set_fluid("fuel", {"diameter_mm": 4.0, "length_m": 6.0, "leak": true})
    var blueprint := build.blueprint()
    check_near(float(blueprint["fluids"]["circuits"]["fuel"]["diameter_mm"]), 4.0, 0.001,
        "build mode stores the hose diameter")
    check(bool(blueprint["fluids"]["circuits"]["fuel"]["leak"]), "blueprint stores the leak")
    var built_car := Car.new()
    built_car.setup(vehicle, engine_data, blueprint)
    check(built_car.fluids.flow_factor("fuel") < 0.3, "build mode leak reaches the car")
    built_car.free()
    build.free()


func _test_ev_hybrid() -> void:
    print("-- EV cells, BMS, cooling, inverter, charging, regen, hybrid")
    var ev := EVSystem.new({})
    check_near(ev.pack_voltage(), 355.2, 0.5, "default pack voltage is 355 V")
    check_near(ev.energy_kwh(), 71.04, 0.5, "default pack stores 71 kWh")
    check(ev.cell_count() == 384, "default pack has 384 cells")
    check_near(ev.pack_mass_kg(), 288.0, 1.0, "pack mass follows cell count")

    ev.setup({"cells_series": 120, "cells_parallel": 4, "cell_ah": 50.0})
    check(ev.pack_voltage() > 440.0, "more series cells raise voltage")
    var parallel_ev := EVSystem.new({"cells_series": 96, "cells_parallel": 8})
    check(parallel_ev.energy_kwh() > ev.energy_kwh() * 0.7, "more parallel cells store more")

    var no_bms := EVSystem.new({"bms": false})
    check(no_bms.available_power_kw() < EVSystem.new({}).available_power_kw(),
        "no BMS lowers the power limit")
    var hot_ev := EVSystem.new({})
    hot_ev.temp_c = 65.0
    check(hot_ev.temperature_factor() < 0.8, "hot pack is derated")
    var small_inverter := EVSystem.new({"inverter_max_kw": 60.0})
    check(small_inverter.available_power_kw() <= 60.0, "inverter caps output power")

    var cooled := EVSystem.new({})
    var uncooled := EVSystem.new({"cooling": false})
    for i in 120:
        cooled.step(1.0, 120.0, 20.0, 1.0)
        uncooled.step(1.0, 120.0, 20.0, 1.0)
    check(cooled.temp_c < uncooled.temp_c, "battery cooling keeps the pack cooler")
    check(uncooled.temp_c > cooled.temp_c + 5.0, "no cooling heats the pack")
    check(cooled.soc < 1.0, "driving drains the pack")

    var charged := EVSystem.new({})
    charged.soc = 0.5
    var kw := charged.charge(3600.0, 11.0)
    check_near(kw, 11.0, 0.2, "charger accepts its rated power")
    check(charged.soc > 0.65, "one hour of charging adds energy")
    charged.soc = 1.0
    check_near(charged.charge(3600.0, 11.0), 0.0, 0.01, "full pack accepts no charge")

    var regen_ev := EVSystem.new({})
    regen_ev.soc = 0.5
    var gained := regen_ev.regen(10.0, 1.0, 25.0)
    check(gained > 0.0, "braking recovers power")
    check(regen_ev.soc > 0.5, "regen charges the pack")
    var no_regen := EVSystem.new({"regen": false})
    no_regen.soc = 0.5
    check_near(no_regen.regen(10.0, 1.0, 25.0), 0.0, 0.01, "regen can be switched off")

    var hybrid_ev := EVSystem.new({"hybrid": true, "assist_kw": 40.0})
    hybrid_ev.soc = 0.8
    check(hybrid_ev.assist_torque_nm(3000.0, 1.0) > 0.0, "hybrid motor assists")
    check(hybrid_ev.hybrid_draw_kw(3000.0, 1.0) > 0.0, "assist draws pack power")
    hybrid_ev.soc = 0.05
    check_near(hybrid_ev.assist_torque_nm(3000.0, 1.0), 0.0, 0.01,
        "empty pack stops the assist")

    var vehicle := PartDB.vehicle("sedan_template")
    var ev_engine: Dictionary = PartDB.engines.get("tpl_ev_motor_100", {})
    var ev_car := Car.new()
    ev_car.setup(vehicle, ev_engine, {"version": 2, "parts": []})
    check(ev_car.engine.is_electric(), "car runs the electric motor")
    check_near(ev_car.ev.soc, 1.0, 0.001, "EV starts fully charged")
    check(ev_car.mass > 1300.0, "battery pack adds mass")
    ev_car.ev.soc = 0.3
    ev_car.charge_battery(3600.0, 50.0)
    check(ev_car.ev.soc > 0.3, "car can charge the traction battery")
    ev_car.ev.soc = 0.2
    ev_car.refuel()
    check_near(ev_car.ev.soc, 1.0, 0.001, "refuel charges an EV to full")
    check_near(float(ev_car.state().get("ev_soc", 0.0)), 100.0, 0.01,
        "HUD state reports EV charge")
    ev_car.free()

    var build := BuildMode.new()
    build.set_ev_config({"cells_series": 120, "cells_parallel": 2, "cell_ah": 80,
        "inverter_max_kw": 200, "regen": false, "hybrid": true})
    var blueprint := build.blueprint()
    check(int(blueprint["ev"]["cells_series"]) == 120, "build mode stores series cells")
    check(bool(blueprint["ev"]["hybrid"]), "build mode stores hybrid")
    var built_ev := Car.new()
    built_ev.setup(vehicle, ev_engine, blueprint)
    check(built_ev.ev.cells_series == 120, "blueprint EV pack reaches the car")
    check(not built_ev.ev.regen_enabled, "blueprint regen setting reaches the car")
    built_ev.free()
    build.free()


func _test_interior_camper() -> void:
    print("-- interior layout, seats, water, camper appliances, solar")
    var empty := InteriorSystem.analyze({})
    check(int(empty["seats"]) == 0, "empty blueprint has no seats")
    check(not bool(empty["camper_ready"]), "empty blueprint is not a camper")
    check_near(float(empty["water_l"]), 0.0, 0.001, "empty blueprint has no water")

    var parts: Array = []
    var add := func(id: String, pos: Vector3) -> void:
        parts.append({"id": id + str(parts.size()), "type": id,
            "pos": [pos.x, 0.0, pos.z], "rot_y": 0.0})
    add.call("seat", Vector3(-0.4, 0.0, -1.5))
    add.call("seat", Vector3(0.4, 0.0, -1.5))
    add.call("dashboard", Vector3(0.0, 0.0, -2.0))
    add.call("glass_panel", Vector3(0.0, 0.0, -1.0))
    add.call("camper_bed", Vector3(-0.35, 0.0, 0.9))
    add.call("camper_water_tank", Vector3(0.55, 0.0, 1.2))
    add.call("camper_pump", Vector3(0.55, 0.0, 0.85))
    add.call("camper_sink", Vector3(0.5, 0.0, 0.45))
    add.call("camper_toilet", Vector3(-0.55, 0.0, -0.25))
    add.call("camper_stove", Vector3(0.5, 0.0, -0.65))
    add.call("camper_fridge", Vector3(0.55, 0.0, -1.2))
    add.call("camper_ac", Vector3(0.0, 0.0, 1.7))
    add.call("solar_panel", Vector3(0.0, 0.0, 0.2))
    add.call("camper_inverter", Vector3(-0.55, 0.0, -1.2))
    add.call("solar_panel", Vector3(0.1, 0.0, 0.6))
    var data := InteriorSystem.analyze({"parts": parts})
    check(int(data["seats"]) == 2, "two seats are counted")
    check(bool(data["dashboard"]), "dashboard is detected")
    check(int(data["glass"]) == 1, "glass is detected")
    check_near(float(data["water_l"]), 80.0, 0.001, "water tank stores 80 L")
    check(bool(data["water_ok"]), "tank, pump, and sink make water work")
    check(bool(data["cook_ok"]) and bool(data["food_ok"]), "stove and fridge are counted")
    check(bool(data["power_ok"]), "inverter covers camper load")
    check_near(float(data["solar_kw"]), 0.8, 0.001, "two solar panels make 0.8 kW")
    check_near(float(data["load_kw"]), 0.68, 0.001, "AC and fridge load is summed")
    check(bool(data["camper_ready"]), "complete camper is ready")
    check(Array(data["positions"]["seat"]).size() == 2, "free seat positions are kept")

    var no_inverter := {"parts": [{"type": "camper_ac", "pos": [0, 0, 0]},
        {"type": "camper_fridge", "pos": [0.5, 0, 0]}]}
    var no_inv_data := InteriorSystem.analyze(no_inverter)
    check(not bool(no_inv_data["power_ok"]), "camper AC needs an inverter")

    var build := BuildMode.new()
    build.add_part("seat", Vector3(-0.4, 0.0, -1.3))
    build.add_part("seat", Vector3(0.4, 0.0, -1.3))
    build.add_part("dashboard", Vector3(0.0, 0.0, -2.0))
    var laid_out := build.blueprint()
    var laid_data := InteriorSystem.analyze(laid_out)
    check(int(laid_data["seats"]) == 2, "build mode stores free interior layout")
    check(Array(laid_data["positions"]["seat"]).size() == 2, "seat positions are free")

    build._auto_camper()
    var auto_bp := build.blueprint()
    var auto_data := InteriorSystem.analyze(auto_bp)
    check(bool(auto_data["camper_ready"]), "auto layout builds a ready camper")
    check(int(auto_data["solar"]) >= 1, "auto layout adds a solar panel")
    check(int(auto_data["inverter"]) >= 1, "auto layout adds an inverter")

    var vehicle := PartDB.vehicle("camper_template")
    var engine_data: Dictionary = PartDB.engines.get(String(vehicle.get("engine_id", "")), {})
    var camper_car := Car.new()
    camper_car.setup(vehicle, engine_data, auto_bp)
    check(int(camper_car.interior.get("seats", 0)) == 2, "camper car keeps the seats")
    check_near(camper_car.fresh_water_l, 80.0, 0.001, "camper car has 80 L of water")
    check_near(camper_car.use_water(20.0), 20.0, 0.001, "sink uses water")
    check_near(camper_car.water_level, 0.75, 0.001, "water level drops")
    camper_car.refill_water()
    check_near(camper_car.water_level, 1.0, 0.001, "water tank refills")
    camper_car.engine_running = false
    check(not camper_car.camper_power_ok(), "parked camper AC lacks power")
    check(Array(camper_car.state()["warnings"]).has("camper_no_power"),
        "HUD warns about camper power")
    camper_car.engine_running = true
    check(camper_car.camper_power_ok(), "running engine powers the camper AC")
    camper_car.free()
    build.free()

    var ev_engine: Dictionary = PartDB.engines.get("tpl_ev_motor_100", {})
    var solar_bp := {"version": 2, "parts": [
        {"type": "solar_panel", "pos": [0.0, 0.0, 0.0]},
        {"type": "solar_panel", "pos": [0.0, 0.0, 0.7]}]}
    var solar_car := Car.new()
    solar_car.setup(vehicle, ev_engine, solar_bp)
    solar_car.ev.soc = 0.5
    solar_car._update_interior(3600.0)
    check(solar_car.ev.soc > 0.5, "solar panels charge the traction battery")
    solar_car.free()


func _test_livery_stickers() -> void:
    print("-- livery, paint finish, stickers, and car decals")
    check(LiverySystem.livery_ids().has("rally"), "rally livery is available")
    check(LiverySystem.sticker_ids().has("nomor"), "number sticker is available")
    var bad := LiverySystem.normalize({"livery": "unknown", "stickers": [
        {"id": "nomor"}, {"id": "bad"}, {"id": "api", "z": 4.0}]})
    check(String(bad["livery"]) == "none", "unknown livery falls back to plain")
    check(Array(bad["stickers"]).size() == 2, "invalid sticker is dropped")
    check_near(float(Array(bad["stickers"])[1]["z"]), 1.0, 0.001,
        "sticker position is clamped")
    var many: Array = []
    for i in range(LiverySystem.MAX_STICKERS + 4):
        many = LiverySystem.add_sticker(many, "pita")
    check(many.size() == LiverySystem.MAX_STICKERS, "sticker count is capped")

    GameState.blueprint = {}
    var build := BuildMode.new()
    get_tree().root.add_child(build)
    build.livery_id = "rally"
    build._add_sticker()
    build._add_sticker()
    build._sticker_option.select(1)
    build._add_sticker()
    var bp := build.blueprint()
    check(String(bp.get("livery", "")) == "rally", "blueprint stores livery")
    check(Array(bp.get("stickers", [])).size() == 3, "blueprint stores stickers")
    check(Array(bp.get("stickers", [])).all(func(s): return s.has("id")),
        "stickers keep their ids")
    build.free()

    GameState.blueprint = bp
    var loaded := BuildMode.new()
    get_tree().root.add_child(loaded)
    loaded._load_existing()
    check(String(loaded.livery_id) == "rally", "build mode loads livery")
    check(loaded.stickers.size() == 3, "build mode loads stickers")
    loaded._remove_sticker()
    check(loaded.stickers.size() == 2, "build mode removes a sticker")
    loaded.free()
    GameState.blueprint = {}

    var vehicle := PartDB.vehicle("sedan_template")
    var engine_data: Dictionary = PartDB.engines.get(String(vehicle.get("engine_id", "")), {})
    var car := Car.new()
    get_tree().root.add_child(car)
    car.setup(vehicle, engine_data, bp)
    check(String(car.livery_id) == "rally", "car receives livery")
    check(car.stickers.size() == 3, "car receives stickers")
    check(car.decals.size() >= 7, "car builds livery and sticker decals")
    check(car._body_mesh.get_child_count() >= 7, "decals are attached to the body")
    check(car._body_mesh.visible, "livery keeps the painted body visible")
    check(car._body_mesh.material_override != null, "paint material still exists")
    car.free()


func _test_suspension_geometry() -> void:
    print("-- suspension geometry: camber, toe, caster, arm, Ackermann")
    var preset: Dictionary = PartDB.suspension_preset("double_wishbone")
    check(preset.has("camber_deg"), "preset has camber geometry")
    var cfg := SuspensionGeometry.config({"suspension": {
        "camber_deg": -9.0, "toe_deg": 4.0, "caster_deg": 40.0,
        "arm_length_m": 0.01, "ackermann_pct": 3.0}}, preset)
    check_near(float(cfg["camber_deg"]), -4.0, 0.001, "camber clamps")
    check_near(float(cfg["toe_deg"]), 0.6, 0.001, "toe clamps")
    check_near(float(cfg["caster_deg"]), 12.0, 0.001, "caster clamps")
    check_near(float(cfg["arm_length_m"]), 0.2, 0.001, "arm clamps")
    check_near(float(cfg["ackermann_pct"]), 1.0, 0.001, "Ackermann clamps")

    var good := SuspensionGeometry.analyze(SuspensionGeometry.config({"suspension": {
        "camber_deg": -1.0, "toe_deg": 0.05, "caster_deg": 5.0,
        "arm_length_m": 0.35, "ackermann_pct": 0.8}}, preset))
    var bad := SuspensionGeometry.analyze(SuspensionGeometry.config({"suspension": {
        "camber_deg": 2.5, "toe_deg": 0.05, "caster_deg": 1.0,
        "arm_length_m": 0.65, "ackermann_pct": 0.2}}, preset))
    check(float(good["grip"]) > float(bad["grip"]), "sensible camber gives more grip")
    check(float(good["cornering"]) > float(bad["cornering"]), "shorter arm corners harder")
    check(float(good["self_center"]) > float(bad["self_center"]), "caster self-centers more")
    var toe_in := SuspensionGeometry.analyze(SuspensionGeometry.config({"suspension": {
        "toe_deg": 0.4}}, preset))
    var toe_out := SuspensionGeometry.analyze(SuspensionGeometry.config({"suspension": {
        "toe_deg": -0.4}}, preset))
    check(float(toe_in["stability"]) > float(toe_out["stability"]), "toe-in is more stable")
    check(float(toe_in["drag"]) > 0.0, "toe adds drag")

    var build := BuildMode.new()
    build.arm_length_m = 0.28
    build.camber_deg = -2.2
    build.toe_deg = 0.12
    build.caster_deg = 6.5
    build.scrub_radius_m = 0.05
    build.ackermann_pct = 0.9
    var bp := build.blueprint()
    var saved: Dictionary = bp.get("suspension", {})
    check_near(float(saved.get("camber_deg", 0.0)), -2.2, 0.001, "blueprint saves camber")
    check_near(float(saved.get("ackermann_pct", 0.0)), 0.9, 0.001, "blueprint saves Ackermann")
    var before_pinch: float = build._distance
    var pinch := InputEventMagnifyGesture.new()
    pinch.factor = 1.8
    build._unhandled_input(pinch)
    check(build._distance < before_pinch, "pinch gesture zooms the build camera in")
    build.free()

    var vehicle := PartDB.vehicle("sedan_template")
    var engine_data: Dictionary = PartDB.engines.get(String(vehicle.get("engine_id", "")), {})
    var car := Car.new()
    get_tree().root.add_child(car)
    car.setup(vehicle, engine_data, bp)
    check_near(float(car.suspension_geometry.get("camber_deg", 0.0)), -2.2, 0.001,
        "car uses saved camber")
    check_near(float(car.suspension_geometry.get("ackermann_pct", 0.0)), 0.9, 0.001,
        "car uses saved Ackermann")
    check(float(car.state().get("suspension_grip", 0.0)) > 0.0,
        "car state reports suspension grip")
    car.steer_input = 0.5
    car._apply_steering(1.0)
    var inner: float = car.steer_wheels[0].steering
    var outer: float = car.steer_wheels[1].steering
    check(absf(inner - outer) > 0.001, "Ackermann gives different inner and outer angles")

    var zero_bp := bp.duplicate(true)
    zero_bp["suspension"]["ackermann_pct"] = 0.0
    zero_bp["suspension"]["toe_deg"] = 0.0
    var zero_car := Car.new()
    get_tree().root.add_child(zero_car)
    zero_car.setup(vehicle, engine_data, zero_bp)
    zero_car.steer_input = 0.5
    zero_car._apply_steering(1.0)
    check(absf(zero_car.steer_wheels[0].steering - zero_car.steer_wheels[1].steering) < 0.001,
        "zero Ackermann keeps wheels parallel")
    zero_car.free()
    car.free()


func _test_freeform_shapes() -> void:
    print("-- freeform shape editor: vertices, extrusion, curves, save, drive")
    var shape := ShapeSystem.default_shape()
    check(Array(shape["vertices"]).size() == 8, "default shape has 8 vertices")
    var box_size := ShapeSystem.size(shape)
    check(box_size.x > 0.0 and box_size.y > 0.0 and box_size.z > 0.0,
        "default shape has a size")
    check(ShapeSystem.volume(shape) > 0.0, "default shape has volume")

    shape["vertices"][4][1] = 0.9
    var edited := ShapeSystem.rebuild(shape)
    check(ShapeSystem.size(edited).y > box_size.y, "edited vertex changes the bounds")

    var extrude := ShapeSystem.default_shape()
    extrude["mode"] = "extrude"
    extrude["width_m"] = 1.0
    extrude["height_m"] = 0.6
    extrude["depth_m"] = 0.9
    extrude["taper"] = 0.5
    extrude = ShapeSystem.rebuild(extrude)
    check(Array(extrude["vertices"]).size() == 8, "extrusion has 8 vertices")
    var ext_size := ShapeSystem.size(extrude)
    check_near(ext_size.z, 0.9, 0.001, "extrusion depth is applied")
    check(absf(float(extrude["vertices"][2][0])) < absf(float(extrude["vertices"][1][0])),
        "taper narrows the top of the extrusion")

    var curve := ShapeSystem.default_shape()
    curve["mode"] = "curve"
    curve["segments"] = 16
    curve["curve"] = 1.0
    curve["depth_m"] = 0.5
    curve = ShapeSystem.rebuild(curve)
    check(Array(curve["vertices"]).size() == 32, "curve uses its segment count")
    var mesh := ShapeSystem.mesh(curve)
    check(mesh != null and mesh.get_surface_count() == 1, "curve builds one mesh surface")
    var density := float(PartDB.materials["steel_mild"]["density_kg_m3"])
    var resolved := PartPhysics.resolve({"type": "custom_shape", "shape": curve,
        "material": "steel_mild"}, PartDB.catalog, PartDB.materials)
    check_near(float(resolved["mass_kg"]), ShapeSystem.mass(curve, density), 0.01,
        "custom part mass follows its shape")
    check_near(float(resolved["size"].z), 0.5, 0.01, "custom part keeps its depth")

    GameState.blueprint = {}
    var build := BuildMode.new()
    get_tree().root.add_child(build)
    var index := build.add_custom_part(ShapeSystem.default_shape())
    check(index >= 0 and build.parts.size() == 1, "freeform part is added to the build")
    build.select_part(index)
    build.add_material("steel_mild", 10000.0)
    check(String(build._shape_working.get("mode", "")) == "vertex",
        "shape panel loads the selected part")
    build._shape_working["mode"] = "extrude"
    build._shape_working["width_m"] = 1.4
    build._shape_working["height_m"] = 0.7
    build._shape_working["depth_m"] = 1.1
    build._shape_working["taper"] = 0.6
    build._apply_shape()
    var changed: Dictionary = build.parts[index]
    check(String(changed.get("shape", {}).get("mode", "")) == "extrude",
        "apply changes the part to extrusion")
    check_near(float(changed.get("dims", [0, 0, 0])[2]), 0.7, 0.01,
        "apply updates part dimensions")
    var bp := build.blueprint()
    check(Array(bp.get("parts", [])).size() == 1, "freeform part is in the blueprint")
    check(bp.get("parts", [])[0].has("shape"), "blueprint saves the shape")
    var before_pinch: float = build._distance
    var pinch := InputEventMagnifyGesture.new()
    pinch.factor = 1.8
    build._unhandled_input(pinch)
    check(build._distance < before_pinch, "pinch gesture zooms the build camera in")
    build.free()

    var vehicle := PartDB.vehicle("sedan_template")
    var engine_data: Dictionary = PartDB.engines.get(String(vehicle.get("engine_id", "")), {})
    var car := Car.new()
    get_tree().root.add_child(car)
    car.setup(vehicle, engine_data, bp)
    check(car._all_parts.size() == 1, "car builds the freeform part")
    var custom_node = car._all_parts[0].get("node") if car._all_parts.size() > 0 else null
    check(custom_node != null and custom_node.mesh is ArrayMesh,
        "freeform part uses the generated mesh")
    car.free()
    GameState.blueprint = {}


func _test_differential_multi_axle_suspension() -> void:
    print("-- differential, multi-axle geometry, suspension types")
    var open_cfg := DifferentialSystem.normalize({"type": "open", "bias": 2.0})
    check(String(open_cfg["type"]) == "open", "open differential is normalized")
    check_near(float(open_cfg["bias"]), 1.0, 0.001, "differential bias is clamped")
    var open_eff := DifferentialSystem.traction_efficiency("open", [100.0, 300.0])
    var lsd_eff := DifferentialSystem.traction_efficiency("lsd", [100.0, 300.0])
    var locked_eff := DifferentialSystem.traction_efficiency("locked", [100.0, 300.0])
    check(open_eff < lsd_eff and lsd_eff < locked_eff,
        "locked differential keeps the most traction when wheel speeds differ")
    check(DifferentialSystem.grip_factor("locked") > DifferentialSystem.grip_factor("open"),
        "locked differential has a traction bonus")
    check(DifferentialSystem.corner_factor("locked") < DifferentialSystem.corner_factor("open"),
        "locked differential costs cornering grip")

    GameState.blueprint = {}
    var build := BuildMode.new()
    get_tree().root.add_child(build)
    build.differential_id = "locked"
    var bp := build.blueprint()
    check(String(bp.get("differential", {}).get("type", "")) == "locked",
        "build mode saves the differential type")
    build.free()

    var bus := PartDB.vehicle("bus_template")
    var bus_engine: Dictionary = PartDB.engines.get(String(bus.get("engine_id", "")), {})
    var bus_car := Car.new()
    get_tree().root.add_child(bus_car)
    bus_car.setup(bus, bus_engine, {"version": 2, "parts": [], "differential": {"type": "open"},
        "suspension": {"preset": "leaf_axle", "spring_rate_n_mm": 60.0,
            "damper_ns_mm": 130.0, "ride_height_m": 0.24}})
    check(bus_car.wheel_nodes.size() == 6, "six-wheel bus builds six wheels")
    check(bus_car.axle_count == 3, "six-wheel bus has three axles")
    check(bus_car.driven_wheels.size() == 4, "rear tandem axles are driven")
    check(bus_car.steer_wheels.size() == 2, "only the front axle steers")
    var axle_z: Array[float] = []
    for wheel in bus_car.wheel_nodes:
        axle_z.append(snappedf(wheel.position.z, 0.01))
    axle_z.sort()
    check(axle_z[0] < axle_z[2] and axle_z[2] < axle_z[4],
        "six-wheel geometry has three distinct axle lines")
    check(String(bus_car.state().get("suspension_type", "")) == "leaf_axle",
        "car reports the leaf-axle suspension type")
    check(int(bus_car.state().get("axle_count", 0)) == 3, "HUD state reports three axles")
    var open_grip := bus_car.wheel_nodes[0].wheel_friction_slip
    bus_car.free()

    var locked_car := Car.new()
    get_tree().root.add_child(locked_car)
    locked_car.setup(bus, bus_engine, {"version": 2, "parts": [],
        "differential": {"type": "locked"},
        "suspension": {"preset": "leaf_axle"}})
    check(String(locked_car.differential["type"]) == "locked",
        "locked differential reaches the car")
    check(locked_car.wheel_nodes[0].wheel_friction_slip < open_grip,
        "locked differential reduces cornering grip")
    check(String(locked_car.state().get("differential_type", "")) == "locked",
        "HUD state reports the differential type")
    locked_car.free()

    var preset_ids := ["macpherson", "double_wishbone", "offroad_long_travel",
        "leaf_axle", "air_ride"]
    var springs: Array[float] = []
    for preset_id in preset_ids:
        var preset := PartDB.suspension_preset(preset_id)
        check(not preset.is_empty(), "suspension preset %s exists" % preset_id)
        springs.append(float(preset.get("spring_rate_n_mm", 0.0)))
    check(springs.duplicate().size() == 5 and springs[0] != springs[1],
        "suspension types have distinct spring rates")
    var wishbone_car := Car.new()
    get_tree().root.add_child(wishbone_car)
    wishbone_car.setup(PartDB.vehicle("sedan_template"),
        PartDB.engines.get(String(PartDB.vehicle("sedan_template").get("engine_id", "")), {}),
        {"version": 2, "parts": [], "suspension": {"preset": "double_wishbone",
            "spring_rate_n_mm": 48.0, "damper_ns_mm": 120.0, "ride_height_m": 0.2}})
    check(String(wishbone_car.state().get("suspension_type", "")) == "double_wishbone",
        "selected double-wishbone suspension reaches the car")
    check(wishbone_car.suspension_geometry.get("config", {}).get("camber_deg", 0.0) == -1.0,
        "double-wishbone camber reaches the geometry")
    wishbone_car.free()
    GameState.blueprint = {}


func _test_connections() -> void:
    print("-- pipe, profile, and plate connections")
    var parts: Array = [
        {"id": "pipe_1", "type": "pipe", "pos": [0.0, 0.0, 0.0]},
        {"id": "plate_1", "type": "body_panel", "pos": [0.5, 0.0, 0.0]},
        {"id": "plate_far", "type": "body_panel", "pos": [6.0, 0.0, 0.0]},
    ]
    var linked := ConnectionSystem.link([], parts, "pipe_1", "plate_1", "weld", 0.9)
    check(bool(linked.get("ok", false)), "pipe and plate can be welded")
    check(linked["connections"].size() == 1, "connection list gets one joint")
    check_near(float(linked["connections"][0]["strength_nm"]), 8100.0, 0.001,
        "weld strength follows quality")
    check(not bool(ConnectionSystem.link(linked["connections"], parts,
        "pipe_1", "plate_1").get("ok", true)), "duplicate connection is rejected")
    check(not bool(ConnectionSystem.link([], parts, "pipe_1", "plate_far").get("ok", true)),
        "parts far apart cannot be connected")
    var normalized := ConnectionSystem.normalize([
        {"a": "pipe_1", "b": "plate_1", "kind": "clamp"},
        {"a": "pipe_1", "b": "missing", "kind": "weld"},
    ], parts)
    check(normalized.size() == 1 and String(normalized[0]["kind"]) == "clamp",
        "normalize drops dangling connections")

    var build := BuildMode.new()
    get_tree().root.add_child(build)
    build.parts = [
        {"id": "pipe_1", "type": "pipe", "material": "steel_mild", "profile": "round",
            "dims": [1.0, 0.1, 0.1], "pos": [0.0, 0.0, 0.0]},
        {"id": "plate_1", "type": "body_panel", "material": "aluminium",
            "profile": "plate", "dims": [0.5, 0.5, 0.01], "pos": [0.4, 0.0, 0.2]},
    ]
    check(bool(build.connect_parts("pipe_1", "plate_1", "bolt").get("ok", false)),
        "build mode connects selected pipe and plate")
    check(build.connections.size() == 1, "build mode stores the joint")
    var bp := build.blueprint()
    check(Array(bp.get("connections", [])).size() == 1, "blueprint saves the joint")
    build.remove_connections_for("plate_1")
    check(build.connections.is_empty(), "removing a part can clear its joints")
    var before_pinch: float = build._distance
    var pinch := InputEventMagnifyGesture.new()
    pinch.factor = 1.8
    build._unhandled_input(pinch)
    check(build._distance < before_pinch, "pinch gesture zooms the build camera in")
    build.free()

    var vehicle := PartDB.vehicle("sedan_template")
    var engine_data: Dictionary = PartDB.engines.get(String(vehicle.get("engine_id", "")), {})
    var car := Car.new()
    get_tree().root.add_child(car)
    car.setup(vehicle, engine_data, {"version": 2, "parts": [
        {"id": "pipe_1", "type": "pipe", "material": "steel_mild", "profile": "round",
            "dims": [1.0, 0.1, 0.1], "pos": [0.0, 0.0, 0.0]},
        {"id": "plate_1", "type": "body_panel", "material": "aluminium",
            "profile": "plate", "dims": [0.5, 0.5, 0.01], "pos": [0.4, 0.0, 0.2]},
    ], "connections": [{"a": "pipe_1", "b": "plate_1", "kind": "weld", "quality": 0.9}]})
    check(car.connections.size() == 1, "car receives the saved joint")
    check(car.connection_strength_nm > 0.0, "car reports joint strength")
    check(int(car.state().get("connections", 0)) == 1, "HUD state reports joints")
    car.free()
    GameState.blueprint = {}


func _test_weather() -> void:
    print("-- weather, temperature, altitude, and surface")
    var clear := WeatherSystem.profile("clear")
    var rain := WeatherSystem.profile("rain")
    var snow := WeatherSystem.profile("snow")
    var desert := WeatherSystem.profile("desert")
    check(String(WeatherSystem.normalize("nope")) == "clear",
        "unknown weather falls back to clear")
    check(float(rain["grip"]) < float(clear["grip"]), "rain reduces tire grip")
    check(float(snow["grip"]) < float(rain["grip"]), "snow is slicker than rain")
    check(float(desert["ambient_c"]) > 35.0, "desert has high ambient temperature")
    check(float(snow["air_factor"]) < float(clear["air_factor"]),
        "altitude and cold air reduce density")
    check(float(snow["cooling"]) > float(clear["cooling"]),
        "cold weather improves cooling")
    check(float(desert["cooling"]) < float(clear["cooling"]),
        "desert heat reduces cooling")

    var vehicle := PartDB.vehicle("sedan_template")
    var engine_data: Dictionary = PartDB.engines.get(String(vehicle.get("engine_id", "")), {})
    var car := Car.new()
    get_tree().root.add_child(car)
    car.setup(vehicle, engine_data, {"version": 2, "parts": []})
    var dry_grip := car.wheel_nodes[0].wheel_friction_slip
    car.apply_weather("snow")
    check(car.weather_id == "snow", "car accepts the selected weather")
    check(car.wheel_nodes[0].wheel_friction_slip < dry_grip * 0.6,
        "snow lowers wheel friction on the car")
    check(car.ambient_c < 0.0, "snow lowers ambient temperature")
    check_near(float(car.state().get("air_factor", 1.0)), float(snow["air_factor"]),
        0.001, "car state reports the altitude air factor")
    check(car.thermal.ambient_c == car.ambient_c, "thermal model receives weather temperature")
    check(car.thermal.radiator_ua > car._radiator_base_ua,
        "snow raises radiator capacity")
    car.free()

    var arena := Arena.new()
    arena.weather = "rain"
    get_tree().root.add_child(arena)
    check(arena.car.weather_id == "rain", "arena applies weather to the spawned car")
    check(arena.car.ambient_c < 20.0, "arena car gets rain temperature")
    arena.free()


func _test_emissions_and_legal() -> void:
    print("-- emissions and roadworthiness")
    var petrol := EmissionsSystem.estimate("petrol", 8.0, 0.4, 1.0, 1.0, 0.0)
    var diesel := EmissionsSystem.estimate("diesel", 12.0, 0.4, 1.0, 1.0, 0.0)
    var electric := EmissionsSystem.estimate("electric", 0.0)
    check_near(float(petrol["co2_g_km"]), 184.8, 0.1, "petrol CO2 follows fuel consumption")
    check_near(float(diesel["co2_g_km"]), 321.6, 0.1, "diesel CO2 follows fuel consumption")
    check_near(float(electric["co2_g_km"]), 0.0, 0.001, "electric car has zero tailpipe CO2")
    check(float(diesel["nox_g_km"]) > float(petrol["nox_g_km"]),
        "diesel emits more NOx than petrol")
    var broken := EmissionsSystem.estimate("petrol", 8.0, 0.4, 0.2, 0.1, 0.0)
    check(float(broken["co_g_km"]) > float(petrol["co_g_km"]),
        "damaged engine and dead catalyst raise CO")
    var altitude := EmissionsSystem.estimate("petrol", 8.0, 0.4, 1.0, 1.0, 2500.0)
    check(float(altitude["nox_g_km"]) > float(petrol["nox_g_km"]),
        "altitude raises NOx")
    check(EmissionsSystem.passes(petrol, "euro4"), "clean petrol passes Euro 4")
    check(not EmissionsSystem.passes(broken, "euro4"), "damaged engine fails Euro 4")
    check(EmissionsSystem.standard("nope") == "euro4", "unknown standard falls back to Euro 4")

    var vehicle := PartDB.vehicle("sedan_template")
    var engine_data: Dictionary = PartDB.engines.get(String(vehicle.get("engine_id", "")), {})
    var car := Car.new()
    get_tree().root.add_child(car)
    car.setup(vehicle, engine_data, {"version": 2, "parts": []})
    car.apply_weather("clear")
    var clean := LegalSystem.inspect(car)
    check(bool(clean["passed"]), "clean car passes the roadworthiness test")
    check(Array(clean["checks"]).size() == 7, "roadworthiness reports seven checks")
    check(float(car.emissions()["co2_g_km"]) > 0.0, "car reports CO2")
    car.body_damage = 0.9
    car.glass_damage = 0.9
    car.brake_wear = 0.9
    car.punctured = true
    var failed := LegalSystem.inspect(car)
    check(not bool(failed["passed"]), "damaged car fails the roadworthiness test")
    var failed_ids: Array[String] = []
    for check in failed["checks"]:
        if not bool(check["ok"]):
            failed_ids.append(String(check["id"]))
    check(failed_ids.has("bodi") and failed_ids.has("ban"), "failed checks identify body and tires")
    car.free()

    GameState.progress["legal_ignored"] = false
    LegalSystem.ignore(true)
    check(bool(GameState.progress.get("legal_ignored", false)), "roadworthiness can be ignored")
    LegalSystem.ignore(false)
    check(not bool(GameState.progress.get("legal_ignored", true)), "ignore flag can be cleared")
    var panel := LegalPanel.new()
    get_tree().root.add_child(panel)
    check(panel._status.text.length() > 0, "roadworthiness panel shows a status")
    check(panel._rows.get_child_count() == 7, "roadworthiness panel lists all checks")
    panel.free()
    GameState.blueprint = {}


func _test_lap_timer() -> void:
    print("-- circuit lap timing")
    var timer := LapTimer.new(Vector2.ZERO, 12.0, 45.0)
    timer.reset(Vector3(28.0, 0.0, 0.0))
    check(timer.lap_number() == 1, "lap timer starts on lap 1")
    for i in range(1, 13):
        var angle := TAU * float(i) / 12.0
        timer.step(Vector3(cos(angle) * 28.0, 0.0, sin(angle) * 28.0), 1.0)
    check(timer.lap_count == 1, "full circle completes one lap")
    check_near(timer.last_lap_s, 11.0, 0.1, "lap time accumulates")
    check_near(timer.best_lap_s, 11.0, 0.1, "first lap becomes best")
    check(timer.lap_number() == 2, "lap number advances")
    check(LapTimer.format_time(83.4) == "01:23.4", "lap time formats as mm:ss.t")

    var reverse := LapTimer.new(Vector2.ZERO, 12.0, 45.0)
    reverse.reset(Vector3(28.0, 0.0, 0.0))
    for i in range(1, 13):
        var angle := -TAU * float(i) / 12.0
        reverse.step(Vector3(cos(angle) * 28.0, 0.0, sin(angle) * 28.0), 1.0)
    check(reverse.lap_count == 0, "wrong-way driving does not count a lap")

    var off := LapTimer.new(Vector2.ZERO, 12.0, 45.0)
    off.reset(Vector3(28.0, 0.0, 0.0))
    for i in range(1, 13):
        var angle := TAU * float(i) / 12.0
        off.step(Vector3(cos(angle) * 5.0, 0.0, sin(angle) * 5.0), 1.0)
    check(off.lap_count == 0, "driving inside the track does not count a lap")

    var arena := Arena.new()
    arena.map_name = "sirkuit"
    get_tree().root.add_child(arena)
    check(arena.lap_timer != null, "circuit arena owns a lap timer")
    check(arena.car.global_position.distance_to(Vector3(28.0, 1.1, 0.0)) < 0.5,
        "circuit car starts on the start line")
    var status := arena.lap_status()
    check(int(status.get("lap", 0)) == 1, "lap status reports lap 1")
    var hud := Hud.new()
    hud.setup(arena.car, arena)
    get_tree().root.add_child(hud)
    await get_tree().process_frame
    hud._update_lap()
    check(hud._lap.visible and hud._lap.text.contains("Lap"), "HUD shows lap timing")
    hud.free()
    arena.free()


func _test_city_traffic() -> void:
    print("-- city road network and traffic")
    check(RoadNetwork.roads().size() == 2, "city has two connected roads")
    check(RoadNetwork.point_on_road(Vector2(0.0, 80.0)), "main avenue is drivable")
    check(RoadNetwork.point_on_road(Vector2(-80.0, 0.0)), "cross street is drivable")
    check(not RoadNetwork.point_on_road(Vector2(22.0, 22.0)),
        "building block is not on a road")
    check(RoadNetwork.point_on_road(Vector2(8.0, 8.0), 1.5),
        "road margin accepts the intersection")
    var spawns := RoadNetwork.traffic_spawns()
    check(spawns.size() == 16, "both roads get four cars per lane")
    var clip := TrafficCar.new()
    get_tree().root.add_child(clip)
    clip.setup("z", -3.5, 1, 0.0, 10.0, Color.BLUE)
    clip.advance(1.0)
    check_near(float(clip.progress), 10.0, 0.01, "traffic advances at its speed")
    check(clip.position.z >= 9.9, "traffic moves along the z road")
    clip.advance(1000.0)
    check(absf(clip.progress) <= 130.0, "traffic wraps at the road end")
    clip.queue_free()

    var system := TrafficSystem.new()
    get_tree().root.add_child(system)
    check(system.cars.size() == 16, "traffic system spawns all city cars")
    var on_road := 0
    for car in system.cars:
        if RoadNetwork.point_on_road(Vector2(car.position.x, car.position.z)):
            on_road += 1
    check(on_road == 16, "every traffic car starts on a road")
    system.set_paused(true)
    var before := system.cars[0].position
    system._physics_process(1.0)
    check(system.cars[0].position.is_equal_approx(before), "paused traffic stays put")
    system.queue_free()

    var arena := Arena.new()
    arena.map_name = "kota"
    get_tree().root.add_child(arena)
    check(arena.traffic != null, "city arena creates traffic")
    check(arena.traffic.cars.size() == 16, "city arena has 16 moving cars")
    check(arena.car.global_position.distance_to(Vector3(10.0, 1.1, 10.0)) < 0.5,
        "city car spawns beside the road")
    check(RoadNetwork.point_on_road(Vector2(arena.traffic.cars[0].position.x,
        arena.traffic.cars[0].position.z)), "city traffic is on the network")
    arena.queue_free()


func _test_terrain_maps() -> void:
    print("-- workshop and terrain maps")
    check(MapSystem.normalize("gurun") == "gurun", "desert map is registered")
    check(MapSystem.normalize("nope") == "arena", "unknown map falls back to arena")
    check(MapSystem.grip("salju") < MapSystem.grip("kota"), "snow has less grip than city")
    check(MapSystem.grip("bebatuan") < MapSystem.grip("gunung"), "mud is slicker than mountain")
    var expected := {"bengkel": 7, "gurun": 20, "tropis": 35, "salju": 30,
        "gunung": 15, "bebatuan": 20}
    for map_name in expected.keys():
        var arena := Arena.new()
        arena.map_name = map_name
        get_tree().root.add_child(arena)
        check(arena.map_feature_kind == map_name, "%s sets its feature kind" % map_name)
        check(arena.map_features >= int(expected[map_name]),
            "%s builds enough scenery" % map_name)
        check_near(arena.car.surface_grip, MapSystem.grip(map_name), 0.001,
            "%s applies surface grip" % map_name)
        check(arena.car.global_position.y > 0.5, "%s has a valid spawn" % map_name)
        if map_name == "bengkel":
            check(arena.traffic == null, "workshop has no road traffic")
        if map_name == "bebatuan":
            check(arena.car.wheel_nodes[0].wheel_friction_slip < 2.5,
                "mud reduces wheel friction")
        arena.queue_free()


func _test_aero_bench() -> void:
    print("-- wind tunnel and test bench")
    var rho_sea := AeroSystem.air_density(0.0, 25.0)
    var rho_high := AeroSystem.air_density(3000.0, 25.0)
    check(rho_high < rho_sea, "air is thinner at altitude")
    check(rho_sea > 1.1 and rho_sea < 1.3, "sea-level air density is realistic")
    var drag_60 := AeroSystem.drag_force(rho_sea, 0.32, 2.0, 60.0 / 3.6)
    var drag_120 := AeroSystem.drag_force(rho_sea, 0.32, 2.0, 120.0 / 3.6)
    check_near(drag_120 / maxf(0.01, drag_60), 4.0, 0.05, "drag scales with speed squared")
    check(AeroSystem.downforce(rho_sea, 0.35, 2.0, 40.0) > 0.0,
        "downforce is positive at speed")
    var vmax := AeroSystem.top_speed(100000.0, rho_sea, 0.32, 2.0, 180.0)
    check(vmax > 150.0 and vmax < 300.0, "top speed is plausible for 100 kW")
    check(AeroSystem.grade_force(1200.0, 0.0) == 0.0, "flat road has no grade force")
    check(AeroSystem.grade_force(1200.0, 10.0) > 900.0, "10 percent grade pushes the car back")
    check(AeroSystem.max_grade(1200.0, 1200.0 * 9.81 * 1.0, 180.0) > 30.0,
        "dry asphalt can climb a steep grade")
    check(AeroSystem.max_grade(1200.0, 1200.0 * 9.81 * 0.35, 180.0)
        < AeroSystem.max_grade(1200.0, 1200.0 * 9.81, 180.0),
        "snow cannot climb as steep a grade")
    check(AeroSystem.braking_distance(100.0, 1.0)
        < AeroSystem.braking_distance(100.0, 0.35), "snow needs a longer braking distance")
    check(AeroSystem.frontal_area(1.8, 1.4) > 1.5, "frontal area uses vehicle dimensions")

    var lab := TestLab.new()
    get_tree().root.add_child(lab)
    await get_tree().process_frame
    check(lab._wind_graph.title.contains("Terowongan angin")
        or lab._wind_graph.title.contains("Wind tunnel"),
        "test bench shows wind tunnel results")
    check(lab._wind_graph.series.size() == 2, "wind graph draws drag and downforce")
    check(lab._brake_graph.series.size() == 1, "brake graph draws a distance curve")
    lab.free()


func _test_lights_wipers_depth() -> void:
    print("-- lights, wipers, simulation depth")
    var vehicle := PartDB.vehicle("sedan_template")
    var engine_data: Dictionary = PartDB.engines.get(String(vehicle.get("engine_id", "")), {})
    var car := Car.new()
    car.setup(vehicle, engine_data, {"version": 2, "parts": []})
    check(car._headlights.size() == 2, "car has two headlights")
    check(car._headlights[0].light_energy == 0.0, "headlights start off")
    car.toggle_lights()
    check(car._headlights[0].light_energy > 0.0, "headlights cast light when switched on")
    check(car._lamps.size() >= 8, "tail, indicator and reverse lamps exist")
    car.toggle_lights()
    check(car._headlights[0].light_energy == 0.0, "headlights turn off again")
    check(car._wiper != null and not car._wiper.visible, "wiper starts hidden")
    car.toggle_wipers()
    check(car._wiper.visible, "wiper becomes visible")
    var before := car._wiper.rotation.z
    car._process(0.2)
    check(car._wiper.rotation.z != before, "wiper blade sweeps over the glass")
    car.toggle_wipers()
    check(not car._wiper.visible, "wiper hides when switched off")

    car.set_sim_depth("basic")
    check(car.deep_update_interval() == 0.1, "basic depth updates thermal systems at 10 Hz")
    car.set_sim_depth("full")
    check(car.deep_update_interval() == 0.0, "full depth updates thermal systems every frame")
    GameState.settings["sim_depth"] = "basic"
    var basic_car := Car.new()
    basic_car.setup(vehicle, engine_data, {"version": 2, "parts": []})
    check(basic_car.sim_depth == "basic", "saved simulation depth is applied to the car")
    GameState.settings["sim_depth"] = "full"
    car.free()
    basic_car.free()


func _test_lubrication_load_transfer() -> void:
    print("-- lubrication, load transfer, downforce")
    var oil := LubricationSystem.new()
    oil.step(1.0, 800.0, 0.0, 1.0, 90.0)
    var idle_pressure := oil.oil_pressure_kpa
    oil.step(1.0, 6000.0, 1.0, 1.0, 90.0)
    check(oil.oil_pressure_kpa > idle_pressure, "oil pressure rises with rpm")
    check(oil.film_strength > 0.5, "healthy oil keeps a film")
    check(oil.power_factor() > 0.9, "healthy lubrication keeps engine power")
    var worn := LubricationSystem.new()
    worn.step(1.0, 6000.0, 1.0, 0.05, 90.0)
    check(worn.oil_pressure_kpa < oil.oil_pressure_kpa, "worn oil lowers pressure")
    check(worn.power_factor() < oil.power_factor(), "worn oil costs power")
    var hot := LubricationSystem.new()
    hot.step(50.0, 5000.0, 1.0, 1.0, 130.0)
    check(hot.oil_temp_c > 100.0, "oil heats up with the engine")
    check(hot.friction_factor() < 1.01, "hot oil is thinner than cold oil")

    var still := LoadTransfer.factors(1200.0, 2.6, 0.0, 0.0, 0.0, 1.6)
    check_near(still["front"], 1.0, 0.01, "stationary front load is balanced")
    check_near(still["rear"], 1.0, 0.01, "stationary rear load is balanced")
    var accel := LoadTransfer.factors(1200.0, 2.6, 0.0, 5.0, 0.0, 1.6)
    check(accel["rear"] > still["rear"], "acceleration loads the rear axle")
    check(accel["front"] < still["front"], "acceleration unloads the front axle")
    var brake := LoadTransfer.factors(1200.0, 2.6, 0.0, -8.0, 0.0, 1.6)
    check(brake["front"] > still["front"], "braking loads the front axle")
    var corner := LoadTransfer.factors(1200.0, 2.6, 0.0, 0.0, 6.0, 1.6)
    check(corner["right"] > corner["left"], "cornering transfers load to the outside")
    var wing := LoadTransfer.factors(1200.0, 2.6, 0.0, 0.0, 0.0, 1.6, 0.5, 800.0)
    check(wing["rear"] > still["rear"], "downforce adds rear load")
    check(LoadTransfer.wheel_factor(still, true, false) == 1.0, "balanced wheel has unit load")

    var car := Car.new()
    var vehicle := PartDB.vehicle("sedan_template")
    var engine_data: Dictionary = PartDB.engines.get(String(vehicle.get("engine_id", "")), {})
    car.setup(vehicle, engine_data, {"version": 2, "parts": []})
    check(car.lubrication != null, "car owns a lubrication model")
    check(car._aero_area > 1.0, "car tracks frontal area for downforce")
    check(car.state().has("oil_pressure_kpa"), "HUD state includes oil pressure")
    check(car.state().has("load_front"), "HUD state includes axle load")
    car.free()


func _test_wear_fatigue_rust_leaks() -> void:
    print("-- wear, fatigue, rust, leaks")
    var state := MaintenanceSystem.default_state()
    check(state.has("engine_wear") and state.has("fatigue") and state.has("rust"),
        "maintenance tracks engine wear, fatigue, and rust")
    check(state.has("oil_leak") and state.has("coolant_leak"),
        "maintenance tracks oil and coolant leaks")
    var progress := {"money": 50000, "maintenance": state.duplicate(true)}
    state["fatigue"] = 0.5
    progress["maintenance"]["fatigue"] = 0.5
    check_near(MaintenanceSystem.condition(state, "fatigue"), 0.5, 0.001,
        "fatigue lowers structural condition")
    check(MaintenanceSystem.repair(progress, "fatigue"), "fatigue can be repaired")
    check_near(MaintenanceSystem.condition(progress["maintenance"], "fatigue"), 1.0,
        0.001, "fatigue repair restores strength")
    state["oil_leak"] = true
    progress["maintenance"]["oil_leak"] = true
    check_near(MaintenanceSystem.condition(state, "leak"), 0.0, 0.001,
        "oil leak counts as a leak")
    check(MaintenanceSystem.repair(progress, "leak"), "oil leak can be repaired")
    check(not bool(progress["maintenance"]["oil_leak"]), "repair clears the oil leak")

    var vehicle := PartDB.vehicle("sedan_template")
    var engine_data: Dictionary = PartDB.engines.get(String(vehicle.get("engine_id", "")), {})
    var car := Car.new()
    car.setup(vehicle, engine_data, {"version": 2, "parts": []})
    car.wear_for_distance(1000.0, 0.0)
    check_near(car.engine_wear, 0.1, 0.001, "1000 km wears the engine 10 percent")
    check_near(car.fatigue, 0.05, 0.001, "1000 km accumulates fatigue")
    check(car.rust > 0.1, "weather and distance add rust")
    car.apply_impact(55.0)
    check(car.oil_leak, "a 55 km/h impact starts an oil leak")
    car.apply_impact(70.0)
    check(car.coolant_leak, "a 70 km/h impact starts a coolant leak")
    check(Array(car.state()["warnings"]).has("oil_leak"), "HUD warns about oil leak")
    check(car._paint_meshes.size() >= 5, "body has hood, trunk, roof, and mirror panels")
    check(car._body_mesh.get_child_count() >= 5, "body has bumpers, grille, and trim")
    check(not car.wheel_nodes.is_empty() and car.wheel_nodes[0].get_child_count() >= 7,
        "wheels have tire, alloy rim, and five spokes")
    check(car._body_mesh.mesh.get_surface_count() == 1,
        "body uses the rounded ArrayMesh")
    var body_vertices: Array = car._body_mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    check(body_vertices.size() > 100, "rounded body has softened edge geometry")
    car.rust = 0.8
    car._apply_damage_visuals()
    var body_mat := car._body_mesh.material_override as StandardMaterial3D
    check(body_mat != null and body_mat.albedo_color.r > 0.2,
        "rust darkens the body paint")
    var body_marks := {
        "bus_template": "BusWindowStrip",
        "pickup_template": "BedRailLeft",
        "van_template": "VanRearDoor",
        "camper_template": "CamperRoofBox",
    }
    for id in body_marks:
        var special := Car.new()
        var special_data := PartDB.vehicle(id)
        special.setup(special_data, PartDB.engines.get(
            String(special_data.get("engine_id", "")), {}), {"version": 2, "parts": []})
        check(special._body_mesh.get_node_or_null(body_marks[id]) != null,
            "%s has its own body detail" % id)
        special.free()

    var fresh := Car.new()
    fresh.setup(vehicle, engine_data, {"version": 2, "parts": []})
    var worn := Car.new()
    worn.setup(vehicle, engine_data, {"version": 2, "parts": []})
    worn.engine_wear = 0.8
    for test_car in [fresh, worn]:
        test_car.engine_running = true
        test_car.engine_rpm = 3000.0
        test_car.throttle = 1.0
        test_car._update_engine(0.1)
    check(worn._wheel_torque < fresh._wheel_torque, "worn engine makes less torque")
    car.free()
    fresh.free()
    worn.free()


func _test_wire_heat_connections() -> void:
    print("-- wire heat and disconnected parts")
    var electrical := ElectricalSystem.new()
    electrical.setup({})
    check_near(electrical.wire_temperature_c("lights"), 25.0, 0.001,
        "wire starts at ambient")
    electrical.step_wires(10.0, {"lights": 8.0})
    check(electrical.wire_temperature_c("lights") > 25.0, "current heats the wire")
    var hot := ElectricalSystem.new()
    hot.setup({})
    hot.set_wire("lights", 0.5, 10.0)
    hot.step_wires(60.0, {"lights": 8.0})
    check(hot.wire_temperature_c("lights") > 30.0, "thin long wire gets hotter")
    check(hot.wire_temperature_c("lights")
        > electrical.wire_temperature_c("lights"), "thin wire is hotter than stock")
    check(electrical.circuit_voltage("lights", 8.0) < electrical.voltage,
        "wire resistance drops circuit voltage")
    check(electrical.circuit_status("lights", 8.0) == "ok", "stock light circuit is healthy")

    var parts := [
        {"id": "frame", "pos": [0.0, 0.0, 0.0]},
        {"id": "engine", "pos": [0.0, 0.0, -0.8]},
        {"id": "seat", "pos": [0.0, 0.0, 0.8]},
    ]
    var empty: Array = []
    check(ConnectionSystem.groups(parts, empty).size() == 3,
        "three loose parts form three groups")
    check(not ConnectionSystem.fully_connected(parts, empty),
        "loose parts are not a connected vehicle")
    check(ConnectionSystem.unconnected_parts(parts, empty).size() == 2,
        "two parts are unconnected when nothing is bolted")
    var first := ConnectionSystem.link(empty, parts, "frame", "engine", "bolt")
    check(first["ok"], "frame and engine can be bolted")
    var second := ConnectionSystem.link(first["connections"], parts, "engine", "seat", "bolt")
    check(second["ok"], "seat can be bolted to the engine")
    check(ConnectionSystem.fully_connected(parts, second["connections"]),
        "all parts connected after two bolts")
    check(ConnectionSystem.validate(parts, second["connections"])["ok"],
        "connection validation passes for a complete frame")
    var device := DeviceInfo.snapshot()
    for key in ["os", "model", "cpu", "cores", "renderer", "screen", "fps", "physics_hz"]:
        check(device.has(key), "device diagnostics include " + key)
    check(String(device["screen"]).contains("x"), "device diagnostics report screen size")
    check(not DeviceInfo.summary().is_empty(), "device summary is readable")
    var diesel := _engine("2kd_ftv")
    check(diesel.is_diesel(), "2KD engine runs on diesel")
    check(diesel.cetane_index(200.0, 1.0, 51.0, 20.0) <= diesel.cetane_index(200.0, 1.0, 45.0, -5.0),
        "cold weather and low cetane increase diesel knock")
    check(diesel.ignition_delay_ms(200.0, 1.0, 60.0, 20.0) < diesel.ignition_delay_ms(200.0, 1.0, 45.0, -5.0),
        "high cetane shortens diesel ignition delay")
    check_near(_engine("k20a").ignition_delay_ms(900.0), 0.0, 0.001,
        "petrol engines do not use cetane delay")
    var diesel_fuel := FuelSystem.new()
    diesel_fuel.set_cetane(80.0)
    check_near(diesel_fuel.cetane, 70.0, 0.001, "cetane is clamped to its range")
    var bp := {"version": 2, "paint": "biru", "parts": [{"type": "body_panel", "pos": [0.0, 0.0, 0.0]}]}
    var bp_path := "user://test_blueprint_export.json"
    check(GameState.save_blueprint(bp_path, bp), "blueprint file can be exported")
    var loaded_bp := GameState.load_blueprint(bp_path)
    check(String(loaded_bp.get("paint", "")) == "biru", "exported blueprint keeps data")
    check(Array(loaded_bp.get("parts", [])).size() == 1, "exported blueprint keeps parts")
    check(not GameState.blueprint_dir().is_empty(), "blueprint export folder resolves")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(bp_path))


func _test_tire_pacejka_schedule() -> void:
    print("-- Pacejka tire and service schedule")
    check_near(TireModel.curve(0.0), 0.0, 0.001, "zero slip makes no tire force")
    check(TireModel.peak_slip() > 0.05 and TireModel.peak_slip() < 0.5,
        "Pacejka peak slip is realistic")
    check(TireModel.peak_factor() > 0.6, "Pacejka curve has a strong peak")
    check(TireModel.force(0.2, 1.0, 3000.0) > TireModel.force(0.2, 1.0, 1500.0),
        "tire force rises with load")
    check(TireModel.slip_ratio(10.0, 10.0) == 0.0, "matching speeds mean zero slip")
    check(TireModel.slip_ratio(20.0, 10.0) > 0.0, "spinning wheel has positive slip")

    var state := MaintenanceSystem.default_state()
    var schedule := MaintenanceSystem.service_schedule(state)
    check(schedule.size() >= 6, "schedule covers oil, brakes, tires, engine, fatigue, rust")
    check(String(schedule[0]["kind"]) == "oil", "fresh car needs oil first")
    state["brake_wear"] = 0.95
    var worn := MaintenanceSystem.next_service(state)
    check(String(worn["kind"]) == "brakes", "worn brakes become the next service")
    check(float(worn["due_km"]) < 100.0, "worn brakes are due soon")
    check(float(worn["days"]) > 0.0, "service schedule has calendar days")
    check(MaintenanceSystem.next_service(MaintenanceSystem.default_state())["due_km"] > 0.0,
        "next service has a positive distance")


func _test_network() -> void:
    print("-- network transport and server authority")
    var message := {"version": 1, "type": "input", "input": {"sequence": 2, "throttle": 3.0}}
    var bytes := NetSession.encode_message(message)
    check(bytes.size() > 2 and bytes[bytes.size() - 1] == 10, "messages end with newline")
    var decoded := NetSession.decode_line(bytes.get_string_from_utf8().strip_edges())
    check(String(decoded.get("type", "")) == "input", "message round-trips")
    check(NetSession.decode_line('{"version": 99}').is_empty(),
        "wrong protocol version is rejected")
    var authority := NetAuthority.new()
    check(authority.submit(1, {"sequence": 1, "throttle": 9.0, "steer": -5.0}),
        "server accepts first input")
    check_near(float(authority.latest(1)["throttle"]), 1.0, 0.001,
        "server clamps throttle")
    check_near(float(authority.latest(1)["steer"]), -1.0, 0.001,
        "server clamps steering")
    check(not authority.submit(1, {"sequence": 1, "throttle": 0.0}),
        "server rejects stale sequence")
    check_near(float(authority.latest(1)["throttle"]), 1.0, 0.001,
        "rejected input does not change authority state")

    var server := NetSession.new()
    var client := NetSession.new()
    add_child(server)
    add_child(client)
    check(server.host(0), "server listens on an ephemeral port")
    check(server.port > 0, "server reports its port")
    check(client.join("127.0.0.1", server.port), "client starts connecting")
    var deadline := Time.get_ticks_msec() + 2500
    while Time.get_ticks_msec() < deadline and server.peer_count() == 0:
        server._process(0.01)
        client._process(0.01)
        OS.delay_msec(10)
    check(server.peer_count() == 1, "client reaches server")
    client.send_to_server({"version": 1, "type": "input",
        "input": {"sequence": 1, "throttle": 4.0, "steer": 2.0}})
    deadline = Time.get_ticks_msec() + 1500
    while Time.get_ticks_msec() < deadline and server.authority.latest(1).is_empty():
        server._process(0.01)
        client._process(0.01)
        OS.delay_msec(10)
    check(not server.authority.latest(1).is_empty(), "server receives client input")
    check_near(float(server.authority.latest(1)["throttle"]), 1.0, 0.001,
        "network input is sanitised")
    var received: Array = []
    client.message_received.connect(func(_peer: int, msg: Dictionary): received.append(msg))
    server.broadcast({"version": 1, "type": "snapshot", "state": {"x": 1.5}})
    var got_snapshot := false
    deadline = Time.get_ticks_msec() + 1500
    while Time.get_ticks_msec() < deadline and not got_snapshot:
        server._process(0.01)
        client._process(0.01)
        OS.delay_msec(10)
        for msg in received:
            if String(msg.get("type", "")) == "snapshot":
                got_snapshot = true
    check(got_snapshot, "client receives server snapshot")
    server.close()
    client.close()
    server.queue_free()
    client.queue_free()


func _test_performance_guard() -> void:
    print("-- adaptive performance guard")
    var guard := PerformanceGuard.new(0.85)
    check_near(PerformanceGuard.scale_for_quality("high"), 1.0, 0.001,
        "high quality starts at full resolution")
    check_near(PerformanceGuard.scale_for_quality("low"), 0.65, 0.001,
        "low quality starts below full resolution")
    var dropped := 0.85
    for i in range(10):
        dropped = guard.update(20.0, 1.0)
    check(dropped < 0.85, "low FPS lowers 3D resolution")
    check(dropped >= PerformanceGuard.MIN_SCALE, "scale never drops below the floor")
    for i in range(30):
        dropped = guard.update(70.0, 1.0)
    check_near(dropped, 0.85, 0.001, "steady high FPS restores the base scale")
    guard.update(0.0, 1.0)
    check_near(guard.scale, 0.85, 0.001, "missing FPS samples do not change scale")


func _test_touch_targets() -> void:
    print("-- touch target sizes")
    var controls := TouchControls.new()
    add_child(controls)
    check(controls._buttons.size() >= 15,
        "touch driving controls expose all buttons (%d)" % controls._buttons.size())
    var too_small := 0
    for button in controls._buttons:
        if button.custom_minimum_size.x < 48.0 or button.custom_minimum_size.y < 48.0:
            too_small += 1
    check(too_small == 0, "all touch targets are at least 48 px")
    controls.queue_free()

    GameState.settings["control_side"] = "left"
    var left := TouchControls.new()
    add_child(left)
    check(left._steer_box.position.x > left._pedal_box.position.x,
        "left-handed layout swaps steering and pedals")
    left.queue_free()
    GameState.settings["control_side"] = "right"


func _test_help() -> void:
    print("-- tutorial and help")
    var tutorial := TutorialOverlay.new()
    tutorial.pause_game = false
    var finished := [false]
    tutorial.finished.connect(func(): finished[0] = true)
    add_child(tutorial)
    check(tutorial.step_count() == 4, "tutorial has four steps")
    check(tutorial.step_index == 0, "tutorial starts at the first step")
    tutorial.next_step()
    check(tutorial.step_index == 1, "tutorial advances")
    tutorial.next_step()
    tutorial.next_step()
    check(tutorial.step_index == 3, "tutorial reaches the last step")
    tutorial.next_step()
    check(finished[0], "tutorial emits finished on the last step")
    await get_tree().process_frame

    var help := HelpPanel.new()
    help.pause_game = false
    add_child(help)
    check(help.glossary_count() >= 8, "glossary has technical terms")
    check(not help._term_buttons.is_empty(), "glossary has term buttons")
    check(not help._term_buttons[0].tooltip_text.is_empty(), "term has a tooltip")
    check(not help.detail_text().is_empty(), "glossary shows a definition")
    var first := help.detail_text()
    help.select_term(4)
    check(help.detail_text() != first, "selecting a term changes the definition")
    check(help.detail_text().contains(":"), "definition names the term")
    help.close()
    await get_tree().process_frame
    check(GameState.t("help") != "help", "help label is translated")


func _test_career() -> void:
    print("-- career money, jobs, garage upgrade and mission")
    var prog := {"money": 1000, "jobs_done": 0, "unlocked": [],
        "completed": [], "garage_level": 1, "rep": 0, "active": {}}
    CareerSystem.ensure(prog)
    check(CareerSystem.jobs().size() == 6, "career has six jobs")
    var sayur := CareerSystem.job("sayur")
    var lumpur := CareerSystem.job("lumpur")
    check(not sayur.is_empty() and not lumpur.is_empty(), "jobs load by id")
    check(CareerSystem.job_title(sayur).length() > 0, "jobs have titles")
    check_near(float(sayur.get("cargo_kg", 0.0)), 120.0, 0.1, "jobs carry cargo mass")
    check(float(CareerSystem.job("bus_kota").get("cargo_kg", 0.0)) > 1000.0,
        "bus job carries passengers")
    check(String(CareerSystem.job("bus_kota").get("map", "")) == "kota",
        "bus job uses the city map")
    check(String(CareerSystem.job("sirkuit").get("map", "")) == "sirkuit",
        "track job uses the circuit map")
    check(CareerSystem.job_state(prog, sayur) == "available", "level 1 job is available")
    check(CareerSystem.job_state(prog, lumpur) == "locked", "level 2 job is locked")
    check(CareerSystem.can_accept(prog, sayur), "available job can be accepted")
    check(not CareerSystem.can_accept(prog, lumpur), "locked job cannot be accepted")
    check(CareerSystem.accept(prog, "sayur"), "accept stores the active job")
    check(CareerSystem.active_id(prog) == "sayur", "active job id is kept")
    check(not CareerSystem.accept(prog, "uji_rem"), "one job at a time")
    check(CareerSystem.job_state(prog, sayur) == "active", "active job state")
    check(CareerSystem.payout(prog, sayur) == 800, "level 1 payout is base")
    check(not CareerSystem.upgrade_garage(prog), "upgrade needs money")
    prog["money"] = 3000
    check(CareerSystem.upgrade_cost(prog) == 2500, "upgrade cost scales with level")
    check(CareerSystem.upgrade_garage(prog), "upgrade spends money")
    check(int(prog["garage_level"]) == 2, "garage level rises")
    check(int(prog["money"]) == 500, "upgrade deducts the cost")
    check(CareerSystem.payout(prog, sayur) == 880, "garage level raises payout")
    check(CareerSystem.job_state(prog, lumpur) == "busy",
        "other jobs wait while a contract is active")
    var result := CareerSystem.complete_active(prog)
    check(int(result.get("payout", 0)) == 880, "completion pays the job")
    check(int(prog["money"]) == 1380, "completion adds money")
    check(int(prog["jobs_done"]) == 1, "completion counts the job")
    check(int(prog["rep"]) == 1, "completion adds reputation")
    check(Array(prog["completed"]).has("sayur"), "job is marked done")
    check(prog["active"].is_empty(), "active job is cleared")
    check(CareerSystem.job_state(prog, sayur) == "done", "done job stays done")
    check(CareerSystem.job_state(prog, lumpur) == "available", "level 2 unlocks jobs")
    check(not CareerSystem.accept(prog, "sayur"), "done job cannot repeat")
    CareerSystem.accept(prog, "uji_rem")
    var failed := CareerSystem.fail_active(prog)
    check(String(failed.get("id", "")) == "uji_rem", "failure returns the job")
    check(prog["active"].is_empty(), "failure clears the active job")

    var saved_blueprint: Dictionary = GameState.blueprint.duplicate(true)
    GameState.blueprint = {}
    var vehicle := PartDB.vehicle("sedan_template")
    var engine_data: Dictionary = PartDB.engines.get(String(vehicle.get("engine_id", "")), {})
    var light_car := Car.new()
    light_car.setup(vehicle, engine_data)
    var light_mass := light_car.mass
    var light_com_z := light_car.center_of_mass.z
    light_car.free()
    var loaded_car := Car.new()
    loaded_car.load_kg = 120.0
    loaded_car.load_z = 1.2
    loaded_car.setup(vehicle, engine_data)
    check_near(loaded_car.mass - light_mass, 120.0, 1.0, "cargo adds its mass")
    check(loaded_car.center_of_mass.z > light_com_z + 0.01, "rear cargo moves the CoM back")
    check_near(float(loaded_car.state()["load_kg"]), 120.0, 0.1, "state reports cargo")
    loaded_car.free()
    GameState.blueprint = saved_blueprint

    var saved_progress: Dictionary = GameState.progress.duplicate(true)
    GameState.progress = {"money": 0, "jobs_done": 0, "unlocked": [],
        "completed": [], "garage_level": 1, "rep": 0, "active": {}}
    CareerSystem.accept(GameState.progress, "sayur")
    var arena := Arena.new()
    get_tree().root.add_child.call_deferred(arena)
    await get_tree().process_frame
    await get_tree().process_frame
    await get_tree().physics_frame
    check(arena.car != null, "career mission spawns a car")
    check(String(arena.mission_job.get("id", "")) == "sayur", "arena loads the active job")
    check_near(arena.car.load_kg, 120.0, 0.1, "mission cargo reaches the car")
    check_near(float(arena.car.state()["load_kg"]), 120.0, 0.1, "HUD state shows the cargo")
    arena.mission_distance_m = 600.0
    arena.check_mission()
    check(arena.mission_done and arena.mission_success, "reaching the target completes")
    check(int(GameState.progress["money"]) == 800, "mission pays into the wallet")
    check(GameState.progress["active"].is_empty(), "mission clears the active job")
    check(arena.mission_message.contains("800"), "mission message shows the payout")
    CareerSystem.accept(GameState.progress, "uji_rem")
    arena.mission_job = CareerSystem.active_job(GameState.progress)
    arena.mission_done = false
    arena.mission_distance_m = 10.0
    arena.mission_time_s = 500.0
    arena.check_mission()
    check(arena.mission_done and not arena.mission_success, "running out of time fails")
    check(GameState.progress["active"].is_empty(), "failed mission clears the active job")
    arena.queue_free()
    await get_tree().process_frame
    GameState.progress = saved_progress
    GameState.save_game()


func _test_maps() -> void:
    print("-- maps: circuit and city worlds")
    var saved_blueprint: Dictionary = GameState.blueprint.duplicate(true)
    GameState.blueprint = {}
    var circuit := Arena.new()
    circuit.map_name = "sirkuit"
    get_tree().root.add_child.call_deferred(circuit)
    await get_tree().process_frame
    await get_tree().process_frame
    check(circuit.car != null, "circuit map spawns a car")
    check(circuit.map_name == "sirkuit", "circuit map name is kept")
    circuit.queue_free()
    await get_tree().process_frame
    var city := Arena.new()
    city.map_name = "kota"
    get_tree().root.add_child.call_deferred(city)
    await get_tree().process_frame
    await get_tree().process_frame
    check(city.car != null, "city map spawns a car")
    check(city.map_name == "kota", "city map name is kept")
    city.queue_free()
    await get_tree().process_frame
    GameState.blueprint = saved_blueprint


func _test_build_integration() -> void:
    print("-- integration: assemble, centre of mass, suspension, test drive")
    GameState.blueprint = {}
    var build := BuildMode.new()
    get_tree().root.add_child.call_deferred(build)
    await get_tree().process_frame
    await get_tree().process_frame
    check(build.parts.is_empty(), "build mode starts empty")

    build.add_part("chassis_ladder", Vector3(0.0, 0.0, 0.0))
    build.add_part("body_panel", Vector3(0.0, 0.0, 1.2))
    for i in range(20):
        build.add_part("seat", Vector3(0.0, 0.0, 2.5))
    build.move_part(0, Vector3(0.5, 0.0, -0.5))
    check_near(float(build.parts[0]["pos"][0]), 0.5, 0.001, "parts can be moved after placing")
    var loose_index := 0
    check(build.torque_status(loose_index) == "loose", "new parts start with loose bolts")
    build.set_torque(loose_index, 25.0)
    check(build.torque_status(loose_index) == "spec", "25 Nm is on spec for the chassis")
    build.set_torque(loose_index, 35.0)
    check(build.torque_status(loose_index) == "over", "35 Nm is over the chassis spec")
    build.set_torque(loose_index, 500.0)
    check_near(float(build.parts[loose_index]["torque_nm"]), 40.0, 0.1,
        "torque tool clamps at 160 percent of spec")
    build.set_torque(loose_index, 0.0)
    build.tighten_all()
    check(build.torque_status(loose_index) == "spec", "tighten all sets every part to spec")
    build.set_torque(loose_index, 0.0)
    build.set_weld(1, "mig", 20.0, 1.0, "overhead")
    check(build.weld_quality(1) < 0.4, "cold overhead weld is bad")
    build.rim_inch = 19.0
    build.spring_rate_n_mm = 60.0
    build.damper_ns_mm = 150.0
    build.ride_height_m = 0.30

    check(build.total_cost() > 0.0, "placed parts have a build cost")
    check(build.purchase_cost() == int(round(build.total_cost())),
        "purchase cost rounds the build cost")
    check(build.purchase(), "sandbox build does not charge money")
    var saved_money := int(GameState.progress.get("money", 0))
    GameState.progress["money"] = 0
    build.economy_mode = true
    check(not build.can_afford(), "empty wallet cannot afford the build")
    check(not build.purchase(), "purchase fails without money")
    check(int(GameState.progress["money"]) == 0, "failed purchase keeps the wallet")
    GameState.progress["money"] = build.purchase_cost() + 50
    check(build.can_afford(), "enough money can afford the build")
    check(build.purchase(), "purchase succeeds with money")
    check(int(GameState.progress["money"]) == 50, "purchase deducts the build cost")
    build.economy_mode = false
    GameState.progress["money"] = saved_money

    var blueprint := build.blueprint()
    check(int(blueprint.get("version", 0)) == 2, "blueprint uses format version 2")
    check(blueprint.get("parts", []).size() == 22, "blueprint keeps every placed part")
    check_near(float(blueprint.get("suspension", {}).get("spring_rate_n_mm", 0.0)), 60.0, 0.01,
        "blueprint stores the spring rate")
    check_near(float(blueprint.get("wheels", {}).get("rim_inch", 0.0)), 19.0, 0.01,
        "blueprint stores the rim size")
    check_near(float(blueprint.get("parts", [])[loose_index].get("torque_nm", -1.0)), 0.0, 0.01,
        "blueprint stores bolt torque")
    check(float(blueprint.get("parts", [])[1].get("weld", {}).get("quality", 1.0)) < 0.4,
        "blueprint stores weld quality")

    var expected_mass := build.total_mass()
    check(expected_mass > 1400.0, "assembled mass includes chassis and parts (%.0f kg)" % expected_mass)
    var com := build.center_of_mass()
    check(float(com["com"][2]) > 0.1, "rear seats move the CoM backwards")

    var arena := Arena.new()
    arena.blueprint = blueprint
    get_tree().root.add_child.call_deferred(arena)
    await get_tree().process_frame
    await get_tree().process_frame
    await get_tree().physics_frame
    check(arena.car != null, "assembled car spawned")
    if arena.car != null:
        check_near(arena.car.mass, expected_mass, 2.0, "driven car uses the assembled mass")
        check(arena.car.center_of_mass.z > 0.0, "driven car uses the assembled CoM")
        check_near(arena.car.wheel_nodes[0].wheel_rest_length, 0.30, 0.005,
            "ride height override reaches the wheels")
        check_near(arena.car.wheel_nodes[0].suspension_stiffness, 54.6, 0.1,
            "spring rate override reaches the wheels")
        check_near(arena.car.wheel_nodes[0].wheel_radius, 0.354, 0.005,
            "rim override reaches the wheels")
        var state := arena.car.state()
        check_near(float(state["mass_kg"]), expected_mass, 2.0, "car state reports the mass")
        for i in range(120):
            arena.car.set_inputs(1.0, 0.0, 0.0, false, 0.0)
            await get_tree().physics_frame
        var speed := arena.car.linear_velocity.length() * 3.6
        check(is_finite(speed) and speed > 3.0, "assembled car drives (%.1f km/h)" % speed)
        check(arena.car.bad_welds() > 0, "bad welds reach the car")
        check(arena.car.state()["warnings"].has("weld_bad"), "bad welds raise a warning")
        check(arena.car.loose_parts() > 0, "loose bolts reach the car")
        var loose_state := arena.car.state()
        check(loose_state["warnings"].has("bolt_loose"), "loose bolts raise a warning")
        check(float(loose_state["vibration"]) >= 0.0, "vibration is reported")
        var mass_before_detach := arena.car.mass
        check(arena.car.detach_loose_part(), "a loose part can fall off")
        check(arena.car.mass < mass_before_detach, "falling part removes its mass")
        check(int(arena.car.state()["detached_parts"]) >= 1, "detached part is counted")
        arena.car.tighten_bolts()
        check(arena.car.loose_parts() == 0, "service can tighten all bolts")

    var path := "user://test_blueprint_v2.json"
    check(GameState.save_blueprint(path, blueprint), "version 2 blueprint saved")
    var loaded := GameState.load_blueprint(path)
    check(int(loaded.get("version", 0)) == 2, "version 2 survives the round trip")
    check(loaded.get("parts", []).size() == 22, "parts survive the round trip")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

    if arena.car != null:
        arena.queue_free()
    build.queue_free()
    await get_tree().process_frame
    GameState.blueprint = {}
