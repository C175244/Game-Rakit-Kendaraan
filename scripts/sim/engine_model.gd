class_name EngineModel
extends RefCounted

## Zero-dimensional engine model. Every number below is SI unless the name says
## otherwise. The equations and the calibration are documented in PHYSICS.md.

const GAMMA := 1.32
const R_AIR := 287.05
const P_AMB := 101325.0
const T_AMB := 298.15
const A_SOUND := 343.0
const LHV := {"petrol": 43.5e6, "diesel": 42.7e6, "e85": 29.2e6, "electric": 0.0}
const AFR_STOICH := {"petrol": 14.7, "diesel": 14.5, "e85": 9.8, "electric": 1.0}
const AFR_POWER := {"petrol": 12.8, "diesel": 25.0, "e85": 8.5, "electric": 1.0}
const PISTON_MATERIALS := {
    "cast": {"mass_factor": 1.0, "rpm_factor": 0.92},
    "hypereutectic": {"mass_factor": 0.94, "rpm_factor": 1.02},
    "forged": {"mass_factor": 0.82, "rpm_factor": 1.14},
}
const ROD_MATERIALS := {
    "cast_steel": {"yield_mpa": 450.0, "mass_factor": 1.0},
    "forged_steel": {"yield_mpa": 620.0, "mass_factor": 0.88},
    "titanium": {"yield_mpa": 900.0, "mass_factor": 0.62},
}
const CAM_PROFILES := {
    "economy": {"flow": 0.94, "peak": 0.90},
    "street": {"flow": 1.0, "peak": 1.0},
    "race": {"flow": 1.10, "peak": 1.14},
}
const TURBO_SIZES := {"small": 0.72, "medium": 1.0, "large": 1.35}
const ECU_MODES := {"stock": {"rev": 1.0, "power": 1.0}, "sport": {"rev": 1.05, "power": 1.02}, "race": {"rev": 1.10, "power": 1.04}}
const OIL_VISCOSITY := {"0w20": 0.80, "5w30": 1.0, "10w40": 1.18, "15w50": 1.38}
const AIR_FILTERS := {"stock": 1.0, "sport": 1.03, "race": 1.06}

# Calibrated on five reference engines and validated on five held-out engines
# (tools/calibrate_engine_model.py, worst held-out error 11.3 %).
const ETA_HT := 0.70
const FMEP_F0 := 0.35
const FMEP_F1 := 0.05
const FMEP_F2 := 0.001
const PMEP_0 := 0.10
const PMEP_1 := 0.0042
const VE_BASE := 0.9321
const VE_LIFT_K := 0.005
const VE_DUR_K := 0.00172
const COMP_EFF := 0.72
const IC_EFF := 0.70

var spec: Dictionary = {}


func _init(data: Dictionary = {}) -> void:
    spec = data


func _num(key: String, fallback: float) -> float:
    return float(spec.get(key, fallback))


func fuel() -> String:
    return String(spec.get("fuel", "petrol"))


func is_diesel() -> bool:
    return fuel() == "diesel"


func is_electric() -> bool:
    return fuel() == "electric"


func bore() -> float:
    # Out-of-range values are clamped so bad input cannot produce NaN.
    return clampf(_num("bore_mm", 86.0), 0.0, 2000.0) / 1000.0


func stroke() -> float:
    return clampf(_num("stroke_mm", 86.0), 0.0, 2000.0) / 1000.0


func cylinders() -> int:
    return clampi(int(spec.get("cylinders", 4)), 0, 24)


func compression_ratio() -> float:
    return clampf(_num("compression_ratio", 10.0), 1.01, 30.0)


func displacement() -> float:
    if is_electric():
        return 0.0
    if spec.has("displacement_cc"):
        return clampf(float(spec["displacement_cc"]), 10.0, 20000.0) * 1e-6
    return PI / 4.0 * bore() * bore() * stroke() * float(cylinders())


func cycle() -> String:
    return String(spec.get("cycle", "four_stroke"))


func is_two_stroke() -> bool:
    return cycle() == "two_stroke"


