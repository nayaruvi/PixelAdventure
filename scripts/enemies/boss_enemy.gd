extends EnemyBase
## Boss Enemy: multi-phase Ancient Ruins guardian with cleave charges and Phase 2 projectiles.

signal boss_health_changed(current: int, max_hp: int)
signal boss_defeated

const PROJECTILE_SCENE: PackedScene = preload("res://scenes/enemies/boss_projectile.tscn")

@export var allow_projectiles: bool = true

var _attack_counter: int = 0
var _phase_two: bool = false


func is_boss() -> bool:
	return true


func _ready() -> void:
	super._ready()
	health_changed.connect(_on_boss_hp_changed)
	died.connect(func(_e): boss_defeated.emit())


func _on_boss_hp_changed(cur: int, max_hp: int) -> void:
	boss_health_changed.emit(cur, max_hp)
	if not _phase_two and cur <= int(max_hp * 0.5) and cur > 0:
		_phase_two = true
		chase_speed *= 1.35
		attack_cooldown *= 0.75


func _behave_chase(_delta: float) -> void:
	if not _is_player_valid():
		return
	var dx: float = _target_player.global_position.x - global_position.x
	if absf(dx) > 4.0:
		_set_facing(signf(dx))

	var dist: float = global_position.distance_to(_target_player.global_position)
	var trigger_range: float = attack_range if not _phase_two else attack_range + 75.0
	if dist <= trigger_range and _attack_cooldown_timer <= 0.0:
		_start_attack()
		return

	if _is_blocked_by_wall() or _is_at_ledge():
		velocity.x = 0.0
		_play_anim(&"idle")
	else:
		velocity.x = _facing * chase_speed
		_play_anim(&"run" if _rig != null else &"move")


func _perform_attack() -> void:
	_attack_counter += 1
	if allow_projectiles and _phase_two and _attack_counter % 2 == 0 and _is_player_valid():
		_play_anim(&"cast")
		_fire_projectile()
	else:
		# Heavy cleave lunge
		velocity.x = _facing * chase_speed * 1.9
		if _is_player_valid() and global_position.distance_to(_target_player.global_position) <= attack_range + 12.0:
			if _target_player.has_method("take_damage"):
				_target_player.take_damage(attack_damage, global_position)


func _fire_projectile() -> void:
	if PROJECTILE_SCENE == null or not _is_player_valid() or current_state == AIState.DEAD:
		return
	var proj := PROJECTILE_SCENE.instantiate()
	proj.global_position = global_position + Vector2(_facing * 16.0, -4.0)
	proj.direction = (_target_player.global_position - proj.global_position).normalized()
	get_parent().add_child(proj)


func _die() -> void:
	get_tree().call_group("boss_projectiles", "queue_free")
	super._die()
