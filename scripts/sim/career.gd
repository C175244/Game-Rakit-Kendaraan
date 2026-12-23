class_name CareerSystem
extends RefCounted

## Career jobs, money, reputation and garage level. Progress lives in
## GameState.progress so it is saved with the normal save file.

const JOBS_PATH := "res://data/career/jobs.json"

static var _jobs: Array = []


static func load_jobs(path: String = JOBS_PATH) -> Array:
    if not FileAccess.file_exists(path):
        return []
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        return []
    var parsed: Variant = JSON.parse_string(f.get_as_text())
    f.close()
    if parsed is Dictionary:
        return parsed.get("jobs", [])
    if parsed is Array:
        return parsed
    return []


static func jobs() -> Array:
    if _jobs.is_empty():
        _jobs = load_jobs()
    return _jobs


static func job(id: String) -> Dictionary:
    for entry in jobs():
        if String(entry.get("id", "")) == id:
            return entry
    return {}


static func job_title(entry: Dictionary) -> String:
    if GameState.language == "en" and entry.has("title_en"):
        return String(entry["title_en"])
    return String(entry.get("title", entry.get("id", "")))


static func job_desc(entry: Dictionary) -> String:
    if GameState.language == "en" and entry.has("desc_en"):
        return String(entry["desc_en"])
    return String(entry.get("desc", ""))


static func ensure(progress: Dictionary) -> Dictionary:
    if not progress.has("money"):
        progress["money"] = 3500
    if not progress.has("jobs_done"):
        progress["jobs_done"] = 0
    if not progress.has("unlocked"):
        progress["unlocked"] = []
    if not progress.has("garage_level"):
        progress["garage_level"] = 1
    if not progress.has("rep"):
        progress["rep"] = 0
    if not progress.has("completed"):
        progress["completed"] = []
        progress["money"] = maxi(int(progress.get("money", 0)), 3500)
    if not progress.has("active"):
        progress["active"] = {}
    return progress


static func active_id(progress: Dictionary) -> String:
    ensure(progress)
    return String(progress["active"].get("id", ""))


static func active_job(progress: Dictionary) -> Dictionary:
    return job(active_id(progress))


static func job_state(progress: Dictionary, entry: Dictionary) -> String:
    ensure(progress)
    var id := String(entry.get("id", ""))
    if Array(progress["completed"]).has(id):
        return "done"
    var active := active_id(progress)
    if active == id:
        return "active"
    if active != "":
        return "busy"
    if int(progress["garage_level"]) < int(entry.get("level", 1)):
        return "locked"
    return "available"


static func can_accept(progress: Dictionary, entry: Dictionary) -> bool:
    return job_state(progress, entry) == "available"


static func accept(progress: Dictionary, id: String) -> bool:
    var entry := job(id)
    if entry.is_empty() or not can_accept(progress, entry):
        return false
    progress["active"] = {"id": id, "distance_m": 0.0, "time_s": 0.0}
    return true


static func payout(progress: Dictionary, entry: Dictionary) -> int:
    ensure(progress)
    var base := float(entry.get("payout", 0.0))
    var level := int(progress["garage_level"])
    return int(round(base * (1.0 + 0.10 * float(level - 1))))


static func complete_active(progress: Dictionary) -> Dictionary:
    ensure(progress)
    var entry := active_job(progress)
    if entry.is_empty():
        return {}
    var reward := payout(progress, entry)
    progress["money"] = int(progress["money"]) + reward
    progress["jobs_done"] = int(progress["jobs_done"]) + 1
    progress["rep"] = int(progress["rep"]) + int(entry.get("rep", 1))
    progress["completed"].append(String(entry["id"]))
    progress["active"] = {}
    return {"job": entry, "payout": reward}


static func fail_active(progress: Dictionary) -> Dictionary:
    ensure(progress)
    var entry := active_job(progress)
    progress["active"] = {}
    return entry


static func upgrade_cost(progress: Dictionary) -> int:
    ensure(progress)
    return 2500 * int(progress["garage_level"])


static func upgrade_garage(progress: Dictionary) -> bool:
    ensure(progress)
    var cost := upgrade_cost(progress)
    if int(progress["money"]) < cost:
        return false
    progress["money"] = int(progress["money"]) - cost
    progress["garage_level"] = int(progress["garage_level"]) + 1
    return true