func is_rotary() -> bool:
    return cycle() == "rotary"


func flow_divisor() -> float:
    return 60.0 if is_two_stroke() or is_rotary() else 120.0


func scavenge_factor() -> float:
    if is_two_stroke():
        return 0.72
    if is_rotary():
        return 0.85
    return 1.0


func piston_material() -> String:
    var id := String(spec.get("piston_material", "cast"))
    return id if PISTON_MATERIALS.has(id) else "cast"


func rod_material() -> String:
    var id := String(spec.get("rod_material", "forged_steel"))
    return id if ROD_MATERIALS.has(id) else "forged_steel"


func piston_mass_kg() -> float:
    var factor := float(PISTON_MATERIALS[piston_material()]["mass_factor"])
    var ref_bore := 0.086
    return 0.45 * pow(bore() / ref_bore, 3.0) * factor


func piston_rpm_factor() -> float:
    return float(PISTON_MATERIALS[piston_material()]["rpm_factor"])


func rod_yield_mpa() -> float:
    return float(ROD_MATERIALS[rod_material()]["yield_mpa"])


func rod_mass_factor() -> float:
    return float(ROD_MATERIALS[rod_material()]["mass_factor"])


func cam_profile() -> String:
    var id := String(spec.get("cam_profile", "street"))
    return id if CAM_PROFILES.has(id) else "street"


func cam_flow_scale() -> float:
    return float(CAM_PROFILES[cam_profile()]["flow"])


func cam_peak_scale() -> float:
    return float(CAM_PROFILES[cam_profile()]["peak"])


func valve_count() -> int:
    return clampi(int(spec.get("valves_per_cylinder", 2)), 2, 5)


func valve_diameter_mm() -> float:
    var fallback := bore() * 1000.0 * 0.45
    return clampf(_num("valve_diameter_mm", fallback), 10.0, 70.0)


func valve_area_scale() -> float:
    if is_two_stroke() or is_rotary():
        return 1.0
    var ref_diameter := maxf(10.0, bore() * 1000.0 * 0.45)
    var ref_area := 2.0 * PI / 4.0 * ref_diameter * ref_diameter
    var area := float(valve_count()) * PI / 4.0 * pow(valve_diameter_mm(), 2.0)
    return clampf(sqrt(area / maxf(1.0, ref_area)), 0.70, 1.35)


func head_port_cfm() -> float:
    return clampf(_num("head_port_cfm", 200.0), 50.0, 600.0)


func chamber_cc() -> float:
    return clampf(_num("chamber_cc", 55.0), 20.0, 150.0)


func head_flow_scale() -> float:
    return clampf(sqrt(head_port_cfm() / 200.0), 0.70, 1.35)


func exhaust_diameter_mm() -> float:
    return clampf(_num("exhaust_diameter_mm", 45.0), 20.0, 100.0)


func exhaust_length_m() -> float:
    return clampf(_num("exhaust_length_m", 0.8), 0.1, 3.0)


func turbo_size() -> String:
    var id := String(spec.get("turbo_size", "medium"))
    return id if TURBO_SIZES.has(id) else "medium"


func turbo_scale() -> float:
    return float(TURBO_SIZES[turbo_size()])


func fuel_system() -> String:
    return String(spec.get("fuel_system", "injection"))


func injection_mode() -> String:
    return String(spec.get("injection_mode", "port"))


func carb_venturi_mm() -> float:
    return clampf(_num("carb_venturi_mm", bore() * 1000.0 * 0.55), 15.0, 100.0)


func fuel_system_power_scale() -> float:
    if fuel_system() == "carburetor":
        var ideal := maxf(15.0, bore() * 1000.0 * 0.55)
        var venturi := clampf(sqrt(carb_venturi_mm() / ideal), 0.80, 1.04)
        return 0.96 * venturi
    return 1.04 if injection_mode() == "direct" else 1.0


func fuel_system_flow_scale() -> float:
    if fuel_system() == "carburetor":
        return 1.08
    return 0.97 if injection_mode() == "direct" else 1.0


