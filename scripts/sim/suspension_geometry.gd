class_name SuspensionGeometry
extends RefCounted

const DEFAULTS := {
    "arm_length_m": 0.4,
    "camber_deg": -0.8,
    "toe_deg": 0.05,
    "caster_deg": 4.0,
    "scrub_radius_m": 0.03,
    "ackermann_pct": 0.65,
}


static func config(blueprint: Dictionary, preset: Dictionary = {}) -> Dictionary:
    var saved: Dictionary = blueprint.get("suspension", {})
    var result := {}
    for key in DEFAULTS:
        var value := float(saved.get(key, preset.get(key, DEFAULTS[key])))
        match key:
            "arm_length_m":
                value = clampf(value, 0.2, 0.7)
            "camber_deg":
                value = clampf(value, -4.0, 4.0)
            "toe_deg":
                value = clampf(value, -0.6, 0.6)
            "caster_deg":
                value = clampf(value, 0.0, 12.0)
            "scrub_radius_m":
                value = clampf(value, 0.0, 0.12)
            "ackermann_pct":
                value = clampf(value, 0.0, 1.0)
        result[key] = value
    return result


static func analyze(cfg: Dictionary) -> Dictionary:
    var arm := float(cfg.get("arm_length_m", DEFAULTS["arm_length_m"]))
    var camber := float(cfg.get("camber_deg", DEFAULTS["camber_deg"]))
    var toe := float(cfg.get("toe_deg", DEFAULTS["toe_deg"]))
    var caster := float(cfg.get("caster_deg", DEFAULTS["caster_deg"]))
    var scrub := float(cfg.get("scrub_radius_m", DEFAULTS["scrub_radius_m"]))
    var ackermann := float(cfg.get("ackermann_pct", DEFAULTS["ackermann_pct"]))
    # Negative camber near -1 degree gives the most lateral grip on tarmac.
    var grip := clampf(1.0 - absf(camber + 1.0) * 0.025, 0.82, 1.08)
    grip *= clampf(1.0 + (0.45 - arm) * 0.18, 0.90, 1.08)
    grip *= clampf(1.0 - absf(toe) * 0.10, 0.92, 1.02)
    var cornering := clampf(1.0 + (0.45 - arm) * 0.30, 0.88, 1.14)
    var stability := clampf(1.0 + toe * 0.8 + caster * 0.012, 0.90, 1.20)
    var self_center := clampf(0.25 + caster * 0.09, 0.2, 1.2)
    var feedback := clampf(scrub * 4.0 + caster * 0.03, 0.0, 1.0)
    var drag := clampf(absf(toe) * 0.012 + scrub * 0.02, 0.0, 0.02)
    var bump_steer := clampf(0.35 / maxf(arm, 0.2) - 0.45, 0.0, 1.0)
    return {
        "config": cfg.duplicate(true),
        "grip": grip,
        "cornering": cornering,
        "stability": stability,
        "self_center": self_center,
        "feedback": feedback,
        "drag": drag,
        "bump_steer": bump_steer,
        "toe_rad": deg_to_rad(toe),
        "camber_deg": camber,
        "caster_deg": caster,
        "arm_length_m": arm,
        "ackermann_pct": ackermann,
    }


static func summary(data: Dictionary) -> String:
    return "camber %.1f° | toe %.2f° | caster %.1f° | arm %.2f m | Ackermann %.0f%%" % [
        float(data.get("camber_deg", 0.0)), float(data.get("config", {}).get("toe_deg", 0.0)),
        float(data.get("caster_deg", 0.0)), float(data.get("arm_length_m", 0.4)),
        float(data.get("ackermann_pct", 0.0)) * 100.0]
