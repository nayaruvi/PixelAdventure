extends CharacterBody2D
class_name PlayerController
## Complete 2D platformer player controller with state machine, animations,
## coyote time, jump buffering, double jump, melee hitbox, knockback, and i-frames.

enum State {
	IDLE,
	WALK,
	RUN,
	JUMP,
	DOUBLE_JUMP,
	FALL,
	LAND,
	ATTACK,
	HURT,
	DEAD,
}

signal state_changed(new_state: State)
signal health_changed(current: int, max_hp: int)
signal attack_started
signal damaged(amount: int)
signal died

const SFX_JUMP: String = "res://assets/audio/sfx/jump.wav"
const SFX_LAND: String = "res://assets/audio/sfx/land.wav"
const SFX_ATTACK: String = "res://assets/audio/sfx/attack.wav"
const SFX_HURT: String = "res://assets/audio/sfx/hurt.wav"
const SFX_DEATH: String = "res://assets/audio/sfx/death.wav"

@export_group("Movement")
@export var walk_speed: float = 140.0
@export var run_speed: float = 225.0
@export var acceleration: float = 1200.0
@export var friction: float = 1400.0
@export var air_acceleration: float = 900.0
@export var jump_velocity: float = -335.0
@export var double_jump_velocity: float = -295.0
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12

@export_group("Combat & Health")
@export var max_health: int = 5
@export var attack_damage: int = 1
@export var attack_cooldown: float = 0.35
@export var invincibility_duration: float = 1.0
@export var hurt_duration: float = 0.24
@export var knockback_velocity: Vector2 = Vector2(180.0, -190.0)
@export var sync_with_game_manager: bool = true

@export_group("Camera Limits")
@export var camera_limit_left: int = -100000
@export var camera_limit_top: int = -100000
@export var camera_limit_right: int = 100000
@export var camera_limit_bottom: int = 100000

var current_state: State = State.IDLE
var current_health: int = 5

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _attack_cooldown_timer: float = 0.0
var _invincibility_timer: float = 0.0
var _hurt_timer: float = 0.0
var _can_double_jump: bool = true
var _was_on_floor: bool = false
var _facing: float = 1.0
var _hit_targets: Array[Node] = []

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_pivot: Node2D = $AttackPivot
@onready var attack_hitbox: Area2D = $AttackPivot/AttackHitbox
@onready var hurtbox: Area2D = $Hurtbox
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	current_health = max_health
	if sync_with_game_manager and GameManager != null:
		GameManager.max_health = max_health
		GameManager.set_health(current_health)

	_apply_camera_limits()

	attack_hitbox.monitoring = false
	attack_hitbox.body_entered.connect(_on_attack_hitbox_body_entered)
	attack_hitbox.area_entered.connect(_on_attack_hitbox_area_entered)
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	hurtbox.body_entered.connect(_on_hurtbox_body_entered)

	sprite.animation_finished.connect(_on_animation_finished)
	sprite.frame_changed.connect(_on_animation_frame_changed)
	_enter_state(State.IDLE)


func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_update_invincibility_visuals()

	if current_state == State.DEAD:
		_apply_gravity(delta)
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		move_and_slide()
		return

	_apply_gravity(delta)

	if current_state == State.HURT:
		velocity.x = move_toward(velocity.x, 0.0, friction * 0.4 * delta)
		move_and_slide()
		_was_on_floor = is_on_floor()
		return

	_handle_attack_input()
	_handle_jump_input()
	_handle_horizontal_movement(delta)

	move_and_slide()

	_update_state_machine()
	_was_on_floor = is_on_floor()


func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
		_can_double_jump = true
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)

	_attack_cooldown_timer = maxf(_attack_cooldown_timer - delta, 0.0)
	_invincibility_timer = maxf(_invincibility_timer - delta, 0.0)

	if current_state == State.HURT:
		_hurt_timer = maxf(_hurt_timer - delta, 0.0)
		if _hurt_timer <= 0.0:
			_enter_state(State.IDLE if is_on_floor() else State.FALL)


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta


func _handle_attack_input() -> void:
	if current_state == State.ATTACK:
		return
	if Input.is_action_just_pressed("attack") and _attack_cooldown_timer <= 0.0:
		start_attack()