func ecu_mode() -> String:
    var id := String(spec.get("ecu_mode", "stock"))
    return id if ECU_MODES.has(id) else "stock"


func ecu_power_scale() -> float:
    return float(ECU_MODES[ecu_mode()]["power"])


func rev_limit_rpm() -> float:
    return redline_rpm() * float(ECU_MODES[ecu_mode()]["rev"])


func ignition_timing_deg() -> float:
    return clampf(_num("ignition_timing_deg", 24.0), 0.0, 50.0)


func optimal_timing_deg(rpm: float = 4000.0) -> float:
    var speed := clampf(rpm / maxf(1000.0, redline_rpm()), 0.0, 1.0)
    return 20.0 + 6.0 * speed + 4.0 * maxf(0.0, boost_at(rpm))


func ignition_efficiency(rpm: float) -> float:
    if is_electric():
        return 1.0
    var deviation := absf(ignition_timing_deg() - optimal_timing_deg(rpm))
    return clampf(1.0 - deviation / 35.0 * 0.35, 0.70, 1.02)


func oil_viscosity() -> String:
    var id := String(spec.get("oil_viscosity", "5w30"))
    return id if OIL_VISCOSITY.has(id) else "5w30"


func oil_pump_bar() -> float:
    return clampf(_num("oil_pump_bar", 4.0), 1.0, 10.0)


func oil_pressure_bar(rpm: float) -> float:
    var speed := clampf(rpm / maxf(500.0, redline_rpm()), 0.0, 1.2)
    var viscosity := float(OIL_VISCOSITY[oil_viscosity()])
    return clampf(oil_pump_bar() * (0.35 + 0.65 * speed) * viscosity, 0.0, 10.0)


func oil_friction_penalty(rpm: float) -> float:
    var pressure := oil_pressure_bar(rpm)
    if pressure < 0.8:
        return 1.60
    if pressure < 1.5:
        return 1.25
    return 1.0


func throttle_body_mm() -> float:
    return clampf(_num("throttle_body_mm", bore() * 1000.0 * 0.80), 20.0, 150.0)


func air_filter() -> String:
    var id := String(spec.get("air_filter", "stock"))
    return id if AIR_FILTERS.has(id) else "stock"


func intake_flow_scale() -> float:
    var ideal := maxf(20.0, bore() * 1000.0 * 0.80)
    var body := clampf(sqrt(throttle_body_mm() / ideal), 0.75, 1.20)
    return body * float(AIR_FILTERS[air_filter()])


func forced_induction() -> String:
    var id := String(spec.get("forced_induction", "none"))
    if id == "none" and not Array(spec.get("boost_curve", [])).is_empty():
        return "turbo"
    return id if id in ["none", "turbo", "supercharger"] else "none"


func is_supercharged() -> bool:
    return forced_induction() == "supercharger"


func is_turbocharged() -> bool:
    return forced_induction() == "turbo"


func supercharger_boost_bar() -> float:
    return clampf(_num("supercharger_boost_bar", 0.6), 0.0, 2.5)


func layout_vibration(rpm: float) -> float:
    var layout := String(spec.get("layout", "inline"))
    if layout == "v":
        var angle := clampf(_num("v_angle_deg", 90.0), 15.0, 180.0)
        var balance := clampf(absf(angle - 90.0) / 90.0, 0.0, 1.0)
        layout = "v_imbalance" if balance > 0.15 else "v"
    var base := {"single": 0.85, "inline": 0.25, "v": 0.30,
        "v_imbalance": 0.55, "boxer": 0.15, "rotary": 0.20}.get(layout, 0.25)
    var speed := clampf(rpm / maxf(1000.0, redline_rpm()), 0.0, 1.0)
    return clampf(float(base) * speed * speed, 0.0, 1.0)


func exhaust_backpressure_bar(rpm: float, throttle: float = 1.0) -> float:
    var flow := maxf(0.0, rpm) / 1000.0 * (1.0 + maxf(0.0, boost_at(rpm))) * (0.35 + 0.65 * clampf(throttle, 0.0, 1.0))
    var area_ratio := pow(45.0 / exhaust_diameter_mm(), 2.0)
    var at_size := 0.06 + 0.03 * area_ratio * flow * exhaust_length_m() / 0.8
    var baseline := 0.06 + 0.03 * flow
    return clampf(at_size - baseline, -0.08, 2.0)


