class_name HelpPanel
extends Control

## Help screen with controls, tips and a technical glossary.

signal closed

var pause_game := false

var _glossary: Array = []
var _detail: Label
var _term_buttons: Array[Button] = []
var _paused_here := false


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _glossary = _glossary_data()
    _build()
    if not _glossary.is_empty():
        select_term(0)
    if pause_game and not get_tree().paused:
        get_tree().paused = true
        _paused_here = true


func glossary_count() -> int:
    return _glossary.size()


func select_term(index: int) -> void:
    if index < 0 or index >= _glossary.size():
        return
    var entry: Dictionary = _glossary[index]
    _detail.text = "%s: %s" % [entry["term"], entry["definition"]]


func detail_text() -> String:
    return _detail.text


func close() -> void:
    if _paused_here:
        get_tree().paused = false
        _paused_here = false
    closed.emit()
    queue_free.call_deferred()


func _exit_tree() -> void:
    if _paused_here:
        get_tree().paused = false
        _paused_here = false


func _glossary_data() -> Array:
    if GameState.language == "en":
        return [
            {"term": "Bolt torque", "definition": "Twisting force on a bolt. Too little leaves it loose, too much strips the thread."},
            {"term": "Compression ratio", "definition": "Cylinder volume before and after the piston rises. Higher means more power and more knock risk."},
            {"term": "Knock", "definition": "Fuel ignites too early. The engine rattles and can be damaged."},
            {"term": "Overheat", "definition": "The engine runs too hot. Power drops and the engine can seize."},
            {"term": "Clutch plate", "definition": "Friction disc between engine and gearbox. It slips under heavy load and wears out."},
            {"term": "Differential", "definition": "Splits drive to the wheels. Locking it improves traction but makes turns tight."},
            {"term": "Downforce", "definition": "Air pressure pushing the car onto the road. More grip at speed, more drag."},
            {"term": "Brake pad", "definition": "Friction lining that slows the disc. It wears with every hard stop."},
            {"term": "Turbo lag", "definition": "Delay before the turbo builds boost after you press the throttle."},
            {"term": "ECU", "definition": "Engine computer that sets fuel, ignition and boost."},
        ]
    return [
        {"term": "Torsi baut", "definition": "Puntiran gaya pada baut. Terlalu kecil membuat baut longgar, terlalu besar merusak ulir."},
        {"term": "Rasio kompresi", "definition": "Perbandingan volume silinder sebelum dan sesudah piston naik. Lebih tinggi berarti tenaga besar, tetapi risiko knock naik."},
        {"term": "Knock", "definition": "Bahan bakar terbakar terlalu awal. Mesin bergetar dan bisa rusak."},
        {"term": "Overheat", "definition": "Mesin terlalu panas. Tenaga turun dan mesin bisa jebol."},
        {"term": "Kampas kopling", "definition": "Cakram gesek antara mesin dan transmisi. Selip saat beban berat dan lama-lama aus."},
        {"term": "Diferensial", "definition": "Membagi putaran ke roda. Dikunci untuk traksi, tetapi belok jadi berat."},
        {"term": "Downforce", "definition": "Tekanan angin yang menekan mobil ke jalan. Grip bertambah di kecepatan tinggi, hambatan juga."},
        {"term": "Kampas rem", "definition": "Lapisan gesek yang memperlambat cakram. Aus setiap kali mengerem keras."},
        {"term": "Turbo lag", "definition": "Jeda sebelum turbo membangun tekanan setelah gas diinjak."},
        {"term": "ECU", "definition": "Komputer mesin yang mengatur bahan bakar, pengapian, dan tekanan turbo."},
    ]


