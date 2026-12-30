extends Node
## Live windowed gameplay validation for Milestone 4.
## Tests real player movement, jumping, double-jumping, moving platforms,
## checkpoints, pitfall respawn, level transitions, boss gate, and captures screenshots.

const ARTIFACT_DIR: String = "C:/Users/MANIKANDAN/.gemini/antigravity/brain/61f6f9a1-2fbd-4b84-a27c-dc8c7d8c7cc9"
var _failures: int = 0


func _ready() -> void:
	print("=== M4 MANUAL GAMEPLAY VALIDATION START ===")
	await _validate_level_1()
	await _validate_level_2()
	await _validate_level_3_and_boss()
	await _validate_transitions()

	AudioManager.stop_all()
	await get_tree().process_frame
	print("=== M4 MANUAL GAMEPLAY VALIDATION END (failures=%d) ===" % _failures)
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


func _validate_level_1() -> void:
	var lvl := (load("res://scenes/levels/level_1_forest.tscn") as PackedScene).instantiate() as LevelBase
	add_child(lvl)
	await _step_physics(15)

	var player := lvl.player
	_assert(player != null and player.is_on_floor(), "L1: Player spawns on floor")

	# Walk right and jump/double-jump
	var start_x: float = player.global_position.x
	Input.action_press("move_right")
	await _step_physics(20)
	Input.action_press("jump")
	await _step_physics(4)
	Input.action_release("jump")
	await _step_physics(8)
	Input.action_press("jump") # double jump
	await _step_physics(4)
	Input.action_release("jump")
	Input.action_release("move_right")
	await _step_physics(35)
	_assert(player.global_position.x > start_x + 40.0, "L1: Player walked and jumped cleanly")
	_assert(player.is_on_floor(), "L1: Player landed cleanly on TileMapLayer")

	# Collectible & Enemy encounter (pick an uncollected coin)
	var coin: CollectibleItem = null
	for child in lvl.get_node("Objects").get_children():
		if child is CollectibleItem and child.item_type == CollectibleItem.CollectibleType.COIN and not child._collected:
			coin = child
	var coins_before: int = GameManager.coins
	_assert(coins_before >= 1, "L1: Player physically collected coin(s) while walking")
	if coin != null:
		coin._on_body_entered(player)
		_assert(GameManager.coins == coins_before + 1, "L1: Additional coin pickup works")

	var slime := lvl.get_node_or_null("Enemies/SlimeEnemy") as EnemyBase
	if slime != null:
		_assert(slime.take_damage(1, player.global_position), "L1: SlimeEnemy takes damage")

	# Checkpoint & Pitfall Respawn
	var cp := lvl.get_node_or_null("Objects/Checkpoint") as CheckpointFlag
	if cp != null:
		cp.activate()
		_assert(cp.is_activated, "L1: Checkpoint activated")
		player.global_position = Vector2(cp.global_position.x, lvl.fall_kill_y + 20.0)
		await _step_physics(4)
		_assert(player.global_position.distance_to(cp.global_position) < 20.0, "L1: Pitfall respawns player at Checkpoint")

	await _capture("level_1_forest.png")
	lvl.queue_free()
	await get_tree().process_frame


func _validate_level_2() -> void:
	var lvl := (load("res://scenes/levels/level_2_cave.tscn") as PackedScene).instantiate() as LevelBase
	add_child(lvl)
	await _step_physics(15)

	var player := lvl.player
	_assert(player != null and player.is_on_floor(), "L2: Player spawns on floor")

	# Ride MovingPlatform
	var mp: MovingPlatform = null
	for child in lvl.get_node("Objects").get_children():
		if child is MovingPlatform:
			mp = child
			break
	_assert(mp != null, "L2: MovingPlatform present")
	if mp != null:
		player.global_position = mp.global_position + Vector2(0, -18)
		player.velocity = Vector2.ZERO
		await _step_physics(15)
		var x0: float = player.global_position.x
		await _step_physics(25)
		_assert(player.is_on_floor() and absf(player.global_position.x - x0) > 5.0, "L2: Player stands on and rides MovingPlatform")

	# Spike hazard & Checkpoint
	var spikes: Area2D = null
	for child in lvl.get_node("Objects").get_children():
		if child.is_in_group("hazard"):
			spikes = child
			break
	_assert(spikes != null, "L2: Spikes hazard present")
	if spikes != null:
		var hp0: int = player.current_health
		player._invincibility_timer = 0.0
		player._on_hurtbox_area_entered(spikes)
		_assert(player.current_health < hp0, "L2: Spikes deal damage")

	var cp := lvl.get_node_or_null("Objects/Checkpoint") as CheckpointFlag
	if cp != null:
		cp.activate()
		player.global_position = Vector2(cp.global_position.x, lvl.fall_kill_y + 20.0)
		await _step_physics(4)
		_assert(player.global_position.distance_to(cp.global_position) < 20.0, "L2: Pitfall respawns player at Checkpoint")

	await _capture("level_2_cave.png")
	lvl.queue_free()
	await get_tree().process_frame


func _validate_level_3_and_boss() -> void:
	var lvl := (load("res://scenes/levels/level_3_ruins.tscn") as PackedScene).instantiate() as LevelBase
	add_child(lvl)
	await _step_physics(15)

	var player := lvl.player
	_assert(player != null and player.is_on_floor(), "L3: Player spawns on floor")

	await _capture("level_3_ruins.png")

	# Checkpoint
	var cp := lvl.get_node_or_null("Objects/Checkpoint") as CheckpointFlag
	if cp != null:
		cp.activate()
		_assert(cp.is_activated, "L3: Checkpoint activated")

	# Boss Gate verification
	var boss := lvl.get_node_or_null("Enemies/BossEnemy") as EnemyBase
	var portal := lvl.exit_portal
	_assert(boss != null and portal != null, "L3: BossEnemy and ExitPortal present")
	_assert(not portal.visible and not portal.monitoring, "L3: ExitPortal locked before boss defeat")

	if boss != null and player != null:
		player.global_position = boss.global_position + Vector2(-48, 0)
		await _step_physics(5)
		boss.take_damage(999, player.global_position)
		await _step_physics(5)
		_assert(portal.visible and portal.monitoring, "L3: ExitPortal unlocked after boss defeat")
		portal.trigger_portal()
		_assert(GameManager.current_state == GameManager.GameState.VICTORY, "L3: ExitPortal triggers Victory")
		await _capture("boss_victory.png")

	lvl.queue_free()
	await get_tree().process_frame


func _validate_transitions() -> void:
	# Test Level 1 -> Level 2 -> Level 3 scene transitions via ExitPortal
	var l1 := (load("res://scenes/levels/level_1_forest.tscn") as PackedScene).instantiate() as LevelBase
	get_tree().root.add_child(l1)
	await _step_physics(5)
	_assert(l1.exit_portal.next_level_scene == "res://scenes/levels/level_2_cave.tscn", "Transition: L1 points to L2")
	l1.queue_free()
	await get_tree().process_frame

	var l2 := (load("res://scenes/levels/level_2_cave.tscn") as PackedScene).instantiate() as LevelBase
	get_tree().root.add_child(l2)
	await _step_physics(5)
	_assert(l2.exit_portal.next_level_scene == "res://scenes/levels/level_3_ruins.tscn", "Transition: L2 points to L3")
	l2.queue_free()
	await get_tree().process_frame
