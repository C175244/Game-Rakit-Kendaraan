class_name DynoGraph
extends Control

## Draws power and torque against rpm.

var curve: Array = []
var max_rpm := 8000.0
var max_kw := 1.0
var max_nm := 1.0


func set_curve(points: Array) -> void:
    curve = points
    max_rpm = 1000.0
    max_kw = 1.0
    max_nm = 1.0
    for p in points:
        max_rpm = maxf(max_rpm, float(p["rpm"]))
        max_kw = maxf(max_kw, float(p["kw"]))
        max_nm = maxf(max_nm, float(p["nm"]))
    queue_redraw()


func _draw() -> void:
    var rect := Rect2(Vector2.ZERO, size)
    draw_rect(rect, Color(0.05, 0.07, 0.10))
    var margin := 46.0
    var plot := Rect2(margin, 18.0, size.x - margin - 18.0, size.y - margin - 24.0)
    draw_rect(plot, Color(0.08, 0.10, 0.14))

    var font := get_theme_default_font()
    for i in range(1, 5):
        var y := plot.position.y + plot.size.y * float(i) / 5.0
        draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), Color(0.2, 0.24, 0.3), 1.0)
    for i in range(1, 6):
        var x := plot.position.x + plot.size.x * float(i) / 6.0
        draw_line(Vector2(x, plot.position.y), Vector2(x, plot.end.y), Color(0.2, 0.24, 0.3), 1.0)

    draw_string(font, Vector2(6.0, plot.position.y + 10.0), "kW",
        HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color(0.55, 0.8, 1.0))
    draw_string(font, Vector2(plot.end.x - 30.0, plot.position.y + 10.0), "Nm",
        HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color(1.0, 0.72, 0.35))
    draw_string(font, Vector2(plot.position.x, plot.end.y + 18.0), "rpm",
        HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color(0.6, 0.65, 0.7))
    draw_string(font, Vector2(plot.end.x - 60.0, plot.end.y + 18.0), "%d" % int(max_rpm),
        HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color(0.6, 0.65, 0.7))

    if curve.size() < 2:
        return

    var power_points := PackedVector2Array()
    var torque_points := PackedVector2Array()
    for p in curve:
        var x := plot.position.x + plot.size.x * float(p["rpm"]) / max_rpm
        var y_kw := plot.end.y - plot.size.y * float(p["kw"]) / max_kw
        var y_nm := plot.end.y - plot.size.y * float(p["nm"]) / max_nm
        power_points.append(Vector2(x, y_kw))
        torque_points.append(Vector2(x, y_nm))
    draw_polyline(power_points, Color(0.4, 0.75, 1.0), 2.5, true)
    draw_polyline(torque_points, Color(1.0, 0.66, 0.25), 2.5, true)
