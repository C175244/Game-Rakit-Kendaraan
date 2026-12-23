class_name MapSystem
extends RefCounted

const PROFILES := {
    "arena": {"name": "Arena", "ground": "#4c544e", "sky": "#476f9f", "grip": 1.0},
    "kota": {"name": "Kota", "ground": "#3d4145", "sky": "#526b82", "grip": 1.0},
    "sirkuit": {"name": "Sirkuit", "ground": "#242628", "sky": "#536d86", "grip": 1.0},
    "bengkel": {"name": "Bengkel", "ground": "#41464b", "sky": "#6d7b88", "grip": 1.0},
    "gurun": {"name": "Padang pasir", "ground": "#b08b52", "sky": "#a97b48", "grip": 0.80},
    "tropis": {"name": "Hutan tropis", "ground": "#355c38", "sky": "#4d7f78", "grip": 0.82},
    "salju": {"name": "Hutan salju", "ground": "#c5d0d8", "sky": "#7d8fa3", "grip": 0.48},
    "gunung": {"name": "Pegunungan", "ground": "#66705e", "sky": "#6482a0", "grip": 0.88},
    "bebatuan": {"name": "Bebatuan dan lumpur", "ground": "#5b5a50", "sky": "#6d7476", "grip": 0.62},
}


static func normalize(id: String) -> String:
    return id if PROFILES.has(id) else "arena"


static func profile(id: String) -> Dictionary:
    var data: Dictionary = PROFILES[normalize(id)].duplicate(true)
    data["id"] = normalize(id)
    return data


static func name(id: String) -> String:
    return String(PROFILES[normalize(id)]["name"])


static func grip(id: String) -> float:
    return float(PROFILES[normalize(id)]["grip"])


static func ground_color(id: String) -> Color:
    return Color(String(PROFILES[normalize(id)]["ground"]))
