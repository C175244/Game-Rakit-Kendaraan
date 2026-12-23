class_name ConnectionSystem
extends RefCounted

const KINDS := ["bolt", "weld", "clamp"]
const STRENGTH_NM := {"bolt": 4200.0, "weld": 9000.0, "clamp": 1800.0}


static func normalize(connections: Array, parts: Array) -> Array:
    var known := {}
    for part in parts:
        known[String(part.get("id", ""))] = true
    var result: Array = []
    var seen := {}
    for raw in connections:
        if not (raw is Dictionary):
            continue
        var a := String(raw.get("a", ""))
        var b := String(raw.get("b", ""))
        if a.is_empty() or b.is_empty() or a == b:
            continue
        if not known.has(a) or not known.has(b):
            continue
        var key := a + "|" + b if a < b else b + "|" + a
        if seen.has(key):
            continue
        seen[key] = true
        var kind := String(raw.get("kind", "bolt"))
        if not KINDS.has(kind):
            kind = "bolt"
        result.append({
            "a": a, "b": b, "kind": kind,
            "strength_nm": STRENGTH_NM[kind] * float(raw.get("quality", 1.0)),
            "quality": clampf(float(raw.get("quality", 1.0)), 0.1, 1.0),
        })
    return result


static func link(connections: Array, parts: Array, a: String, b: String,
        kind: String = "bolt", quality: float = 1.0) -> Dictionary:
    if not KINDS.has(kind):
        return {"ok": false, "error": "unknown_kind"}
    if a.is_empty() or b.is_empty() or a == b:
        return {"ok": false, "error": "same_part"}
    var first := {}
    var second := {}
    for part in parts:
        if String(part.get("id", "")) == a:
            first = part
        if String(part.get("id", "")) == b:
            second = part
    if first.is_empty() or second.is_empty():
        return {"ok": false, "error": "missing_part"}
    var pa: Array = first.get("pos", [0.0, 0.0, 0.0])
    var pb: Array = second.get("pos", [0.0, 0.0, 0.0])
    var distance := Vector3(float(pa[0]), 0.0, float(pa[2])).distance_to(
        Vector3(float(pb[0]), 0.0, float(pb[2])))
    if distance > 2.0:
        return {"ok": false, "error": "too_far"}
    var candidate := {"a": a, "b": b, "kind": kind,
        "quality": clampf(quality, 0.1, 1.0)}
    var merged := normalize(connections + [candidate], parts)
    if merged.size() == connections.size():
        return {"ok": false, "error": "duplicate"}
    return {"ok": true, "connection": merged[merged.size() - 1], "connections": merged}


static func count_for(connections: Array, part_id: String) -> int:
    var total := 0
    for connection in connections:
        if String(connection.get("a", "")) == part_id or String(connection.get("b", "")) == part_id:
            total += 1
    return total


static func summary(connections: Array) -> String:
    var total := 0.0
    for connection in connections:
        total += float(connection.get("strength_nm", 0.0))
    return "%d sambungan | %.0f Nm" % [connections.size(), total]


static func groups(parts: Array, connections: Array) -> Array:
    var ids: Array = []
    for part in parts:
        ids.append(String(part.get("id", "")))
    var graph := {}
    for id in ids:
        graph[id] = []
    for connection in connections:
        var a := String(connection.get("a", ""))
        var b := String(connection.get("b", ""))
        if graph.has(a) and graph.has(b):
            graph[a].append(b)
            graph[b].append(a)
    var seen := {}
    var result: Array = []
    for id in ids:
        if seen.has(id):
            continue
        var group: Array = []
        var stack: Array = [id]
        seen[id] = true
        while not stack.is_empty():
            var current = stack.pop_back()
            group.append(current)
            for next_id in graph.get(current, []):
                if not seen.has(next_id):
                    seen[next_id] = true
                    stack.append(next_id)
        result.append(group)
    return result


static func fully_connected(parts: Array, connections: Array) -> bool:
    if parts.size() <= 1:
        return true
    return groups(parts, connections).size() == 1


static func unconnected_parts(parts: Array, connections: Array) -> Array:
    var all_groups := groups(parts, connections)
    if all_groups.size() <= 1:
        return []
    var largest: Array = []
    for group in all_groups:
        if group.size() > largest.size():
            largest = group
    var missing: Array = []
    for group in all_groups:
        if group == largest:
            continue
        missing.append_array(group)
    return missing


static func validate(parts: Array, connections: Array) -> Dictionary:
    var all_groups := groups(parts, connections)
    return {
        "ok": all_groups.size() <= 1,
        "groups": all_groups.size(),
        "unconnected": unconnected_parts(parts, connections),
    }