func _build() -> void:
    var shade := ColorRect.new()
    shade.color = Color(0.04, 0.06, 0.09, 0.98)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(shade)

    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 40)
    margin.add_theme_constant_override("margin_right", 40)
    margin.add_theme_constant_override("margin_top", 28)
    margin.add_theme_constant_override("margin_bottom", 24)
    add_child(margin)

    var panel := PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.08, 0.11, 0.16)
    style.border_color = Color(0.30, 0.4, 0.5)
    style.set_border_width_all(2)
    style.set_corner_radius_all(16)
    style.set_content_margin_all(24)
    panel.add_theme_stylebox_override("panel", style)
    margin.add_child(panel)

    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 12)
    panel.add_child(box)

    var title := Label.new()
    title.text = "Bantuan" if GameState.language == "id" else "Help"
    title.add_theme_font_size_override("font_size", 34)
    title.add_theme_color_override("font_color", Color(0.96, 0.90, 0.72))
    box.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "Kontrol, istilah teknik, dan saran" if GameState.language == "id" \
        else "Controls, technical terms and advice"
    subtitle.add_theme_font_size_override("font_size", 16)
    subtitle.add_theme_color_override("font_color", Color(0.65, 0.72, 0.82))
    box.add_child(subtitle)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(scroll)

    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 8)
    scroll.add_child(content)

    _section(content, "Kontrol" if GameState.language == "id" else "Controls")
    var controls := [
        "W / A / S / D - gas, kiri, rem, kanan" if GameState.language == "id" else "W / A / S / D - throttle, left, brake, right",
        "Spasi - rem tangan" if GameState.language == "id" else "Space - handbrake",
        "E / Q - gigi naik / turun" if GameState.language == "id" else "E / Q - shift up / down",
        "I - starter mesin (dengan peringatan)" if GameState.language == "id" else "I - engine starter (with warning)",
        "Z - undo posisi terakhir" if GameState.language == "id" else "Z - undo the last position",
        "C - ganti kamera" if GameState.language == "id" else "C - change camera",
        "R - reset kendaraan" if GameState.language == "id" else "R - reset vehicle",
        "Esc - kembali" if GameState.language == "id" else "Esc - back",
    ]
    for line in controls:
        content.add_child(_line(String(line)))

    _section(content, "Istilah teknik" if GameState.language == "id" else "Technical terms")
    var hint := Label.new()
    hint.text = "Ketuk istilah untuk melihat arti. Di desktop, arahkan kursor untuk tooltip." if GameState.language == "id" \
        else "Tap a term to read it. On desktop, hover for a tooltip."
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint.add_theme_font_size_override("font_size", 14)
    hint.add_theme_color_override("font_color", Color(0.62, 0.70, 0.80))
    content.add_child(hint)

    var grid := GridContainer.new()
    grid.columns = 3
    grid.add_theme_constant_override("h_separation", 8)
    grid.add_theme_constant_override("v_separation", 8)
    content.add_child(grid)
    for i in range(_glossary.size()):
        var entry: Dictionary = _glossary[i]
        var button := Button.new()
        button.text = String(entry["term"])
        button.tooltip_text = String(entry["definition"])
        button.custom_minimum_size = Vector2(0.0, 40.0)
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.focus_mode = Control.FOCUS_NONE
        button.add_theme_font_size_override("font_size", 15)
        var term_style := StyleBoxFlat.new()
        term_style.bg_color = Color(0.12, 0.16, 0.22)
        term_style.border_color = Color(0.30, 0.40, 0.50)
        term_style.set_border_width_all(1)
        term_style.set_corner_radius_all(6)
        var term_hover := term_style.duplicate()
        term_hover.bg_color = Color(0.18, 0.24, 0.31)
        term_hover.border_color = Color(0.95, 0.72, 0.28)
        button.add_theme_stylebox_override("normal", term_style)
        button.add_theme_stylebox_override("hover", term_hover)
        button.add_theme_stylebox_override("pressed", term_hover)
        button.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
        button.pressed.connect(select_term.bind(i))
        grid.add_child(button)
        _term_buttons.append(button)

    _section(content, "Saran servis" if GameState.language == "id" else "Service advice")
    var tips := [
        "Ganti oli tiap 500 km; oli aus mengurangi tenaga." if GameState.language == "id" else "Change oil every 500 km; worn oil cuts power.",
        "Rem dan ban aus lebih cepat jika sering mengerem keras." if GameState.language == "id" else "Brakes and tires wear faster with hard stopping.",
        "Tabrakan di atas 40 km/j bisa mengorsletingkan listrik." if GameState.language == "id" else "Crashes over 40 km/h can short the electrics.",
        "Jangan biarkan suhu mesin di zona merah." if GameState.language == "id" else "Do not let engine temperature stay in the red.",
    ]
    for tip in tips:
        content.add_child(_line("- " + String(tip)))

    var detail_panel := PanelContainer.new()
    detail_panel.custom_minimum_size = Vector2(0.0, 86.0)
    var detail_style := StyleBoxFlat.new()
    detail_style.bg_color = Color(0.12, 0.16, 0.22)
    detail_style.border_color = Color(0.95, 0.72, 0.28)
    detail_style.set_border_width_all(1)
    detail_style.set_corner_radius_all(8)
    detail_style.set_content_margin_all(12)
    detail_panel.add_theme_stylebox_override("panel", detail_style)
    box.add_child(detail_panel)

    _detail = Label.new()
    _detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _detail.add_theme_font_size_override("font_size", 16)
    _detail.add_theme_color_override("font_color", Color(0.90, 0.93, 0.97))
    detail_panel.add_child(_detail)

    var row := HBoxContainer.new()
    box.add_child(row)
    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(spacer)
    var back := Button.new()
    back.text = "Kembali" if GameState.language == "id" else "Back"
    back.custom_minimum_size = Vector2(160.0, 46.0)
    back.focus_mode = Control.FOCUS_NONE
    back.add_theme_font_size_override("font_size", 18)
    back.pressed.connect(close)
    row.add_child(back)


func _section(parent: Node, text: String) -> void:
    var label := Label.new()
    label.text = text
    label.add_theme_font_size_override("font_size", 21)
    label.add_theme_color_override("font_color", Color(0.95, 0.72, 0.28))
    parent.add_child(label)


func _line(text: String) -> Label:
    var label := Label.new()
    label.text = text
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_font_size_override("font_size", 16)
    label.add_theme_color_override("font_color", Color(0.86, 0.90, 0.95))
    return label
