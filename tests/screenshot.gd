extends Node

## Renders the main screens and saves screenshots for visual QA.

func _ready() -> void:
    await get_tree().process_frame
    var menu := MainMenu.new()
    get_tree().root.add_child(menu)
    await _settle()
    _save("res://build/shot_menu.png")

    menu.queue_free()
    var arena := Arena.new()
    get_tree().root.add_child(arena)
    await _settle()
    arena.car.set_inputs(0.0, 0.0, 0.0, false, 0.0)
    await _settle()
    _save("res://build/shot_arena.png")
    var hud := Hud.new()
    hud.setup(arena.car)
    get_tree().root.add_child(hud)
    var controls := TouchControls.new()
    controls.car = arena.car
    controls.camera_rig = arena.camera_rig
    get_tree().root.add_child(controls)
    await _settle()
    _save("res://build/shot_hud.png")

    arena.queue_free()
    hud.queue_free()
    controls.queue_free()
    var editor := EngineEditor.new()
    get_tree().root.add_child(editor)
    await _settle()
    _save("res://build/shot_engine_lab.png")
    editor.queue_free()
    await get_tree().process_frame

    var build := BuildMode.new()
    get_tree().root.add_child(build)
    await _settle()
    _save("res://build/shot_build.png")
    get_tree().quit()


func _settle() -> void:
    for i in range(20):
        await get_tree().process_frame
    await RenderingServer.frame_post_draw


func _save(path: String) -> void:
    var image := get_tree().root.get_texture().get_image()
    var error := image.save_png(path)
    print("screenshot ", path, " ", image.get_size(), " error=", error)
