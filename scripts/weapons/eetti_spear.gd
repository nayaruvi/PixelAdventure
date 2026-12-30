extends Area2D
class_name EettiSpear
## Realistic Chola spear (Eetti) projectile with true ballistic flight, air drag after max range,
## raycast anti-tunneling, ground embedding with impact wobble, dust/spark particles, and enemy damage.

const SFX_LAND: String = "res://assets/audio/sfx/land.wav"
const SFX_HIT: String = "res://assets/audio/sfx/enemy_hit.wav"

enum FlightState {
	CRUISING,
	DROPPING,
	EMBEDDED,
	FADING,
}

var velocity: Vector2 = Vector2(440.0, -32.0)
var cruise_gravity: float = 140.0
var drop_gravity: float = 720.0
var air_drag: float = 260.0
var max_range: float = 240.0
var damage: int = 3
var owner_node: Node = null

var _state: FlightState = FlightState.CRUISING
var _distance_traveled: float = 0.0
var _embed_timer: float = 0.0
var _embed_duration: float = 1.8
var _fade_timer: float = 0.0
var _wobble_time: float = 0.0
var _base_rotation: float = 0.0
var _hit_targets: Array[Node] = []
var _trail_points: PackedVector2Array = PackedVector2Array()

@onready var sprite: Sprite2D = $Sprite2D
@onready var trail: Line2D = $Trail


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	if sprite != null and GameManager != null:
		var tex := GameManager.load_texture_safe("res://assets/weapons/eetti_spear.png")
		if tex != null:
			sprite.texture = tex
	rotation = velocity.angle()


func setup(spawn_pos: Vector2, dir: float, speed: float, range_px: float, dmg: int, grav: float, shooter: Node, custom_vel: Vector2 = Vector2.ZERO) -> void:
	global_position = spawn_pos
	if custom_vel != Vector2.ZERO:
		velocity = custom_vel
	else:
		var sign_dir: float = -1.0 if dir < 0.0 else 1.0
		velocity = Vector2(sign_dir * speed, -34.0)
	max_range = maxf(range_px, 40.0)
	damage = maxi(dmg, 1)
	cruise_gravity = maxf(grav, 40.0)
	owner_node = shooter
	rotation = velocity.angle()


func _physics_process(delta: float) -> void:
	match _state:
		FlightState.CRUISING, FlightState.DROPPING:
			_process_flight(delta)
		FlightState.EMBEDDED:
			_process_embedded(delta)
		FlightState.FADING:
			_process_fading(delta)


func _process_flight(delta: float) -> void:
	if _state == FlightState.CRUISING:
		velocity.y += cruise_gravity * delta
		if _distance_traveled >= max_range:
			_state = FlightState.DROPPING
			if trail != null:
				trail.default_color = Color(0.85, 0.78, 0.62, 0.25)
	else:
		# Missed target / past effective range: lose forward momentum and drop into the ground
		velocity.x = move_toward(velocity.x, 0.0, air_drag * delta)
		velocity.y += drop_gravity * delta

	var prev_pos: Vector2 = global_position
	var step: Vector2 = velocity * delta
	var next_pos: Vector2 = prev_pos + step

	# Multi-ray sweep against enemies (layer 4) and player (layer 2) so crossing never misses
	var space_state := get_world_2d().direct_space_state
	if space_state != null:
		var enemy_mask: int = 4 | (2 if _is_lethal_90deg_drop() else 0)
		var perp: Vector2 = Vector2(-step.y, step.x).normalized() * 7.0 if step.length_squared() > 0.01 else Vector2(0.0, 7.0)
		for offset in [Vector2.ZERO, perp, -perp]:
			var actor_q := PhysicsRayQueryParameters2D.create(prev_pos + offset, next_pos + offset, enemy_mask)
			actor_q.collide_with_areas = true
			actor_q.collide_with_bodies = true
			if owner_node is CollisionObject2D and not _is_lethal_90deg_drop():
				actor_q.exclude = [(owner_node as CollisionObject2D).get_rid()]
			var actor_hit: Dictionary = space_state.intersect_ray(actor_q)
			if not actor_hit.is_empty():
				var collider: Object = actor_hit.get("collider")
				if collider is Node and _try_hit_target(collider as Node):
					return

		# Anti-tunneling raycast against world terrain (layer 1)
		var query := PhysicsRayQueryParameters2D.create(prev_pos, next_pos, 1)
		query.collide_with_areas = false
		query.collide_with_bodies = true
		if owner_node is CollisionObject2D:
			query.exclude = [(owner_node as CollisionObject2D).get_rid()]
		var hit: Dictionary = space_state.intersect_ray(query)
		if not hit.is_empty():
			global_position = Vector2(hit["position"])
			_embed_in_ground()
			return

	global_position = next_pos
	_distance_traveled += step.length()
	if velocity.length_squared() > 4.0:
		rotation = velocity.angle()

	# Also check current overlaps so touching an enemy body never misses
	for body in get_overlapping_bodies():
		if body == owner_node and not _is_lethal_90deg_drop():
			continue
		if _try_hit_target(body):
			return

	_update_trail()

	# Safety cleanup if spear falls far off-screen into a pit
	if global_position.y > 1200.0:
		queue_free()


