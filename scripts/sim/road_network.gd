class_name RoadNetwork
extends RefCounted

const HALF_WIDTH := 7.0
const ROAD_LENGTH := 260.0
const LANE_OFFSET := 3.5

const ROADS := [
    {"id": "main", "axis": "z", "center": Vector2(0.0, 0.0),
        "half_width": HALF_WIDTH, "length": ROAD_LENGTH},
    {"id": "cross", "axis": "x", "center": Vector2(0.0, 0.0),
        "half_width": HALF_WIDTH, "length": ROAD_LENGTH},
]


static func roads() -> Array:
    return ROADS.duplicate(true)


static func point_on_road(point: Vector2, margin: float = 0.0) -> bool:
    for road in ROADS:
        var center: Vector2 = road["center"]
        var half := float(road["half_width"]) + margin
        if String(road["axis"]) == "z":
            if absf(point.x - center.x) <= half and absf(point.y - center.y) <= float(road["length"]) * 0.5:
                return true
        else:
            if absf(point.y - center.y) <= half and absf(point.x - center.x) <= float(road["length"]) * 0.5:
                return true
    return false


static func traffic_spawns() -> Array:
    var result: Array = []
    for road in ROADS:
        var axis := String(road["axis"])
        for lane_index in [-1, 1]:
            var offset := float(lane_index) * LANE_OFFSET
            for i in range(4):
                var start := -110.0 + float(i) * 70.0 + (18.0 if lane_index > 0 else 0.0)
                result.append({
                    "axis": axis, "offset": offset, "direction": lane_index,
                    "start": start, "speed": 9.0 + float(i % 3) * 2.5,
                    "color": Color(0.35 + 0.1 * i, 0.45, 0.7 - 0.08 * i),
                })
    return result
