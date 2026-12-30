extends Node
## Automated Milestone 3 verification suite.
## Tests all 5 enemy types, boss projectiles cleanup, collectibles (no double-collect),
## health pickups, checkpoints, spikes, moving platforms, and exit portal.

var _failures: int = 0


func _ready() -> void:
	print("=== MILESTONE 3 TEST SUITE START ===")
	GameManager.start_new_game(1)
	var packed := load("res://scenes/levels/combat_test_arena.tscn") as PackedScene
	_assert(packed != null, "combat_test_arena.tscn loads cleanly")
	if packed == null:
		get_tree().quit(1)
		return

	var arena := packed.instantiate()
	add_child(arena)
	await get_tree().process_frame
	for _i in range(5):
		await get_tree().physics_frame

	await _test_enemies(arena)
	await _test_collectibles_and_objects(arena)

	arena.queue_free()
	await get_tree().process_frame
	AudioManager.stop_all()
	await get_tree().process_frame
	print("=== MILESTONE 3 TEST SUITE END (failures=%d) ===" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("ASSERT FAILED: " + msg)
		print("FAIL: " + msg)
		_failures += 1
	else:
		print("PASS: " + msg)


func _test_enemies(arena: Node) -> void:
	var names: Array[String] = ["SlimeEnemy", "FlyingEnemy", "PatrolEnemy", "StrongEnemy", "BossEnemy"]
	for ename in names:
		var enemy := arena.get_node_or_null("Enemies/" + ename) as EnemyBase
		_assert(enemy != null, "%s exists and inherits EnemyBase" % ename)
		if enemy != null:
			_assert(enemy.global_position.y < 320.0, "%s did not fall through floor" % ename)
			var hp_before: int = enemy.current_health
			var hit_ok: bool = enemy.take_damage(1, enemy.global_position + Vector2(-20, 0))
			_assert(hit_ok and enemy.current_health == hp_before - 1, "%s takes damage cleanly" % ename)

	var boss := arena.get_node_or_null("Enemies/BossEnemy") as EnemyBase
	var player := arena.get_node_or_null("Player") as PlayerController
	if boss != null and player != null:
		boss._target_player = player
		boss.take_damage(8, boss.global_position + Vector2(-20, 0))
		_assert(boss._phase_two == true, "BossEnemy enters Phase 2 below 50% HP")
		boss._fire_projectile()
		_assert(get_tree().get_nodes_in_group("boss_projectiles").size() >= 1, "BossEnemy fires projectile")
		boss.take_damage(100, boss.global_position + Vector2(-20, 0))
		await get_tree().process_frame
		_assert(get_tree().get_nodes_in_group("boss_projectiles").size() == 0, "Boss death cleans up projectiles")
		_assert(boss.current_state == EnemyBase.AIState.DEAD, "Boss enters DEAD state and cannot attack")


func _test_collectibles_and_objects(arena: Node) -> void:
	var player := arena.get_node_or_null("Player") as PlayerController
	_assert(player != null, "Player exists in CombatTestArena")
	if player == null:
		return

	# Test Coin + no double-collect
	var coin := arena.get_node_or_null("Objects/Coin1") as CollectibleItem
	var coins_before: int = GameManager.coins
	var score_before: int = GameManager.score
	if coin != null:
		coin._on_body_entered(player)
		coin._on_body_entered(player)
		_assert(GameManager.coins == coins_before + 1, "Coin collected once even on double trigger")
		_assert(GameManager.score == score_before + coin.score_value, "Coin updates score")

	# Test Health Pickup
	player.take_damage(2, player.global_position + Vector2(10, 0))
	player._invincibility_timer = 0.0
	player._hurt_timer = 0.0
	var hp_after_hit: int = player.current_health
	var heart := arena.get_node_or_null("Objects/HealthPickup") as CollectibleItem
	if heart != null:
		heart._on_body_entered(player)
		_assert(player.current_health == hp_after_hit + 1, "HealthPickup heals player")

	# Test Checkpoint + Respawn
	var cp := arena.get_node_or_null("Objects/Checkpoint") as CheckpointFlag
	if cp != null:
		cp.activate()
		_assert(cp.is_activated and GameManager.has_checkpoint, "Checkpoint activates and updates GameManager")
		player.respawn(GameManager.checkpoint_position)
		_assert(player.current_health == player.max_health, "Respawn at checkpoint restores health")

	# Test Moving Platform physics
	var mp := arena.get_node_or_null("Environment/MovingPlatform") as MovingPlatform
	if mp != null:
		var start_x: float = mp.position.x
		for _i in range(10):
			await get_tree().physics_frame
		_assert(not is_equal_approx(mp.position.x, start_x), "MovingPlatform moves smoothly in physics")

	# Test Spikes damage
	var spikes := arena.get_node_or_null("Objects/Spikes1") as Area2D
	if spikes != null:
		var hp_pre_spike: int = player.current_health
		player._on_hurtbox_area_entered(spikes)
		_assert(player.current_health < hp_pre_spike, "Spikes deal damage to player")

	# Test Exit Portal
	var portal := arena.get_node_or_null("Objects/ExitPortal") as ExitPortal
	if portal != null:
		portal.trigger_portal()
		_assert(GameManager.current_state == GameManager.GameState.VICTORY, "ExitPortal completes level")
