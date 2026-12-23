class_name FluidSystem
extends RefCounted

const CIRCUITS := ["fuel", "oil", "coolant", "brake", "air", "ac"]
const IDEAL_DIAMETER := {
    "fuel": 8.0, "oil": 10.0, "coolant": 16.0, "brake": 6.0,
    "air": 65.0, "ac": 12.0,
}
const PUMP_REQUIRED := {
    "fuel": true, "oil": true, "coolant": true, "brake": false,
    "air": false, "ac": true,
}
const FILTERED := {"fuel": true, "oil": true, "air": true, "ac": true}
const ROUTE_FLOW := {"short": 1.0, "long": 0.88, "near_exhaust": 0.94}


static func default_circuits() -> Dictionary:
    var out := {}
    for id in CIRCUITS:
        out[id] = {
            "pump": true,
            "filter": true,
            "diameter_mm": float(IDEAL_DIAMETER[id]),
            "length_m": 2.5,
            "route": "short",
            "leak": false,
        }
    return out


var circuits: Dictionary = default_circuits()


func _init(data: Dictionary = {}) -> void:
    setup(data)


func setup(data: Dictionary) -> void:
    circuits = default_circuits()
    for id in data:
        if not CIRCUITS.has(String(id)):
            continue
        var raw: Dictionary = data[id]
        var base: Dictionary = circuits[String(id)]
        circuits[String(id)] = {
            "pump": bool(raw.get("pump", base["pump"])),
            "filter": bool(raw.get("filter", base["filter"])),
            "diameter_mm": clampf(float(raw.get("diameter_mm", base["diameter_mm"])), 3.0, 90.0),
            "length_m": clampf(float(raw.get("length_m", base["length_m"])), 0.2, 20.0),
            "route": String(raw.get("route", base["route"])),
            "leak": bool(raw.get("leak", base["leak"])),
        }


func circuit(id: String) -> Dictionary:
    return circuits.get(id, default_circuits().get(id, {}))


func set_circuit(id: String, data: Dictionary) -> void:
    if not CIRCUITS.has(id):
        return
    var merged: Dictionary = circuit(id).duplicate(true)
    for key in data:
        merged[key] = data[key]
    circuits[id] = merged


func auto_route(id: String) -> void:
    set_circuit(id, {
        "pump": true,
        "filter": true,
        "diameter_mm": float(IDEAL_DIAMETER[id]),
        "length_m": 1.5,
        "route": "short",
        "leak": false,
    })


func auto_route_all() -> void:
    for id in CIRCUITS:
        auto_route(String(id))


func flow_factor(id: String) -> float:
    var c := circuit(id)
    if c.is_empty():
        return 1.0
    var ideal := float(IDEAL_DIAMETER.get(id, 10.0))
    var diameter := float(c.get("diameter_mm", ideal))
    var length_m := float(c.get("length_m", 2.5))
    var factor := clampf(pow(diameter / ideal, 1.6), 0.35, 1.15)
    factor *= clampf(1.0 - maxf(0.0, length_m - 3.0) * 0.03, 0.70, 1.0)
    factor *= float(ROUTE_FLOW.get(String(c.get("route", "short")), 1.0))
    if FILTERED.has(id) and not bool(c.get("filter", true)):
        factor *= 1.04
    if bool(PUMP_REQUIRED.get(id, false)) and not bool(c.get("pump", true)):
        factor *= 0.15
    if bool(c.get("leak", false)):
        factor *= 0.45
    return clampf(factor, 0.03, 1.15)


func heat_factor(id: String) -> float:
    return 1.30 if String(circuit(id).get("route", "short")) == "near_exhaust" else 1.0


func contamination_risk(id: String) -> float:
    if not FILTERED.has(id):
        return 0.0
    return 0.0 if bool(circuit(id).get("filter", true)) else 1.0


func status(id: String) -> String:
    var c := circuit(id)
    if bool(c.get("leak", false)):
        return "leak"
    if bool(PUMP_REQUIRED.get(id, false)) and not bool(c.get("pump", true)):
        return "pump_off"
    if flow_factor(id) < 0.75:
        return "restricted"
    if String(c.get("route", "short")) == "near_exhaust":
        return "heat"
    return "ok"


func warning_key(id: String) -> String:
    return "fluid_" + status(id)


func cooling_factor() -> float:
    return clampf(flow_factor("coolant") * (1.0 / heat_factor("coolant")), 0.05, 1.15)
