class_name RoundedBoxMesh
extends RefCounted

## Builds a box with softened edges so vehicles do not look like plain cubes.


static func make(size: Vector3, roundness: float = 0.12,
        divisions: int = 4) -> ArrayMesh:
    var n := maxi(2, divisions)
    var c := clampf(roundness, 0.0, 0.45)
    var verts: Array[Vector3] = []
    var norms: Array[Vector3] = []
    var indices: Array[int] = []
    var faces := [
        {"axis": 0, "sign": 1.0, "normal": Vector3(1.0, 0.0, 0.0)},
        {"axis": 0, "sign": -1.0, "normal": Vector3(-1.0, 0.0, 0.0)},
        {"axis": 1, "sign": 1.0, "normal": Vector3(0.0, 1.0, 0.0)},
        {"axis": 1, "sign": -1.0, "normal": Vector3(0.0, -1.0, 0.0)},
        {"axis": 2, "sign": 1.0, "normal": Vector3(0.0, 0.0, 1.0)},
        {"axis": 2, "sign": -1.0, "normal": Vector3(0.0, 0.0, -1.0)},
    ]
    for face in faces:
        var base := verts.size()
        var axis := int(face["axis"])
        var sign := float(face["sign"])
        for i in range(n + 1):
            for j in range(n + 1):
                var u := -1.0 + 2.0 * float(i) / float(n)
                var v := -1.0 + 2.0 * float(j) / float(n)
                var cube := Vector3.ZERO
                cube[axis] = sign
                cube[(axis + 1) % 3] = u
                cube[(axis + 2) % 3] = v
                var sphere := cube.normalized()
                var point := cube.lerp(sphere, c)
                var normal := (cube * (1.0 - c) + sphere * c).normalized()
                verts.append(Vector3(point.x * size.x, point.y * size.y,
                    point.z * size.z) * 0.5)
                norms.append(normal)
        for i in range(n):
            for j in range(n):
                var a := base + i * (n + 1) + j
                var b := a + 1
                var d := base + (i + 1) * (n + 1) + j
                var e := d + 1
                _tri(verts, norms, indices, a, b, e, face["normal"])
                _tri(verts, norms, indices, a, e, d, face["normal"])
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for idx in indices:
        st.set_normal(norms[idx])
        st.add_vertex(verts[idx])
    st.generate_tangents()
    return st.commit()


static func _tri(verts: Array[Vector3], norms: Array[Vector3], indices: Array[int],
        ia: int, ib: int, ic: int, outward: Vector3) -> void:
    var side := (verts[ib] - verts[ia]).cross(verts[ic] - verts[ia])
    if side.dot(outward) < 0.0:
        var swap := ib
        ib = ic
        ic = swap
    indices.append(ia)
    indices.append(ib)
    indices.append(ic)