func start_attack() -> void:
	if current_state in [State.DEAD, State.HURT, State.ATTACK]:
		return
	if _attack_cooldown_timer > 0.0:
		return

	_attack_cooldown_timer = attack_cooldown
	_hit_targets.clear()
	_enter_state(State.ATTACK)
	attack_started.emit()
	_play_sfx(SFX_ATTACK, 0.06)


func _handle_jump_input() -> void:
	if current_state == State.ATTACK:
		return

	if _jump_buffer_timer > 0.0:
		if _coyote_timer > 0.0:
			velocity.y = jump_velocity
			_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			_enter_state(State.JUMP)
			_play_sfx(SFX_JUMP, 0.04)
		elif _can_double_jump:
			velocity.y = double_jump_velocity
			_can_double_jump = false
			_jump_buffer_timer = 0.0
			_enter_state(State.DOUBLE_JUMP)
			_play_sfx(SFX_JUMP, 0.08)

	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= 0.5


func _handle_horizontal_movement(delta: float) -> void:
	var direction: float = Input.get_axis("move_left", "move_right")
	var is_running: bool = Input.is_action_pressed("run")
	var target_speed: float = run_speed if is_running else walk_speed

	# Slow horizontal control slightly during ground attack for crisp feel.
	if current_state == State.ATTACK and is_on_floor():
		target_speed *= 0.35

	if not is_zero_approx(direction):
		if current_state != State.ATTACK:
			_set_facing(signf(direction))
		var accel: float = acceleration if is_on_floor() else air_acceleration
		velocity.x = move_toward(velocity.x, direction * target_speed, accel * delta)
	else:
		var decel: float = friction if is_on_floor() else air_acceleration * 0.5
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)


func _update_state_machine() -> void:
	if current_state in [State.ATTACK, State.HURT, State.DEAD]:
		return

	var on_floor_now: bool = is_on_floor()

	# Detect landing from air
	if on_floor_now and not _was_on_floor:
		_play_sfx(SFX_LAND, 0.05, -4.0)
		if absf(velocity.x) < 10.0:
			_enter_state(State.LAND)
			return

	if not on_floor_now:
		if velocity.y < 0.0:
			if current_state != State.DOUBLE_JUMP and current_state != State.JUMP:
				_enter_state(State.JUMP)
		else:
			_enter_state(State.FALL)
		return

	# On floor
	if current_state == State.LAND:
		if absf(velocity.x) > 15.0:
			_enter_state(State.RUN if Input.is_action_pressed("run") else State.WALK)
		return

	if absf(velocity.x) > 10.0:
		_enter_state(State.RUN if Input.is_action_pressed("run") else State.WALK)
	else:
		_enter_state(State.IDLE)


func _enter_state(new_state: State) -> void:
	if current_state == new_state and sprite.is_playing():
		return
	current_state = new_state

	if new_state != State.ATTACK and attack_hitbox.monitoring:
		attack_hitbox.set_deferred("monitoring", false)

	match new_state:
		State.IDLE:
			sprite.play(&"idle")
		State.WALK:
			sprite.play(&"walk")
		State.RUN:
			sprite.play(&"run")
		State.JUMP:
			sprite.play(&"jump")
		State.DOUBLE_JUMP:
			sprite.play(&"double_jump")
		State.FALL:
			sprite.play(&"fall")
		State.LAND:
			sprite.play(&"land")
		State.ATTACK:
			sprite.play(&"attack")
		State.HURT:
			sprite.play(&"hurt")
		State.DEAD:
			sprite.play(&"death")

	state_changed.emit(new_state)


func _set_facing(dir: float) -> void:
	if is_zero_approx(dir):
		return
	_facing = signf(dir)
	sprite.flip_h = (_facing < 0.0)
	attack_pivot.scale.x = -1.0 if _facing < 0.0 else 1.0


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> bool:
	if current_state == State.DEAD or _invincibility_timer > 0.0 or amount <= 0:
		return false

	current_health = maxi(current_health - amount, 0)
	health_changed.emit(current_health, max_health)
	damaged.emit(amount)

	if sync_with_game_manager and GameManager != null:
		GameManager.set_health(current_health)

	# Knockback away from damage source
	var kb_dir: float = signf(global_position.x - source_position.x)
	if is_zero_approx(kb_dir):
		kb_dir = -_facing
	velocity = Vector2(kb_dir * knockback_velocity.x, knockback_velocity.y)

	attack_hitbox.set_deferred("monitoring", false)

	if current_health <= 0:
		_die()
	else:
		_invincibility_timer = invincibility_duration
		_hurt_timer = hurt_duration
		_enter_state(State.HURT)
		_play_sfx(SFX_HURT, 0.05)

	return true


