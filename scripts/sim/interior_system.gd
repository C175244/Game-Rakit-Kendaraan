class_name InteriorSystem
extends RefCounted

const TANK_L := 80.0
const SOLAR_KW := 0.4
const FRIDGE_KW := 0.08
const CAMPER_AC_KW := 0.6
const INVERTER_KW := 2.0


static func analyze(blueprint: Dictionary) -> Dictionary:
    var counts := {}
    var positions := {}
    for part in blueprint.get("parts", []):
        var id := String(part.get("type", ""))
        if id.is_empty():
            continue
        counts[id] = int(counts.get(id, 0)) + 1
        if not positions.has(id):
            positions[id] = []
        positions[id].append(part.get("pos", [0.0, 0.0, 0.0]))
    var seats := int(counts.get("seat", 0))
    var glass := int(counts.get("glass_panel", 0))
    var water_l := float(counts.get("camper_water_tank", 0)) * TANK_L
    var pump := int(counts.get("camper_pump", 0))
    var sink := int(counts.get("camper_sink", 0))
    var toilet := int(counts.get("camper_toilet", 0))
    var stove := int(counts.get("camper_stove", 0))
    var fridge := int(counts.get("camper_fridge", 0))
    var ac := int(counts.get("camper_ac", 0))
    var solar := int(counts.get("solar_panel", 0))
    var inverter := int(counts.get("camper_inverter", 0))
    var bed := int(counts.get("camper_bed", 0))
    var solar_kw := float(solar) * SOLAR_KW
    var inverter_kw := float(inverter) * INVERTER_KW
    var load_kw := float(fridge) * FRIDGE_KW + float(ac) * CAMPER_AC_KW
    return {
        "counts": counts,
        "positions": positions,
        "seats": seats,
        "dashboard": int(counts.get("dashboard", 0)) > 0,
        "glass": glass,
        "bed": bed,
        "water_l": water_l,
        "pump": pump,
        "sink": sink,
        "toilet": toilet,
        "stove": stove,
        "fridge": fridge,
        "ac": ac,
        "solar": solar,
        "solar_kw": solar_kw,
        "inverter": inverter,
        "inverter_kw": inverter_kw,
        "load_kw": load_kw,
        "water_ok": water_l > 0.0 and pump > 0 and sink > 0,
        "food_ok": fridge > 0,
        "cook_ok": stove > 0,
        "power_ok": load_kw <= 0.0 or (inverter > 0 and inverter_kw >= load_kw),
        "camper_ready": bed > 0 and water_l > 0.0 and pump > 0 and sink > 0 \
            and toilet > 0 and stove > 0 and fridge > 0,
    }


static func description(data: Dictionary) -> String:
    var parts: Array[String] = []
    parts.append("%d %s" % [int(data.get("seats", 0)), "seat"])
    if bool(data.get("dashboard", false)):
        parts.append("dashboard")
    if int(data.get("glass", 0)) > 0:
        parts.append("glass")
    if float(data.get("water_l", 0.0)) > 0.0:
        parts.append("%.0f L water" % float(data.get("water_l", 0.0)))
    if int(data.get("bed", 0)) > 0:
        parts.append("bed")
    if int(data.get("toilet", 0)) > 0:
        parts.append("toilet")
    if int(data.get("stove", 0)) > 0:
        parts.append("stove")
    if int(data.get("fridge", 0)) > 0:
        parts.append("fridge")
    if int(data.get("ac", 0)) > 0:
        parts.append("AC")
    if int(data.get("solar", 0)) > 0:
        parts.append("solar %.1f kW" % float(data.get("solar_kw", 0.0)))
    if int(data.get("inverter", 0)) > 0:
        parts.append("inverter %.1f kW" % float(data.get("inverter_kw", 0.0)))
    return " | ".join(parts)


static func auto_layout_positions() -> Array:
    return [
        ["dashboard", Vector3(0.0, 0.0, -2.0)],
        ["seat", Vector3(-0.4, 0.0, -1.5)],
        ["seat", Vector3(0.4, 0.0, -1.5)],
        ["camper_bed", Vector3(-0.35, 0.0, 0.9)],
        ["camper_water_tank", Vector3(0.55, 0.0, 1.2)],
        ["camper_pump", Vector3(0.55, 0.0, 0.85)],
        ["camper_sink", Vector3(0.5, 0.0, 0.45)],
        ["camper_toilet", Vector3(-0.55, 0.0, -0.25)],
        ["camper_stove", Vector3(0.5, 0.0, -0.65)],
        ["camper_fridge", Vector3(0.55, 0.0, -1.2)],
        ["camper_ac", Vector3(0.0, 0.0, 1.7)],
        ["solar_panel", Vector3(0.0, 0.0, 0.2)],
        ["camper_inverter", Vector3(-0.55, 0.0, -1.2)],
    ]
