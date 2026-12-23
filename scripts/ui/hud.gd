class_name Hud
extends CanvasLayer

## Driving HUD: speed, rpm, gear, temperature, warnings.

var car: Car
var arena: Arena
var _speed: Label
var _rpm: Label
var _gear: Label
var _lights: Label
var _climate: Label
var _temp: Label
var _fuel: Label
var _tires: Label
var _battery: Label
var _air: Label
var _load: Label
var _power: Label
var _warnings: Label
var _lap: Label
var _mission: Label
var _info: Label
var _state: Dictionary = {}


func setup(p_car: Car, p_arena: Arena = null) -> void:
    car = p_car
    arena = p_arena
    if car != null:
        car.state_changed.connect(_on_state)


func _ready() -> void:
    layer = 10
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root)

    var panel := PanelContainer.new()
    panel.position = Vector2(18.0, 14.0)
    panel.size = Vector2(340.0, 240.0)
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.05, 0.06, 0.08, 0.72)
    style.corner_radius_top_left = 10
    style.corner_radius_top_right = 10
    style.corner_radius_bottom_left = 10
    style.corner_radius_bottom_right = 10
    style.content_margin_left = 14
    style.content_margin_right = 14
    style.content_margin_top = 10
    style.content_margin_bottom = 10
    panel.add_theme_stylebox_override("panel", style)
    root.add_child(panel)

    var box := VBoxContainer.new()
    panel.add_child(box)

    _speed = _label(box, "0 km/j", 30)
    _rpm = _label(box, "RPM 0", 17)
    _gear = _label(box, "Gigi N", 17)
    _lights = _label(box, "", 14)
    _lights.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35))
    _climate = _label(box, "", 14)
    _climate.add_theme_color_override("font_color", Color(0.72, 0.84, 0.96))
    _temp = _label(box, "Suhu 25 C", 17)
    _fuel = _label(box, "", 15)
    _tires = _label(box, "", 15)
    _battery = _label(box, "", 15)
    _air = _label(box, "", 15)
    _air.visible = false
    _load = _label(box, "", 15)
    _load.visible = false

    _power = _label(root, "", 16)
    _power.position = Vector2(20.0, 266.0)
    _power.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))

    _warnings = _label(root, "", 20)
    _warnings.position = Vector2(0.0, 18.0)
    _warnings.size = Vector2(1280.0, 30.0)
    _warnings.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _warnings.add_theme_color_override("font_color", Color(1.0, 0.72, 0.25))

    _lap = _label(root, "", 15)
    _lap.position = Vector2(780.0, 18.0)
    _lap.size = Vector2(480.0, 24.0)
    _lap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _lap.add_theme_color_override("font_color", Color(0.62, 0.92, 0.72))
    _lap.visible = false

    _mission = _label(root, "", 19)
    _mission.position = Vector2(0.0, 132.0)
    _mission.size = Vector2(1280.0, 28.0)
    _mission.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _mission.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42))
    _mission.visible = false

    _info = _label(root, "", 13)
    _info.anchor_left = 0.0
    _info.anchor_right = 1.0
    _info.anchor_top = 1.0
    _info.anchor_bottom = 1.0
    _info.offset_top = -30.0
    _info.offset_bottom = -6.0
    _info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _info.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))


func _update_lap() -> void:
    if arena == null or arena.lap_timer == null:
        _lap.visible = false
        return
    _lap.visible = true
    var status := arena.lap_status()
    var text := "%s %d | %s" % [GameState.t("lap"), int(status.get("lap", 1)),
        LapTimer.format_time(float(status.get("time_s", 0.0)))]
    if float(status.get("best_s", 0.0)) > 0.0:
        text += " | Best %s" % LapTimer.format_time(float(status["best_s"]))
    _lap.text = text


func _update_mission() -> void:
    if arena == null or arena.mission_job.is_empty():
        _mission.visible = false
        return
    _mission.visible = true
    if arena.mission_done:
        _mission.text = arena.mission_message
        return
    var target := float(arena.mission_job.get("target_km", 0.0))
    var limit := float(arena.mission_job.get("time_s", 0.0))
    var remain := maxf(0.0, limit - arena.mission_time_s)
    _mission.text = "%s: %s | %.2f / %.1f km | %s %.0f s" % [
        GameState.t("mission"), CareerSystem.job_title(arena.mission_job),
        arena.mission_distance_m / 1000.0, target,
        GameState.t("seconds_left"), remain]


func _label(parent: Node, text: String, font_size: int) -> Label:
    var label := Label.new()
    label.text = text
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
    parent.add_child(label)
    return label