func duration_deg() -> float:
    return clampf(_num("cam_duration_deg", 230.0), 1.0, 400.0)


func lift_mm() -> float:
    return clampf(_num("valve_lift_mm", 9.0), 0.0, 40.0)


func runner_m() -> float:
    return clampf(_num("intake_runner_m", 0.30), 0.05, 5.0)


func redline_rpm() -> float:
    return clampf(_num("redline_rpm", 7000.0), 0.0, 25000.0)


func idle_rpm() -> float:
    return clampf(_num("idle_rpm", 800.0), 0.0, 5000.0)


func ve_scale() -> float:
    return _num("ve_scale", 1.0)


func ve_peak_rpm() -> float:
    return maxf(1200.0, 5.3 * A_SOUND / runner_m() * (duration_deg() / 230.0) * cam_peak_scale())


func volumetric_efficiency(rpm: float) -> float:
    if is_electric():
        return 1.0
    var peak := ve_peak_rpm()
    var width := peak * 0.55 + 2800.0 + 12.0 * (duration_deg() - 200.0)
    var x := (rpm - peak) / maxf(1.0, width)
    var shape := maxf(0.25, 1.0 - x * x)
    var vmax := VE_BASE + VE_LIFT_K * (lift_mm() - 8.0) + VE_DUR_K * (duration_deg() - 200.0)
    vmax *= scavenge_factor() * cam_flow_scale() * valve_area_scale()
    vmax *= head_flow_scale() * intake_flow_scale()
    vmax *= exp(-exhaust_backpressure_bar(rpm) * 0.15)
    return clampf(vmax * shape * ve_scale(), 0.25, 1.40)


func boost_at(rpm: float) -> float:
    if is_supercharged():
        var speed := clampf((rpm - 800.0) / maxf(500.0, redline_rpm() - 800.0), 0.0, 1.0)
        return supercharger_boost_bar() * (0.25 + 0.75 * speed)
    return boost_at_raw(rpm) * turbo_scale()


func boost_at_raw(rpm: float) -> float:
    var pts: Array = spec.get("boost_curve", [])
    if pts.is_empty():
        return 0.0
    var first := _point(pts[0])
    if rpm <= first.x:
        return first.y
    var last := _point(pts[pts.size() - 1])
    if rpm >= last.x:
        return last.y
    for i in range(pts.size() - 1):
        var a := _point(pts[i])
        var b := _point(pts[i + 1])
        if rpm >= a.x and rpm <= b.x:
            var f := (rpm - a.x) / maxf(1.0, b.x - a.x)
            return lerpf(a.y, b.y, f)
    return last.y


func _point(raw: Variant) -> Vector2:
    if raw is Array:
        return Vector2(float(raw[0]), float(raw[1]))
    if raw is Dictionary:
        return Vector2(float(raw.get("rpm", 0.0)), float(raw.get("bar", 0.0)))
    return Vector2.ZERO


func manifold_pressure(rpm: float, ambient_p: float = P_AMB) -> float:
    if is_electric():
        return ambient_p
    return ambient_p * (1.0 + boost_at(rpm))


func manifold_temperature(rpm: float, ambient_t: float = T_AMB) -> float:
    if is_electric():
        return ambient_t
    var boost := boost_at(rpm)
    if boost <= 0.001:
        return ambient_t + 15.0
    var pr := 1.0 + boost
    var t_out := ambient_t * (1.0 + (pow(pr, 0.2857) - 1.0) / COMP_EFF)
    return t_out - IC_EFF * (t_out - ambient_t)


func cycle_efficiency() -> float:
    if is_electric():
        return 0.90
    var cr := compression_ratio()
    if is_diesel():
        var rc := 1.8 + 0.35 * cr / 17.0
        return 1.0 - (1.0 / pow(cr, GAMMA - 1.0)) * (pow(rc, GAMMA) - 1.0) / (GAMMA * (rc - 1.0))
    return 1.0 - 1.0 / pow(cr, GAMMA - 1.0)


