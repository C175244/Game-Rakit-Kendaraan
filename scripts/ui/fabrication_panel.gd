class_name FabricationPanel
extends Control

## Manual fabrication bench for the selected build part.

signal closed

var build: BuildMode

var _mode := "measure"
var _part_label: Label
var _stock_label: Label
var _description: Label
var _controls: VBoxContainer
var _result: Label
var _apply: Button
var _length_slider: HSlider
var _diameter_slider: HSlider
var _count_slider: HSlider
var _angle_slider: HSlider
var _clamp_state: Label


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _build_ui()
    _select_mode("measure")


func _txt(id_text: String, en_text: String) -> String:
    return id_text if GameState.language == "id" else en_text


func _build_ui() -> void:
    var shade := ColorRect.new()
    shade.color = Color(0.02, 0.03, 0.05, 0.80)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(shade)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(760.0, 560.0)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.08, 0.11, 0.15, 0.99)
    style.border_color = Color(0.35, 0.55, 0.70)
    style.set_border_width_all(2)
    style.set_corner_radius_all(14)
    style.set_content_margin_all(22)
    panel.add_theme_stylebox_override("panel", style)
    center.add_child(panel)

    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 8)
    panel.add_child(box)

    var title := Label.new()
    title.text = _txt("Fabrikasi dan alat", "Fabrication and tools")
    title.add_theme_font_size_override("font_size", 28)
    title.add_theme_color_override("font_color", Color(0.96, 0.90, 0.72))
    box.add_child(title)

    _part_label = Label.new()
    _part_label.add_theme_font_size_override("font_size", 17)
    _part_label.add_theme_color_override("font_color", Color(0.86, 0.92, 1.0))
    box.add_child(_part_label)

    _stock_label = Label.new()
    _stock_label.add_theme_font_size_override("font_size", 15)
    _stock_label.add_theme_color_override("font_color", Color(0.65, 0.82, 0.95))
    box.add_child(_stock_label)

    var tools := HBoxContainer.new()
    tools.add_theme_constant_override("separation", 6)
    box.add_child(tools)
    _tool_button(tools, _txt("Ukur & tandai", "Measure & mark"), "measure")
    _tool_button(tools, _txt("Potong", "Cut"), "cut")
    _tool_button(tools, _txt("Bor", "Drill"), "drill")
    _tool_button(tools, _txt("Tekuk", "Bend"), "bend")
    _tool_button(tools, _txt("Jepit", "Clamp"), "clamp")

    _description = Label.new()
    _description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _description.add_theme_font_size_override("font_size", 15)
    _description.add_theme_color_override("font_color", Color(0.75, 0.80, 0.88))
    box.add_child(_description)

    _controls = VBoxContainer.new()
    _controls.custom_minimum_size = Vector2(0.0, 150.0)
    _controls.add_theme_constant_override("separation", 4)
    box.add_child(_controls)

    _apply = Button.new()
    _apply.custom_minimum_size = Vector2(0.0, 44.0)
    _apply.focus_mode = Control.FOCUS_NONE
    _apply.add_theme_font_size_override("font_size", 18)
    _apply.pressed.connect(_apply_tool)
    box.add_child(_apply)

    _result = Label.new()
    _result.custom_minimum_size = Vector2(0.0, 42.0)
    _result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _result.add_theme_font_size_override("font_size", 15)
    _result.add_theme_color_override("font_color", Color(0.75, 0.95, 0.72))
    box.add_child(_result)

    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    box.add_child(row)
    var restock := Button.new()
    restock.text = _txt("Tambah 20 kg bahan", "Add 20 kg of material")
    restock.custom_minimum_size = Vector2(220.0, 44.0)
    restock.focus_mode = Control.FOCUS_NONE
    restock.pressed.connect(_restock)
    row.add_child(restock)
    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(spacer)
    var close := Button.new()
    close.text = _txt("Tutup", "Close")
    close.custom_minimum_size = Vector2(150.0, 44.0)
    close.focus_mode = Control.FOCUS_NONE
    close.pressed.connect(_close)
    row.add_child(close)

    _refresh_header()


