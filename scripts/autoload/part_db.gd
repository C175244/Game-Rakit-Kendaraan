extends Node

## Loads every part definition from res://data. All parts are data, not code.

var engines: Dictionary = {}
var vehicles: Dictionary = {}
var load_errors: Array[String] = []


func _ready() -> void:
    reload()


func reload() -> void:
    engines.clear()
    vehicles.clear()
    load_errors.clear()
    _load_dir("res://data/engines", engines)
    _load_dir("res://data/vehicles", vehicles)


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
