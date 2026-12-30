extends Node
## Verifies: human-only enemies, Pallava costumes, Sword-only + damage upgrades,
## Level 1 (1 key, no chest), and Level 2 (1 key + 2-key gate to Thanjavur).

const ARTIFACT_DIR: String = "C:/Users/MANIKANDAN/.gemini/antigravity/brain/61f6f9a1-2fbd-4b84-a27c-dc8c7d8c7cc9"
var _failures: int = 0


func _ready() -> void:
	print("=== HUMAN ENEMIES, SWORD & 2-KEY GATE TEST START ===")
	await _test_level_1_and_sword()
	await _test_level_2_pallava_and_key_gate()
	await _test_level_3_human_enemies()

	SaveManager.delete_save_data()
	AudioManager.stop_all()
	await get_tree().process_frame
	print("=== TEST END (failures=%d) ===" % _failures)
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


func _test_level_1_and_sword() -> void:
	GameManager.start_new_game(1)
	var l1 := (load("res://scenes/levels/level_1_forest.tscn") as PackedScene).instantiate() as LevelBase
	add_child(l1)
	await get_tree().process_frame

	_assert(l1.get_node_or_null("Objects/MysteryBox") == null, "L1: MysteryBox chest removed")
	var key_count := 0
	for c in l1.get_node("Objects").get_children():
		if c is AncientKey:
			key_count += 1
	_assert(key_count == 1, "L1: Exactly 1 AncientKey present (found=%d)" % key_count)

	for e in l1.get_node("Enemies").get_children():
		_assert(e._rig != null, "L1: Enemy '%s' uses human CharacterRig2D" % e.name)

	_assert(l1.player.equipped_weapon == "sword" and l1.player.attack_damage == 1, "Player starts with Sword Lv.1 (1 DMG)")

	# Collect Royal Sword near Pandya King -> boosts to 3 DMG!
	var sword_up := l1.get_node_or_null("Objects/SwordUpgrade") as SwordUpgradePickup
	_assert(sword_up != null, "L1: Royal Sword pickup present near Pandya King")
	if sword_up != null:
		sword_up._on_body_entered(l1.player)
		await get_tree().process_frame
		_assert(l1.player.attack_damage == 3, "L1: Royal Sword boosts Aditya's damage to 3 DMG")

	# Collect L1 key and complete L1
	GameManager.add_special_item("ancient_key", 1, 100)
	l1.exit_portal.trigger_portal()
	await get_tree().process_frame
	_assert(GameManager.sword_damage >= 3, "Sword keeps upgraded damage after L1")
	l1.queue_free()
	get_tree().paused = false
	await get_tree().process_frame


func _test_level_2_pallava_and_key_gate() -> void:
	GameManager.set_game_state(GameManager.GameState.PLAYING)
	var l2 := (load("res://scenes/levels/level_2_cave.tscn") as PackedScene).instantiate() as LevelBase
	add_child(l2)
	for _i in range(10):
		await get_tree().physics_frame
	await get_tree().process_frame

	_assert(l2.player.attack_damage >= 3, "L2: Aditya keeps upgraded Sword DMG")

	var l2_keys := 0
	for c in l2.get_node("Objects").get_children():
		if c is AncientKey:
			l2_keys += 1
	_assert(l2_keys == 1, "L2: Exactly 1 AncientKey present")

	for e in l2.get_node("Enemies").get_children():
		_assert(e._rig != null, "L2: Enemy '%s' uses human CharacterRig2D" % e.name)

	# Screenshot Pallava King & Guard
	l2.player.global_position = Vector2(3040, 260)
	for _i in range(8):
		await get_tree().physics_frame
	await _capture("pallava_battle.png")

	# Defeat Pallava King Boss while only having 1 key (missing L2 key!)
	var boss := l2.get_node("Enemies/BossEnemy") as EnemyBase
	boss.take_damage(999, l2.player.global_position)
	await get_tree().process_frame

	_assert(l2.exit_portal.required_keys == 2, "L2: ExitPortal requires 2 keys")
	GameManager.set_game_state(GameManager.GameState.PLAYING)
	l2.exit_portal.trigger_portal()
	_assert(GameManager.current_state != GameManager.GameState.VICTORY, "L2: Cannot enter Thanjavur with only 1/2 keys")

	# Collect L2 key (now 2/2 keys) -> portal allows entry!
	GameManager.add_special_item("ancient_key", 1, 100)
	l2.exit_portal.trigger_portal()
	await get_tree().process_frame
	_assert(GameManager.current_state == GameManager.GameState.VICTORY, "L2: 2/2 keys opens secret path to Thanjavur!")
	_assert(GameManager.sword_damage >= 4, "Sword upgrades further after L2")

	l2.queue_free()
	get_tree().paused = false
	await get_tree().process_frame


func _test_level_3_human_enemies() -> void:
	GameManager.set_game_state(GameManager.GameState.PLAYING)
	var l3 := (load("res://scenes/levels/level_3_ruins.tscn") as PackedScene).instantiate() as LevelBase
	add_child(l3)
	await get_tree().process_frame
	for e in l3.get_node("Enemies").get_children():
		_assert(e._rig != null, "L3: Enemy '%s' uses human CharacterRig2D" % e.name)
	l3.queue_free()
	await get_tree().process_frame