func _tool_button(parent: Node, text: String, mode: String) -> void:
    var button := Button.new()
    button.text = text
    button.custom_minimum_size = Vector2(0.0, 42.0)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.focus_mode = Control.FOCUS_NONE
    button.add_theme_font_size_override("font_size", 16)
    button.pressed.connect(_select_mode.bind(mode))
    parent.add_child(button)


func _select_mode(mode: String) -> void:
    _mode = mode
    _result.text = ""
    for child in _controls.get_children():
        child.queue_free()
    _refresh_header()
    match mode:
        "measure":
            _description.text = _txt(
                "Ukur panjang part, lalu tandai posisinya di lantai. Toolbar Ukur tetap bisa dipakai untuk jarak dua titik.",
                "Read the part length, then mark its position on the floor. The Measure toolbar still works for two-point distances.")
            _apply.text = _txt("Tandai part", "Mark part")
            var clear_button := Button.new()
            clear_button.text = _txt("Hapus semua tanda", "Clear all marks")
            clear_button.custom_minimum_size = Vector2(0.0, 38.0)
            clear_button.focus_mode = Control.FOCUS_NONE
            clear_button.pressed.connect(_clear_marks)
            _controls.add_child(clear_button)
        "cut":
            _description.text = _txt(
                "Potong part ke panjang baru. Sisa potongan kembali ke stok bahan.",
                "Cut the part to a new length. The offcut returns to material stock.")
            _length_slider = _slider(_txt("Panjang (cm)", "Length (cm)"),
                maxf(5.0, float(build.selected_info().get("length_cm", 100.0)) - 10.0),
                5.0, maxf(6.0, float(build.selected_info().get("length_cm", 100.0))), 1.0)
            _apply.text = _txt("Potong part", "Cut part")
        "drill":
            _description.text = _txt(
                "Bor lubang pada part. Lubang terlalu besar atau terlalu banyak ditolak. Geram besi kembali ke stok.",
                "Drill holes in the part. Holes that are too large or too many are rejected. Swarf returns to stock.")
            _diameter_slider = _slider(_txt("Diameter lubang (mm)", "Hole diameter (mm)"), 8.0, 4.0, 20.0, 1.0)
            _count_slider = _slider(_txt("Jumlah lubang", "Hole count"), 2.0, 1.0, 8.0, 1.0)
            _apply.text = _txt("Bor part", "Drill part")
        "bend":
            _description.text = _txt(
                "Tekuk hanya untuk pipa. Sudut di atas 90 derajat berisiko retak.",
                "Bending works on tubes only. Angles above 90 degrees risk cracks.")
            _angle_slider = _slider(_txt("Sudut tekuk", "Bend angle"), 45.0, 1.0, 120.0, 1.0)
            _apply.text = _txt("Tekuk part", "Bend part")
        "clamp":
            _description.text = _txt(
                "Jepit part sebelum mengelas. Las tanpa jepitan hanya mencapai 80% mutu.",
                "Clamp the part before welding. Welding without a clamp only reaches 80% quality.")
            _clamp_state = Label.new()
            _clamp_state.add_theme_font_size_override("font_size", 18)
            _clamp_state.add_theme_color_override("font_color", Color(0.95, 0.85, 0.55))
            _clamp_state.text = _txt("Status: terjepit", "Status: clamped") if bool(build.selected_info().get("clamped", false)) \
                else _txt("Status: belum dijepit", "Status: not clamped")
            _controls.add_child(_clamp_state)
            _apply.text = _txt("Ubah jepitan", "Toggle clamp")


func _slider(text: String, value: float, minimum: float, maximum: float, step: float) -> HSlider:
    var label := Label.new()
    label.text = "%s: %.0f" % [text, value]
    label.add_theme_font_size_override("font_size", 15)
    _controls.add_child(label)
    var slider := HSlider.new()
    slider.min_value = minimum
    slider.max_value = maximum
    slider.step = step
    slider.value = value
    slider.custom_minimum_size = Vector2(0.0, 26.0)
    slider.value_changed.connect(func(v: float): label.text = "%s: %.0f" % [text, v])
    _controls.add_child(slider)
    return slider


