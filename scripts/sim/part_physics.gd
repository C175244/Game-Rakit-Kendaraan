class_name PartPhysics
extends RefCounted

## Geometry, mass, strength and centre-of-mass maths for assembled parts.
## Pure functions so the build mode and the tests share the same numbers.

const DEFAULT_MATERIAL := "steel_mild"
const MAX_DIM_M := 10.0
const MAX_PARTS := 4000

const PROFILE_KINDS := ["tube_round", "tube_square", "plate", "box", "shell"]


static func _finite(value: float, fallback: float) -> float:
    return value if is_finite(value) else fallback


static func dims_of(part: Dictionary) -> Vector3:
    var raw: Array = part.get("dims", [1.0, 0.2, 0.2])
    var length := clampf(_finite(float(raw[0]) if raw.size() > 0 else 1.0, 1.0), 0.01, MAX_DIM_M)
    var width := clampf(_finite(float(raw[1]) if raw.size() > 1 else 0.2, 0.2), 0.01, MAX_DIM_M)
    var height := clampf(_finite(float(raw[2]) if raw.size() > 2 else 0.2, 0.2), 0.01, MAX_DIM_M)
    return Vector3(length, width, height)


static func thickness_of(part: Dictionary, dims: Vector3) -> float:
    var thickness := clampf(_finite(float(part.get("thickness_m", 0.002)), 0.002), 0.0, 0.2)
    return minf(thickness, minf(dims.y, dims.z) * 0.49)


static func volume_m3(kind: String, dims: Vector3, thickness: float) -> float:
    var length := dims.x
    var width := dims.y
    var height := dims.z
    match kind:
        "tube_round":
            var inner := maxf(0.0, width - 2.0 * thickness)
            return PI * 0.25 * (width * width - inner * inner) * length
        "tube_square":
            var inner_w := maxf(0.0, width - 2.0 * thickness)
            var inner_h := maxf(0.0, height - 2.0 * thickness)
            return maxf(0.0, width * height - inner_w * inner_h) * length
        "plate":
            return length * width * maxf(thickness, 0.0005)
        "shell":
            return 2.0 * (length * width + length * height + width * height) * maxf(thickness, 0.0005)
        _:
            return length * width * height


static func section_modulus_m3(kind: String, dims: Vector3, thickness: float) -> float:
    var width := dims.y
    var height := dims.z
    match kind:
        "tube_round":
            var inner := maxf(0.0, width - 2.0 * thickness)
            return PI * (pow(width, 4.0) - pow(inner, 4.0)) / (64.0 * maxf(width * 0.5, 0.001))
        "tube_square":
            var inner_w := maxf(0.0, width - 2.0 * thickness)
            var inner_h := maxf(0.0, height - 2.0 * thickness)
            return maxf(0.0, width * height * height - inner_w * inner_h * inner_h) / (6.0 * maxf(height, 0.001))
        "plate":
            return width * pow(maxf(thickness, 0.0005), 2.0) / 6.0
        _:
            return width * height * height / 6.0


static func material_of(materials: Dictionary, id: String) -> Dictionary:
    if materials.has(id):
        return materials[id]
    return materials.get(DEFAULT_MATERIAL, {"density_kg_m3": 7850.0, "yield_mpa": 250.0, "cost_per_kg": 2.0})


static func resolve(part: Dictionary, catalog: Dictionary, materials: Dictionary) -> Dictionary:
    var type_id := String(part.get("type", "body_panel"))
    var entry: Dictionary = catalog.get(type_id, {})
    var profile := String(part.get("profile", entry.get("profile", "box")))
    if not PROFILE_KINDS.has(profile):
        profile = "box"
    var material_id := String(part.get("material", entry.get("material", DEFAULT_MATERIAL)))
    var material := material_of(materials, material_id)
    var dims := dims_of(part)
    var thickness := thickness_of(part, dims)
    var density := maxf(0.0, _finite(float(material.get("density_kg_m3", 7850.0)), 7850.0))
    var yield_mpa := maxf(0.0, _finite(float(material.get("yield_mpa", 250.0)), 250.0))
    var cost_per_kg := maxf(0.0, _finite(float(material.get("cost_per_kg", 2.0)), 2.0))
    var mass := volume_m3(profile, dims, thickness) * density
    var strength := section_modulus_m3(profile, dims, thickness) * yield_mpa * 1.0e6
    var resolved_size := Vector3(dims.y, dims.z, dims.x)
    if part.has("shape") and not Dictionary(part.get("shape", {})).is_empty():
        var shape := ShapeSystem.normalize(part["shape"])
        resolved_size = ShapeSystem.size(shape)
        mass = ShapeSystem.mass(shape, density)
        strength = resolved_size.x * resolved_size.y * resolved_size.z \
            * yield_mpa * 1.0e6 * 0.08
    return {
        "mass_kg": mass if is_finite(mass) else 0.0,
        "strength_nm": strength if is_finite(strength) else 0.0,
        "cost": (mass if is_finite(mass) else 0.0) * cost_per_kg,
        "size": resolved_size,
        "material_id": material_id,
        "profile": profile,
        "color": String(entry.get("color", "#8a8f96")),
        "name": String(entry.get("name", type_id)),
    }