func _process_embedded(delta: float) -> void:
	_embed_timer += delta
	_wobble_time += delta
	if _wobble_time < 0.32 and sprite != null:
		# Realistic heavy-shaft vibration decaying after impact
		var decay: float = 1.0 - (_wobble_time / 0.32)
		sprite.rotation = sin(_wobble_time * 48.0) * 0.09 * decay
	elif sprite != null:
		sprite.rotation = 0.0

	if _embed_timer >= _embed_duration:
		_state = FlightState.FADING
		_fade_timer = 0.0


func _process_fading(delta: float) -> void:
	_fade_timer += delta
	modulate.a = clampf(1.0 - (_fade_timer / 0.45), 0.0, 1.0)
	if _fade_timer >= 0.45:
		queue_free()


func _update_trail() -> void:
	if trail == null:
		return
	_trail_points.append(global_position)
	if _trail_points.size() > 10:
		_trail_points.remove_at(0)
	var local_pts := PackedVector2Array()
	for pt in _trail_points:
		local_pts.append(to_local(pt))
	trail.points = local_pts


func _is_lethal_90deg_drop() -> bool:
	if _state != FlightState.DROPPING or velocity.y <= 40.0:
		return false
	# Check if spear is pointing downward near 90 degrees (PI / 2 radians, +/- 45 deg)
	var angle_diff: float = absf(wrapf(rotation - PI * 0.5, -PI, PI))
	return angle_diff <= deg_to_rad(45.0)


func _on_body_entered(body: Node2D) -> void:
	if _state in [FlightState.EMBEDDED, FlightState.FADING]:
		return
	if body == owner_node and not _is_lethal_90deg_drop():
		return
	if _try_hit_target(body):
		return
	_embed_in_ground()


func _on_area_entered(area: Area2D) -> void:
	if _state in [FlightState.EMBEDDED, FlightState.FADING]:
		return
	if area == owner_node and not _is_lethal_90deg_drop():
		return
	_try_hit_target(area)


func _try_hit_target(target: Node) -> bool:
	if target == null:
		return false
	var victim: Node = target
	if not victim.has_method("take_damage") and victim.get_parent() != null and victim.get_parent().has_method("take_damage"):
		victim = victim.get_parent()
	var allow_owner: bool = _is_lethal_90deg_drop() and victim.is_in_group("player")
	if (victim == owner_node and not allow_owner) or victim in _hit_targets:
		return false
	if victim.has_method("take_damage"):
		_hit_targets.append(victim)
		var hit_dmg: int = damage
		if victim.is_in_group("player") and _is_lethal_90deg_drop():
			hit_dmg = 999
		elif not victim.is_in_group("player") and not (victim.has_method("is_boss") and victim.is_boss()):
			# Any Eetti touch on regular enemies is lethal
			hit_dmg = 999
		victim.take_damage(hit_dmg, global_position)
		if victim.is_in_group("player"):
			_spawn_impact_burst(Color(0.78, 0.05, 0.07, 1.0), 24)
		else:
			_spawn_impact_burst(Color(1.0, 0.82, 0.28, 1.0), 10)
		if AudioManager != null:
			AudioManager.play_sfx(SFX_HIT, 0.08, -2.0)
		_state = FlightState.FADING
		_fade_timer = 0.0
		set_deferred("monitoring", false)
		if trail != null:
			trail.visible = false
		return true
	return false


func _embed_in_ground() -> void:
	if _state in [FlightState.EMBEDDED, FlightState.FADING]:
		return
	_state = FlightState.EMBEDDED
	_embed_timer = 0.0
	_wobble_time = 0.0
	_base_rotation = rotation
	# Sink the spear tip slightly into the soil/stone
	if velocity.length_squared() > 1.0:
		global_position += velocity.normalized() * 5.0
	velocity = Vector2.ZERO
	set_deferred("monitoring", false)
	if trail != null:
		trail.visible = false
	_spawn_impact_burst(Color(0.76, 0.68, 0.54, 0.9), 7)
	if AudioManager != null:
		AudioManager.play_sfx(SFX_LAND, 0.1, -6.0)


func _spawn_impact_burst(color: Color, count: int) -> void:
	var burst := CPUParticles2D.new()
	burst.emitting = true
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = count
	burst.lifetime = 0.32
	burst.direction = Vector2(0, -1)
	burst.spread = 85.0
	burst.initial_velocity_min = 35.0
	burst.initial_velocity_max = 95.0
	burst.gravity = Vector2(0, 260.0)
	burst.scale_amount_min = 1.5
	burst.scale_amount_max = 3.0
	burst.color = color
	var parent_node: Node = get_parent()
	if parent_node != null:
		parent_node.add_child(burst)
		burst.global_position = global_position
		get_tree().create_timer(0.45).timeout.connect(func():
			if is_instance_valid(burst):
				burst.queue_free()
		)
