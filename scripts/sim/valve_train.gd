class_name ValveTrain
extends RefCounted

## Valve spring / cam follower analysis.
## Lift law: L(t) = L_max * sin^2(pi * theta / duration).
## Peak acceleration is 2 * L_max * (pi / duration_rad)^2 * omega_cam^2.


static func float_rpm(engine: EngineModel) -> float:
    var vt: Dictionary = engine.spec.get("valve_train", {})
    return float_rpm_values(
        engine.duration_deg(),
        engine.lift_mm() / 1000.0,
        float(vt.get("spring_rate_n_mm", 35.0)) * 1000.0,
        float(vt.get("installed_force_n", 300.0)),
        float(vt.get("moving_mass_g", 90.0)) / 1000.0)


static func float_rpm_values(duration_deg: float, lift_m: float, spring_rate_n_m: float,
        installed_force_n: float, moving_mass_kg: float) -> float:
    if lift_m <= 0.0 or moving_mass_kg <= 0.0:
        return INF
    var dur_rad := maxf(0.05, deg_to_rad(maxf(1.0, duration_deg)))
    var accel_coeff := 2.0 * lift_m * pow(PI / dur_rad, 2.0)
    var force_available := installed_force_n + spring_rate_n_m * lift_m
    var omega_cam := sqrt(force_available / (moving_mass_kg * accel_coeff))
    return omega_cam * 60.0 / PI


static func report(engine: EngineModel) -> Dictionary:
    var limit := float_rpm(engine)
    var redline := engine.redline_rpm()
    var clearance_mm := float(engine.spec.get("valve_train", {}).get(
        "piston_to_valve_clearance_mm", 2.0))
    var floats := limit < redline
    # A floating valve loses follower control and can be struck by the piston.
    var overspeed := maxf(0.0, redline / maxf(1.0, limit) - 1.0)
    var required_clearance := engine.lift_mm() * (0.10 + 0.25 * overspeed)
    return {
        "float_rpm": limit,
        "redline_rpm": redline,
        "margin": limit / maxf(1.0, redline),
        "floats": floats,
        "clearance_mm": clearance_mm,
        "required_clearance_mm": required_clearance,
        "collision_risk": floats and clearance_mm < required_clearance,
    }
