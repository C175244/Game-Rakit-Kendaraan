class_name VehiclePerf
extends RefCounted

const RHO_AIR := 1.225
const G := 9.81
const CRR := 0.012


static func wheel_radius(rim_inch: float, width_mm: float, profile_pct: float) -> float:
    var rim_m := maxf(rim_inch, 5.0) * 0.0254 * 0.5
    var sidewall := maxf(width_mm, 50.0) * clampf(profile_pct, 20.0, 120.0) / 100000.0
    return clampf(rim_m + sidewall, 0.15, 0.8)


static func ackermann_angles(steer_rad: float, wheelbase: float, track: float) -> Dictionary:
    var steer := clampf(steer_rad, -0.9, 0.9)
    if absf(steer) < 0.001:
        return {"inner": 0.0, "outer": 0.0}
    var radius := wheelbase / maxf(tan(absf(steer)), 0.02)
    var inner := atan(wheelbase / maxf(radius - track * 0.5, 0.3))
    var outer := atan(wheelbase / (radius + track * 0.5))
    var sign_value := signf(steer)
    return {"inner": inner * sign_value, "outer": outer * sign_value}


static func tire_grip_factor(pressure_kpa: float, target_kpa: float) -> float:
    if target_kpa <= 1.0:
        return 1.0
    var deviation := absf(pressure_kpa - target_kpa) / target_kpa
    return clampf(1.0 - 0.4 * deviation, 0.5, 1.05)


static func mass_kg(vehicle: Dictionary, engine: EngineModel = null) -> float:
    var m := float(vehicle.get("mass_kg", 1200.0))
    if engine != null:
        m += float(engine.spec.get("mass_kg", 150.0))
    return m


static func resistance_n(vehicle: Dictionary, speed_ms: float) -> float:
    var aero: Dictionary = vehicle.get("aero", {})
    var cd := float(aero.get("cd", 0.32))
    var area := float(aero.get("frontal_area_m2", 2.1))
    var m := mass_kg(vehicle)
    return 0.5 * RHO_AIR * cd * area * speed_ms * speed_ms + CRR * m * G


static func wheel_force_n(engine: EngineModel, vehicle: Dictionary, speed_ms: float,
        gear: int) -> float:
    var gb: Dictionary = vehicle.get("gearbox", {})
    var dt := Drivetrain.new(gb)
    var wheels: Dictionary = vehicle.get("wheels", {})
    var radius := float(wheels.get("radius_m", 0.32))
    var wheel_rpm := speed_ms / maxf(0.05, radius) * 60.0 / TAU
    var rpm := maxf(engine.idle_rpm(), dt.engine_rpm(wheel_rpm, gear))
    if rpm > engine.redline_rpm():
        return 0.0
    var torque := engine.brake_torque_nm(rpm)
    var at_wheel := dt.wheel_torque(torque, gear) / maxf(0.05, radius)
    var grip := float(wheels.get("grip", 1.0))
    var traction_limit := grip * mass_kg(vehicle) * G * 0.55
    return minf(at_wheel, traction_limit)


static func best_gear_force(engine: EngineModel, vehicle: Dictionary, speed_ms: float) -> float:
    var best := 0.0
    var gb: Dictionary = vehicle.get("gearbox", {})
    var count: int = gb.get("ratios", []).size()
    for g in range(1, count + 1):
        best = maxf(best, wheel_force_n(engine, vehicle, speed_ms, g))
    return best


static func top_speed_ms(engine: EngineModel, vehicle: Dictionary) -> float:
    var v := 0.0
    while v < 120.0:
        if best_gear_force(engine, vehicle, v) <= resistance_n(vehicle, v):
            return v
        v += 0.25
    return 120.0


static func accel_time_s(engine: EngineModel, vehicle: Dictionary, target_ms: float,
        dt: float = 0.02) -> float:
    var v := 0.0
    var t := 0.0
    var m := mass_kg(vehicle)
    while v < target_ms and t < 120.0:
        var force := best_gear_force(engine, vehicle, v) - resistance_n(vehicle, v)
        var a := force / m
        if a <= 0.01:
            return INF
        v += a * dt
        t += dt
    return t


static func braking_distance_m(vehicle: Dictionary, speed_ms: float, mu: float = 1.0) -> float:
    var wheels: Dictionary = vehicle.get("wheels", {})
    var grip := float(wheels.get("grip", 1.0)) * mu
    return speed_ms * speed_ms / (2.0 * grip * G)


static func summary(engine: EngineModel, vehicle: Dictionary) -> Dictionary:
    var pk := engine.peak_power()
    var tq := engine.peak_torque()
    var top := top_speed_ms(engine, vehicle)
    return {
        "peak_kw": pk["kw"],
        "peak_power_rpm": pk["rpm"],
        "peak_nm": tq["nm"],
        "peak_torque_rpm": tq["rpm"],
        "top_speed_kmh": top * 3.6,
        "accel_0_100_s": accel_time_s(engine, vehicle, 100.0 / 3.6),
        "braking_100_0_m": braking_distance_m(vehicle, 100.0 / 3.6),
        "mass_kg": mass_kg(vehicle, engine),
    }