func _apply_tool() -> void:
    var outcome: Dictionary = {}
    match _mode:
        "measure":
            outcome = build.add_mark()
            if bool(outcome.get("ok", false)):
                _result.text = _txt("Part ditandai. Panjang %.0f cm, total %d tanda." % [
                    float(outcome.get("length_m", 0.0)) * 100.0, int(outcome.get("marks", 0))],
                    "Part marked. Length %.0f cm, %d marks." % [
                    float(outcome.get("length_m", 0.0)) * 100.0, int(outcome.get("marks", 0))])
        "cut":
            outcome = build.cut_selected(_length_slider.value)
            if bool(outcome.get("ok", false)):
                _result.text = _txt("Terpotong ke %.0f cm. Sisa %.2f kg masuk stok." % [
                    float(outcome.get("length_m", 0.0)) * 100.0, float(outcome.get("offcut_kg", 0.0))],
                    "Cut to %.0f cm. %.2f kg offcut returned to stock." % [
                    float(outcome.get("length_m", 0.0)) * 100.0, float(outcome.get("offcut_kg", 0.0))])
        "drill":
            outcome = build.drill_selected(_diameter_slider.value, int(_count_slider.value))
            if bool(outcome.get("ok", false)):
                _result.text = _txt("Dibor %d lubang. Mutu %.0f%%." % [
                    int(outcome.get("holes", 0)), float(outcome.get("quality", 0.0)) * 100.0],
                    "Drilled %d holes. Quality %.0f%%." % [
                    int(outcome.get("holes", 0)), float(outcome.get("quality", 0.0)) * 100.0])
        "bend":
            outcome = build.bend_selected(_angle_slider.value)
            if bool(outcome.get("ok", false)):
                _result.text = _txt("Ditekuk %.0f derajat. Mutu %.0f%%." % [
                    float(outcome.get("angle_deg", 0.0)), float(outcome.get("quality", 0.0)) * 100.0],
                    "Bent %.0f degrees. Quality %.0f%%." % [
                    float(outcome.get("angle_deg", 0.0)), float(outcome.get("quality", 0.0)) * 100.0])
                if bool(outcome.get("cracked", false)):
                    _result.text += _txt(" Part retak!", " Part cracked!")
        "clamp":
            outcome = build.toggle_clamp_selected()
            if bool(outcome.get("ok", false)):
                _result.text = _txt("Part terjepit." if bool(outcome.get("clamped", false)) else "Jepitan dilepas.",
                    "Part clamped." if bool(outcome.get("clamped", false)) else "Clamp released.")
                if _clamp_state != null:
                    _clamp_state.text = _txt("Status: terjepit", "Status: clamped") if bool(outcome.get("clamped", false)) \
                        else _txt("Status: belum dijepit", "Status: not clamped")
    if not bool(outcome.get("ok", true)):
        _result.text = _txt("Gagal: %s" % String(outcome.get("reason", "")),
            "Failed: %s" % String(outcome.get("reason", "")))
    _refresh_header()


func _clear_marks() -> void:
    build.clear_marks()
    _result.text = _txt("Semua tanda dihapus.", "All marks cleared.")


func _restock() -> void:
    var ok := build.restock_selected(20.0)
    _result.text = _txt("20 kg bahan ditambahkan.", "20 kg of material added.") if ok \
        else _txt("Uang tidak cukup untuk membeli bahan.", "Not enough money for material.")
    _refresh_header()


func _refresh_header() -> void:
    var info := build.selected_info()
    if info.is_empty():
        _part_label.text = _txt("Tidak ada part terpilih", "No part selected")
        _stock_label.text = ""
        return
    _part_label.text = _txt("Part: %s | panjang %.0f cm | lebar %.0f mm" % [
        String(info.get("name", "")), float(info.get("length_cm", 0.0)),
        float(info.get("width_mm", 0.0))],
        "Part: %s | length %.0f cm | width %.0f mm" % [
        String(info.get("name", "")), float(info.get("length_cm", 0.0)),
        float(info.get("width_mm", 0.0))])
    _stock_label.text = _txt("Stok %s: %.1f kg" % [String(info.get("material", "")),
        float(info.get("stock_kg", 0.0))],
        "%s stock: %.1f kg" % [String(info.get("material", "")),
        float(info.get("stock_kg", 0.0))])


func _close() -> void:
    closed.emit()
    queue_free.call_deferred()
