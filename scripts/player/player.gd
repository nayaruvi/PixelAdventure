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
const EETTI_SPEAR_SCENE: PackedScene = preload("res://scenes/weapons/eetti_spear.tscn")
const THROWING_KNIFE_SCENE: PackedScene = preload("res://scenes/weapons/throwing_knife.tscn")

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
@export var knife_cooldown: float = 3.0
@export var invincibility_duration: float = 1.0
@export var hurt_duration: float = 0.24
@export var knockback_velocity: Vector2 = Vector2(180.0, -190.0)
@export var sync_with_game_manager: bool = true

@export_group("Eetti Spear")
@export var equipped_weapon: String = "sword"
@export_range(60.0, 600.0, 10.0) var spear_range: float = 240.0
@export var spear_speed: float = 440.0
@export var spear_damage: int = 3
@export var spear_gravity: float = 160.0
@export var show_range_indicator: bool = true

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
var _knife_cooldown_timer: float = 0.0
var _invincibility_timer: float = 0.0
var _hurt_timer: float = 0.0
var _can_double_jump: bool = true
var _was_on_floor: bool = false
var _last_air_vy: float = 0.0
var _squash: Vector2 = Vector2.ONE
var _squash_vel: Vector2 = Vector2.ZERO
var _facing: float = 1.0
var _hit_targets: Array[Node] = []
var _range_preview_timer: float = 0.0
var _is_aiming_spear: bool = false
var _is_dragging_aim: bool = false
var _drag_aim_dir: Vector2 = Vector2.RIGHT
var _drag_throw_range: float = 240.0
var _pending_throw_vel: Vector2 = Vector2.ZERO
var _pending_throw_range: float = 0.0
var _spear_thrown_this_attack: bool = false
var _use_rig: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var rig: CharacterRig2D = get_node_or_null("CharacterRig") as CharacterRig2D
@onready var attack_pivot: Node2D = $AttackPivot
@onready var attack_hitbox: Area2D = $AttackPivot/AttackHitbox
@onready var held_weapon: Sprite2D = get_node_or_null("AttackPivot/HeldWeapon") as Sprite2D
@onready var range_line: Line2D = get_node_or_null("RangeLine") as Line2D
@onready var range_marker: Line2D = get_node_or_null("RangeMarker") as Line2D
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
	if rig != null:
		rig.anim_finished.connect(_on_rig_animation_finished)
	if GameManager != null:
		GameManager.character_changed.connect(_on_character_changed)
		GameManager.spear_range_changed.connect(_on_game_manager_spear_range_changed)
		GameManager.sword_upgraded.connect(_on_sword_upgraded)
		attack_damage = GameManager.sword_damage
		spear_range = GameManager.spear_range
	apply_selected_character()
	_setup_eetti_visuals()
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

	if not is_on_floor():
		_last_air_vy = maxf(_last_air_vy, velocity.y)

	move_and_slide()

	_update_state_machine()
	_update_squash_spring(delta)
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
	if _knife_cooldown_timer > 0.0:
		_knife_cooldown_timer = maxf(_knife_cooldown_timer - delta, 0.0)
		if GameManager != null:
			GameManager.emit_knife_cooldown(_knife_cooldown_timer, knife_cooldown)
	_invincibility_timer = maxf(_invincibility_timer - delta, 0.0)
	if _range_preview_timer > 0.0:
		_range_preview_timer = maxf(_range_preview_timer - delta, 0.0)
		_update_range_indicator()
	elif not _is_aiming_spear and not _is_dragging_aim:
		_hide_range_indicator()

	if held_weapon != null:
		if _use_rig:
			held_weapon.visible = false
		elif equipped_weapon == "eetti":
			held_weapon.visible = (current_state != State.DEAD and current_state != State.ATTACK)
		else:
			held_weapon.visible = (current_state != State.DEAD)
			if current_state != State.ATTACK:
				held_weapon.position = Vector2(12.0, -14.0)
				held_weapon.scale = Vector2(0.75, 0.75)
				held_weapon.rotation = -0.35

	if current_state == State.HURT:
		_hurt_timer = maxf(_hurt_timer - delta, 0.0)
		if _hurt_timer <= 0.0:
			_enter_state(State.IDLE if is_on_floor() else State.FALL)


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta


func _unhandled_input(event: InputEvent) -> void:
	if current_state in [State.DEAD, State.HURT]:
		return
	if GameManager != null and GameManager.current_state != GameManager.GameState.PLAYING:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if current_state != State.ATTACK and _attack_cooldown_timer <= 0.0:
			start_attack()
			get_viewport().set_input_as_handled()


