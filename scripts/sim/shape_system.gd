class_name ShapeSystem
extends RefCounted

const MODES := ["vertex", "extrude", "curve"]
const MODE_NAMES := {"vertex": "Vertex", "extrude": "Ekstrusi", "curve": "Lengkung"}
const MODE_NAMES_EN := {"vertex": "Vertex", "extrude": "Extrusion", "curve": "Curve"}


static func default_shape() -> Dictionary:
    return {
        "mode": "vertex",
        "vertices": box_vertices(0.7, 0.3, 0.5),
        "width_m": 0.7,
        "height_m": 0.3,
        "depth_m": 0.5,
        "taper": 0.8,
        "curve": 0.35,
        "segments": 12,
    }


static func box_vertices(width: float, height: float, depth: float) -> Array:
    var x := clampf(width, 0.05, 6.0) * 0.5
    var y := clampf(height, 0.02, 3.0) * 0.5
    var z := clampf(depth, 0.05, 6.0) * 0.5
    return [
        [-x, -y, -z], [x, -y, -z], [x, -y, z], [-x, -y, z],
        [-x, y, -z], [x, y, -z], [x, y, z], [-x, y, z],
    ]


static func normalize(shape: Dictionary) -> Dictionary:
    var result := default_shape()
    for key in result:
        if shape.has(key):
            result[key] = shape[key]
    var mode := String(result.get("mode", "vertex"))
    result["mode"] = mode if MODES.has(mode) else "vertex"
    result["width_m"] = clampf(float(result.get("width_m", 1.2)), 0.05, 6.0)
    result["height_m"] = clampf(float(result.get("height_m", 0.5)), 0.02, 3.0)
    result["depth_m"] = clampf(float(result.get("depth_m", 0.8)), 0.05, 6.0)
    result["taper"] = clampf(float(result.get("taper", 0.8)), 0.0, 1.5)
    result["curve"] = clampf(float(result.get("curve", 0.35)), 0.0, 1.0)
    result["segments"] = clampi(int(result.get("segments", 12)), 4, 32)
    var vertices: Array = result.get("vertices", [])
    if vertices.size() != 8:
        result["vertices"] = box_vertices(float(result["width_m"]),
            float(result["height_m"]), float(result["depth_m"]))
    else:
        var clean: Array = []
        for v in vertices:
            if not v is Array or v.size() < 3:
                clean.clear()
                break
            clean.append([clampf(float(v[0]), -3.0, 3.0),
                clampf(float(v[1]), -1.5, 1.5), clampf(float(v[2]), -3.0, 3.0)])
        if clean.size() == 8:
            result["vertices"] = clean
        else:
            result["vertices"] = box_vertices(float(result["width_m"]),
                float(result["height_m"]), float(result["depth_m"]))
    return result


static func resize(shape: Dictionary, key: String, value: float) -> Dictionary:
    var data := normalize(shape)
    if String(data["mode"]) != "vertex" or not (key in ["width_m", "height_m", "depth_m"]):
        data[key] = value
        return data
    var bounds := _bounds_of(data["vertices"])
    var size: Vector3 = bounds["size"]
    var center: Vector3 = bounds["center"]
    var target := Vector3(
        value if key == "width_m" else size.x,
        value if key == "height_m" else size.y,
        value if key == "depth_m" else size.z)
    var factor := Vector3(
        target.x / maxf(size.x, 0.001),
        target.y / maxf(size.y, 0.001),
        target.z / maxf(size.z, 0.001))
    var vertices: Array = []
    for v in data["vertices"]:
        vertices.append([
            (float(v[0]) - center.x) * factor.x,
            (float(v[1]) - center.y) * factor.y,
            (float(v[2]) - center.z) * factor.z,
        ])
    data["vertices"] = vertices
    data["width_m"] = target.x
    data["height_m"] = target.y
    data["depth_m"] = target.z
    return data


static func rebuild(shape: Dictionary) -> Dictionary:
    var data := normalize(shape)
    var mode := String(data["mode"])
    var w := float(data["width_m"])
    var h := float(data["height_m"])
    var d := float(data["depth_m"])
    if mode == "vertex":
        var bounds := _bounds_of(data.get("vertices", []))
        data["width_m"] = float(bounds["size"].x)
        data["height_m"] = float(bounds["size"].y)
        data["depth_m"] = float(bounds["size"].z)
    elif mode == "extrude":
        data["vertices"] = _extrude_vertices(w, h, d, float(data["taper"]))
    else:
        data["vertices"] = _curve_vertices(w, h, d, float(data["curve"]),
            int(data["segments"]))
    return data


