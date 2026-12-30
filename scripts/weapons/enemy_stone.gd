extends Area2D
class_name EnemyStone
## Realistic thrown stone projectile with true parabolic arc, spin, ground bounce/roll,
## dust impact particles, and blood-splash hit on the Chola King.

const SFX_LAND: String = "res://assets/audio/sfx/land.wav"
const SFX_HIT: String = "res://assets/audio/sfx/hurt.wav"

var velocity: Vector2 = Vector2(-220.0, -180.0)
var gravity_accel: float = 540.0
var spin_speed: float = -11.0
var damage: int = 1
var restitution: float = 0.42
var owner_node: Node = null

var _bounces: int = 0
var _max_bounces: int = 2
var _life: float = 0.0
var _settling: bool = false
var _hit_player: bool = false
var _custom_texture_path: String = ""

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	var tex_path := _custom_texture_path if not _custom_texture_path.is_empty() else "res://assets/weapons/enemy_stone.png"
	_apply_texture(tex_path)


func set_projectile_texture(path: String) -> void:
	_custom_texture_path = path
	if is_node_ready():
		_apply_texture(path)


func _apply_texture(tex_path: String) -> void:
	if sprite == null or GameManager == null or tex_path.is_empty():
		return
	var tex := GameManager.load_texture_safe(tex_path)
	if tex != null:
		sprite.texture = tex
		if tex_path.contains("spiked_mace"):
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.scale = Vector2(0.45, 0.45)


func setup(spawn_pos: Vector2, target_pos: Vector2, dmg: int, shooter: Node) -> void:
	global_position = spawn_pos
	damage = maxi(dmg, 1)
	owner_node = shooter

	# Calculate realistic parabolic arc to reach target_pos
	var dx: float = target_pos.x - spawn_pos.x
	var dy: float = target_pos.y - spawn_pos.y
	var flight_time: float = clampf(absf(dx) / 210.0, 0.38, 0.95)
	var vx: float = dx / flight_time
	var vy: float = (dy - 0.5 * gravity_accel * flight_time * flight_time) / flight_time
	velocity = Vector2(vx, clampf(vy, -360.0, -90.0))
	spin_speed = (-12.0 if vx < 0.0 else 12.0)


func _physics_process(delta: float) -> void:
	_life += delta
	if _settling:
		velocity.x = move_toward(velocity.x, 0.0, 220.0 * delta)
		global_position.x += velocity.x * delta
		rotation += (velocity.x * 0.06) * delta
		if _life > 1.6:
			modulate.a = clampf(1.0 - (_life - 1.6) / 0.5, 0.0, 1.0)
		if _life >= 2.1:
			queue_free()
		return

	velocity.y += gravity_accel * delta
	var prev_pos: Vector2 = global_position
	var next_pos: Vector2 = prev_pos + velocity * delta
	rotation += spin_speed * delta

	var space := get_world_2d().direct_space_state
	if space != null:
		var q := PhysicsRayQueryParameters2D.create(prev_pos, next_pos, 1)
		q.collide_with_areas = false
		q.collide_with_bodies = true
		var hit: Dictionary = space.intersect_ray(q)
		if not hit.is_empty():
			_bounce_off_surface(Vector2(hit["position"]), Vector2(hit["normal"]))
			return

	global_position = next_pos
	if global_position.y > 1200.0 or _life > 5.0:
		queue_free()


func _bounce_off_surface(hit_pos: Vector2, normal: Vector2) -> void:
	global_position = hit_pos + normal * 3.0
	_spawn_dust(Color(0.74, 0.68, 0.58, 0.85), 6)
	if AudioManager != null:
		AudioManager.play_sfx(SFX_LAND, 0.14, -8.0)

	if _bounces >= _max_bounces or velocity.length() < 75.0:
		_settling = true
		set_deferred("monitoring", false)
		return

	_bounces += 1
	velocity = velocity.bounce(normal) * restitution
	velocity.x *= 0.72
	spin_speed *= 0.55


func _on_body_entered(body: Node2D) -> void:
	if _hit_player or _settling or body == owner_node:
		return
	if body.is_in_group("player") and body.has_method("take_damage"):
		_hit_player = true
		body.take_damage(damage, global_position)
		_spawn_dust(Color(0.76, 0.05, 0.07, 0.95), 14)
		set_deferred("monitoring", false)
		queue_free()
	elif body is StaticBody2D or body is TileMapLayer:
		_bounce_off_surface(global_position, Vector2.UP)


func _spawn_dust(color: Color, count: int) -> void:
	var burst := CPUParticles2D.new()
	burst.emitting = true
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = count
	burst.lifetime = 0.35
	burst.direction = Vector2(0, -1)
	burst.spread = 80.0
	burst.initial_velocity_min = 40.0
	burst.initial_velocity_max = 110.0
	burst.gravity = Vector2(0, 320.0)
	burst.scale_amount_min = 1.5
	burst.scale_amount_max = 3.0
	burst.color = color
	var p := get_parent()
	if p != null:
		p.add_child(burst)
		burst.global_position = global_position
		get_tree().create_timer(0.45).timeout.connect(func():
			if is_instance_valid(burst):
				burst.queue_free()
		)
