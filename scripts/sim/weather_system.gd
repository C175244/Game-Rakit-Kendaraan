class_name WeatherSystem
extends RefCounted

const PROFILES := {
    "clear": {
        "name_id": "Cerah", "name_en": "Clear", "ambient_c": 25.0,
        "grip": 1.0, "cooling": 1.0, "altitude_m": 150.0, "fog": 0.0015,
        "sun_energy": 1.15, "sky_top": "#476f9f", "ground": "#3f4640",
    },
    "rain": {
        "name_id": "Hujan", "name_en": "Rain", "ambient_c": 17.0,
        "grip": 0.72, "cooling": 1.12, "altitude_m": 150.0, "fog": 0.009,
        "sun_energy": 0.55, "sky_top": "#3d4d5f", "ground": "#2f3434",
    },
    "snow": {
        "name_id": "Salju", "name_en": "Snow", "ambient_c": -6.0,
        "grip": 0.42, "cooling": 1.22, "altitude_m": 1200.0, "fog": 0.018,
        "sun_energy": 0.7, "sky_top": "#75869a", "ground": "#b9c2c9",
    },
    "fog": {
        "name_id": "Berkabut", "name_en": "Fog", "ambient_c": 9.0,
        "grip": 0.86, "cooling": 1.05, "altitude_m": 300.0, "fog": 0.055,
        "sun_energy": 0.45, "sky_top": "#6b7279", "ground": "#3a3c3c",
    },
    "desert": {
        "name_id": "Gurun", "name_en": "Desert", "ambient_c": 43.0,
        "grip": 0.88, "cooling": 0.82, "altitude_m": 650.0, "fog": 0.004,
        "sun_energy": 1.35, "sky_top": "#9a7442", "ground": "#b08b52",
    },
}


static func normalize(id: String) -> String:
    return id if PROFILES.has(id) else "clear"


static func profile(id: String) -> Dictionary:
    var data: Dictionary = PROFILES[normalize(id)].duplicate(true)
    data["id"] = normalize(id)
    data["air_factor"] = air_density_factor(float(data["altitude_m"]),
        float(data["ambient_c"]))
    return data


static func name(id: String) -> String:
    var data: Dictionary = PROFILES[normalize(id)]
    return String(data["name_id"]) if GameState.language == "id" else String(data["name_en"])


static func air_density_factor(altitude_m: float, ambient_c: float) -> float:
    var pressure_ratio := exp(-clampf(altitude_m, 0.0, 5000.0) / 8500.0)
    var temp_ratio := 288.15 / (273.15 + clampf(ambient_c, -30.0, 60.0))
    return clampf(pressure_ratio * temp_ratio * 0.92, 0.55, 1.08)


static func grip(id: String) -> float:
    return float(PROFILES[normalize(id)].get("grip", 1.0))


static func cooling_factor(id: String) -> float:
    return float(PROFILES[normalize(id)].get("cooling", 1.0))