static func _scale_vertices(vertices: Array, width: float, height: float,
        depth: float) -> Array:
    var bounds := _bounds_of(vertices)
    var old_size: Vector3 = bounds["size"]
    var scale := Vector3(
        width / maxf(old_size.x, 0.001),
        height / maxf(old_size.y, 0.001),
        depth / maxf(old_size.z, 0.001))
    var center: Vector3 = bounds["center"]
    var result: Array = []
    for v in vertices:
        result.append([
            (float(v[0]) - center.x) * scale.x,
            (float(v[1]) - center.y) * scale.y,
            (float(v[2]) - center.z) * scale.z,
        ])
    return result


static func _extrude_vertices(width: float, height: float, depth: float,
        taper: float) -> Array:
    var w := width * 0.5
    var top := w * taper
    var h := height * 0.5
    var d := depth * 0.5
    return [
        [-w, -h, -d], [w, -h, -d], [top, h, -d], [-top, h, -d],
        [-w, -h, d], [w, -h, d], [top, h, d], [-top, h, d],
    ]


static func _curve_vertices(width: float, height: float, depth: float,
        curve: float, segments: int) -> Array:
    var rx := width * 0.5
    var ry := height * 0.5
    var d := depth * 0.5
    if curve <= 0.01:
        return _extrude_vertices(width, height, depth, 1.0)
    var n := maxi(segments, 4)
    var ring: Array = []
    for i in n:
        var angle := TAU * float(i) / float(n)
        var squash := 1.0 - curve * 0.0
        ring.append(Vector2(cos(angle) * rx * squash, sin(angle) * ry * squash))
    # A curve of 1 is the full ellipse; lower values flatten the sides.
    var flat := 1.0 - curve
    var result: Array = []
    for side in [-1.0, 1.0]:
        for point in ring:
            result.append([float(point.x), float(point.y) * (1.0 - flat * 0.15), side * d])
    return result


static func _bounds_of(vertices: Array) -> Dictionary:
    var low := Vector3(INF, INF, INF)
    var high := Vector3(-INF, -INF, -INF)
    for v in vertices:
        if not v is Array or v.size() < 3:
            continue
        var p := Vector3(float(v[0]), float(v[1]), float(v[2]))
        low = low.min(p)
        high = high.max(p)
    if not low.is_finite() or not high.is_finite():
        return {"min": Vector3(-0.5, -0.25, -0.4), "max": Vector3(0.5, 0.25, 0.4),
            "size": Vector3.ONE, "center": Vector3.ZERO}
    return {"min": low, "max": high, "size": high - low, "center": (low + high) * 0.5}


static func size(shape: Dictionary) -> Vector3:
    return _bounds_of(normalize(shape)["vertices"])["size"]


static func volume(shape: Dictionary) -> float:
    var data := normalize(shape)
    var s: Vector3 = size(data)
    var fill := 0.62
    if String(data["mode"]) == "extrude":
        fill = 0.80
    elif String(data["mode"]) == "curve":
        fill = 0.70
    return maxf(0.0001, s.x * s.y * s.z * fill)


static func mass(shape: Dictionary, density: float) -> float:
    return volume(shape) * maxf(0.0, density)


static func mesh(shape: Dictionary) -> ArrayMesh:
    var data := rebuild(shape)
    var vertices: Array = data["vertices"]
    var faces := _faces(String(data["mode"]), vertices.size())
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for face in faces:
        if face.size() < 3:
            continue
        for i in range(1, face.size() - 1):
            for idx in [face[0], face[i], face[i + 1]]:
                var v: Array = vertices[idx]
                st.add_vertex(Vector3(float(v[0]), float(v[1]), float(v[2])))
    st.generate_normals()
    return st.commit()


static func _faces(mode: String, count: int) -> Array:
    if mode == "vertex":
        return [[0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4],
            [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
    var faces: Array = []
    if count == 8:
        faces = [[0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4],
            [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
        return faces
    var half := count / 2
    var cap: Array = []
    for i in range(half):
        cap.append(i)
    faces.append(cap)
    var back: Array = []
    for i in range(half):
        back.append(half + i)
    faces.append(back)
    for i in range(half):
        var next := (i + 1) % half
        faces.append([i, next, half + next, half + i])
    return faces


static func mode_name(mode: String) -> String:
    var table := MODE_NAMES if GameState.language == "id" else MODE_NAMES_EN
    return String(table.get(mode, mode))
