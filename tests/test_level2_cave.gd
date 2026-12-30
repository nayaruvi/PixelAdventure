extends Node
## Comprehensive test for Level 2 – Dark Cave Battlefield (6 Areas, 5 Pallava enemies, traps, boss, portal).

const ARTIFACT_DIR: String = "C:/Users/MANIKANDAN/.gemini/antigravity/brain/61f6f9a1-2fbd-4b84-a27c-dc8c7d8c7cc9"
var _failures: int = 0


func _ready() -> void:
	print("=== LEVEL 2 DARK CAVE TEST START ===")
	GameManager.start_new_game(2)
	var packed := load("res://scenes/levels/level_2_cave.tscn") as PackedScene
	_assert(packed != null, "level_2_cave.tscn loads cleanly")
	if packed == null:
		get_tree().quit(1)
		return

	var lvl := packed.instantiate() as LevelBase
	add_child(lvl)
	for _i in range(20):
		await get_tree().physics_frame
	await get_tree().process_frame

	# Area 1: Spawn & HUD
	_assert(lvl.level_id == 2 and lvl.player.is_on_floor(), "Area 1: Aditya spawns on Cave Entrance floor")
	_assert(lvl.game_hud.king_name_label.text == "ADITYA CHOLA I", "Area 1: HUD displays ADITYA CHOLA I")
	await _capture("l2_area1_entrance.png")

	# Area 2: FallingRockTrap & MovingPlatform
	var rock_trap := lvl.get_node_or_null("Objects/FallingRockTrap") as FallingRockTrap
	_assert(rock_trap != null, "Area 2: FallingRockTrap present")
	if rock_trap != null:
		rock_trap._on_trigger_entered(lvl.player)
		await get_tree().create_timer(0.25).timeout
		_assert(rock_trap._falling, "Area 2: FallingRockTrap triggers and drops rock")

	# Area 3: Underground Lake & MovingPlatform
	lvl.player.global_position = Vector2(1620, 220)
	for _i in range(10):
		await get_tree().physics_frame
	await _capture("l2_area3_lake.png")

	# Area 4: ArrowTrap & Checkpoint
	var arrow_trap := lvl.get_node_or_null("Objects/ArrowTrap") as ArrowTrap
	_assert(arrow_trap != null, "Area 4: ArrowTrap present")
	var cp := lvl.get_node_or_null("Objects/Checkpoint") as CheckpointFlag
	_assert(cp != null, "Area 4: Checkpoint present")
	if cp != null:
		cp.activate()
		_assert(cp.is_activated and GameManager.has_checkpoint, "Area 4: Checkpoint activates cleanly")

	# Area 5: Pallava Guardian Boss & BossBar
	var boss := lvl.get_node_or_null("Enemies/BossEnemy") as EnemyBase
	_assert(boss != null, "Area 5: Pallava Guardian Boss present")
	_assert(not lvl.exit_portal.visible and not lvl.exit_portal.monitoring, "Area 5: ExitPortal locked before Boss defeat")

	lvl.player.global_position = Vector2(3160, 260)
	for _i in range(25):
		await get_tree().physics_frame
	if boss != null:
		boss.take_damage(1, lvl.player.global_position)
		await get_tree().process_frame
		_assert(lvl.game_hud.boss_box.visible, "Area 5: BossBar visible during Pallava Guardian fight")
		await _capture("l2_area5_boss.png")

		boss.take_damage(999, lvl.player.global_position)
		await get_tree().process_frame
		_assert(lvl.exit_portal.visible and lvl.exit_portal.monitoring, "Area 6: ExitPortal unlocks after Boss defeat")

	# Area 6: Cave Exit & Thanjavur Horizon
	lvl.player.global_position = Vector2(3680, 180)
	for _i in range(10):
		await get_tree().physics_frame
	await _capture("l2_area6_exit.png")

	_assert(lvl.exit_portal.next_level_scene == "res://scenes/levels/level_3_ruins.tscn", "Area 6: ExitPortal points to Level 3")
	GameManager.add_special_item("ancient_key", 2, 100)
	lvl.exit_portal.trigger_portal()
	await get_tree().process_frame
	_assert(GameManager.current_state == GameManager.GameState.VICTORY, "Area 6: ExitPortal completes Level 2")

	lvl.queue_free()
	get_tree().paused = false
	AudioManager.stop_all()
	await get_tree().process_frame
	print("=== LEVEL 2 DARK CAVE TEST END (failures=%d) ===" % _failures)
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
