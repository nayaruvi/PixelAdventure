extends EnemyBase
## Slime Enemy: hops periodically along the ground and lunges toward the player when close.

var _hop_timer: float = 0.4


func _behave_patrol(delta: float) -> void:
	_hop_timer -= delta
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
		if _hop_timer <= 0.0:
			_hop_timer = 1.0
			velocity = Vector2(_facing * move_speed, -170.0)
			_play_anim(&"move")
		else:
			_play_anim(&"idle")
	if is_on_wall() or _is_at_ledge():
		_flip_direction()
	elif absf(global_position.x - _spawn_position.x) > patrol_distance and signf(global_position.x - _spawn_position.x) == _facing:
		_flip_direction()


func _perform_attack() -> void:
	if is_on_floor():
		velocity = Vector2(_facing * chase_speed * 1.6, -190.0)
