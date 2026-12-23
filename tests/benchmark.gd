extends Node

func _ready() -> void:
    var start := Time.get_ticks_usec()
    var arena := Arena.new()
    get_tree().root.add_child.call_deferred(arena)
    await get_tree().process_frame
    await get_tree().process_frame
    var load_us := Time.get_ticks_usec() - start
    for i in range(30):
        await get_tree().physics_frame

    var engine: EngineModel = arena.car.engine
    var t0 := Time.get_ticks_usec()
    var total := 0.0
    for i in range(20000):
        total += engine.brake_torque_nm(1000.0 + float(i % 7000), 0.8)
    var per_eval := (Time.get_ticks_usec() - t0) / 20000.0

    t0 = Time.get_ticks_usec()
    for i in range(50):
        var curve := engine.dyno_curve(100.0)
        total += float(curve.size())
    var per_dyno := (Time.get_ticks_usec() - t0) / 50.0

    t0 = Time.get_ticks_usec()
    for i in range(20):
        var vehicle := PartDB.vehicle("sedan_template")
        total += VehiclePerf.summary(engine, vehicle)["top_speed_kmh"]
    var per_summary := (Time.get_ticks_usec() - t0) / 20.0

    print("benchmark load_ms=%.1f torque_eval_us=%.2f dyno_us=%.1f summary_us=%.1f static_mem_mb=%.1f nodes=%d checksum=%.1f" % [
        load_us / 1000.0, per_eval, per_dyno, per_summary,
        Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
        Performance.get_monitor(Performance.OBJECT_NODE_COUNT), total])
    get_tree().quit()
