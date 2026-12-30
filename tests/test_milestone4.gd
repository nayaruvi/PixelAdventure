extends Node
## Automated Milestone 4 verification + live screenshot capture for all 3 levels.

const ARTIFACT_DIR: String = "C:/Users/MANIKANDAN/.gemini/antigravity/brain/61f6f9a1-2fbd-4b84-a27c-dc8c7d8c7cc9"
var _failures: int = 0


func _ready() -> void:
	print("=== MILESTONE 4 TEST SUITE START ===")
	await _verify_level("res://scenes/levels/level_1_forest.tscn", 1, "level_1_forest.png", false)
	await _verify_level("res://scenes/levels/level_2_cave.tscn", 2, "level_2_cave.png", false)
	await _verify_level("res://scenes/levels/level_3_ruins.tscn", 3, "level_3_ruins.png", true)

	AudioManager.stop_all()
	await get_tree().process_frame
	print("=== MILESTONE 4 TEST SUITE END (failures=%d) ===" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("ASSERT FAILED: " + msg)
		print("FAIL: " + msg)
		_failures += 1
	else:
		print("PASS: " + msg)


func _verify_level(scene_path: String, expected_id: int, screenshot_name: String, has_boss: bool) -> void:
	var packed := load(scene_path) as PackedScene
	_assert(packed != null, "%s loads cleanly" % scene_path)
	if packed == null:
		return

	var level := packed.instantiate() as LevelBase
	_assert(level != null, "%s instantiates as LevelBase" % scene_path)
	add_child(level)

	# Step physics so player lands solidly on TileMapLayer
	for _i in range(15):
		await get_tree().physics_frame
	await get_tree().process_frame

	_assert(level.level_id == expected_id, "Level %d ID matches" % expected_id)
	var tm := level.get_node_or_null("Terrain") as TileMapLayer
	_assert(tm != null and tm.get_used_cells().size() > 50, "Level %d has populated TileMapLayer" % expected_id)
	var player := level.get_node_or_null("Player") as PlayerController
	_assert(player != null and player.is_on_floor(), "Level %d Player spawns cleanly on floor" % expected_id)
	var enemies := level.get_node_or_null("Enemies")
	_assert(enemies != null and enemies.get_child_count() >= 4, "Level %d has >= 4 enemies" % expected_id)
	var cp := level.get_node_or_null("Objects/Checkpoint") as CheckpointFlag
	_assert(cp != null, "Level %d has Checkpoint" % expected_id)
	var portal := level.get_node_or_null("Objects/ExitPortal") as ExitPortal
	_assert(portal != null, "Level %d has ExitPortal" % expected_id)

	if portal != null and not portal.next_level_scene.is_empty():
		_assert(ResourceLoader.exists(portal.next_level_scene), "Level %d next_level_scene exists: %s" % [expected_id, portal.next_level_scene])

	if has_boss:
		var boss := level.get_node_or_null("Enemies/BossEnemy") as EnemyBase
		_assert(boss != null, "Level 3 has BossEnemy")
		_assert(portal != null and not portal.visible, "Level 3 ExitPortal starts locked before boss defeat")
		if boss != null:
			boss.take_damage(999, boss.global_position)
			await get_tree().process_frame
			_assert(portal != null and portal.visible, "Level 3 ExitPortal unlocks after boss defeat")

	# Capture screenshot if running with a real display (not headless dummy)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		if img != null:
			var out_path: String = ARTIFACT_DIR + "/" + screenshot_name
			img.save_png(out_path)
			print("Saved screenshot: ", out_path)

	level.queue_free()
	await get_tree().process_frame
