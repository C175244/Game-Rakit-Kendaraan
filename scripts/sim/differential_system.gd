class_name DifferentialSystem
extends RefCounted

const TYPES := ["open", "lsd", "locked"]
const NAMES_ID := {"open": "Terbuka", "lsd": "LSD", "locked": "Terkunci"}
const NAMES_EN := {"open": "Open", "lsd": "LSD", "locked": "Locked"}


static func normalize(config: Dictionary) -> Dictionary:
    var kind := String(config.get("type", "open"))
    if not TYPES.has(kind):
        kind = "open"
    return {
        "type": kind,
        "bias": clampf(float(config.get("bias", 0.35)), 0.05, 1.0),
        "preload_nm": clampf(float(config.get("preload_nm", 0.0)), 0.0, 300.0),
    }


static func name(kind: String) -> String:
    var table := NAMES_ID if GameState.language == "id" else NAMES_EN
    return String(table.get(kind, kind))


static func traction_efficiency(kind: String, wheel_rpms: Array) -> float:
    if wheel_rpms.size() < 2:
        return 1.0
    var low := INF
    var high := 0.0
    var total := 0.0
    for rpm in wheel_rpms:
        var value := absf(float(rpm))
        low = minf(low, value)
        high = maxf(high, value)
        total += value
    var average := total / float(wheel_rpms.size())
    if average < 1.0:
        return 1.0
    var spread := clampf((high - low) / average, 0.0, 2.0)
    match kind:
        "locked":
            return 1.0
        "lsd":
            return clampf(1.0 - spread * 0.18, 0.72, 1.0)
        _:
            return clampf(1.0 - spread * 0.42, 0.45, 1.0)


static func grip_factor(kind: String) -> float:
    match kind:
        "locked":
            return 1.08
        "lsd":
            return 1.03
        _:
            return 1.0


static func corner_factor(kind: String) -> float:
    match kind:
        "locked":
            return 0.90
        "lsd":
            return 0.98
        _:
            return 1.0


static func summary(config: Dictionary) -> String:
    var data := normalize(config)
    return "%s | bias %.0f%% | preload %.0f Nm" % [
        name(String(data["type"])), float(data["bias"]) * 100.0,
        float(data["preload_nm"])]
