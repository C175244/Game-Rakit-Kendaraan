class_name TutorialOverlay
extends Control

## First-run tutorial shown over the driving screen.

signal finished

var pause_game := true
var step_index := 0

var _steps: Array = []
var _counter: Label
var _title: Label
var _body: Label
var _next: Button
var _paused_here := false


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _steps = _step_data()
    _build()
    _show_step()
    if pause_game and not get_tree().paused:
        get_tree().paused = true
        _paused_here = true


func step_count() -> int:
    return _steps.size()


func next_step() -> void:
    if step_index >= _steps.size() - 1:
        finish()
        return
    step_index += 1
    _show_step()


func finish() -> void:
    visible = false
    if _paused_here:
        get_tree().paused = false
        _paused_here = false
    finished.emit()
    queue_free.call_deferred()


func _exit_tree() -> void:
    if _paused_here:
        get_tree().paused = false
        _paused_here = false


func _step_data() -> Array:
    if GameState.language == "en":
        return [
            {"title": "Driving", "body": "Use W/A/S/D or the on-screen pedals to drive. E and Q shift up and down, I starts the engine, C changes the camera, Z undoes your last position and R resets a stuck car."},
            {"title": "Building", "body": "Open Build to place parts. Tighten bolts to the right torque and weld at a matching current and speed. Test drive before saving."},
            {"title": "Service", "body": "Oil, brakes and tires wear out. The Service screen shows condition, price and what needs work. Service all repairs everything you can afford."},
            {"title": "Damage", "body": "Hard crashes dent the body, puncture tires, short the electrics and can start a fire. Overheating destroys the engine. Repair before racing again."},
        ]
    return [
        {"title": "Mengemudi", "body": "Pakai W/A/S/D atau pedal di layar untuk gas, rem, kiri, dan kanan. E/Q naik-turun gigi, I menyalakan mesin, C ganti kamera, Z membatalkan posisi terakhir, dan R mengembalikan mobil yang tersangkut."},
        {"title": "Merakit", "body": "Buka Rakit untuk memasang part. Kencangkan baut dengan torsi yang tepat dan las dengan arus serta kecepatan yang cocok. Uji kendaraan sebelum menyimpan."},
        {"title": "Servis", "body": "Oli, kampas rem, dan ban aus seiring jarak. Buka Servis untuk melihat kondisi, biaya, dan perbaikan. Servis semua memperbaiki semua yang mampu dibayar."},
        {"title": "Bahaya", "body": "Tabrakan keras penyokkan bodi, membolongkan ban, mengorsletingkan listrik, bahkan menyalakan api. Overheat merusak mesin sampai jebol. Perbaiki sebelum balapan lagi."},
    ]


func _build() -> void:
    var shade := ColorRect.new()
    shade.color = Color(0.02, 0.03, 0.05, 0.82)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(shade)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(640.0, 430.0)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.08, 0.11, 0.16, 0.98)
    style.border_color = Color(0.95, 0.72, 0.28)
    style.set_border_width_all(2)
    style.set_corner_radius_all(16)
    style.set_content_margin_all(28)
    panel.add_theme_stylebox_override("panel", style)
    center.add_child(panel)

    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 14)
    panel.add_child(box)

    _counter = Label.new()
    _counter.add_theme_font_size_override("font_size", 14)
    _counter.add_theme_color_override("font_color", Color(0.62, 0.70, 0.80))
    box.add_child(_counter)

    _title = Label.new()
    _title.add_theme_font_size_override("font_size", 34)
    _title.add_theme_color_override("font_color", Color(0.96, 0.90, 0.72))
    box.add_child(_title)

    _body = Label.new()
    _body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _body.add_theme_font_size_override("font_size", 20)
    _body.add_theme_color_override("font_color", Color(0.86, 0.90, 0.95))
    _body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
    box.add_child(_body)

    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)
    box.add_child(row)

    var skip := Button.new()
    skip.text = "Lewati" if GameState.language == "id" else "Skip"
    skip.custom_minimum_size = Vector2(130.0, 48.0)
    skip.focus_mode = Control.FOCUS_NONE
    skip.add_theme_font_size_override("font_size", 18)
    skip.pressed.connect(finish)
    row.add_child(skip)

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(spacer)

    _next = Button.new()
    _next.custom_minimum_size = Vector2(200.0, 48.0)
    _next.focus_mode = Control.FOCUS_NONE
    _next.add_theme_font_size_override("font_size", 20)
    _next.pressed.connect(next_step)
    row.add_child(_next)


func _show_step() -> void:
    var step: Dictionary = _steps[step_index]
    _counter.text = "Tutorial %d/%d" % [step_index + 1, _steps.size()]
    _title.text = String(step["title"])
    _body.text = String(step["body"])
    var last := step_index == _steps.size() - 1
    if GameState.language == "id":
        _next.text = "Mulai" if last else "Lanjut"
    else:
        _next.text = "Start" if last else "Next"