func _update_drag_aim() -> void:
	var origin: Vector2 = global_position + Vector2(0.0, -32.0)
	var delta_vec: Vector2 = get_global_mouse_position() - origin
	var dist: float = delta_vec.length()
	if dist < 12.0:
		_drag_aim_dir = Vector2(_facing, -0.06).normalized()
		_drag_throw_range = spear_range
	else:
		_drag_aim_dir = delta_vec.normalized()
		_drag_throw_range = clampf(dist, 80.0, spear_range)
		if absf(_drag_aim_dir.x) > 0.05:
			_set_facing(signf(_drag_aim_dir.x))
	if show_range_indicator:
		_update_range_indicator(_drag_aim_dir * spear_speed + Vector2(0.0, -20.0), _drag_throw_range)


func _handle_attack_input() -> void:
	if current_state == State.ATTACK:
		return
	if Input.is_action_just_pressed("throw_knife") and _attack_cooldown_timer <= 0.0 and _knife_cooldown_timer <= 0.0:
		if GameManager != null and int(GameManager.inventory.get("throwing_knife", 0)) > 0:
			_throw_straight_knife()
			return
	if equipped_weapon == "eetti" and show_range_indicator:
		if Input.is_action_pressed("attack") and _attack_cooldown_timer <= 0.0:
			_is_aiming_spear = true
			_update_range_indicator()
			return
		if _is_aiming_spear and Input.is_action_just_released("attack"):
			_is_aiming_spear = false
			start_attack()
			return
	if Input.is_action_just_pressed("attack") and _attack_cooldown_timer <= 0.0:
		start_attack()


func start_attack() -> void:
	if current_state in [State.DEAD, State.HURT, State.ATTACK]:
		return
	if _attack_cooldown_timer > 0.0:
		return

	_is_aiming_spear = false
	_is_dragging_aim = false
	_attack_cooldown_timer = attack_cooldown
	_hit_targets.clear()
	_spear_thrown_this_attack = false
	if equipped_weapon == "eetti" and show_range_indicator:
		_range_preview_timer = 0.4
		if _pending_throw_vel != Vector2.ZERO:
			_update_range_indicator(_pending_throw_vel, _pending_throw_range)
		else:
			_update_range_indicator()
	_enter_state(State.ATTACK)
	if equipped_weapon != "eetti":
		_swing_melee_sword()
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
			_last_air_vy = 0.0
			_set_squash(Vector2(0.84, 1.18))
			_enter_state(State.JUMP)
			_play_sfx(SFX_JUMP, 0.04)
		elif _can_double_jump:
			velocity.y = double_jump_velocity
			_can_double_jump = false
			_jump_buffer_timer = 0.0
			_last_air_vy = 0.0
			_set_squash(Vector2(0.82, 1.2))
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
		var impact: float = clampf(_last_air_vy / 340.0, 0.45, 1.15)
		_set_squash(Vector2(1.0 + 0.22 * impact, 1.0 - 0.26 * impact))
		_last_air_vy = 0.0
		if absf(velocity.x) < 45.0:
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
	if current_state == new_state and (_use_rig or sprite.is_playing()):
		if not _use_rig or new_state != State.ATTACK:
			return
	current_state = new_state

	if new_state != State.ATTACK and attack_hitbox.monitoring:
		attack_hitbox.set_deferred("monitoring", false)

	var anim_name: StringName = &"idle"
	match new_state:
		State.IDLE:
			anim_name = &"idle"
		State.WALK:
			anim_name = &"walk"
		State.RUN:
			anim_name = &"run"
		State.JUMP:
			anim_name = &"jump"
		State.DOUBLE_JUMP:
			anim_name = &"double_jump"
		State.FALL:
			anim_name = &"fall"
		State.LAND:
			anim_name = &"land"
		State.ATTACK:
			anim_name = &"attack"
		State.HURT:
			anim_name = &"hurt"
		State.DEAD:
			anim_name = &"death"

	if _use_rig and rig != null:
		rig.play_anim(anim_name, new_state == State.ATTACK)
		if new_state == State.ATTACK:
			attack_hitbox.set_deferred("monitoring", true)
			call_deferred("_scan_attack_overlaps")
	elif sprite != null:
		sprite.play(anim_name)

	state_changed.emit(new_state)


func _set_squash(target: Vector2) -> void:
	_squash = target
	_squash_vel = Vector2.ZERO
	_apply_squash_to_visuals()


