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
const ENEMY_STONE_SCENE: PackedScene = preload("res://scenes/weapons/enemy_stone.tscn")
const CHARACTER_RIG_SCENE: PackedScene = preload("res://scenes/characters/character_rig.tscn")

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
@export var custom_sheet_path: String = ""
@export var custom_sprite_scale: float = 0.68
@export var throws_stone: bool = false
@export var stone_throw_range: float = 210.0
@export var stone_cooldown: float = 2.2

var current_state: AIState = AIState.PATROL
var current_health: int = 3

var _spawn_position: Vector2 = Vector2.ZERO
var _facing: float = 1.0
var _target_player: Node2D = null
var _attack_cooldown_timer: float = 0.0
var _stone_timer: float = 0.8
var _hurt_timer: float = 0.0
var _turn_cooldown: float = 0.0
var _dismembered_on_death: bool = false
var _rig: CharacterRig2D = null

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
		_apply_custom_sheet_if_set()

	_play_anim(&"move")


func _physics_process(delta: float) -> void:
	if current_state == AIState.DEAD:
		return

	_attack_cooldown_timer = maxf(_attack_cooldown_timer - delta, 0.0)
	_stone_timer = maxf(_stone_timer - delta, 0.0)
	_turn_cooldown = maxf(_turn_cooldown - delta, 0.0)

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
	if _turn_cooldown <= 0.0:
		if _is_blocked_by_wall() or _is_at_ledge():
			_flip_direction()
			_turn_cooldown = 0.35
		elif absf(global_position.x - _spawn_position.x) > patrol_distance:
			if signf(global_position.x - _spawn_position.x) == _facing:
				_flip_direction()
				_turn_cooldown = 0.35

	velocity.x = _facing * move_speed
	_play_anim(&"move")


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
	if throws_stone and dist > attack_range and dist <= stone_throw_range and _stone_timer <= 0.0:
		_throw_stone_at_player()
		return

	if _is_at_ledge() or _is_blocked_by_wall():
		velocity.x = 0.0
		_play_anim(&"idle")
	else:
		velocity.x = _facing * chase_speed
		_play_anim(&"run" if _rig != null else &"move")


func _behave_attack(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)


func _start_attack() -> void:
	if current_state == AIState.DEAD:
		return
	current_state = AIState.ATTACK
	_attack_cooldown_timer = attack_cooldown
	_play_anim(&"attack")
	if not throws_stone and _rig == null:
		_swing_enemy_sword()
	_perform_attack()


func _swing_enemy_sword() -> void:
	if GameManager == null:
		return
	var tex: Texture2D = GameManager.load_texture_safe("res://assets/weapons/wooden_sword.png")
	if tex == null:
		return
	var sw := Sprite2D.new()
	sw.texture = tex
	sw.centered = true
	sw.offset = Vector2(14.0, 0.0)
	sw.position = Vector2(_facing * 10.0, -18.0)
	sw.scale = Vector2(0.95 if _facing >= 0.0 else -0.95, 0.95)
	sw.modulate = Color(0.86, 0.92, 1.0, 1.0)
	sw.z_index = 4
	sw.rotation = -1.6 * _facing
	add_child(sw)
	var tw := create_tween()
	tw.tween_property(sw, "rotation", 1.15 * _facing, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sw, "modulate:a", 0.0, 0.08)
	tw.chain().tween_callback(sw.queue_free)


func _perform_attack() -> void:
	pass


