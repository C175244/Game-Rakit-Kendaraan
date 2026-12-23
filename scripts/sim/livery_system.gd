class_name LiverySystem
extends RefCounted

const LIVERIES := ["none", "stripes", "rally", "flames", "camper", "two_tone"]
const STICKERS := ["nomor", "pita", "api", "bintang", "logo"]
const MAX_STICKERS := 10

const LIVERY_NAMES := {
    "none": "Polos", "stripes": "Garis", "rally": "Rally",
    "flames": "Api", "camper": "Camper", "two_tone": "Dua warna",
}
const STICKER_NAMES := {
    "nomor": "Nomor", "pita": "Pita", "api": "Api",
    "bintang": "Bintang", "logo": "Logo",
}


static func livery_ids() -> Array:
    return LIVERIES.duplicate()


static func sticker_ids() -> Array:
    return STICKERS.duplicate()


static func accent_color(livery: String) -> Color:
    match livery:
        "stripes":
            return Color(0.92, 0.93, 0.95)
        "rally":
            return Color(0.88, 0.90, 0.94)
        "flames":
            return Color(0.95, 0.46, 0.10)
        "camper":
            return Color(0.86, 0.62, 0.24)
        "two_tone":
            return Color(0.10, 0.11, 0.13)
    return Color(0.92, 0.93, 0.95)


static func secondary_color(livery: String) -> Color:
    match livery:
        "rally":
            return Color(0.72, 0.16, 0.14)
        "flames":
            return Color(0.98, 0.82, 0.16)
        "camper":
            return Color(0.22, 0.48, 0.44)
    return accent_color(livery)


static func sticker_color(id: String) -> Color:
    match id:
        "nomor":
            return Color(0.96, 0.97, 0.99)
        "pita":
            return Color(0.24, 0.62, 0.86)
        "api":
            return Color(0.92, 0.32, 0.10)
        "bintang":
            return Color(0.98, 0.80, 0.14)
        "logo":
            return Color(0.20, 0.72, 0.42)
    return Color(0.9, 0.9, 0.9)


static func normalize(blueprint: Dictionary) -> Dictionary:
    var livery := String(blueprint.get("livery", "none"))
    if not LIVERIES.has(livery):
        livery = "none"
    var stickers: Array = []
    for item in blueprint.get("stickers", []):
        if not item is Dictionary:
            continue
        var id := String(item.get("id", "nomor"))
        if not STICKERS.has(id):
            continue
        stickers.append({
            "id": id,
            "z": clampf(float(item.get("z", 0.0)), -1.0, 1.0),
            "y": clampf(float(item.get("y", 0.0)), -1.0, 1.0),
        })
        if stickers.size() >= MAX_STICKERS:
            break
    return {"livery": livery, "stickers": stickers}


static func add_sticker(stickers: Array, id: String) -> Array:
    var result := stickers.duplicate(true)
    if result.size() >= MAX_STICKERS or not STICKERS.has(id):
        return result
    var slot := result.size()
    var z := -0.55 + float(slot % 5) * 0.28
    var y := 0.08 if slot < 5 else -0.10
    result.append({"id": id, "z": z, "y": y})
    return result


static func description(blueprint: Dictionary) -> String:
    var data := normalize(blueprint)
    var livery := String(data["livery"])
    var text := String(LIVERY_NAMES.get(livery, livery))
    var count := int(data["stickers"].size())
    if count > 0:
        text += " + %d stiker" % count
    return text
