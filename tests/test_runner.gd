extends Node

## Headless test runner. Run with:
##   godot --headless --path . tests/test_scene.tscn
## Exit code 0 means every test passed.

var passed := 0
var failed := 0
var failures: Array[String] = []


func _ready() -> void:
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
    _test_extremes()
    _test_save_load()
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
    check(PartDB.vehicles.size() >= 5, "at least 5 vehicles available (%d)" % PartDB.vehicles.size())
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
    arena.queue_free()
    await get_tree().process_frame