func _on_attack_finished() -> void:
	current_state = AIState.CHASE if _is_player_valid() else AIState.PATROL
	_play_anim(&"move")


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> bool:
	if current_state == AIState.DEAD or amount <= 0:
		return false

	var is_headshot: bool = (source_position != Vector2.ZERO and source_position.y <= global_position.y - 34.0)
	if is_headshot and not is_boss():
		current_health = 0
	else:
		current_health = maxi(current_health - amount, 0)
	health_changed.emit(current_health, max_health)

	var kb_scale: float = clampf(1.0 - knockback_resistance, 0.0, 1.0)
	var kb_dir: float = signf(global_position.x - source_position.x)
	if is_zero_approx(kb_dir):
		kb_dir = -_facing
	if kb_dir != 0.0:
		velocity.x = kb_dir * 140.0 * kb_scale
	if not is_zero_approx(gravity_scale):
		velocity.y = -110.0 * kb_scale

	_spawn_blood_splash(source_position, amount, current_health <= 0 or is_headshot)

	if current_health <= 0:
		_dismembered_on_death = true
		_spawn_dismembered_parts(source_position, is_headshot)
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
	_play_sfx(SFX_DIE, 0.06)
	died.emit(self)
	if _dismembered_on_death:
		if sprite != null:
			sprite.visible = false
		if _rig != null:
			_rig.visible = false
		get_tree().create_timer(0.3).timeout.connect(func():
			if is_instance_valid(self):
				queue_free()
		)
	else:
		_play_anim(&"death")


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
	if _rig != null or sprite == null:
		return
	_on_rig_anim_finished(sprite.animation)


func _on_rig_anim_finished(anim_name: StringName) -> void:
	match anim_name:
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
	if _rig != null:
		_rig.set_facing(_facing)
	if ledge_ray != null:
		ledge_ray.position.x = _facing * 10.0


func _flip_direction() -> void:
	_set_facing(-_facing)


func _is_blocked_by_wall() -> bool:
	if not is_on_wall():
		return false
	return get_wall_normal().x * _facing < -0.2


func _is_at_ledge() -> bool:
	if ledge_ray == null or not is_on_floor():
		return false
	return not ledge_ray.is_colliding()


func _is_player_valid() -> bool:
	return _target_player != null and is_instance_valid(_target_player)


func _play_anim(anim_name: StringName) -> void:
	if _rig != null:
		_rig.play_anim(anim_name, anim_name == &"attack")
		return
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(anim_name):
		if sprite.animation != anim_name or not sprite.is_playing():
			sprite.play(anim_name)


func is_boss() -> bool:
	return false


func _play_sfx(path: String, pitch_variance: float = 0.05) -> void:
	if AudioManager != null:
		AudioManager.play_sfx(path, pitch_variance)


func _throw_stone_at_player() -> void:
	if ENEMY_STONE_SCENE == null or not _is_player_valid():
		return
	_stone_timer = stone_cooldown
	current_state = AIState.ATTACK
	_play_anim(&"attack")
	var stone := ENEMY_STONE_SCENE.instantiate() as EnemyStone
	if stone == null:
		return
	var spawn_pos: Vector2 = global_position + Vector2(_facing * 12.0, -24.0)
	var target_pos: Vector2 = _target_player.global_position + Vector2(0.0, -12.0)
	stone.setup(spawn_pos, target_pos, 1, self)
	var p := get_parent() if get_parent() != null else get_tree().current_scene
	if p != null:
		p.add_child(stone)