func indicated_efficiency(rpm: float = 4000.0) -> float:
    if is_electric():
        return cycle_efficiency()
    var breathing := 0.86 if is_two_stroke() else (0.92 if is_rotary() else 1.0)
    return cycle_efficiency() * (0.98 if is_diesel() else 0.96) * ETA_HT * breathing \
        * fuel_system_power_scale() * ecu_power_scale() * ignition_efficiency(rpm)


func friction_mean_pressure_pa(rpm: float) -> float:
    var sp := 2.0 * stroke() * rpm / 60.0
    var bar := FMEP_F0 + FMEP_F1 * sp + FMEP_F2 * sp * sp
    bar *= oil_friction_penalty(rpm)
    if is_diesel():
        bar *= 1.15
    return bar * 1e5


func pumping_mean_pressure_pa(rpm: float) -> float:
    if is_diesel():
        return PMEP_0 * 1e5
    var krpm := rpm / 1000.0
    var exhaust := exhaust_backpressure_bar(rpm) * 1e5
    return (PMEP_0 + PMEP_1 * krpm * krpm) * 1e5 + exhaust


func indicated_power_kw(rpm: float, throttle: float = 1.0,
        ambient_p: float = P_AMB, ambient_t: float = T_AMB) -> float:
    if rpm < 200.0:
        return 0.0
    var t := clampf(throttle, 0.0, 1.0)
    if is_electric():
        return _electric_power_kw(rpm, t)
    var p_wot := manifold_pressure(rpm, ambient_p)
    var p_man := lerpf(ambient_p * 0.10, p_wot, t)
    var t_man := manifold_temperature(rpm, ambient_t)
    var rho := p_man / (R_AIR * t_man)
    var mdot_a := volumetric_efficiency(rpm) * rho * displacement() * rpm / flow_divisor()
    var afr := lerpf(float(AFR_STOICH[fuel()]), float(AFR_POWER[fuel()]), t)
    var mdot_f := mdot_a / afr
    return mdot_f * float(LHV[fuel()]) * indicated_efficiency(rpm) / 1000.0


func friction_power_kw(rpm: float) -> float:
    return friction_mean_pressure_pa(rpm) * displacement() * rpm / 120.0 / 1000.0


func pumping_power_kw(rpm: float) -> float:
    return pumping_mean_pressure_pa(rpm) * displacement() * rpm / 120.0 / 1000.0


func brake_power_kw(rpm: float, throttle: float = 1.0,
        ambient_p: float = P_AMB, ambient_t: float = T_AMB) -> float:
    if is_electric():
        return _electric_power_kw(rpm, clampf(throttle, 0.0, 1.0))
    var p := indicated_power_kw(rpm, throttle, ambient_p, ambient_t)
    p -= friction_power_kw(rpm) + pumping_power_kw(rpm)
    return maxf(0.0, p)


func brake_torque_nm(rpm: float, throttle: float = 1.0,
        ambient_p: float = P_AMB, ambient_t: float = T_AMB) -> float:
    if rpm < 200.0:
        return 0.0
    return brake_power_kw(rpm, throttle, ambient_p, ambient_t) * 1000.0 / (rpm * TAU / 60.0)


func fuel_flow_kg_s(rpm: float, throttle: float = 1.0,
        ambient_p: float = P_AMB, ambient_t: float = T_AMB) -> float:
    if rpm < 200.0 or is_electric():
        return 0.0
    var t := clampf(throttle, 0.0, 1.0)
    var p_man := lerpf(ambient_p * 0.10, manifold_pressure(rpm, ambient_p), t)
    var rho := p_man / (R_AIR * manifold_temperature(rpm, ambient_t))
    var mdot_a := volumetric_efficiency(rpm) * rho * displacement() * rpm / flow_divisor()
    var afr := lerpf(float(AFR_STOICH[fuel()]), float(AFR_POWER[fuel()]), t)
    return mdot_a / afr * fuel_system_flow_scale()


