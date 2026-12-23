class_name NetAuthority
extends RefCounted

## Server-side input gate. The server keeps the newest valid command per peer.

const MAX_STEER := 1.0
const MAX_PEDAL := 1.0
const MAX_SEQUENCE_JUMP := 240

var inputs: Dictionary = {}


static func sanitize(input: Dictionary) -> Dictionary:
    return {
        "sequence": maxi(0, int(input.get("sequence", 0))),
        "throttle": clampf(float(input.get("throttle", 0.0)), 0.0, MAX_PEDAL),
        "brake": clampf(float(input.get("brake", 0.0)), 0.0, MAX_PEDAL),
        "steer": clampf(float(input.get("steer", 0.0)), -MAX_STEER, MAX_STEER),
        "handbrake": bool(input.get("handbrake", false)),
    }


func submit(peer_id: int, input: Dictionary) -> bool:
    var clean := sanitize(input)
    var previous: Dictionary = inputs.get(peer_id, {})
    if not previous.is_empty():
        var old := int(previous.get("sequence", 0))
        var next := int(clean["sequence"])
        if next <= old or next - old > MAX_SEQUENCE_JUMP:
            return false
    clean["peer_id"] = peer_id
    inputs[peer_id] = clean
    return true


func latest(peer_id: int) -> Dictionary:
    return inputs.get(peer_id, {})


func forget(peer_id: int) -> void:
    inputs.erase(peer_id)
