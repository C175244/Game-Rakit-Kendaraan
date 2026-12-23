extends Node

## Loads every part definition from res://data. All parts are data, not code.

var engines: Dictionary = {}
var vehicles: Dictionary = {}
var materials: Dictionary = {}
var catalog: Dictionary = {}
var suspensions: Dictionary = {}
var chassis_presets: Dictionary = {}
var load_errors: Array[String] = []


func _ready() -> void:
    reload()


func reload() -> void:
    engines.clear()
    vehicles.clear()
    materials.clear()
    catalog.clear()
    suspensions.clear()
    chassis_presets.clear()
    load_errors.clear()
    _load_dir("res://data/engines", engines)
    _load_dir("res://data/vehicles", vehicles)
    _load_map("res://data/parts/materials.json", "", materials)
    _load_map("res://data/parts/catalog.json", "catalog", catalog)
    _load_map("res://data/parts/suspension.json", "", suspensions)
    _load_map("res://data/parts/chassis.json", "", chassis_presets)


func _load_map(path: String, key: String, target: Dictionary) -> void:
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        load_errors.append("cannot open: " + path)
        return
    var parsed: Variant = JSON.parse_string(f.get_as_text())
    if not parsed is Dictionary:
        load_errors.append("bad json: " + path)
        return
    var source: Dictionary = parsed if key.is_empty() else parsed.get(key, {})
    for entry_key in source:
        if source[entry_key] is Dictionary:
            target[String(entry_key)] = source[entry_key]
        else:
            load_errors.append("bad entry %s in %s" % [entry_key, path])


func _load_dir(path: String, target: Dictionary) -> void:
    var dir := DirAccess.open(path)
    if dir == null:
        load_errors.append("missing directory: " + path)
        return
    dir.list_dir_begin()
    var file_name := dir.get_next()
    while file_name != "":
        if not dir.current_is_dir() and file_name.ends_with(".json"):
            var full := path.path_join(file_name)
            var f := FileAccess.open(full, FileAccess.READ)
            if f == null:
                load_errors.append("cannot open: " + full)
            else:
                var parsed: Variant = JSON.parse_string(f.get_as_text())
                if parsed is Dictionary and parsed.has("id"):
                    target[String(parsed["id"])] = parsed
                else:
                    load_errors.append("bad json: " + full)
        file_name = dir.get_next()
    dir.list_dir_end()


func engine_model(id: String) -> EngineModel:
    return EngineModel.new(engines.get(id, {}))


func vehicle(id: String) -> Dictionary:
    return vehicles.get(id, {})


func engine_ids() -> Array:
    var ids: Array = engines.keys()
    ids.sort()
    return ids


func vehicle_ids() -> Array:
    var ids: Array = vehicles.keys()
    ids.sort()
    return ids


func engine_name(id: String) -> String:
    return String(engines.get(id, {}).get("name", id))


func vehicle_name(id: String) -> String:
    return String(vehicles.get(id, {}).get("name", id))


func part_entry(type_id: String) -> Dictionary:
    return catalog.get(type_id, {})


func part_name(type_id: String) -> String:
    return String(part_entry(type_id).get("name", type_id))


func part_ids() -> Array:
    var ids: Array = catalog.keys()
    ids.sort()
    return ids


func material_ids() -> Array:
    var ids: Array = materials.keys()
    ids.sort()
    return ids


func material_name(id: String) -> String:
    return String(materials.get(id, {}).get("name", id))


func suspension_ids() -> Array:
    var ids: Array = suspensions.keys()
    ids.sort()
    return ids


func suspension_preset(id: String) -> Dictionary:
    return suspensions.get(id, suspensions.get("macpherson", {}))


func chassis_preset_ids() -> Array:
    var ids: Array = chassis_presets.keys()
    ids.sort()
    return ids


func chassis_preset(id: String) -> Dictionary:
    return chassis_presets.get(id, {})


func resolve_part(part: Dictionary) -> Dictionary:
    return PartPhysics.resolve(part, catalog, materials)


func blueprint_mass(blueprint: Dictionary) -> float:
    return PartPhysics.blueprint_mass(blueprint, catalog, materials)