func _apply_custom_sheet_if_set() -> void:
	if custom_sheet_path.is_empty() or sprite == null or GameManager == null:
		return
	if CHARACTER_RIG_SCENE != null and (
		custom_sheet_path.contains("pandya_sword")
		or custom_sheet_path.contains("pandya_spear")
		or custom_sheet_path.contains("pandya_boss")
		or custom_sheet_path.contains("pallava_guard")
		or custom_sheet_path.contains("pallava_king")
	):
		var rig_folder := "res://assets/enemies/rig_pandya_sword"
		if custom_sheet_path.contains("pandya_boss"):
			rig_folder = "res://assets/enemies/rig_pandya_boss"
		elif custom_sheet_path.contains("pallava_king"):
			rig_folder = "res://assets/enemies/rig_pallava_king"
		elif custom_sheet_path.contains("pallava_guard"):
			rig_folder = "res://assets/enemies/rig_pallava_guard"
		var rig_inst := CHARACTER_RIG_SCENE.instantiate() as CharacterRig2D
		if rig_inst != null:
			rig_inst.arm_rest_offset = 0.0
			rig_inst.scale = Vector2(custom_sprite_scale, custom_sprite_scale)
			var rig_foot: float = 10.0
			var rig_col := get_node_or_null("CollisionShape2D") as CollisionShape2D
			if rig_col != null and rig_col.shape is RectangleShape2D:
				rig_foot = rig_col.position.y + (rig_col.shape as RectangleShape2D).size.y * 0.5
			rig_inst.position = Vector2(0.0, rig_foot - (14.7 * custom_sprite_scale))
			add_child(rig_inst)
			if rig_inst.load_rig_folder(rig_folder):
				_rig = rig_inst
				if _rig.back_arm_sprite != null:
					_rig.back_arm_sprite.z_index = 3
				_rig.set_facing(_facing)
				_rig.anim_finished.connect(_on_rig_anim_finished)
				sprite.visible = false
				return
			rig_inst.queue_free()
	var tex: Texture2D = GameManager.load_texture_safe(custom_sheet_path)
	if tex == null:
		return
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	var specs: Array[Dictionary] = [
		{"name": &"idle", "row": 0, "frames": 4, "speed": 6.0, "loop": true},
		{"name": &"move", "row": 1, "frames": 4, "speed": 8.0, "loop": true},
		{"name": &"attack", "row": 7, "frames": 4, "speed": 12.0, "loop": false},
		{"name": &"cast", "row": 7, "frames": 4, "speed": 12.0, "loop": false},
		{"name": &"hurt", "row": 8, "frames": 2, "speed": 10.0, "loop": false},
		{"name": &"death", "row": 9, "frames": 4, "speed": 8.0, "loop": false},
	]
	for spec in specs:
		var anim: StringName = spec["name"]
		var row: int = int(spec["row"])
		var cnt: int = int(spec["frames"])
		frames.add_animation(anim)
		frames.set_animation_speed(anim, float(spec["speed"]))
		frames.set_animation_loop(anim, bool(spec["loop"]))
		for col in range(cnt):
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(col * 128, row * 128, 128, 128)
			frames.add_frame(anim, atlas)
	sprite.sprite_frames = frames
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.scale = Vector2(custom_sprite_scale, custom_sprite_scale)
	var foot_offset: float = 10.0
	var col_shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col_shape != null and col_shape.shape is RectangleShape2D:
		foot_offset = col_shape.position.y + (col_shape.shape as RectangleShape2D).size.y * 0.5
	sprite.position = Vector2(0.0, foot_offset - (60.0 * custom_sprite_scale))
	sprite.play(&"idle")


func _spawn_blood_splash(source_position: Vector2, amount: int, is_kill: bool) -> void:
	var spray_dir := (global_position - source_position).normalized()
	if spray_dir.length_squared() < 0.01:
		spray_dir = Vector2(-_facing, -0.45).normalized()
	else:
		spray_dir = (spray_dir + Vector2(0.0, -0.45)).normalized()

	var parent_node: Node = get_parent() if get_parent() != null else get_tree().current_scene
	if parent_node == null:
		return

	var splash := CPUParticles2D.new()
	splash.emitting = true
	splash.one_shot = true
	splash.explosiveness = 0.95
	splash.amount = (26 if is_kill else 12) + amount * 3
	splash.lifetime = 0.5 if is_kill else 0.35
	splash.direction = spray_dir
	splash.spread = 65.0 if is_kill else 48.0
	splash.initial_velocity_min = 70.0
	splash.initial_velocity_max = 195.0 if is_kill else 140.0
	splash.gravity = Vector2(0.0, 520.0)
	splash.scale_amount_min = 1.6
	splash.scale_amount_max = 3.6 if is_kill else 2.8
	splash.color = Color(0.76, 0.04, 0.06, 0.95)
	parent_node.add_child(splash)
	splash.global_position = global_position + Vector2(0.0, -14.0)
	get_tree().create_timer(0.65).timeout.connect(func():
		if is_instance_valid(splash):
			splash.queue_free()
	)

	var drop_count: int = 8 if is_kill else 4
	for _i in range(drop_count):
		_create_enemy_blood_drop(parent_node, global_position + Vector2(0.0, -14.0), spray_dir)


