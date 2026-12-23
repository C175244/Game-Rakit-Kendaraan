class_name EmissionsSystem
extends RefCounted

const CO2_G_PER_L := {"petrol": 2310.0, "diesel": 2680.0, "electric": 0.0}
const LIMITS := {
    "euro3": {"co": 2.3, "hc": 0.20, "nox": 0.15, "pm": 0.05},
    "euro4": {"co": 1.0, "hc": 0.10, "nox": 0.08, "pm": 0.025},
    "euro5": {"co": 1.0, "hc": 0.10, "nox": 0.06, "pm": 0.005},
}
const STANDARD_NAMES := {"euro3": "Euro 3", "euro4": "Euro 4", "euro5": "Euro 5"}


static func estimate(fuel_type: String, fuel_l_100km: float, load: float = 0.35,
        engine_health: float = 1.0, catalyst: float = 1.0, altitude_m: float = 0.0) -> Dictionary:
    var fuel := fuel_type if CO2_G_PER_L.has(fuel_type) else "petrol"
    var consumption := maxf(0.0, fuel_l_100km)
    var health := clampf(engine_health, 0.0, 1.0)
    var cat := clampf(catalyst, 0.0, 1.0)
    var demand := clampf(load, 0.0, 1.0)
    if fuel == "electric":
        return {"co2_g_km": 0.0, "co_g_km": 0.0, "hc_g_km": 0.0,
            "nox_g_km": 0.0, "pm_g_km": 0.0, "fuel": fuel,
            "standard": "zero_tailpipe"}
    var co2 := consumption * float(CO2_G_PER_L[fuel]) / 100.0
    var co := 0.18 + demand * 0.25 + (1.0 - health) * 3.0 + (1.0 - cat) * 2.0
    var hc := 0.025 + demand * 0.03 + (1.0 - health) * 0.30 + (1.0 - cat) * 0.30
    var nox := 0.035 + demand * (0.32 if fuel == "diesel" else 0.07)
    nox += clampf(altitude_m, 0.0, 3000.0) / 3000.0 * 0.04
    nox *= 0.35 + cat * 0.65
    var pm := 0.004 + (1.0 - health) * 0.06
    if fuel == "diesel":
        pm += 0.012 + demand * 0.018
    return {
        "co2_g_km": co2, "co_g_km": co, "hc_g_km": hc,
        "nox_g_km": nox, "pm_g_km": pm, "fuel": fuel,
    }


static func standard(id: String) -> String:
    return id if LIMITS.has(id) else "euro4"


static func limits(id: String) -> Dictionary:
    return LIMITS[standard(id)].duplicate(true)


static func passes(emissions: Dictionary, standard_id: String = "euro4") -> bool:
    var lim := limits(standard_id)
    return float(emissions.get("co_g_km", 0.0)) <= float(lim["co"]) \
        and float(emissions.get("hc_g_km", 0.0)) <= float(lim["hc"]) \
        and float(emissions.get("nox_g_km", 0.0)) <= float(lim["nox"]) \
        and float(emissions.get("pm_g_km", 0.0)) <= float(lim["pm"])


static func summary(emissions: Dictionary) -> String:
    return "CO2 %.0f g/km | CO %.2f | HC %.3f | NOx %.3f | PM %.3f" % [
        float(emissions.get("co2_g_km", 0.0)), float(emissions.get("co_g_km", 0.0)),
        float(emissions.get("hc_g_km", 0.0)), float(emissions.get("nox_g_km", 0.0)),
        float(emissions.get("pm_g_km", 0.0))]
