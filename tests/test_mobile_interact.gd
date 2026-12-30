extends Node
## Verifies mobile INTERACT button and PC keyboard E across Levels 1, 2, and 3.

const ARTIFACT_DIR: String = "C:/Users/MANIKANDAN/.gemini/antigravity/brain/61f6f9a1-2fbd-4b84-a27c-dc8c7d8c7cc9"
var _failures: int = 0


func _ready() -> void:
	print("=== MOBILE INTERACT TEST START ===")
	await _test_level_1_touch_interact()
	await _test_level_2_touch_interact()
	await _test_level_3_boss_and_touch_interact()
	await _test_pc_keyboard_e_and_hold_guard()

	SaveManager.delete_save_data()
	AudioManager.stop_all()
	await get_tree().process_frame
	print("=== MOBILE INTERACT TEST END (failures=%d) ===" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		print("FAIL: " + msg)
		_failures += 1
	else:
		print("PASS: " + msg)


func _step_physics(frames: int) -> void:
	for _i in range(frames):
		await get_tree().physics_frame


func _capture(filename: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(ARTIFACT_DIR + "/" + filename)


func _test_level_1_touch_interact() -> void:
	GameManager.start_new_game(1)
	var l1 := (load("res://scenes/levels/level_1_forest.tscn") as PackedScene).instantiate() as LevelBase
	add_child(l1)
	await _step_physics(8)

	var tc := l1.game_hud.get_node("TouchControls") as TouchControls
	tc.set_force_visible(true)
	_assert(tc.interact_btn.text == "INTERACT", "TouchControls: Button is labelled INTERACT")

	# Move player into ExitPortal
	l1.player.global_position = l1.exit_portal.global_position + Vector2(0, -10)
	await _step_physics(6)
	await get_tree().process_frame

	_assert(l1.exit_portal.prompt_label.visible, "L1: Portal prompt visible near player")
	_assert(GameManager.interactable_in_range, "L1: GameManager.interactable_in_range is true")
	_assert(tc._interact_highlighted, "L1: INTERACT button highlights in range")
	await _capture("mobile_interact_hud.png")

	# Tap INTERACT touch button
	tc.interact_btn.button_down.emit()
	await get_tree().process_frame
	tc.interact_btn.button_up.emit()
	await get_tree().process_frame

	_assert(GameManager.current_state == GameManager.GameState.VICTORY, "L1: Tapping INTERACT completes Level 1")
	_assert(GameManager.unlocked_level_id >= 2, "L1: Level 2 unlocked")
	l1.queue_free()
	get_tree().paused = false
	await get_tree().process_frame


func _test_level_2_touch_interact() -> void:
	GameManager.set_game_state(GameManager.GameState.PLAYING)
	GameManager.reset_level_checkpoint()
	var l2 := (load("res://scenes/levels/level_2_cave.tscn") as PackedScene).instantiate() as LevelBase
	add_child(l2)
	await _step_physics(8)

	var tc := l2.game_hud.get_node("TouchControls") as TouchControls
	tc.set_force_visible(true)
	l2.player.global_position = l2.exit_portal.global_position + Vector2(0, -10)
	await _step_physics(6)

	tc.interact_btn.button_down.emit()
	await get_tree().process_frame
	tc.interact_btn.button_up.emit()
	await get_tree().process_frame

	_assert(GameManager.current_state == GameManager.GameState.VICTORY, "L2: Tapping INTERACT completes Level 2")
	_assert(GameManager.unlocked_level_id >= 3, "L2: Level 3 unlocked")
	l2.queue_free()
	get_tree().paused = false
	await get_tree().process_frame


func _test_level_3_boss_and_touch_interact() -> void:
	GameManager.set_game_state(GameManager.GameState.PLAYING)
	GameManager.reset_level_checkpoint()
	var l3 := (load("res://scenes/levels/level_3_ruins.tscn") as PackedScene).instantiate() as LevelBase
	add_child(l3)
	await _step_physics(8)

	var boss := l3.get_node("Enemies/BossEnemy") as EnemyBase
	boss.take_damage(999, l3.player.global_position)
	await _step_physics(4)
	_assert(l3.exit_portal.visible, "L3: Portal unlocks after Boss defeat")

	var tc := l3.game_hud.get_node("TouchControls") as TouchControls
	tc.set_force_visible(true)
	l3.player.global_position = l3.exit_portal.global_position + Vector2(0, -10)
	await _step_physics(6)

	tc.interact_btn.button_down.emit()
	await get_tree().process_frame
	tc.interact_btn.button_up.emit()
	await get_tree().process_frame

	_assert(GameManager.current_state == GameManager.GameState.VICTORY, "L3: Tapping INTERACT triggers final Victory")
	_assert(l3.game_hud.victory_menu.visible, "L3: VictoryMenu shown")
	l3.queue_free()
	get_tree().paused = false
	await get_tree().process_frame


func _test_pc_keyboard_e_and_hold_guard() -> void:
	GameManager.start_new_game(1)
	var l1 := (load("res://scenes/levels/level_1_forest.tscn") as PackedScene).instantiate() as LevelBase
	add_child(l1)
	await _step_physics(8)

	var tc := l1.game_hud.get_node("TouchControls") as TouchControls
	# Hold guard check
	tc._on_btn_down(tc.interact_btn, &"interact")
	_assert(bool(tc._pressed_actions.get(&"interact", false)), "TouchControls: Pressed state tracked")
	tc._on_btn_up(tc.interact_btn, &"interact")
	_assert(not bool(tc._pressed_actions.get(&"interact", false)), "TouchControls: Released state cleared")

	# Keyboard E check
	l1.player.global_position = l1.exit_portal.global_position + Vector2(0, -10)
	await _step_physics(6)
	var ev_down := InputEventKey.new()
	ev_down.physical_keycode = KEY_E
	ev_down.keycode = KEY_E
	ev_down.pressed = true
	Input.parse_input_event(ev_down)
	await get_tree().process_frame
	var ev_up := InputEventKey.new()
	ev_up.physical_keycode = KEY_E
	ev_up.keycode = KEY_E
	ev_up.pressed = false
	Input.parse_input_event(ev_up)
	await get_tree().process_frame

	_assert(GameManager.current_state == GameManager.GameState.VICTORY, "PC: Keyboard E still triggers ExitPortal")
	l1.queue_free()
	get_tree().paused = false
	await get_tree().process_frame