func _create_enemy_blood_drop(parent_node: Node, origin: Vector2, spray_dir: Vector2) -> void:
	var drop := Polygon2D.new()
	drop.polygon = PackedVector2Array([
		Vector2(-1.5, -1.5), Vector2(1.5, -1.5),
		Vector2(2.0, 1.5), Vector2(-2.0, 1.5),
	])
	drop.color = Color(0.68, 0.03, 0.05, 0.95)
	drop.z_index = 5
	parent_node.add_child(drop)
	drop.global_position = origin

	var vel := spray_dir.rotated(randf_range(-0.7, 0.7)) * randf_range(75.0, 185.0)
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
		elif state["life"] > 1.8:
			drop.modulate.a = clampf(1.0 - (state["life"] - 1.8) / 0.7, 0.0, 1.0)
		if state["life"] >= 2.5:
			drop.queue_free()
	)


func _spawn_dismembered_parts(source_position: Vector2, is_headshot: bool) -> void:
	var parent_node: Node = get_parent() if get_parent() != null else get_tree().current_scene
	if parent_node == null:
		return

	var hit_dir: float = signf(global_position.x - source_position.x)
	if is_zero_approx(hit_dir):
		hit_dir = -_facing

	# If using CharacterRig2D (from manoj branch), launch the actual rig body-part sprites
	if _rig != null:
		var rig_parts: Array[Dictionary] = [
			{"sp": _rig.head_sprite, "vel": Vector2(hit_dir * randf_range(95.0, 165.0), -230.0 if is_headshot else -180.0), "spin": hit_dir * randf_range(7.0, 12.0)},
			{"sp": _rig.torso_sprite, "vel": Vector2(hit_dir * randf_range(40.0, 95.0), -145.0), "spin": hit_dir * randf_range(3.0, 6.0)},
			{"sp": _rig.front_arm_sprite, "vel": Vector2(hit_dir * randf_range(70.0, 130.0) + 35.0, -165.0), "spin": randf_range(5.0, 9.0)},
			{"sp": _rig.back_arm_sprite, "vel": Vector2(hit_dir * randf_range(35.0, 85.0) - 45.0, -150.0), "spin": -randf_range(5.0, 9.0)},
			{"sp": _rig.front_leg_sprite, "vel": Vector2(hit_dir * randf_range(25.0, 70.0) + 20.0, -90.0), "spin": hit_dir * randf_range(2.5, 5.0)},
			{"sp": _rig.back_leg_sprite, "vel": Vector2(hit_dir * randf_range(15.0, 55.0) - 25.0, -85.0), "spin": -hit_dir * randf_range(2.5, 5.0)},
		]
		for rp in rig_parts:
			var sp: Sprite2D = rp["sp"]
			if sp != null and sp.texture != null:
				var full_rect := Rect2(0, 0, sp.texture.get_width(), sp.texture.get_height())
				_launch_body_part(parent_node, sp.texture, full_rect, sp.global_position, rp["vel"], rp["spin"], sp.global_scale)
		return

	if sprite == null or sprite.sprite_frames == null:
		return
	var anim: StringName = sprite.animation
	if not sprite.sprite_frames.has_animation(anim):
		return
	var frame_tex: Texture2D = sprite.sprite_frames.get_frame_texture(anim, sprite.frame)
	if frame_tex == null:
		return

	var base_region := Rect2(0, 0, frame_tex.get_width(), frame_tex.get_height())
	var atlas_tex: Texture2D = frame_tex
	if frame_tex is AtlasTexture:
		var at := frame_tex as AtlasTexture
		base_region = at.region
		atlas_tex = at.atlas

	var rw: float = base_region.size.x
	var rh: float = base_region.size.y
	var rx: float = base_region.position.x
	var ry: float = base_region.position.y

	# Slice the character sprite into Head, Left Arm/Torso, Right Arm/Torso, and Legs
	var parts: Array[Dictionary] = [
		{
			"region": Rect2(rx, ry, rw, rh * 0.30),
			"offset": Vector2(0.0, -48.0),
			"vel": Vector2(hit_dir * randf_range(95.0, 165.0), -230.0 if is_headshot else -180.0),
			"spin": hit_dir * randf_range(7.0, 12.0),
		},
		{
			"region": Rect2(rx, ry + rh * 0.30, rw * 0.5, rh * 0.35),
			"offset": Vector2(-10.0, -24.0),
			"vel": Vector2(hit_dir * randf_range(40.0, 90.0) - 45.0, -140.0),
			"spin": -randf_range(4.0, 8.0),
		},
		{
			"region": Rect2(rx + rw * 0.5, ry + rh * 0.30, rw * 0.5, rh * 0.35),
			"offset": Vector2(10.0, -24.0),
			"vel": Vector2(hit_dir * randf_range(60.0, 120.0) + 45.0, -155.0),
			"spin": randf_range(4.0, 8.0),
		},
		{
			"region": Rect2(rx, ry + rh * 0.65, rw, rh * 0.35),
			"offset": Vector2(0.0, -4.0),
			"vel": Vector2(hit_dir * randf_range(25.0, 65.0), -85.0),
			"spin": hit_dir * randf_range(2.5, 5.0),
		},
	]

	for p in parts:
		_launch_body_part(parent_node, atlas_tex, p["region"], global_position + p["offset"], p["vel"], p["spin"], sprite.scale)


