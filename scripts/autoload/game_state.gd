extends Node

## Persistent settings, progress and blueprint files.
## Save files carry a version number so future updates can migrate old designs.

const SAVE_VERSION := 1
const SAVE_PATH := "user://savegame.json"

var language := "id"
var settings := {
    "language": "id",
    "quality": "medium",
    "sim_depth": "full",
    "button_scale": 1.0,
    "button_positions": {},
    "auto_clutch": true,
    "camera_mode": 2,
    "tutorial_done": false,
}
var progress := {
    "money": 3500,
    "jobs_done": 0,
    "unlocked": [],
}
var selected_vehicle := "sedan_template"
var save_enabled := true
var blueprint: Dictionary = {}


func _ready() -> void:
    load_game()
    CareerSystem.ensure(progress)
    MaintenanceSystem.ensure(progress)


func t(key: String) -> String:
    var table: Dictionary = STRINGS.get(language, STRINGS["id"])
    return String(table.get(key, key))


func set_language(code: String) -> void:
    language = code if STRINGS.has(code) else "id"
    settings["language"] = language


func save_game(path: String = SAVE_PATH) -> bool:
    if not save_enabled and path == SAVE_PATH:
        return true
    var data := {
        "version": SAVE_VERSION,
        "settings": settings,
        "progress": progress,
        "selected_vehicle": selected_vehicle,
        "blueprint": blueprint,
    }
    var f := FileAccess.open(path, FileAccess.WRITE)
    if f == null:
        return false
    f.store_string(JSON.stringify(data, "  "))
    f.close()
    return true


func load_game(path: String = SAVE_PATH) -> bool:
    if not FileAccess.file_exists(path):
        return false
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        return false
    var parsed: Variant = JSON.parse_string(f.get_as_text())
    f.close()
    if not (parsed is Dictionary):
        return false
    var data: Dictionary = parsed
    settings = _migrate_settings(data.get("settings", {}))
    language = String(settings.get("language", "id"))
    progress = data.get("progress", progress)
    selected_vehicle = String(data.get("selected_vehicle", selected_vehicle))
    blueprint = data.get("blueprint", {})
    return true


func _migrate_settings(raw: Variant) -> Dictionary:
    var merged := settings.duplicate(true)
    if raw is Dictionary:
        for k in raw.keys():
            merged[k] = raw[k]
    if not STRINGS.has(String(merged.get("language", "id"))):
        merged["language"] = "id"
    return merged


func mark_tutorial_done() -> void:
    settings["tutorial_done"] = true
    save_game()


func save_blueprint(path: String, data: Dictionary) -> bool:
    var payload := {
        "version": SAVE_VERSION,
        "type": "blueprint",
        "data": data,
    }
    var f := FileAccess.open(path, FileAccess.WRITE)
    if f == null:
        return false
    f.store_string(JSON.stringify(payload, "  "))
    f.close()
    return true