static func part_center(part: Dictionary, resolved: Dictionary) -> Array:
    var pos: Array = part.get("pos", [0.0, 0.0, 0.0])
    var x := _finite(float(pos[0]) if pos.size() > 0 else 0.0, 0.0)
    var y := _finite(float(pos[1]) if pos.size() > 1 else 0.0, 0.0)
    var z := _finite(float(pos[2]) if pos.size() > 2 else 0.0, 0.0)
    var size: Vector3 = resolved.get("size", Vector3.ONE)
    return [x, y + size.y * 0.5, z]


static func center_of_mass(entries: Array) -> Dictionary:
    var total := 0.0
    var weighted := Vector3.ZERO
    for entry in entries:
        var mass := _finite(float(entry.get("mass_kg", 0.0)), 0.0)
        if mass <= 0.0:
            continue
        var pos: Array = entry.get("pos", [0.0, 0.0, 0.0])
        var point := Vector3(
            _finite(float(pos[0]) if pos.size() > 0 else 0.0, 0.0),
            _finite(float(pos[1]) if pos.size() > 1 else 0.0, 0.0),
            _finite(float(pos[2]) if pos.size() > 2 else 0.0, 0.0))
        total += mass
        weighted += point * mass
    if total <= 0.0:
        return {"mass_kg": 0.0, "com": [0.0, 0.0, 0.0]}
    var com := weighted / total
    return {"mass_kg": total, "com": [com.x, com.y, com.z]}


static func total_mass(entries: Array) -> float:
    var total := 0.0
    for entry in entries:
        total += maxf(0.0, _finite(float(entry.get("mass_kg", 0.0)), 0.0))
    return total


const BOLT_TORQUE_NM := {"M6": 10.0, "M8": 25.0, "M10": 50.0, "M12": 90.0}


static func bolt_torque_nm(size: String, grade: String) -> float:
    var base := float(BOLT_TORQUE_NM.get(size, 25.0))
    return base * (1.4 if grade == "10.9" else 1.0)


static func bolt_spec(entry: Dictionary) -> Dictionary:
    var bolts: Dictionary = entry.get("bolts", {})
    var size := String(bolts.get("size", "M8"))
    var grade := String(bolts.get("grade", "8.8"))
    return {
        "count": maxi(int(bolts.get("count", 2)), 1),
        "size": size,
        "grade": grade,
        "torque_nm": bolt_torque_nm(size, grade),
    }


static func torque_status(torque_nm: float, spec_nm: float) -> String:
    if spec_nm <= 0.0:
        return "spec"
    var ratio := torque_nm / spec_nm
    if ratio < 0.6:
        return "loose"
    if ratio > 1.2:
        return "over"
    return "spec"


static func weld_quality(method: String, current_a: float, speed_mm_s: float,
        position: String, thickness_mm: float) -> float:
    var ideal_current := 60.0 + maxf(thickness_mm, 0.5) * 40.0
    var window := 0.8
    if method == "tig":
        window = 0.7
        ideal_current *= 0.85
    elif method == "arc":
        window = 0.9
        ideal_current *= 1.1
    var current_score := clampf(1.0 - absf(current_a - ideal_current) / (ideal_current * window), 0.0, 1.0)
    var speed_score := clampf(1.0 - absf(speed_mm_s - 4.0) / 12.0, 0.0, 1.0)
    var position_score := {"flat": 1.0, "horizontal": 0.9, "vertical": 0.75, "overhead": 0.55}.get(position, 0.8)
    var quality := current_score * (0.55 + speed_score * 0.25 + float(position_score) * 0.2)
    if current_a > ideal_current * 1.5 and thickness_mm < 2.0:
        quality *= 0.4
    return clampf(quality, 0.0, 1.0)


static func weld_status(quality: float) -> String:
    if quality < 0.4:
        return "bad"
    if quality < 0.7:
        return "weak"
    return "good"


static func anti_roll_stiffness(arb_n_m_deg: float) -> float:
    return clampf(maxf(arb_n_m_deg, 0.0) * 0.6, 0.0, 40.0)


static func suspension_stiffness(spring_rate_n_mm: float) -> float:
    return clampf(_finite(spring_rate_n_mm, 35.0), 5.0, 120.0) * 0.91


static func suspension_damping(damper_ns_mm: float) -> float:
    return clampf(_finite(damper_ns_mm, 100.0), 20.0, 300.0) * 0.024


static func blueprint_mass(blueprint: Dictionary, catalog: Dictionary, materials: Dictionary) -> float:
    var parts: Array = blueprint.get("parts", [])
    var total := 0.0
    var count := mini(parts.size(), MAX_PARTS)
    for i in range(count):
        var resolved := resolve(parts[i], catalog, materials)
        total += float(resolved["mass_kg"])
    return total


static func blueprint_com(blueprint: Dictionary, catalog: Dictionary, materials: Dictionary,
        base_entries: Array) -> Dictionary:
    var entries: Array = base_entries.duplicate(true)
    var parts: Array = blueprint.get("parts", [])
    var count := mini(parts.size(), MAX_PARTS)
    for i in range(count):
        var resolved := resolve(parts[i], catalog, materials)
        entries.append({"mass_kg": resolved["mass_kg"], "pos": part_center(parts[i], resolved)})
    return center_of_mass(entries)
