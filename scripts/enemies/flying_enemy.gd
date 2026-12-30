extends EnemyBase
## Flying Enemy: hovers with a sine-wave patrol and swoops toward the player in 2D air space.

var _hover_time: float = 0.0


func _ready() -> void:
	gravity_scale = 0.0
	super._ready()


func _behave_patrol(delta: float) -> void:
	_hover_time += delta * 3.0
	velocity.x = _facing * move_speed
	velocity.y = sin(_hover_time) * 28.0
	_play_anim(&"move")

	if is_on_wall():
		_flip_direction()
	elif absf(global_position.x - _spawn_position.x) > patrol_distance and signf(global_position.x - _spawn_position.x) == _facing:
		_flip_direction()


func _behave_chase(_delta: float) -> void:
	if not _is_player_valid():
		return
	var dir: Vector2 = (_target_player.global_position - global_position).normalized()
	_set_facing(dir.x)
	velocity = dir * chase_speed
	_play_anim(&"move")

	if global_position.distance_to(_target_player.global_position) <= attack_range and _attack_cooldown_timer <= 0.0:
		_start_attack()


func _perform_attack() -> void:
	if _is_player_valid():
		var dir: Vector2 = (_target_player.global_position - global_position).normalized()
		velocity = dir * chase_speed * 1.8
