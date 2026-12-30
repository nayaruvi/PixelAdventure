extends Node
## Automated Milestone 1 verification suite.
## Validates InputMap actions, Autoload managers, Save/Load, and main scene instantiation.

var _failures: int = 0


func _ready() -> void:
	print("=== MILESTONE 1 TEST SUITE START ===")
	_test_input_actions()
	_test_game_manager()
	_test_audio_manager()
	_test_save_manager()
	_test_main_scene()
	print("=== MILESTONE 1 TEST SUITE END (failures=%d) ===" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("ASSERT FAILED: " + msg)
		print("FAIL: " + msg)
		_failures += 1
	else:
		print("PASS: " + msg)


func _test_input_actions() -> void:
	var required: Array[StringName] = [
		&"move_left", &"move_right", &"jump", &"run", &"attack", &"interact", &"pause"
	]
	for action in required:
		_assert(InputMap.has_action(action), "InputMap has action '%s'" % action)
		_assert(InputMap.action_get_events(action).size() > 0, "Action '%s' has key binding(s)" % action)


func _test_game_manager() -> void:
	_assert(GameManager != null, "GameManager autoload is active")
	GameManager.start_new_game(1)
	_assert(GameManager.current_state == GameManager.GameState.PLAYING, "GameManager state is PLAYING")
	GameManager.add_coin(2, 10)
	_assert(GameManager.coins == 2 and GameManager.score == 20, "GameManager coin & score tracking works")
	GameManager.add_gem(1, 50)
	_assert(GameManager.gems == 1 and GameManager.score == 70, "GameManager gem tracking works")
	GameManager.set_health(3)
	_assert(GameManager.current_health == 3, "GameManager health update works")
	GameManager.set_checkpoint(Vector2(120, 200))
	_assert(GameManager.has_checkpoint and GameManager.checkpoint_position == Vector2(120, 200), "GameManager checkpoint works")


func _test_audio_manager() -> void:
	_assert(AudioManager != null, "AudioManager autoload is active")
	_assert(AudioServer.get_bus_index(&"Music") != -1, "AudioServer has Music bus")
	_assert(AudioServer.get_bus_index(&"SFX") != -1, "AudioServer has SFX bus")
	AudioManager.set_music_volume(0.65)
	AudioManager.set_sfx_volume(0.75)
	_assert(is_equal_approx(AudioManager.music_volume, 0.65), "AudioManager music volume setter works")
	_assert(is_equal_approx(AudioManager.sfx_volume, 0.75), "AudioManager sfx volume setter works")


func _test_save_manager() -> void:
	_assert(SaveManager != null, "SaveManager autoload is active")
	var saved_ok: bool = SaveManager.save_game()
	_assert(saved_ok and SaveManager.has_save_data(), "SaveManager.save_game() writes save file")
	GameManager.reset_run_state()
	var loaded_ok: bool = SaveManager.load_game()
	_assert(loaded_ok and GameManager.coins == 2 and GameManager.score == 70, "SaveManager.load_game() restores data")
	SaveManager.delete_save_data()
	var settings_ok: bool = SaveManager.save_settings()
	_assert(settings_ok, "SaveManager.save_settings() writes settings file")


func _test_main_scene() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	_assert(packed != null, "res://scenes/main/main.tscn loads cleanly")
	if packed != null:
		var inst := packed.instantiate()
		_assert(inst != null, "Main scene instantiates cleanly")
		if inst != null:
			var player := inst.get_node_or_null("Player")
			_assert(player != null and player is CharacterBody2D, "Main scene contains Player CharacterBody2D")
			var cam := inst.get_node_or_null("Player/Camera2D") as Camera2D
			_assert(cam != null and cam.enabled, "Player has an enabled Camera2D")
			inst.queue_free()
