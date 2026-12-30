extends Node
## Automated Milestone 2 verification suite.
## Tests all 10 player animations, state machine, melee hitbox single-hit, flipping, i-frames, knockback, death, and camera limits.

var _failures: int = 0


func _ready() -> void:
	print("=== MILESTONE 2 TEST SUITE START ===")
	var packed := load("res://scenes/levels/player_test.tscn") as PackedScene
	_assert(packed != null, "player_test.tscn loads cleanly")
	if packed == null:
		get_tree().quit(1)
		return

	var scene := packed.instantiate()
	add_child(scene)
	await get_tree().process_frame

	var player := scene.get_node_or_null("Player") as PlayerController
	_assert(player != null, "PlayerController instantiated in player_test.tscn")

	if player != null:
		await _test_animations(player)
		_test_camera_limits(player)
		_test_flipping(player)
		await _test_attack_single_hit(player, scene)
		_test_damage_iframes_and_death(player)
		_test_respawn(player)

	scene.queue_free()
	await get_tree().process_frame
	AudioManager.stop_all()
	print("=== MILESTONE 2 TEST SUITE END (failures=%d) ===" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("ASSERT FAILED: " + msg)
		print("FAIL: " + msg)
		_failures += 1
	else:
		print("PASS: " + msg)


func _test_animations(player: PlayerController) -> void:
	var required_anims: Array[StringName] = [
		&"idle", &"walk", &"run", &"jump", &"double_jump",
		&"fall", &"land", &"attack", &"hurt", &"death",
	]
	var sf: SpriteFrames = player.sprite.sprite_frames
	_assert(sf != null, "Player has SpriteFrames resource")
	for anim_name in required_anims:
		_assert(sf.has_animation(anim_name), "SpriteFrames has animation '%s'" % anim_name)
		_assert(sf.get_frame_count(anim_name) >= 2, "Animation '%s' has >= 2 frames" % anim_name)


func _test_camera_limits(player: PlayerController) -> void:
	_assert(player.camera.limit_left == -200, "Camera limit_left applied (-200)")
	_assert(player.camera.limit_right == 900, "Camera limit_right applied (900)")
	player.set_camera_limits(-100, -50, 1200, 400)
	_assert(player.camera.limit_right == 1200 and player.camera.limit_bottom == 400, "set_camera_limits() updates Camera2D")


func _test_flipping(player: PlayerController) -> void:
	player._set_facing(-1.0)
	_assert(player.sprite.flip_h == true and player.attack_pivot.scale.x == -1.0, "Facing left flips sprite and AttackPivot")
	player._set_facing(1.0)
	_assert(player.sprite.flip_h == false and player.attack_pivot.scale.x == 1.0, "Facing right restores sprite and AttackPivot")


func _test_attack_single_hit(player: PlayerController, scene: Node) -> void:
	var dummy := scene.get_node("Environment/TestDummyRight")
	player.global_position = dummy.global_position + Vector2(-14, 0)
	player._set_facing(1.0)

	player.start_attack()
	_assert(player.current_state == PlayerController.State.ATTACK, "start_attack() enters ATTACK state")

	# Attempt immediate second attack - must be blocked
	var prev_cd: float = player._attack_cooldown_timer
	player.start_attack()
	_assert(is_equal_approx(player._attack_cooldown_timer, prev_cd), "Cannot trigger second attack during active attack/cooldown")

	# Wait for attack animation to complete and verify dummy was hit at most once
	await get_tree().create_timer(0.35).timeout
	_assert(dummy.hit_count == 1, "Attack hitbox damages dummy right exactly once per attack (hits=%d)" % dummy.hit_count)

	# Test attacking left
	var dummy_left := scene.get_node("Environment/TestDummyLeft")
	player.global_position = dummy_left.global_position + Vector2(14, 0)
	player._set_facing(-1.0)
	player._attack_cooldown_timer = 0.0
	player.start_attack()
	await get_tree().create_timer(0.35).timeout
	_assert(dummy_left.hit_count == 1, "Attack hitbox damages dummy left when facing left (hits=%d)" % dummy_left.hit_count)


func _test_damage_iframes_and_death(player: PlayerController) -> void:
	var start_hp: int = player.current_health
	var hit1: bool = player.take_damage(1, player.global_position + Vector2(20, 0))
	_assert(hit1 and player.current_health == start_hp - 1, "take_damage() reduces health")
	_assert(player.current_state == PlayerController.State.HURT, "take_damage() enters HURT state")
	_assert(player.velocity.x < 0.0 and player.velocity.y < 0.0, "take_damage() applies knockback away from source")

	var hit2: bool = player.take_damage(1, player.global_position + Vector2(20, 0))
	_assert(not hit2 and player.current_health == start_hp - 1, "Invincibility frames block immediate second hit")

	# Bypass i-frames to test death
	player._invincibility_timer = 0.0
	player._hurt_timer = 0.0
	var lethal: bool = player.take_damage(player.current_health, player.global_position + Vector2(20, 0))
	_assert(lethal and player.current_state == PlayerController.State.DEAD, "Lethal damage enters DEAD state")


func _test_respawn(player: PlayerController) -> void:
	var spawn := Vector2(140, 260)
	player.respawn(spawn)
	_assert(player.current_state == PlayerController.State.IDLE, "respawn() resets state to IDLE")
	_assert(player.current_health == player.max_health, "respawn() restores full health")
	_assert(player.global_position == spawn and player.hurtbox.monitoring, "respawn() moves player and re-enables hurtbox")
