class_name MaintenanceSystem
extends RefCounted

## Wear, service intervals and repair prices for oil, brakes and tires.

const OIL_INTERVAL_KM := 500.0
const BRAKE_INTERVAL_KM := 1200.0
const TIRE_INTERVAL_KM := 900.0
const REPAIR_COST := {
    "oil": 350, "brakes": 1200, "tires": 1800,
    "body": 2500, "glass": 1200, "chassis": 4000, "leak": 900,
    "engine": 5000, "electrical": 800,
}


static func default_state() -> Dictionary:
    return {
        "oil_life": 1.0,
        "brake_wear": 0.0,
        "tire_wear": 0.0,
        "distance_km": 0.0,
        "body_damage": 0.0,
        "glass_damage": 0.0,
        "chassis_damage": 0.0,
        "crashes": 0,
        "punctured": false,
        "fuel_leak": false,
        "engine_damage": 0.0,
        "short_circuit": false,
        "on_fire": false,
    }


static func ensure(progress: Dictionary) -> Dictionary:
    if not progress.has("maintenance") or not (progress["maintenance"] is Dictionary):
        progress["maintenance"] = default_state()
    var d: Dictionary = progress["maintenance"]
    for key in default_state().keys():
        if not d.has(key):
            d[key] = default_state()[key]
    return d


static func condition(state: Dictionary, kind: String) -> float:
    match kind:
        "oil":
            return float(state.get("oil_life", 1.0))
        "brakes":
            return 1.0 - float(state.get("brake_wear", 0.0))
        "tires":
            var tire := 1.0 - float(state.get("tire_wear", 0.0))
            return minf(tire, 0.2) if bool(state.get("punctured", false)) else tire
        "body":
            return 1.0 - float(state.get("body_damage", 0.0))
        "glass":
            return 1.0 - float(state.get("glass_damage", 0.0))
        "chassis":
            return 1.0 - float(state.get("chassis_damage", 0.0))
        "leak":
            return 0.0 if bool(state.get("fuel_leak", false)) else 1.0
        "engine":
            if bool(state.get("on_fire", false)):
                return 0.0
            return 1.0 - float(state.get("engine_damage", 0.0))
        "electrical":
            return 0.0 if bool(state.get("short_circuit", false)) else 1.0
    return 1.0


static func status(value: float) -> String:
    if value > 0.6:
        return "ok"
    if value > 0.25:
        return "worn"
    return "critical"


static func status_for(state: Dictionary, kind: String) -> String:
    return status(condition(state, kind))


static func repair_cost(kind: String) -> int:
    return int(REPAIR_COST.get(kind, 0))


static func needs_service(state: Dictionary, kind: String) -> bool:
    return condition(state, kind) < 0.999


static func repair(progress: Dictionary, kind: String) -> bool:
    var state := ensure(progress)
    if not needs_service(state, kind):
        return false
    var cost := repair_cost(kind)
    if int(progress.get("money", 0)) < cost:
        return false
    progress["money"] = int(progress["money"]) - cost
    match kind:
        "oil":
            state["oil_life"] = 1.0
        "brakes":
            state["brake_wear"] = 0.0
        "tires":
            state["tire_wear"] = 0.0
            state["punctured"] = false
        "body":
            state["body_damage"] = 0.0
        "glass":
            state["glass_damage"] = 0.0
        "chassis":
            state["chassis_damage"] = 0.0
        "leak":
            state["fuel_leak"] = false
        "engine":
            state["engine_damage"] = 0.0
            state["on_fire"] = false
        "electrical":
            state["short_circuit"] = false
    return true


static func service_cost(progress: Dictionary) -> int:
    var state := ensure(progress)
    var total := 0
    for kind in REPAIR_COST.keys():
        if needs_service(state, kind):
            total += repair_cost(kind)
    return total


static func service_all(progress: Dictionary) -> bool:
    var state := ensure(progress)
    var total := service_cost(progress)
    if total <= 0 or int(progress.get("money", 0)) < total:
        return false
    progress["money"] = int(progress["money"]) - total
    state["oil_life"] = 1.0
    state["brake_wear"] = 0.0
    state["tire_wear"] = 0.0
    state["body_damage"] = 0.0
    state["glass_damage"] = 0.0
    state["chassis_damage"] = 0.0
    state["punctured"] = false
    state["fuel_leak"] = false
    state["engine_damage"] = 0.0
    state["short_circuit"] = false
    state["on_fire"] = false
    return true


static func next_oil_service_km(state: Dictionary) -> float:
    return float(state.get("oil_life", 1.0)) * OIL_INTERVAL_KM
