class_name MaintenanceSystem
extends RefCounted

## Wear, service intervals and repair prices for oil, brakes and tires.

const OIL_INTERVAL_KM := 500.0
const BRAKE_INTERVAL_KM := 1200.0
const TIRE_INTERVAL_KM := 900.0
const REPAIR_COST := {
    "oil": 350, "brakes": 1200, "tires": 1800,
    "body": 2500, "glass": 1200, "chassis": 4000, "leak": 900,
    "engine": 5000, "electrical": 800, "fatigue": 3000, "rust": 2200,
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
        "oil_leak": false,
        "coolant_leak": false,
        "engine_damage": 0.0,
        "engine_wear": 0.0,
        "fatigue": 0.0,
        "rust": 0.0,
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
            var leaking := bool(state.get("fuel_leak", false)) \
                or bool(state.get("oil_leak", false)) \
                or bool(state.get("coolant_leak", false))
            return 0.0 if leaking else 1.0
        "engine":
            if bool(state.get("on_fire", false)):
                return 0.0
            return minf(1.0 - float(state.get("engine_damage", 0.0)),
                1.0 - float(state.get("engine_wear", 0.0)) * 0.8)
        "fatigue":
            return 1.0 - float(state.get("fatigue", 0.0))
        "rust":
            return 1.0 - float(state.get("rust", 0.0))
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
            state["oil_leak"] = false
            state["coolant_leak"] = false
        "engine":
            state["engine_damage"] = 0.0
            state["engine_wear"] = 0.0
            state["on_fire"] = false
        "electrical":
            state["short_circuit"] = false
        "fatigue":
            state["fatigue"] = 0.0
        "rust":
            state["rust"] = 0.0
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
    state["oil_leak"] = false
    state["coolant_leak"] = false
    state["engine_damage"] = 0.0
    state["engine_wear"] = 0.0
    state["fatigue"] = 0.0
    state["rust"] = 0.0
    state["short_circuit"] = false
    state["on_fire"] = false
    return true


static func service_schedule(state: Dictionary, daily_km: float = 40.0) -> Array:
    var entries: Array = [
        {"kind": "oil", "due_km": float(state.get("oil_life", 1.0)) * OIL_INTERVAL_KM},
        {"kind": "brakes", "due_km": (1.0 - float(state.get("brake_wear", 0.0))) * BRAKE_INTERVAL_KM},
        {"kind": "tires", "due_km": (1.0 - float(state.get("tire_wear", 0.0))) * TIRE_INTERVAL_KM},
        {"kind": "engine", "due_km": (1.0 - float(state.get("engine_wear", 0.0))) * 10000.0},
        {"kind": "fatigue", "due_km": (1.0 - float(state.get("fatigue", 0.0))) * 20000.0},
        {"kind": "rust", "due_km": (1.0 - float(state.get("rust", 0.0))) * 5000.0},
    ]
    for entry in entries:
        entry["days"] = float(entry["due_km"]) / maxf(1.0, daily_km)
    entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        return float(a["due_km"]) < float(b["due_km"]))
    return entries


static func next_service(state: Dictionary) -> Dictionary:
    var schedule := service_schedule(state)
    return schedule[0] if not schedule.is_empty() else {"kind": "oil", "due_km": 0.0, "days": 0.0}


static func next_oil_service_km(state: Dictionary) -> float:
    return next_service(state).get("due_km", float(state.get("oil_life", 1.0)) * OIL_INTERVAL_KM)