func heal(amount: int) -> void:
	if current_state == State.DEAD or amount <= 0:
		return
	current_health = mini(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)
	if sync_with_game_manager and GameManager != null:
		GameManager.set_health(current_health)


func _die() -> void:
	_invincibility_timer = 0.0
	sprite.modulate.a = 1.0
	hurtbox.set_deferred("monitoring", false)
	_enter_state(State.DEAD)
	_play_sfx(SFX_DEATH, 0.0)
	died.emit()


func respawn(spawn_position: Vector2) -> void:
	global_position = spawn_position
	velocity = Vector2.ZERO
	current_health = max_health
	_invincibility_timer = 0.0
	_hurt_timer = 0.0
	_attack_cooldown_timer = 0.0
	_can_double_jump = true
	sprite.modulate.a = 1.0
	attack_hitbox.monitoring = false
	hurtbox.monitoring = true
	if sync_with_game_manager and GameManager != null:
		GameManager.set_health(current_health)
		GameManager.set_game_state(GameManager.GameState.PLAYING)
	health_changed.emit(current_health, max_health)
	_enter_state(State.IDLE)


func _update_invincibility_visuals() -> void:
	if _invincibility_timer > 0.0 and current_state != State.DEAD:
		var blink: float = 0.35 if int(_invincibility_timer * 18.0) % 2 == 0 else 1.0
		sprite.modulate.a = blink
	else:
		sprite.modulate.a = 1.0


func _on_animation_frame_changed() -> void:
	if current_state != State.ATTACK:
		return
	var active: bool = sprite.frame in [1, 2]
	attack_hitbox.monitoring = active
	if active:
		_scan_attack_overlaps()


func _on_animation_finished() -> void:
	match sprite.animation:
		&"attack":
			attack_hitbox.monitoring = false
			if current_state == State.ATTACK:
				_enter_state(State.IDLE if is_on_floor() else State.FALL)
		&"land":
			if current_state == State.LAND:
				_enter_state(State.IDLE if absf(velocity.x) < 10.0 else State.WALK)
		&"double_jump":
			if current_state == State.DOUBLE_JUMP and not is_on_floor():
				_enter_state(State.FALL if velocity.y >= 0.0 else State.JUMP)
		&"death":
			if sync_with_game_manager and GameManager != null:
				GameManager.trigger_game_over()


func _scan_attack_overlaps() -> void:
	for body in attack_hitbox.get_overlapping_bodies():
		_try_damage_target(body)
	for area in attack_hitbox.get_overlapping_areas():
		_try_damage_target(area)


func _on_attack_hitbox_body_entered(body: Node2D) -> void:
	_try_damage_target(body)


func _on_attack_hitbox_area_entered(area: Area2D) -> void:
	_try_damage_target(area)


func _try_damage_target(target: Node) -> void:
	if target == null or target == self:
		return
	var victim: Node = target
	if not victim.has_method("take_damage") and victim.get_parent() != null and victim.get_parent().has_method("take_damage"):
		victim = victim.get_parent()
	if victim == self or victim in _hit_targets:
		return
	if victim.has_method("take_damage"):
		_hit_targets.append(victim)
		victim.take_damage(attack_damage, global_position)


func _on_hurtbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("hazard"):
		var dmg: int = int(area.get_meta("damage", 1))
		take_damage(dmg, area.global_position)


func _on_hurtbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("hazard"):
		var dmg: int = int(body.get_meta("damage", 1))
		take_damage(dmg, body.global_position)


func set_camera_limits(left: int, top: int, right: int, bottom: int) -> void:
	camera_limit_left = left
	camera_limit_top = top
	camera_limit_right = right
	camera_limit_bottom = bottom
	_apply_camera_limits()


func _apply_camera_limits() -> void:
	if camera == null:
		return
	camera.limit_left = camera_limit_left
	camera.limit_top = camera_limit_top
	camera.limit_right = camera_limit_right
	camera.limit_bottom = camera_limit_bottom


func get_state_name() -> String:
	return State.keys()[current_state]


func _play_sfx(path: String, pitch_variance: float = 0.05, volume_db: float = 0.0) -> void:
	if AudioManager != null:
		AudioManager.play_sfx(path, pitch_variance, volume_db)
