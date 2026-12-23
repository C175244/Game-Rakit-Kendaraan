class_name LegalSystem
extends RefCounted

const STANDARDS := ["euro3", "euro4", "euro5"]


static func inspect(car: Car, standard_id: String = "euro4") -> Dictionary:
    var std := EmissionsSystem.standard(standard_id)
    var emissions := car.emissions()
    var checks: Array = []
    _add(checks, "emisi", EmissionsSystem.passes(emissions, std),
        EmissionsSystem.summary(emissions))
    _add(checks, "lampu", car._headlights.size() >= 2 and not car._lamps.is_empty(),
        "2 lampu depan + %d lampu belakang" % car._lamps.size())
    _add(checks, "rem", car.brake_wear < 0.80
        and (car.fluids == null or car.fluids.flow_factor("brake") > 0.5),
        "kampas %.0f%%" % (car.brake_wear * 100.0))
    _add(checks, "ban", not car.punctured and car.tire_wear < 0.80
        and car.tire_pressure_kpa >= car.tire_min_kpa
        and car.tire_pressure_kpa <= car.tire_max_kpa,
        "aus %.0f%% | %.0f kPa" % [car.tire_wear * 100.0, car.tire_pressure_kpa])
    _add(checks, "kaca", car.glass_damage < 0.70,
        "retak %.0f%%" % (car.glass_damage * 100.0))
    _add(checks, "bodi", car.body_damage < 0.80,
        "penyok %.0f%%" % (car.body_damage * 100.0))
    _add(checks, "rangka", car.chassis_damage < 0.70,
        "retak %.0f%%" % (car.chassis_damage * 100.0))
    var passed := true
    for check in checks:
        if not bool(check["ok"]):
            passed = false
    return {
        "standard": std,
        "standard_name": String(EmissionsSystem.STANDARD_NAMES.get(std, std)),
        "emissions": emissions,
        "checks": checks,
        "passed": passed,
        "ignored": bool(GameState.progress.get("legal_ignored", false)),
    }


static func ignore(enabled: bool) -> void:
    GameState.progress["legal_ignored"] = enabled
    GameState.save_game()


static func _add(checks: Array, id: String, ok: bool, detail: String) -> void:
    checks.append({"id": id, "ok": ok, "detail": detail})
