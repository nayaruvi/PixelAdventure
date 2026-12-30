extends Node
## Automated + Visual Milestone 5 verification suite.
## Tests Main Menu, Level Select, Settings persistence, Save/Load + Continue,
## corrupted save handling, HUD, Inventory, Pause Menu, Boss Bar, and captures screenshots.

const ARTIFACT_DIR: String = "C:/Users/MANIKANDAN/.gemini/antigravity/brain/61f6f9a1-2fbd-4b84-a27c-dc8c7d8c7cc9"
var _failures: int = 0


func _ready() -> void:
	print("=== MILESTONE 5 TEST SUITE START ===")
	await _test_main_menu_and_save_continue()
	await _test_level_select()
	await _test_settings_persistence()
	await _test_corrupted_save_safety()
	await _test_hud_pause_inventory_and_boss_bar()

	SaveManager.delete_save_data()
	AudioManager.stop_all()
	await get_tree().process_frame
	print("=== MILESTONE 5 TEST SUITE END (failures=%d) ===" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("ASSERT FAILED: " + msg)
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


func _test_main_menu_and_save_continue() -> void:
	SaveManager.delete_save_data()
	var mm := (load("res://scenes/menus/main_menu.tscn") as PackedScene).instantiate()
	add_child(mm)
	await get_tree().process_frame
	await get_tree().process_frame

	_assert(mm.continue_btn.disabled == true, "MainMenu: Continue disabled when no save exists")
	_assert(AudioManager.music_player.playing, "MainMenu: Menu BGM is playing")
	await _capture("main_menu.png")

	# Simulate saving progress and reloading MainMenu
	GameManager.start_new_game(2)
	GameManager.unlocked_level_id = 2
	GameManager.add_coin(5, 10)
	SaveManager.save_game()

	mm.queue_free()
	await get_tree().process_frame

	var mm2 := (load("res://scenes/menus/main_menu.tscn") as PackedScene).instantiate()
	add_child(mm2)
	await get_tree().process_frame
	_assert(mm2.continue_btn.disabled == false, "MainMenu: Continue enabled when save exists")
	await _capture("save_continue_menu.png")

	# Test Settings overlay screenshot inside MainMenu
	mm2._on_settings_pressed()
	await get_tree().process_frame
	_assert(mm2.settings_overlay.visible, "MainMenu: Settings overlay opens")
	await _capture("settings_menu.png")

	mm2.queue_free()
	await get_tree().process_frame


func _test_level_select() -> void:
	var ls := (load("res://scenes/menus/level_select.tscn") as PackedScene).instantiate()
	add_child(ls)
	await get_tree().process_frame
	_assert(not ls.level1_btn.disabled, "LevelSelect: Level 1 unlocked")
	_assert(not ls.level2_btn.disabled, "LevelSelect: Level 2 unlocked from save")
	_assert(ls.level3_btn.disabled, "LevelSelect: Level 3 still locked")
	ls.queue_free()
	await get_tree().process_frame


func _test_settings_persistence() -> void:
	AudioManager.set_master_volume(0.75)
	AudioManager.set_music_volume(0.55)
	AudioManager.set_sfx_volume(0.65)
	_assert(SaveManager.save_settings(), "Settings: save_settings() succeeds")

	AudioManager.set_master_volume(0.1)
	AudioManager.set_music_volume(0.1)
	AudioManager.set_sfx_volume(0.1)
	SaveManager.load_settings()
	_assert(is_equal_approx(AudioManager.master_volume, 0.75), "Settings: Master volume persisted")
	_assert(is_equal_approx(AudioManager.music_volume, 0.55), "Settings: Music volume persisted")
	_assert(is_equal_approx(AudioManager.sfx_volume, 0.65), "Settings: SFX volume persisted")


func _test_corrupted_save_safety() -> void:
	var f := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	f.store_string("{corrupted_json!!")
	f.close()
	_assert(not SaveManager.has_save_data(), "SaveManager: Corrupted save safely rejected")
	_assert(not SaveManager.load_game(), "SaveManager: load_game() returns false on corrupted save")


func _test_hud_pause_inventory_and_boss_bar() -> void:
	GameManager.start_new_game(1)
	var lvl := (load("res://scenes/levels/level_1_forest.tscn") as PackedScene).instantiate() as LevelBase
	add_child(lvl)
	for _i in range(8):
		await get_tree().physics_frame
	await get_tree().process_frame

	var hud := lvl.game_hud
	_assert(hud != null, "Level 1 has GameHUD")

	# Test duplicate music prevention
	var prev_stream := AudioManager.music_player.stream
	AudioManager.play_music(GameManager.LEVEL_BGM[1])
	_assert(AudioManager.music_player.stream == prev_stream and AudioManager.music_player.playing, "AudioManager prevents duplicate BGM restart")

	# Collect items and check HUD & Inventory sync
	GameManager.add_coin(3, 10)
	GameManager.add_gem(1, 50)
	GameManager.add_special_item("ancient_relic", 1, 150)
	await get_tree().process_frame
	_assert("Score: 230" in hud.stats_label.text, "GameHUD updates score & counters live")
	await _capture("hud_gameplay.png")

	# Inventory toggle
	hud.toggle_inventory()
	await get_tree().process_frame
	_assert(hud.inventory_panel.visible and get_tree().paused, "Inventory opens and pauses game")
	_assert(hud.inventory_panel.items_list.get_child_count() == 3, "Inventory displays all 3 item types")
	await _capture("inventory_panel.png")
	hud.toggle_inventory()
	await get_tree().process_frame
	_assert(not hud.inventory_panel.visible and not get_tree().paused, "Inventory closes and unpauses game")

	# Pause Menu
	hud.pause_menu.open_pause()
	await get_tree().process_frame
	_assert(hud.pause_menu.visible and get_tree().paused, "PauseMenu opens and pauses game")
	await _capture("pause_menu.png")
	hud.pause_menu.close_pause()
	await get_tree().process_frame
	_assert(not hud.pause_menu.visible and not get_tree().paused, "PauseMenu resumes game")

	lvl.queue_free()
	await get_tree().process_frame

	# Verify Boss Bar visibility only during boss encounter in Level 3
	GameManager.start_new_game(3)
	var l3 := (load("res://scenes/levels/level_3_ruins.tscn") as PackedScene).instantiate() as LevelBase
	add_child(l3)
	await get_tree().process_frame
	_assert(not l3.game_hud.boss_box.visible, "BossBar hidden before boss encounter")
	var boss := l3.get_node("Enemies/BossEnemy") as EnemyBase
	boss.take_damage(1, l3.player.global_position)
	await get_tree().process_frame
	_assert(l3.game_hud.boss_box.visible, "BossBar visible during boss encounter")
	boss.take_damage(999, l3.player.global_position)
	await get_tree().process_frame
	_assert(not l3.game_hud.boss_box.visible, "BossBar hides after boss defeat")

	l3.queue_free()
	await get_tree().process_frame