func load_blueprint(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        return {}
    var parsed: Variant = JSON.parse_string(f.get_as_text())
    f.close()
    if not (parsed is Dictionary):
        return {}
    var payload: Dictionary = parsed
    if int(payload.get("version", 0)) > SAVE_VERSION:
        push_warning("Blueprint from a newer version: " + path)
    return payload.get("data", {})


const STRINGS := {
    "id": {
        "app_title": "Rakit Kendaraan",
        "menu_drive": "Kemudikan",
        "menu_career": "Karier",
        "menu_service": "Servis",
        "service_title": "Servis dan Perawatan",
        "service_oil": "Oli mesin",
        "service_brakes": "Kampas rem",
        "service_tires": "Ban",
        "service_body": "Bodi",
        "service_glass": "Kaca",
        "service_chassis": "Rangka",
        "service_leak": "Kebocoran",
        "service_engine": "Mesin",
        "service_electrical": "Kelistrikan",
        "condition": "Kondisi",
        "status_ok": "baik",
        "status_worn": "aus",
        "status_critical": "kritis",
        "repair": "Perbaiki",
        "service_all": "Servis semua",
        "next_service": "Ganti oli berikutnya",
        "oil_low": "Oli habis",
        "brake_worn": "Rem aus",
        "tire_worn": "Ban aus",
        "body_dent": "Bodi penyok",
        "glass_crack": "Kaca retak",
        "chassis_crack": "Rangka retak",
        "part_broken": "Part patah",
        "tire_flat": "Ban bocor",
        "fuel_leak": "Bocor bahan bakar",
        "engine_damage": "Mesin rusak",
        "engine_seized": "Mesin jebol",
        "short_circuit": "Korsleting",
        "engine_fire": "Mesin terbakar",
        "career_title": "Karier Bengkel",
        "money": "Uang",
        "garage_level": "Level bengkel",
        "reputation": "Reputasi",
        "target": "Target",
        "time_limit": "Batas waktu",
        "payout": "Upah",
        "job_available": "Tersedia",
        "job_active": "Sedang dikerjakan",
        "job_locked": "Terkunci",
        "job_busy": "Ada kontrak lain",
        "job_done": "Selesai",
        "accept": "Terima",
        "build_cost": "Biaya",
        "buy_and_test": "Beli & Uji",
        "not_enough_money": "Uang tidak cukup",
        "garage_build": "Rakit & beli",
        "cargo": "Muatan",
        "upgrade_garage": "Tingkatkan bengkel",
        "mission": "Kontrak",
        "mission_done": "Kontrak selesai!",
        "mission_failed": "Kontrak gagal: waktu habis",
        "seconds_left": "sisa",
        "level_required": "Butuh level bengkel",
        "menu_engine": "Lab Mesin",
        "menu_build": "Rakit",
        "menu_settings": "Pengaturan",
        "menu_quit": "Keluar",
        "back": "Kembali",
        "settings_title": "Pengaturan",
        "language": "Bahasa",
        "quality": "Kualitas grafis",
        "sim_depth": "Kedalaman simulasi",
        "button_scale": "Ukuran tombol",
        "auto_clutch": "Kopling otomatis",
        "quality_low": "Rendah",
        "quality_medium": "Sedang",
        "quality_high": "Tinggi",
        "sim_basic": "Dasar",
        "sim_full": "Penuh",
        "vehicle": "Kendaraan",
        "engine": "Mesin",
        "gear": "Gigi",
        "speed": "Kecepatan",
        "rpm": "RPM",
        "temp": "Suhu",
        "throttle": "Gas",
        "brake": "Rem",
        "handbrake": "Rem tangan",
        "clutch": "Kopling",
        "horn": "Klakson",
        "lights": "Lampu",
        "wiper": "Wiper",
        "camera": "Kamera",
        "reset": "Reset",
        "dyno": "Dyno",
        "peak_power": "Tenaga puncak",
        "peak_torque": "Torsi puncak",
        "top_speed": "Kecepatan maksimum",
        "accel": "0-100 km/j",
        "braking": "Rem 100-0",
        "warnings": "Peringatan",
        "no_warnings": "Tidak ada peringatan",
        "save": "Simpan",
        "load": "Muat",
        "export": "Ekspor",
        "import": "Impor",
        "undo": "Undo",
        "redo": "Redo",
        "measure": "Ukur",
        "snap": "Snap",
        "rotate": "Putar",
        "delete": "Hapus",
        "add_part": "Tambah part",
        "fabrication": "Fabrikasi",
        "stock_empty": "Stok bahan habis",
        "not_tested": "Belum teruji di HP asli",
        "valve_float": "Klep mengambang (valve float)",
        "collision": "Risiko klep menabrak piston",
        "overheat": "Mesin kepanasan",
        "knock": "Detonasi",
        "bore": "Diameter silinder (bore)",
        "stroke": "Langkah piston (stroke)",
        "cylinders": "Jumlah silinder",
        "cr": "Rasio kompresi",
        "cam": "Durasi cam",
        "lift": "Angkat klep",
        "runner": "Panjang intake",
        "redline": "Batas putaran",
        "radiator": "Kapasitas radiator",
        "piston_limit": "Batas putaran piston",
        "cycle": "Siklus mesin",
        "piston_material": "Material piston",
        "rod_material": "Material batang piston",
        "cam_profile": "Profil cam",
        "turbo_size": "Ukuran turbo",
        "valves": "Klep per silinder",
        "valve_dia": "Diameter klep",
        "port": "Aliran port head",
        "chamber": "Volume ruang bakar",
        "exhaust_d": "Diameter knalpot",
        "exhaust_l": "Panjang knalpot",
        "spring": "Kekakuan pegas klep",
  "spring_force": "Gaya pegas terpasang",
        "boost": "Tekanan turbo",
        "apply": "Terapkan",
        "template": "Template",
        "dyno_title": "Lab Mesin dan Dyno",
        "mass": "Berat",
        "power": "Tenaga",
        "torque": "Torsi",
        "stress": "Beban mekanis",
        "save_blueprint": "Simpan blueprint",
        "load_blueprint": "Muat blueprint",
        "saved": "Tersimpan",
        "loaded": "Termuat",
        "failed": "Gagal",
        "build_title": "Mode Rakit",
        "part_list": "Daftar part",
        "selected": "Terpilih",
        "properties": "Properti",
        "material": "Material",
        "profile": "Profil",
        "length_m": "Panjang (m)",
        "width_m": "Lebar (m)",
        "height_m": "Tinggi (m)",
        "thickness_mm": "Tebal (mm)",
        "chassis": "Rangka",
        "total_mass": "Berat total",
        "strength": "Kekuatan",
        "suspension": "Suspensi",
        "spring_rate": "Per",
        "damper": "Damper",
        "ride_height": "Jarak tanah",
        "test_drive": "Uji",
        "move": "Pindah",
        "fuel": "Bahan bakar",
        "range": "Jarak",
        "tire_pressure": "Ban",
        "inflate": "Ban +",
        "deflate": "Ban -",
        "refuel": "Isi",
        "low_range": "4L",
        "battery": "Aki",
        "fuse": "Sekring putus",
        "wire_hot": "Kabel listrik panas",
        "circuit_dim": "Lampu redup, kabel terlalu kecil",
        "circuit_dead": "Relay mati, sirkuit tidak menyala",
        "paint": "Cat",
        "wiring": "Kelistrikan",
        "wire_gauge": "Ukuran kabel",
        "wire_length": "Panjang kabel",
        "relay": "Relay",
        "circuit_lights": "Lampu",
        "circuit_wipers": "Wiper",
        "circuit_horn": "Klakson",
        "rim": "Pelek",
        "rim_default": "Pelek bawaan",
        "air_brake": "Rem angin",
        "air_low": "Tekanan rendah",
        "bolts": "Baut",
        "tighten": "Kencangkan",
        "spec": "Spesifikasi",
        "tighten_all": "Kencangkan semua",
        "bolt_loose": "Baut longgar",
        "bolt_over": "Baut terlalu kencang",
        "weld": "Las",
        "weld_method": "Metode",
        "weld_current": "Arus (A)",
        "weld_speed": "Kecepatan (mm/s)",
        "weld_position": "Posisi",
        "weld_flat": "Datar",
        "weld_horizontal": "Horizontal",
        "weld_vertical": "Vertikal",
        "weld_overhead": "Atas",
        "weld_quality": "Mutu las",
        "weld_good": "kuat",
        "weld_weak": "lemah",
        "weld_bad": "buruk",
        "weld_none": "Belum dilas",
        "no_part_selected": "Belum ada part terpilih",
        "grid": "Grid",
        "help": "Bantuan",
        "tutorial": "Tutorial",
        "start": "Mulai",
        "close": "Tutup"
    },
    "en": {
        "app_title": "Vehicle Builder",
        "menu_drive": "Drive",
        "menu_career": "Career",
        "menu_service": "Service",
        "service_title": "Service and Maintenance",
        "service_oil": "Engine oil",
        "service_brakes": "Brake pads",
        "service_tires": "Tires",
        "service_body": "Body",
        "service_glass": "Glass",
        "service_chassis": "Chassis",
        "service_leak": "Leaks",
        "service_engine": "Engine",
        "service_electrical": "Electrical",
        "condition": "Condition",
        "status_ok": "good",
        "status_worn": "worn",
        "status_critical": "critical",
        "repair": "Repair",
        "service_all": "Service all",
        "next_service": "Next oil change",
        "oil_low": "Oil low",
        "brake_worn": "Brakes worn",
        "tire_worn": "Tires worn",
        "body_dent": "Body dented",
        "glass_crack": "Glass cracked",
        "chassis_crack": "Chassis cracked",
        "part_broken": "Part broken",
        "tire_flat": "Tire punctured",
        "fuel_leak": "Fuel leak",
        "engine_damage": "Engine damaged",
        "engine_seized": "Engine seized",
        "short_circuit": "Short circuit",
        "engine_fire": "Engine fire",
        "career_title": "Garage Career",
        "money": "Money",
        "garage_level": "Garage level",
        "reputation": "Reputation",
        "target": "Target",
        "time_limit": "Time limit",
        "payout": "Payout",
        "job_available": "Available",
        "job_active": "In progress",
        "job_locked": "Locked",
        "job_busy": "Another contract active",
        "job_done": "Done",
        "accept": "Accept",
        "build_cost": "Cost",
        "buy_and_test": "Buy & Test",
        "not_enough_money": "Not enough money",
        "garage_build": "Build & buy",
        "cargo": "Cargo",
        "upgrade_garage": "Upgrade garage",
        "mission": "Contract",
        "mission_done": "Contract complete!",
        "mission_failed": "Contract failed: out of time",
        "seconds_left": "left",
        "level_required": "Garage level required",
        "menu_engine": "Engine Lab",
        "menu_build": "Build",
        "menu_settings": "Settings",
        "menu_quit": "Quit",
        "back": "Back",
        "settings_title": "Settings",
        "language": "Language",
        "quality": "Graphics quality",
        "sim_depth": "Simulation depth",
        "button_scale": "Button size",
        "auto_clutch": "Automatic clutch",
        "quality_low": "Low",
        "quality_medium": "Medium",
        "quality_high": "High",
        "sim_basic": "Basic",
        "sim_full": "Full",
        "vehicle": "Vehicle",
        "engine": "Engine",
        "gear": "Gear",
        "speed": "Speed",
        "rpm": "RPM",
        "temp": "Temp",
        "throttle": "Throttle",
        "brake": "Brake",
        "handbrake": "Handbrake",
        "clutch": "Clutch",
        "horn": "Horn",
        "lights": "Lights",
        "wiper": "Wiper",
        "camera": "Camera",
        "reset": "Reset",
        "dyno": "Dyno",
        "peak_power": "Peak power",
        "peak_torque": "Peak torque",
        "top_speed": "Top speed",
        "accel": "0-100 km/h",
        "braking": "Brake 100-0",
        "warnings": "Warnings",
        "no_warnings": "No warnings",
        "save": "Save",
        "load": "Load",
        "export": "Export",
        "import": "Import",
        "undo": "Undo",
        "redo": "Redo",
        "measure": "Measure",
        "snap": "Snap",
        "rotate": "Rotate",
        "delete": "Delete",
        "add_part": "Add part",
        "fabrication": "Fabrication",
        "stock_empty": "Material stock is empty",
        "not_tested": "Not tested on a real phone",
        "valve_float": "Valve float",
        "collision": "Valve can hit piston",
        "overheat": "Engine overheating",
        "knock": "Knock",
        "bore": "Bore",
        "stroke": "Stroke",
        "cylinders": "Cylinders",
        "cr": "Compression ratio",
        "cam": "Cam duration",
        "lift": "Valve lift",
        "runner": "Intake runner",
        "redline": "Rev limit",
        "radiator": "Radiator capacity",
        "piston_limit": "Piston speed limit",
        "cycle": "Engine cycle",
        "piston_material": "Piston material",
        "rod_material": "Connecting rod material",
        "cam_profile": "Cam profile",
        "turbo_size": "Turbo size",
        "valves": "Valves per cylinder",
        "valve_dia": "Valve diameter",
        "port": "Head port flow",
        "chamber": "Combustion chamber",
        "exhaust_d": "Exhaust diameter",
        "exhaust_l": "Exhaust length",
        "spring": "Valve spring rate",
  "spring_force": "Installed spring force",
        "boost": "Turbo boost",
        "apply": "Apply",
        "template": "Template",
        "dyno_title": "Engine Lab and Dyno",
        "mass": "Mass",
        "power": "Power",
        "torque": "Torque",
        "stress": "Mechanical load",
        "save_blueprint": "Save blueprint",
        "load_blueprint": "Load blueprint",
        "saved": "Saved",
        "loaded": "Loaded",
        "failed": "Failed",
        "build_title": "Build Mode",
        "part_list": "Part list",
        "selected": "Selected",
        "properties": "Properties",
        "material": "Material",
        "profile": "Profile",
        "length_m": "Length (m)",
        "width_m": "Width (m)",
        "height_m": "Height (m)",
        "thickness_mm": "Thickness (mm)",
        "chassis": "Chassis",
        "total_mass": "Total mass",
        "strength": "Strength",
        "suspension": "Suspension",
        "spring_rate": "Spring",
        "damper": "Damper",
        "ride_height": "Ride height",
        "test_drive": "Test drive",
        "move": "Move",
        "fuel": "Fuel",
        "range": "Range",
        "tire_pressure": "Tires",
        "inflate": "Tire +",
        "deflate": "Tire -",
        "refuel": "Refuel",
        "low_range": "4L",
        "battery": "Battery",
        "fuse": "Fuse blown",
        "wire_hot": "Wiring is hot",
        "circuit_dim": "Lights dim, wire too small",
        "circuit_dead": "Relay off, circuit is dead",
        "paint": "Paint",
        "wiring": "Electrical",
        "wire_gauge": "Wire gauge",
        "wire_length": "Wire length",
        "relay": "Relay",
        "circuit_lights": "Lights",
        "circuit_wipers": "Wipers",
        "circuit_horn": "Horn",
        "rim": "Rim",
        "rim_default": "Stock rim",
        "air_brake": "Air brake",
        "air_low": "Low pressure",
        "bolts": "Bolts",
        "tighten": "Tighten",
        "spec": "Spec",
        "tighten_all": "Tighten all",
        "bolt_loose": "Bolts loose",
        "bolt_over": "Bolts over-torqued",
        "weld": "Weld",
        "weld_method": "Method",
        "weld_current": "Current (A)",
        "weld_speed": "Speed (mm/s)",
        "weld_position": "Position",
        "weld_flat": "Flat",
        "weld_horizontal": "Horizontal",
        "weld_vertical": "Vertical",
        "weld_overhead": "Overhead",
        "weld_quality": "Weld quality",
        "weld_good": "strong",
        "weld_weak": "weak",
        "weld_bad": "bad",
        "weld_none": "Not welded",
        "no_part_selected": "No part selected",
        "grid": "Grid",
        "help": "Help",
        "tutorial": "Tutorial",
        "start": "Start",
        "close": "Close"
    }
}