func _update_squash_spring(delta: float) -> void:
	if _squash.is_equal_approx(Vector2.ONE) and _squash_vel.is_zero_approx():
		return
	var stiffness: float = 190.0
	var damping: float = 14.5
	var force: Vector2 = (Vector2.ONE - _squash) * stiffness - _squash_vel * damping
	_squash_vel += force * delta
	_squash += _squash_vel * delta
	if _squash.distance_to(Vector2.ONE) < 0.004 and _squash_vel.length() < 0.02:
		_squash = Vector2.ONE
		_squash_vel = Vector2.ZERO
	_apply_squash_to_visuals()


func _apply_squash_to_visuals() -> void:
	if _use_rig and rig != null:
		rig.set_squash_stretch(_squash.x, _squash.y)
	elif sprite != null:
		sprite.scale = _squash


func _set_facing(dir: float) -> void:
	if is_zero_approx(dir):
		return
	_facing = signf(dir)
	sprite.flip_h = (_facing < 0.0)
	if rig != null:
		rig.set_facing(_facing)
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
	_spawn_blood_splash(source_position, amount)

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
	if rig != null:
		rig.modulate.a = 1.0
	attack_hitbox.monitoring = false
	hurtbox.monitoring = true
	if sync_with_game_manager and GameManager != null:
		GameManager.set_health(current_health)
		GameManager.set_game_state(GameManager.GameState.PLAYING)
	health_changed.emit(current_health, max_health)
	_enter_state(State.IDLE)


func _update_invincibility_visuals() -> void:
	var alpha: float = 1.0
	if _invincibility_timer > 0.0 and current_state != State.DEAD:
		alpha = 0.35 if int(_invincibility_timer * 18.0) % 2 == 0 else 1.0
	sprite.modulate.a = alpha
	if rig != null:
		rig.modulate.a = alpha


func _on_animation_frame_changed() -> void:
	if current_state != State.ATTACK:
		return
	var active: bool = sprite.frame in [1, 2]
	attack_hitbox.monitoring = active
	if active:
		_scan_attack_overlaps()
		if equipped_weapon == "eetti" and not _spear_thrown_this_attack:
			_spear_thrown_this_attack = true
			_throw_eetti_spear()


func _on_animation_finished() -> void:
	if not _use_rig:
		_on_rig_animation_finished(sprite.animation)


func _on_rig_animation_finished(anim_name: StringName) -> void:
	match anim_name:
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
				var remaining: int = GameManager.lose_life()
				if remaining <= 0:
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
		var dmg: int = attack_damage
		if equipped_weapon == "eetti":
			dmg = 999 if not (victim.has_method("is_boss") and victim.is_boss()) else spear_damage
		victim.take_damage(dmg, global_position)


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


func _setup_eetti_visuals() -> void:
	if held_weapon != null and GameManager != null:
		var path: String = "res://assets/weapons/eetti_spear.png" if equipped_weapon == "eetti" else "res://assets/weapons/wooden_sword.png"
		var tex := GameManager.load_texture_safe(path)
		if tex != null:
			held_weapon.texture = tex
	_hide_range_indicator()