func bsfc_g_kwh(rpm: float, throttle: float = 1.0) -> float:
    var kw := brake_power_kw(rpm, throttle)
    if kw <= 0.01 or is_electric():
        return 0.0
    return fuel_flow_kg_s(rpm, throttle) * 3.6e6 / kw


func peak_power() -> Dictionary:
    var best_kw := 0.0
    var best_rpm := 0.0
    var rpm := 800.0
    while rpm <= rev_limit_rpm():
        var kw := brake_power_kw(rpm)
        if kw > best_kw:
            best_kw = kw
            best_rpm = rpm
        rpm += 50.0
    return {"kw": best_kw, "rpm": best_rpm}


func peak_torque() -> Dictionary:
    var best_nm := 0.0
    var best_rpm := 0.0
    var rpm := 800.0
    while rpm <= rev_limit_rpm():
        var nm := brake_torque_nm(rpm)
        if nm > best_nm:
            best_nm = nm
            best_rpm = rpm
        rpm += 50.0
    return {"nm": best_nm, "rpm": best_rpm}


func dyno_curve(step: float = 100.0) -> Array:
    var out: Array = []
    var rpm := 800.0
    while rpm <= rev_limit_rpm():
        out.append({
            "rpm": rpm,
            "kw": brake_power_kw(rpm),
            "nm": brake_torque_nm(rpm),
            "bsfc": bsfc_g_kwh(rpm),
        })
        rpm += step
    return out


func heat_to_coolant_w(rpm: float, throttle: float = 1.0) -> float:
    if is_electric():
        return brake_power_kw(rpm, throttle) * 1000.0 * 0.08
    var q_fuel := fuel_flow_kg_s(rpm, throttle) * float(LHV[fuel()])
    return q_fuel * 0.28


func exhaust_temperature_c(rpm: float, throttle: float = 1.0) -> float:
    if is_electric():
        return 40.0
    var load := clampf(throttle, 0.0, 1.0)
    var speed_factor := clampf(rpm / maxf(1000.0, redline_rpm()), 0.0, 1.0)
    return 280.0 + 520.0 * load * (0.45 + 0.55 * speed_factor)


func peak_cylinder_pressure_bar(rpm: float, throttle: float = 1.0) -> float:
    if is_electric():
        return 0.0
    var t := clampf(throttle, 0.0, 1.0)
    var p_man := lerpf(P_AMB * 0.10, manifold_pressure(rpm), t) / 1e5
    var p_comp := p_man * pow(compression_ratio(), GAMMA)
    var rise := 1.55 if is_diesel() else 2.20
    return p_comp * rise * (0.55 + 0.45 * t)


func crank_volume_m3(angle_deg: float) -> float:
    var theta := deg_to_rad(fposmod(angle_deg, 720.0))
    var radius := stroke() * 0.5
    var rod := radius * 3.5
    var area := PI * 0.25 * bore() * bore()
    var swept := area * stroke()
    var clearance := swept / maxf(0.01, compression_ratio() - 1.0)
    var pin := radius * sin(theta)
    var piston := radius * (1.0 - cos(theta)) + rod - sqrt(maxf(0.0, rod * rod - pin * pin))
    return clearance + area * piston


func crank_pressure_bar(rpm: float, throttle: float, angle_deg: float) -> float:
    if is_electric():
        return 0.0
    var t := clampf(throttle, 0.0, 1.0)
    var angle := fposmod(angle_deg, 720.0)
    var intake_pa := lerpf(P_AMB * 0.10, manifold_pressure(rpm), t)
    var intake_bar := intake_pa / 1e5
    var clearance := crank_volume_m3(0.0)
    var swept := displacement() / float(maxi(1, cylinders()))
    var bdc := clearance + swept
    var p_comp := intake_bar * pow(compression_ratio(), GAMMA)
    var rise := 1.55 if is_diesel() else 2.20
    var peak := p_comp * rise * (0.55 + 0.45 * t)
    if angle < 180.0:
        var v := crank_volume_m3(angle)
        var decay := exp(-angle / 55.0)
        return p_comp * (1.0 + (peak / maxf(p_comp, 0.01) - 1.0) * decay)             * pow(clearance / maxf(v, 1e-9), GAMMA)
    if angle < 360.0:
        return 1.05 + 0.15 * (1.0 - (angle - 180.0) / 180.0)
    if angle < 540.0:
        return intake_bar * (0.92 + 0.08 * sin(PI * (angle - 360.0) / 180.0))
    var v_comp := crank_volume_m3(angle)
    return intake_bar * pow(bdc / maxf(v_comp, 1e-9), GAMMA)


