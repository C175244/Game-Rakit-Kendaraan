class_name PerfGraph
extends Control

var title := ""
var x_label := ""
var y_label := ""
var x_max := 1.0
var y_max := 1.0
var series: Array = []


func set_data(p_title: String, p_x_label: String, p_y_label: String,
        p_x_max: float, p_y_max: float, p_series: Array) -> void:
    title = p_title
    x_label = p_x_label
    y_label = p_y_label
    x_max = maxf(1.0, p_x_max)
    y_max = maxf(1.0, p_y_max)
    series = p_series
    queue_redraw()


func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.07, 0.10))
    var margin := 46.0
    var plot := Rect2(margin, 26.0, size.x - margin - 16.0, size.y - margin - 20.0)
    draw_rect(plot, Color(0.08, 0.10, 0.14))
    var font := get_theme_default_font()
    draw_string(font, Vector2(8.0, 17.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14,
        Color(0.92, 0.88, 0.72))
    draw_string(font, Vector2(6.0, plot.position.y + 11.0), y_label,
        HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color(0.62, 0.78, 0.9))
    draw_string(font, Vector2(plot.position.x, plot.end.y + 16.0), x_label,
        HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color(0.62, 0.68, 0.74))
    for i in range(1, 5):
        var y := plot.position.y + plot.size.y * float(i) / 5.0
        draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y),
            Color(0.20, 0.24, 0.30), 1.0)
    for i in range(1, 5):
        var x := plot.position.x + plot.size.x * float(i) / 5.0
        draw_line(Vector2(x, plot.position.y), Vector2(x, plot.end.y),
            Color(0.20, 0.24, 0.30), 1.0)
    var legend_x := plot.end.x - 150.0
    for entry in series:
        var points := PackedVector2Array()
        for point in entry.get("points", []):
            var x := plot.position.x + plot.size.x * clampf(float(point.x) / x_max, 0.0, 1.0)
            var y := plot.end.y - plot.size.y * clampf(float(point.y) / y_max, 0.0, 1.0)
            points.append(Vector2(x, y))
        if points.size() >= 2:
            draw_polyline(points, entry.get("color", Color.WHITE), 2.5, true)
        draw_string(font, Vector2(legend_x, plot.position.y + 14.0 + series.find(entry) * 15.0),
            String(entry.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11,
            entry.get("color", Color.WHITE))
