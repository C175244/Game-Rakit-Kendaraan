extends Node

## Screen manager for the whole game.

var current_screen: Node
var arena: Arena
var hud: Hud
var controls: TouchControls
var _menu_button_layer: CanvasLayer
var _tutorial: TutorialOverlay
var _help: HelpPanel
var _start_warning: StartWarningPanel
var _performance := PerformanceGuard.new()


func _ready() -> void:
    _performance = PerformanceGuard.new(PerformanceGuard.scale_for_quality(
        String(GameState.settings.get("quality", "medium"))))
    get_tree().root.scaling_3d_scale = _performance.scale
    show_menu()


func _process(dt: float) -> void:
    if arena == null:
        return
    var next := _performance.update(Engine.get_frames_per_second(), dt)
    if absf(next - get_tree().root.scaling_3d_scale) > 0.001:
        get_tree().root.scaling_3d_scale = next


func _clear() -> void:
    if current_screen != null:
        current_screen.queue_free()
        current_screen = null
    if _menu_button_layer != null:
        _menu_button_layer.queue_free()
        _menu_button_layer = null
    if _tutorial != null:
        _tutorial.queue_free()
        _tutorial = null
    if _help != null:
        _help.queue_free()
        _help = null
    if _start_warning != null:
        _start_warning.queue_free()
        _start_warning = null
    arena = null
    hud = null
    controls = null


func show_menu() -> void:
    _clear()
    var menu := MainMenu.new()
    menu.drive_requested.connect(show_drive)
    menu.career_requested.connect(show_career)
    menu.service_requested.connect(show_service)
    menu.legal_requested.connect(show_legal)
    menu.engine_lab_requested.connect(show_engine_lab)
    menu.test_lab_requested.connect(show_test_lab)
    menu.build_requested.connect(show_build)
    menu.settings_requested.connect(show_settings)
    menu.help_requested.connect(show_help)
    menu.quit_requested.connect(func(): get_tree().quit())
    add_child(menu)
    current_screen = menu


func show_drive(p_blueprint: Dictionary = {}) -> void:
    _clear()
    arena = Arena.new()
    var active_job := CareerSystem.active_job(GameState.progress)
    arena.map_name = String(active_job.get("map", GameState.settings.get("drive_map", "arena")))
    arena.weather = String(GameState.settings.get("drive_weather", "clear"))
    arena.blueprint = p_blueprint.duplicate(true)
    add_child(arena)
    current_screen = arena

    arena.car.start_warning.connect(_show_start_warning)

    hud = Hud.new()
    hud.setup(arena.car, arena)
    add_child(hud)

    controls = TouchControls.new()
    controls.car = arena.car
    controls.camera_rig = arena.camera_rig
    add_child(controls)

    _add_back_button()
    if not bool(GameState.settings.get("tutorial_done", false)):
        _tutorial = TutorialOverlay.new()
        _tutorial.finished.connect(_on_tutorial_finished)
        add_child(_tutorial)


func show_career() -> void:
    _clear()
    var panel := CareerPanel.new()
    panel.closed.connect(show_menu)
    panel.start_requested.connect(show_drive)
    panel.build_requested.connect(func(): show_build(true))
    add_child(panel)
    current_screen = panel


func show_service() -> void:
    _clear()
    var panel := ServicePanel.new()
    panel.closed.connect(show_menu)
    add_child(panel)
    current_screen = panel


func show_legal() -> void:
    _clear()
    var panel := LegalPanel.new()
    panel.closed.connect(show_menu)
    add_child(panel)
    current_screen = panel


func show_help() -> void:
    _clear()
    var panel := HelpPanel.new()
    panel.closed.connect(show_menu)
    add_child(panel)
    current_screen = panel


func _open_drive_help() -> void:
    if _help != null:
        return
    _help = HelpPanel.new()
    _help.pause_game = true
    _help.z_index = 40
    _help.closed.connect(func(): _help = null)
    add_child(_help)


func _show_start_warning(risks: Array) -> void:
    if _start_warning != null:
        return
    var active_car := arena.car
    _start_warning = StartWarningPanel.new()
    _start_warning.risks = risks
    _start_warning.z_index = 45
    _start_warning.confirmed.connect(func():
        if is_instance_valid(active_car):
            active_car.force_start()
        _start_warning = null)
    _start_warning.cancelled.connect(func(): _start_warning = null)
    add_child(_start_warning)


func _on_tutorial_finished() -> void:
    GameState.mark_tutorial_done()
    _tutorial = null


func show_engine_lab() -> void:
    _clear()
    var editor := EngineEditor.new()
    editor.closed.connect(show_menu)
    add_child(editor)
    current_screen = editor


func show_test_lab() -> void:
    _clear()
    var lab := TestLab.new()
    lab.closed.connect(show_menu)
    add_child(lab)
    current_screen = lab


func show_build(economy: bool = false) -> void:
    _clear()
    var build := BuildMode.new()
    build.economy_mode = economy
    build.closed.connect(show_career if economy else show_menu)
    build.test_drive_requested.connect(show_drive)
    add_child(build)
    current_screen = build


func show_settings() -> void:
    var panel := SettingsPanel.new()
    panel.closed.connect(show_menu)
    add_child(panel)
    if current_screen != null:
        current_screen.queue_free()
    current_screen = panel


func _leave_drive() -> void:
    if arena != null and arena.car != null:
        arena.car.save_maintenance()
        GameState.save_game()
    show_menu()


func _add_back_button() -> void:
    _menu_button_layer = CanvasLayer.new()
    _menu_button_layer.layer = 20
    add_child(_menu_button_layer)
    var button := Button.new()
    button.text = GameState.t("back")
    button.focus_mode = Control.FOCUS_NONE
    button.position = Vector2(18.0, 700.0 - 66.0)
    button.size = Vector2(110.0, 48.0)
    button.add_theme_font_size_override("font_size", 18)
    button.pressed.connect(_leave_drive)
    _menu_button_layer.add_child(button)

    var help_button := Button.new()
    help_button.text = GameState.t("help")
    help_button.focus_mode = Control.FOCUS_NONE
    help_button.position = Vector2(138.0, 700.0 - 66.0)
    help_button.size = Vector2(110.0, 48.0)
    help_button.add_theme_font_size_override("font_size", 18)
    help_button.pressed.connect(_open_drive_help)
    _menu_button_layer.add_child(help_button)
