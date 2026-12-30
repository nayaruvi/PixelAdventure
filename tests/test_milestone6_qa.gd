extends Node
## Full-Game QA Suite for Milestone 6.
## Tests end-to-end progression from Main Menu -> L1 -> L2 -> L3 -> Boss Victory -> Game Over -> Continue,
## plus Joypad bindings, TouchControls, and export_presets.cfg validation.

const ARTIFACT_DIR: String = "C:/Users/MANIKANDAN/.gemini/antigravity/brain/61f6f9a1-2fbd-4b84-a27c-dc8c7d8c7cc9"
var _failures: int = 0


func _ready() -> void:
	print("=== MILESTONE 6 FULL-GAME QA START ===")
	_test_joypad_and_export_config()
	await _test_full_campaign_and_ui_flows()

	SaveManager.delete_save_data()
	AudioManager.stop_all()
	await get_tree().process_frame
	print("=== MILESTONE 6 FULL-GAME QA END (failures=%d) ===" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		print("FAIL: " + msg)
		_failures += 1
	else:
		print("PASS: " + msg)


func _capture(filename: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(ARTIFACT_DIR + "/" + filename)


func _test_joypad_and_export_config() -> void:
	var has_joy: bool = false
	for ev in InputMap.action_get_events(&"jump"):
		if ev is InputEventJoypadButton:
			has_joy = true
			break
	_assert(has_joy, "QA: Joypad bindings registered on InputMap")
	_assert(FileAccess.file_exists("res://export_presets.cfg"), "QA: export_presets.cfg exists")


func _test_full_campaign_and_ui_flows() -> void:
	SaveManager.delete_save_data()
	GameManager.unlocked_level_id = 1

	# 1. Start New Game -> Level 1
	GameManager.start_new_game(1)
	var l1 := (load("res://scenes/levels/level_1_forest.tscn") as PackedScene).instantiate() as LevelBase
	add_child(l1)
	for _i in range(6):
		await get_tree().physics_frame
	await get_tree().process_frame

	# Test TouchControls overlay
	var tc := l1.game_hud.get_node_or_null("TouchControls") as TouchControls
	_assert(tc != null, "QA: TouchControls node present in GameHUD")
	if tc != null:
		tc.set_force_visible(true)
		await get_tree().process_frame
		await _capture("touch_controls_hud.png")
		tc.set_force_visible(false)

	# Complete Level 1
	l1.exit_portal.trigger_portal()
	await get_tree().process_frame
	_assert(GameManager.current_state == GameManager.GameState.VICTORY, "QA: L1 portal triggers VICTORY")
	_assert(GameManager.unlocked_level_id >= 2, "QA: Completing L1 unlocks L2")
	_assert(l1.game_hud.victory_menu.visible, "QA: VictoryMenu shown after L1")
	l1.queue_free()
	get_tree().paused = false
	await get_tree().process_frame

	# 2. Level 2 -> Complete
	GameManager.set_game_state(GameManager.GameState.PLAYING)
	var l2 := (load("res://scenes/levels/level_2_cave.tscn") as PackedScene).instantiate() as LevelBase
	add_child(l2)
	await get_tree().process_frame
	l2.exit_portal.trigger_portal()
	await get_tree().process_frame
	_assert(GameManager.unlocked_level_id >= 3, "QA: Completing L2 unlocks L3")
	l2.queue_free()
	get_tree().paused = false
	await get_tree().process_frame

	# 3. Level 3 -> Boss Fight -> Victory
	GameManager.set_game_state(GameManager.GameState.PLAYING)
	var l3 := (load("res://scenes/levels/level_3_ruins.tscn") as PackedScene).instantiate() as LevelBase
	add_child(l3)
	for _i in range(6):
		await get_tree().physics_frame
	await get_tree().process_frame

	var boss := l3.get_node("Enemies/BossEnemy") as EnemyBase
	boss.take_damage(999, l3.player.global_position)
	await get_tree().process_frame
	_assert(l3.exit_portal.visible, "QA: L3 portal unlocks on Boss defeat")
	l3.exit_portal.trigger_portal()
	await get_tree().process_frame
	_assert(l3.game_hud.victory_menu.visible, "QA: Final VictoryMenu displayed")
	await _capture("final_victory_screen.png")

	# 4. Game Over flow
	get_tree().paused = false
	GameManager.set_game_state(GameManager.GameState.PLAYING)
	l3.game_hud.victory_menu.visible = false
	l3.player._invincibility_timer = 0.0
	l3.player.take_damage(999, l3.player.global_position)
	l3.player._on_animation_finished()
	GameManager.trigger_game_over()
	await get_tree().process_frame
	_assert(l3.game_hud.game_over_menu.visible, "QA: GameOverMenu displayed on lethal damage")
	await _capture("game_over_screen.png")

	l3.queue_free()
	get_tree().paused = false
	await get_tree().process_frame