func _launch_body_part(parent_node: Node, tex: Texture2D, region: Rect2, origin: Vector2, init_vel: Vector2, spin: float, part_scale: Vector2 = Vector2.ONE) -> void:
	var part := Sprite2D.new()
	part.texture = tex
	part.region_enabled = true
	part.region_rect = region
	part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	part.scale = part_scale
	part.flip_h = sprite.flip_h if sprite != null else (_facing < 0.0)
	part.z_index = 6
	parent_node.add_child(part)
	part.global_position = origin

	var state := {"vel": init_vel, "spin": spin, "bounces": 0, "settled": false, "life": 0.0}
	var timer := Timer.new()
	timer.wait_time = 0.016
	timer.autostart = true
	part.add_child(timer)
	timer.timeout.connect(func():
		if not is_instance_valid(part):
			return
		var dt: float = 0.016
		state["life"] += dt
		if not state["settled"]:
			var v: Vector2 = state["vel"]
			v.y += 560.0 * dt
			var prev_p: Vector2 = part.global_position
			var next_p: Vector2 = prev_p + v * dt
			part.rotation += state["spin"] * dt
			var space := part.get_world_2d().direct_space_state
			if space != null and v.y > 0.0:
				var q := PhysicsRayQueryParameters2D.create(prev_p, next_p + Vector2(0.0, 6.0), 1)
				var hit: Dictionary = space.intersect_ray(q)
				if not hit.is_empty():
					part.global_position = Vector2(hit["position"]) - Vector2(0.0, 4.0)
					if state["bounces"] < 1 and absf(v.y) > 90.0:
						state["bounces"] += 1
						state["vel"] = Vector2(v.x * 0.45, -absf(v.y) * 0.32)
						state["spin"] *= 0.4
					else:
						state["settled"] = true
						state["vel"] = Vector2.ZERO
					return
			state["vel"] = v
			part.global_position = next_p
		elif state["life"] > 1.6:
			part.modulate.a = clampf(1.0 - (state["life"] - 1.6) / 0.6, 0.0, 1.0)
		if state["life"] >= 2.2:
			part.queue_free()
	)