func _swing_melee_sword() -> void:
	if held_weapon == null:
		return
	if GameManager != null:
		var tex := GameManager.load_texture_safe("res://assets/weapons/wooden_sword.png")
		if tex != null:
			held_weapon.texture = tex
	held_weapon.visible = true
	held_weapon.position = Vector2(12.0, -14.0)
	held_weapon.scale = Vector2(0.85, 0.85)
	held_weapon.rotation = -1.75
	var tw := create_tween()
	tw.tween_property(held_weapon, "rotation", 1.15, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _throw_straight_knife() -> void:
	if THROWING_KNIFE_SCENE == null:
		return
	_attack_cooldown_timer = attack_cooldown
	_knife_cooldown_timer = knife_cooldown
	if GameManager != null:
		GameManager.emit_knife_cooldown(_knife_cooldown_timer, knife_cooldown)
	_enter_state(State.ATTACK)
	_swing_melee_sword()
	attack_started.emit()
	_play_sfx(SFX_ATTACK, 0.08)
	var knife_count: int = int(GameManager.inventory.get("throwing_knife", 1)) if GameManager != null else 1
	var throw_num: int = 2 if knife_count >= 2 else 1
	var target_parent: Node = get_parent() if get_parent() != null else get_tree().current_scene
	for i in range(throw_num):
		var knife := THROWING_KNIFE_SCENE.instantiate() as ThrowingKnife
		if knife == null:
			continue
		var y_off: float = -22.0 if throw_num == 1 else (-18.0 - float(i) * 14.0)
		var spawn_pos: Vector2 = global_position + Vector2(_facing * (18.0 + float(i) * 8.0), y_off)
		knife.setup(spawn_pos, _facing, 5, self)
		if target_parent != null:
			target_parent.add_child(knife)


func _throw_eetti_spear() -> void:
	if EETTI_SPEAR_SCENE == null:
		return
	var spear := EETTI_SPEAR_SCENE.instantiate() as EettiSpear
	if spear == null:
		return
	var spawn_pos: Vector2 = global_position + Vector2(_facing * 18.0, -32.0)
	var use_range: float = _pending_throw_range if _pending_throw_range > 0.0 else spear_range
	spear.setup(spawn_pos, _facing, spear_speed, use_range, spear_damage, spear_gravity, self, _pending_throw_vel)
	_pending_throw_vel = Vector2.ZERO
	_pending_throw_range = 0.0
	var target_parent: Node = get_parent() if get_parent() != null else get_tree().current_scene
	if target_parent != null:
		target_parent.add_child(spear)


func _on_game_manager_spear_range_changed(new_range: float) -> void:
	set_spear_range(new_range)


func set_spear_range(new_range: float) -> void:
	spear_range = clampf(new_range, 80.0, 500.0)
	if _is_aiming_spear or _is_dragging_aim or _range_preview_timer > 0.0:
		_update_range_indicator()


func _update_range_indicator(custom_vel: Vector2 = Vector2.ZERO, custom_range: float = -1.0) -> void:
	if range_line == null or range_marker == null:
		return
	range_line.visible = true
	range_marker.visible = true

	var active_range: float = custom_range if custom_range > 0.0 else spear_range
	var start_local := Vector2(_facing * 18.0, -32.0)
	var vel: Vector2 = custom_vel if custom_vel != Vector2.ZERO else Vector2(_facing * spear_speed, -28.0)
	var pts := PackedVector2Array([start_local])
	var pos := start_local
	var traveled := 0.0
	var dt := 0.03
	var steps := 0
	while traveled < active_range and steps < 45:
		vel.y += spear_gravity * dt
		var step := vel * dt
		if traveled + step.length() > active_range:
			var remain: float = active_range - traveled
			pos += step.normalized() * remain
			pts.append(pos)
			break
		pos += step
		traveled += step.length()
		pts.append(pos)
		steps += 1
	range_line.points = pts

	# Draw kill-range target ring at the end of the Eetti trajectory
	var ring := PackedVector2Array()
	var radius := 8.0
	for i in range(13):
		var a := (float(i) / 12.0) * TAU
		ring.append(pos + Vector2(cos(a), sin(a)) * radius)
	range_marker.points = ring


func _hide_range_indicator() -> void:
	if range_line != null:
		range_line.visible = false
	if range_marker != null:
		range_marker.visible = false


func apply_selected_character() -> void:
	if GameManager == null:
		return
	if rig != null:
		var info: Dictionary = GameManager.get_selected_character()
		var sheet_path: String = String(info.get("sheet", ""))
		var is_queen: bool = sheet_path.contains("queen_")
		var folder := "res://assets/characters/chola_kings/rig_king_%d" % (GameManager.selected_character_id + 1)
		if is_queen:
			var q_num: String = sheet_path.get_file().get_basename().replace("queen_", "").replace("_sheet", "")
			folder = "res://assets/characters/chola_kings/rig_queen_%s" % q_num
		if rig.load_rig_folder(folder):
			_use_rig = true
			rig.visible = true
			rig.arm_rest_offset = 0.0 if is_queen else 0.95
			rig.rebuild_animations()
			if sprite != null:
				sprite.visible = false
			var w_path: String = "res://assets/weapons/eetti_spear.png" if equipped_weapon == "eetti" else "res://assets/weapons/wooden_sword.png"
			rig.set_weapon_texture(GameManager.load_texture_safe(w_path), true)
			if rig.weapon_sprite != null:
				if is_queen:
					rig.weapon_sprite.position = Vector2(18.0, 22.0)
					rig.weapon_sprite.rotation = -0.2
				else:
					rig.weapon_sprite.position = Vector2(34.0, -8.0)
					rig.weapon_sprite.rotation = -0.35
			_apply_sword_tier_visual()
			return
	_use_rig = false
	if rig != null:
		rig.visible = false
	if sprite == null:
		return
	sprite.visible = true
	var frames: SpriteFrames = GameManager.build_character_sprite_frames(GameManager.selected_character_id)
	if frames != null:
		var prev_anim: StringName = sprite.animation
		sprite.sprite_frames = frames
		if frames.has_animation(prev_anim):
			sprite.play(prev_anim)
		elif frames.has_animation(&"idle"):
			sprite.play(&"idle")


func _on_character_changed(_char_id: int) -> void:
	apply_selected_character()


func _on_sword_upgraded(_lvl: int, new_dmg: int) -> void:
	attack_damage = new_dmg
	_apply_sword_tier_visual()


func _apply_sword_tier_visual() -> void:
	if rig == null or rig.weapon_sprite == null or GameManager == null:
		return
	match GameManager.sword_level:
		1:
			rig.weapon_sprite.modulate = Color(0.92, 0.95, 1.0, 1.0)
		2:
			rig.weapon_sprite.modulate = Color(1.0, 0.86, 0.35, 1.0)
		_:
			rig.weapon_sprite.modulate = Color(1.0, 0.58, 0.25, 1.0)


func get_state_name() -> String:
	return State.keys()[current_state]


func _play_sfx(path: String, pitch_variance: float = 0.05, volume_db: float = 0.0) -> void:
	if AudioManager != null:
		AudioManager.play_sfx(path, pitch_variance, volume_db)


func _spawn_blood_splash(source_position: Vector2, amount: int = 1) -> void:
	var spray_dir := (global_position - source_position).normalized()
	if spray_dir.length_squared() < 0.01:
		spray_dir = Vector2(-_facing, -0.4).normalized()
	else:
		spray_dir = (spray_dir + Vector2(0.0, -0.45)).normalized()

	var parent_node: Node = get_parent() if get_parent() != null else get_tree().current_scene
	if parent_node == null:
		return

	# Fine crimson mist & droplet spray
	var splash := CPUParticles2D.new()
	splash.emitting = true
	splash.one_shot = true
	splash.explosiveness = 0.95
	splash.amount = clampi(14 + amount * 6, 14, 32)
	splash.lifetime = 0.45
	splash.direction = spray_dir
	splash.spread = 52.0
	splash.initial_velocity_min = 65.0
	splash.initial_velocity_max = 175.0
	splash.gravity = Vector2(0.0, 520.0)
	splash.scale_amount_min = 1.6
	splash.scale_amount_max = 3.4
	splash.color = Color(0.76, 0.04, 0.06, 0.95)
	parent_node.add_child(splash)
	splash.global_position = global_position + Vector2(0.0, -10.0)
	get_tree().create_timer(0.6).timeout.connect(func():
		if is_instance_valid(splash):
			splash.queue_free()
	)

	# Physical blood drops that arc under gravity and splat onto the ground
	var drop_count: int = clampi(5 + amount * 2, 5, 11)
	for _i in range(drop_count):
		var drop := _create_blood_drop(parent_node, global_position + Vector2(0.0, -10.0), spray_dir)
		if drop == null:
			break


func _create_blood_drop(parent_node: Node, origin: Vector2, spray_dir: Vector2) -> Node2D:
	var drop := Polygon2D.new()
	drop.polygon = PackedVector2Array([
		Vector2(-1.5, -1.5), Vector2(1.5, -1.5),
		Vector2(2.0, 1.5), Vector2(-2.0, 1.5),
	])
	drop.color = Color(0.68, 0.03, 0.05, 0.95)
	drop.z_index = 5
	parent_node.add_child(drop)
	drop.global_position = origin

	var angle_offset: float = randf_range(-0.65, 0.65)
	var speed: float = randf_range(75.0, 175.0)
	var vel := spray_dir.rotated(angle_offset) * speed
	var state := {"vel": vel, "landed": false, "life": 0.0}

	var timer := Timer.new()
	timer.wait_time = 0.016
	timer.autostart = true
	drop.add_child(timer)
	timer.timeout.connect(func():
		if not is_instance_valid(drop):
			return
		var dt: float = 0.016
		state["life"] += dt
		if not state["landed"]:
			var v: Vector2 = state["vel"]
			v.y += 540.0 * dt
			var prev_p: Vector2 = drop.global_position
			var next_p: Vector2 = prev_p + v * dt
			var space := drop.get_world_2d().direct_space_state
			if space != null:
				var q := PhysicsRayQueryParameters2D.create(prev_p, next_p, 1)
				var hit: Dictionary = space.intersect_ray(q)
				if not hit.is_empty():
					drop.global_position = Vector2(hit["position"])
					drop.scale = Vector2(2.2, 0.45)
					state["landed"] = true
					state["vel"] = Vector2.ZERO
					return
			state["vel"] = v
			drop.global_position = next_p
		else:
			if state["life"] > 1.8:
				drop.modulate.a = clampf(1.0 - (state["life"] - 1.8) / 0.7, 0.0, 1.0)
		if state["life"] >= 2.5:
			drop.queue_free()
	)
	return drop
