class_name DeviceInfo
extends RefCounted

## Read-only device and rendering diagnostics for phone testing.

static func snapshot() -> Dictionary:
    var size := DisplayServer.screen_get_size()
    return {
        "os": OS.get_name(),
        "model": OS.get_model_name(),
        "cpu": OS.get_processor_name(),
        "cores": OS.get_processor_count(),
        "godot": Engine.get_version_info().get("string", ""),
        "renderer": RenderingServer.get_video_adapter_name(),
        "vendor": RenderingServer.get_video_adapter_vendor(),
        "screen": "%dx%d" % [size.x, size.y],
        "fps": int(Performance.get_monitor(Performance.TIME_FPS)),
        "physics_hz": Engine.physics_ticks_per_second,
        "static_mb": snappedf(
            Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
    }


static func summary() -> String:
    var d := snapshot()
    return "%s %s | %s | %d core | %s | FPS %d | %d MB" % [
        String(d["os"]), String(d["model"]), String(d["cpu"]), int(d["cores"]),
        String(d["screen"]), int(d["fps"]), int(float(d["static_mb"]))]
