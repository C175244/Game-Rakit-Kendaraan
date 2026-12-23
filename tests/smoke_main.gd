extends Node

## Smoke test for the screen manager in scenes/main.tscn.

var failures := 0


func _ready() -> void:
    GameState.save_enabled = false
    GameState.settings["tutorial_done"] = false
    var main: Node = load("res://scenes/main.tscn").instantiate()
    get_tree().root.add_child.call_deferred(main)
    await get_tree().process_frame
    await get_tree().process_frame
    _check(main.current_screen is MainMenu, "starts on the main menu")

    main.show_drive()
    await _frames(5)
    _check(main._tutorial != null, "tutorial appears on the first drive")
    main._tutorial.finish()
    await _frames(5)
    _check(bool(GameState.settings.get("tutorial_done", false)), "tutorial marks itself done")
    main.arena.car.engine_running = false
    main.arena.car.oil_life = 0.1
    main.arena.car.request_start()
    await _frames(5)
    _check(main._start_warning != null, "risky start shows a warning")
    main._start_warning.cancel()
    await _frames(5)
    _check(main._start_warning == null, "warning closes on cancel")
    _check(main.arena != null, "arena created")
    _check(main.hud != null, "hud created")
    _check(main.controls != null, "touch controls created")

    main.show_engine_lab()
    await _frames(5)
    _check(main.current_screen is EngineEditor, "engine lab opens")

    main.show_build()
    await _frames(5)
    _check(main.current_screen is BuildMode, "build mode opens")

    main.show_career()
    await _frames(5)
    _check(main.current_screen is CareerPanel, "career opens")

    main.show_service()
    await _frames(5)
    _check(main.current_screen is ServicePanel, "service opens")

    main.show_settings()
    await _frames(5)
    _check(main.current_screen is SettingsPanel, "settings open")

    main.show_help()
    await _frames(5)
    _check(main.current_screen is HelpPanel, "help opens")

    main.show_menu()
    await _frames(5)
    _check(main.current_screen is MainMenu, "returns to the menu")

    print("smoke_main failures=%d" % failures)
    get_tree().quit(1 if failures > 0 else 0)


func _frames(count: int) -> void:
    for i in range(count):
        await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
    if not condition:
        failures += 1
        push_error("FAIL: " + message)
    else:
        print("ok: " + message)
