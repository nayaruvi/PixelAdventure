extends CharacterBody2D
class_name EnemyBase
## Reusable base class for all enemies in Pixel Adventure.
## Provides AI state machine, player detection, health, knockback, contact/attack damage, and death.

enum AIState {
	PATROL,
	CHASE,
	ATTACK,
	HURT,
	DEAD,
}

signal health_changed(current: int, max_hp: int)
signal died(enemy: EnemyBase)

const SFX_HIT: String = "res://assets/audio/sfx/enemy_hit.wav"
const SFX_DIE: String = "res://assets/audio/sfx/enemy_die.wav"

@export_group("Stats")
@export var max_health: int = 3
@export var move_speed: float = 45.0
@export var chase_speed: float = 75.0
@export var attack_damage: int = 1
@export var attack_range: float = 28.0
@export var attack_cooldown: float = 1.1
@export var score_value: int = 50
@export var knockback_resistance: float = 0.0
@export var gravity_scale: float = 1.0
@export var patrol_distance: float = 64.0
@export var contact_damage_enabled: bool = true

var current_state: AIState = AIState.PATROL
var current_health: int = 3

var _spawn_position: Vector2 = Vector2.ZERO
var _facing: float = 1.0
var _target_player: Node2D = null
var _attack_cooldown_timer: float = 0.0
var _hurt_timer: float = 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var detection_area: Area2D = get_node_or_null("DetectionArea") as Area2D
@onready var hitbox: Area2D = get_node_or_null("Hitbox") as Area2D
@onready var ledge_ray: RayCast2D = get_node_or_null("LedgeRay") as RayCast2D


func _ready() -> void:
	add_to_group("enemies")
	_spawn_position = global_position
	current_health = max_health

	if detection_area != null:
		detection_area.body_entered.connect(_on_detection_body_entered)
		detection_area.body_exited.connect(_on_detection_body_exited)
	if hitbox != null:
		hitbox.body_entered.connect(_on_hitbox_body_entered)
	if sprite != null:
		sprite.animation_finished.connect(_on_animation_finished)

	_play_anim(&"move")


func _physics_process(delta: float) -> void:
	if current_state == AIState.DEAD:
		return

	_attack_cooldown_timer = maxf(_attack_cooldown_timer - delta, 0.0)

	if not is_zero_approx(gravity_scale) and not is_on_floor():
		velocity += get_gravity() * gravity_scale * delta

	match current_state:
		AIState.HURT:
			_hurt_timer = maxf(_hurt_timer - delta, 0.0)
			velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
			if _hurt_timer <= 0.0:
				current_state = AIState.CHASE if _is_player_valid() else AIState.PATROL
				_play_anim(&"move")
		AIState.ATTACK:
			_behave_attack(delta)
		AIState.CHASE:
			if not _is_player_valid():
				current_state = AIState.PATROL
			else:
				_behave_chase(delta)
		AIState.PATROL:
			if _is_player_valid():
				current_state = AIState.CHASE
			else:
				_behave_patrol(delta)

	move_and_slide()
	_check_contact_damage()


func _behave_patrol(_delta: float) -> void:
	velocity.x = _facing * move_speed
	_play_anim(&"move")

	if is_on_wall() or _is_at_ledge():
		_flip_direction()
	elif absf(global_position.x - _spawn_position.x) > patrol_distance:
		if signf(global_position.x - _spawn_position.x) == _facing:
			_flip_direction()


func _behave_chase(_delta: float) -> void:
	if not _is_player_valid():
		return
	var dx: float = _target_player.global_position.x - global_position.x
	if absf(dx) > 4.0:
		_set_facing(signf(dx))

	var dist: float = global_position.distance_to(_target_player.global_position)
	if dist <= attack_range and _attack_cooldown_timer <= 0.0:
		_start_attack()
		return

	if _is_at_ledge():
		velocity.x = 0.0
		_play_anim(&"idle")
	else:
		velocity.x = _facing * chase_speed
		_play_anim(&"move")


func _behave_attack(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)


func _start_attack() -> void:
	if current_state == AIState.DEAD:
		return
	current_state = AIState.ATTACK
	_attack_cooldown_timer = attack_cooldown
	_play_anim(&"attack")
	_perform_attack()


func _perform_attack() -> void:
	pass


func _on_attack_finished() -> void:
	current_state = AIState.CHASE if _is_player_valid() else AIState.PATROL
	_play_anim(&"move")


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> bool:
	if current_state == AIState.DEAD or amount <= 0:
		return false

	current_health = maxi(current_health - amount, 0)
	health_changed.emit(current_health, max_health)

	var kb_scale: float = clampf(1.0 - knockback_resistance, 0.0, 1.0)
	var kb_dir: float = signf(global_position.x - source_position.x)
	if is_zero_approx(kb_dir):
		kb_dir = -_facing
	velocity.x = kb_dir * 140.0 * kb_scale
	if not is_zero_approx(gravity_scale):
		velocity.y = -110.0 * kb_scale

	if current_health <= 0:
		_die()
	else:
		current_state = AIState.HURT
		_hurt_timer = 0.22
		_play_anim(&"hurt")
		_play_sfx(SFX_HIT, 0.08)

	return true


func _die() -> void:
	current_state = AIState.DEAD
	velocity = Vector2.ZERO
	collision_layer = 0
	if hitbox != null:
		hitbox.set_deferred("monitoring", false)
	if detection_area != null:
		detection_area.set_deferred("monitoring", false)
	if GameManager != null:
		GameManager.add_score(score_value)
	_play_anim(&"death")
	_play_sfx(SFX_DIE, 0.06)
	died.emit(self)


func _check_contact_damage() -> void:
	if not contact_damage_enabled or hitbox == null or current_state == AIState.DEAD:
		return
	for body in hitbox.get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("take_damage"):
			body.take_damage(attack_damage, global_position)


func _on_hitbox_body_entered(body: Node2D) -> void:
	if current_state == AIState.DEAD or not contact_damage_enabled:
		return
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(attack_damage, global_position)


func _on_detection_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_target_player = body


func _on_detection_body_exited(body: Node2D) -> void:
	if body == _target_player:
		_target_player = null


func _on_animation_finished() -> void:
	if sprite == null:
		return
	match sprite.animation:
		&"death":
			queue_free()
		&"attack", &"cast":
			if current_state == AIState.ATTACK:
				_on_attack_finished()


func _set_facing(dir: float) -> void:
	if is_zero_approx(dir):
		return
	_facing = signf(dir)
	if sprite != null:
		sprite.flip_h = (_facing < 0.0)
	if ledge_ray != null:
		ledge_ray.position.x = _facing * 10.0


func _flip_direction() -> void:
	_set_facing(-_facing)


func _is_at_ledge() -> bool:
	if ledge_ray == null or not is_on_floor():
		return false
	return not ledge_ray.is_colliding()


func _is_player_valid() -> bool:
	return _target_player != null and is_instance_valid(_target_player)


func _play_anim(anim_name: StringName) -> void:
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(anim_name):
		if sprite.animation != anim_name or not sprite.is_playing():
			sprite.play(anim_name)


func _play_sfx(path: String, pitch_variance: float = 0.05) -> void:
	if AudioManager != null:
		AudioManager.play_sfx(path, pitch_variance)
