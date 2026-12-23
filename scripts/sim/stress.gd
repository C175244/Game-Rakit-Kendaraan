class_name EngineStress
extends RefCounted

## Static load estimates. Used by the "bigger bore means bigger loads" test.

const ROD_YIELD_MPA := 620.0
const BOLT_YIELD_MPA := 640.0
const BOLT_AREA_M2 := 84.3e-6
const BOLTS_PER_CYLINDER := 4


static func piston_area_m2(engine: EngineModel) -> float:
    return PI / 4.0 * engine.bore() * engine.bore()


static func piston_mass_kg(engine: EngineModel) -> float:
    return engine.piston_mass_kg()


static func peak_gas_force_n(engine: EngineModel, rpm: float, throttle: float = 1.0) -> float:
    var pressure_pa := engine.peak_cylinder_pressure_bar(rpm, throttle) * 1e5
    return pressure_pa * piston_area_m2(engine)


static func inertia_force_n(engine: EngineModel, rpm: float) -> float:
    var omega := rpm * TAU / 60.0
    var crank_radius := engine.stroke() / 2.0
    var rod_ratio := 1.6
    var reciprocating_mass := piston_mass_kg(engine) * (1.0 + 0.5 * 0.55 * engine.rod_mass_factor())
    return reciprocating_mass * omega * omega * crank_radius * (1.0 + 1.0 / rod_ratio)


static func rod_force_n(engine: EngineModel, rpm: float, throttle: float = 1.0) -> float:
    return peak_gas_force_n(engine, rpm, throttle) * 1.08 + inertia_force_n(engine, rpm) * 0.35


static func head_bolt_load_n(engine: EngineModel, rpm: float, throttle: float = 1.0) -> float:
    return peak_gas_force_n(engine, rpm, throttle) * 1.25 / BOLTS_PER_CYLINDER


static func rod_safety_factor(engine: EngineModel, rpm: float, throttle: float = 1.0) -> float:
    var area := PI / 4.0 * pow(engine.bore() * 0.22, 2.0)
    return (engine.rod_yield_mpa() * 1e6 * area) / maxf(1.0, rod_force_n(engine, rpm, throttle))


static func bolt_safety_factor(engine: EngineModel, rpm: float, throttle: float = 1.0) -> float:
    return (BOLT_YIELD_MPA * 1e6 * BOLT_AREA_M2) / maxf(1.0, head_bolt_load_n(engine, rpm, throttle))


static func report(engine: EngineModel, rpm: float = -1.0, throttle: float = 1.0) -> Dictionary:
    var at_rpm := engine.redline_rpm() if rpm < 0.0 else rpm
    return {
        "rpm": at_rpm,
        "peak_pressure_bar": engine.peak_cylinder_pressure_bar(at_rpm, throttle),
        "piston_force_n": peak_gas_force_n(engine, at_rpm, throttle),
        "rod_force_n": rod_force_n(engine, at_rpm, throttle),
        "bolt_load_n": head_bolt_load_n(engine, at_rpm, throttle),
        "rod_safety": rod_safety_factor(engine, at_rpm, throttle),
        "bolt_safety": bolt_safety_factor(engine, at_rpm, throttle),
        "piston_speed_ms": engine.mean_piston_speed_ms(at_rpm),
    }