func _on_state(state: Dictionary) -> void:
    _state = state


func _process(_dt: float) -> void:
    _update_lap()
    _update_mission()
    if _state.is_empty():
        return
    var lang := GameState.language
    var speed_unit := "km/j" if lang == "id" else "km/h"
    _speed.text = "%.0f %s" % [_state.get("speed_kmh", 0.0), speed_unit]
    _rpm.text = "RPM %.0f" % _state.get("rpm", 0.0)
    _gear.text = "%s %s" % [GameState.t("gear"), _state.get("gear", "N")]
    var light_tags: Array[String] = []
    if bool(_state.get("lights", false)):
        light_tags.append(GameState.t("lights"))
    if bool(_state.get("hazards", false)):
        light_tags.append(GameState.t("hazards"))
    elif bool(_state.get("signal_left", false)):
        light_tags.append(GameState.t("signal_left"))
    elif bool(_state.get("signal_right", false)):
        light_tags.append(GameState.t("signal_right"))
    _lights.text = " | ".join(light_tags)
    _climate.text = "%s | %.0f C | %.0f m" % [
        WeatherSystem.name(String(_state.get("weather", "clear"))),
        float(_state.get("ambient_c", 25.0)), float(_state.get("altitude_m", 0.0))]
    _temp.text = "%s %.0f C" % [GameState.t("temp"), _state.get("coolant_c", 25.0)]
    _power.text = "%s %.0f kW  %s %.0f Nm" % [
        GameState.t("power"), _state.get("power_kw", 0.0),
        GameState.t("torque"), _state.get("torque_nm", 0.0)]
    if bool(_state.get("electric", false)):
        _fuel.text = "%s %.0f%% | %s %.0f C | %s %.0f C" % [
            GameState.t("traction_battery"), float(_state.get("ev_soc", 0.0)),
            GameState.t("battery_temp"), float(_state.get("ev_temp_c", 25.0)),
            GameState.t("cabin"), float(_state.get("cabin_c", 25.0))]
    elif bool(_state.get("hybrid", false)):
        _fuel.text = "%s %.0f%% (%.1f L) | %s %.0f%% | %s %.0f km" % [
            GameState.t("fuel"), float(_state.get("fuel_fraction", 0.0)) * 100.0,
            float(_state.get("fuel_l", 0.0)), GameState.t("traction_battery"),
            float(_state.get("ev_soc", 0.0)), GameState.t("range"),
            float(_state.get("range_km", 0.0))]
    else:
        _fuel.text = "%s %.0f%% (%.1f L) | %s %.0f km" % [
            GameState.t("fuel"), float(_state.get("fuel_fraction", 0.0)) * 100.0,
            float(_state.get("fuel_l", 0.0)), GameState.t("range"),
            float(_state.get("range_km", 0.0))]
    var low_text := " | %s 4L" % GameState.t("low_range") if bool(_state.get("low_range", false)) else ""
    _tires.text = "%s %.0f kPa | %s %.0f%%%s" % [
        GameState.t("tire_pressure"), float(_state.get("tire_pressure_kpa", 0.0)),
        GameState.t("clutch"), float(_state.get("clutch_wear", 0.0)) * 100.0, low_text]
    _air.visible = bool(_state.get("has_air_brakes", false))
    if _air.visible:
        _air.text = "%s %.1f bar%s" % [
            GameState.t("air_brake"), float(_state.get("air_bar", 0.0)),
            "  " + GameState.t("air_low") if bool(_state.get("air_warning", false)) else ""]
    _load.visible = float(_state.get("load_kg", 0.0)) > 0.0
    if _load.visible:
        _load.text = "%s %.0f kg" % [GameState.t("cargo"), float(_state["load_kg"])]
    _battery.text = "%s %.0f%% %.1f V | %s %s" % [
        GameState.t("battery"), float(_state.get("battery_pct", 0.0)),
        float(_state.get("volts", 0.0)), GameState.t("engine"),
        "ON" if bool(_state.get("engine_running", true)) else "OFF"]
    var warnings: Array = _state.get("warnings", [])
    var parts: Array[String] = []
    for w in warnings:
        parts.append(GameState.t(String(w)))
    _warnings.text = " | ".join(parts)
    _info.text = "%s | %s | %s: %s" % [
        GameState.t("camera"), ["1st", "3rd", "drone"][int(_state.get("camera", 1))],
        GameState.t("engine"), _state.get("engine_name", "")]
    if DisplayServer.get_name() != "headless":
        _info.text += "  |  FPS %d" % Engine.get_frames_per_second()
