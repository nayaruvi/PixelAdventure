extends Node
## Verifies Aditya Chola I is the sole playable character across Main Menu, Levels 1-3, HUD, and Save/Load.

const ARTIFACT_DIR: String = "C:/Users/MANIKANDAN/.gemini/antigravity/brain/61f6f9a1-2fbd-4b84-a27c-dc8c7d8c7cc9"
var _failures: int = 0


func _ready() -> void:
	print("=== ADITYA CHOLA I CAMPAIGN TEST START ===")
	_test_game_manager_lock()
	await _test_main_menu_aditya()
	await _test_levels_1_to_3_aditya()
	_test_save_load_aditya()

	SaveManager.delete_save_data()
	AudioManager.stop_all()
	await get_tree().process_frame
	print("=== ADITYA CHOLA I CAMPAIGN TEST END (failures=%d) ===" % _failures)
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


func _test_game_manager_lock() -> void:
	_assert(GameManager.selected_character_id == GameManager.ADITYA_CHARACTER_ID, "GameManager defaults to Aditya Chola I")
	GameManager.set_selected_character(0)
	_assert(GameManager.selected_character_id == GameManager.ADITYA_CHARACTER_ID, "GameManager prevents switching away from Aditya Chola I")
	_assert(GameManager.get_selected_character()["name"] == "Aditya Chola I", "Selected character name is Aditya Chola I")


func _test_main_menu_aditya() -> void:
	var mm := (load("res://scenes/menus/main_menu.tscn") as PackedScene).instantiate()
	add_child(mm)
	await get_tree().process_frame
	_assert(mm.hero_name_label.text == "ADITYA CHOLA I", "MainMenu displays ADITYA CHOLA I")
	await _capture("aditya_main_menu.png")

	mm._on_heroes_pressed()
	await get_tree().process_frame
	_assert(mm.info_popup.visible and "Vijayalaya Chola I" in mm.popup_body.text, "MainMenu story popup presents Aditya's mission")
	mm.queue_free()
	await get_tree().process_frame


func _test_levels_1_to_3_aditya() -> void:
	for lvl_id in [1, 2, 3]:
		GameManager.start_new_game(lvl_id)
		var scene_path: String = GameManager.LEVEL_SCENES[lvl_id]
		var lvl := (load(scene_path) as PackedScene).instantiate() as LevelBase
		add_child(lvl)
		for _i in range(20):
			await get_tree().physics_frame
		await get_tree().process_frame
		_assert(lvl.player != null and lvl.player.is_on_floor(), "Level %d spawns Aditya on floor" % lvl_id)
		_assert(lvl.game_hud.king_name_label.text == "ADITYA CHOLA I", "Level %d HUD displays ADITYA CHOLA I" % lvl_id)
		if lvl_id == 1:
			await _capture("aditya_level_1.png")
		lvl.queue_free()
		await get_tree().process_frame


func _test_save_load_aditya() -> void:
	var old_save := {
		"version": 2,
		"unlocked_level_id": 2,
		"current_level_id": 2,
		"selected_character_id": 0,
		"score": 150,
	}
	var f := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old_save))
	f.close()

	_assert(SaveManager.load_game(), "SaveManager loads legacy save cleanly")
	_assert(GameManager.selected_character_id == GameManager.ADITYA_CHARACTER_ID, "SaveManager forces Aditya Chola I on load")