func crank_cycle_samples(rpm: float, throttle: float = 1.0,
        step_deg: float = 10.0) -> Array[Dictionary]:
    var out: Array[Dictionary] = []
    var step := maxf(1.0, step_deg)
    var angle := 0.0
    while angle < 720.0:
        out.append({
            "angle_deg": angle,
            "pressure_bar": crank_pressure_bar(rpm, throttle, angle),
            "volume_cc": crank_volume_m3(angle) * 1e6,
        })
        angle += step
    return out


func indicated_work_j(rpm: float, throttle: float = 1.0,
        step_deg: float = 5.0) -> float:
    var step := maxf(1.0, step_deg)
    var work := 0.0
    var angle := 0.0
    while angle < 720.0:
        var v1 := crank_volume_m3(angle)
        var v2 := crank_volume_m3(angle + step)
        var p1 := crank_pressure_bar(rpm, throttle, angle)
        var p2 := crank_pressure_bar(rpm, throttle, angle + step)
        work += 0.5 * (p1 + p2) * 1e5 * (v2 - v1)
        angle += step
    return work


func mean_piston_speed_ms(rpm: float) -> float:
    return 2.0 * stroke() * rpm / 60.0


func bmep_bar(rpm: float, throttle: float = 1.0) -> float:
    if displacement() <= 0.0:
        return 0.0
    return brake_torque_nm(rpm, throttle) * 4.0 * PI / displacement() / 1e5


func knock_index(rpm: float, throttle: float = 1.0, octane_ron: float = 95.0) -> float:
    if is_diesel() or is_electric():
        return 0.0
    var cr := compression_ratio()
    var t_man := manifold_temperature(rpm)
    var cr_limit := 11.0 + (octane_ron - 90.0) * 0.45
    var temp_penalty := maxf(0.0, (t_man - 320.0) / 60.0) * 0.35
    var boost_penalty := boost_at(rpm) * 0.45
    var advance_penalty := maxf(0.0, ignition_timing_deg() - optimal_timing_deg(rpm)) * 0.15
    var chamber_penalty := clampf((50.0 - chamber_cc()) / 200.0, -0.05, 0.20)
    return maxf(0.0, (cr + temp_penalty + boost_penalty + advance_penalty + chamber_penalty) / cr_limit - 1.0)


func cetane_index(rpm: float, throttle: float = 1.0, cetane_number: float = 51.0,
        ambient_c: float = 20.0) -> float:
    if not is_diesel():
        return 0.0
    var cold := clampf((20.0 - ambient_c) / 40.0, 0.0, 0.8)
    var low_quality := clampf((51.0 - cetane_number) / 20.0, -0.2, 0.8)
    var load := clampf(throttle, 0.0, 1.0) * 0.15
    return maxf(0.0, cold + low_quality + load - clampf(rpm / 3000.0, 0.0, 0.35))


func ignition_delay_ms(rpm: float, throttle: float = 1.0, cetane_number: float = 51.0,
        ambient_c: float = 20.0) -> float:
    if not is_diesel():
        return 0.0
    return 1.4 + cetane_index(rpm, throttle, cetane_number, ambient_c) * 5.0


func _electric_power_kw(rpm: float, throttle: float) -> float:
    var base_torque := _num("motor_torque_nm", 240.0)
    var base_rpm := _num("motor_base_rpm", 4500.0)
    var torque := base_torque * throttle
    if rpm > base_rpm:
        torque = base_torque * base_rpm / rpm
    return torque * rpm * TAU / 60.0 / 1000.0
