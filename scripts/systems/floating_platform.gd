extends AnimatableBody2D
class_name FloatingPlatform
## Physical floating stone platform with gentle idle hover and realistic
## spring-damper weight reaction when the player lands on or jumps off it.

@export var hover_amplitude: float = 1.6
@export var hover_speed: float = 1.7
@export var spring_stiffness: float = 150.0
@export var spring_damping: float = 13.0
@export var weight_sag: float = 3.5
@export var land_impulse: float = 58.0
@export var jump_off_recoil: float = -24.0

var _base_pos: Vector2 = Vector2.ZERO
var _spring_y: float = 0.0
var _spring_vel: float = 0.0
var _hover_phase: float = 0.0
var _rider_count: int = 0
var _top_sensor: Area2D = null


func setup_from_tiles(tile_set_res: TileSet, cells: Array[Vector2i], tile_coords: Array[Vector2i], center_world: Vector2) -> void:
	sync_to_physics = true
	collision_layer = 1
	collision_mask = 0
	position = center_world
	_base_pos = center_world
	_hover_phase = randf() * TAU

	var width_px: float = float(cells.size()) * 16.0
	var half_w: float = width_px * 0.5

	# Visuals using a local TileMapLayer so it matches the level's exact tileset.
	var visual_layer := TileMapLayer.new()
	visual_layer.tile_set = tile_set_res
	visual_layer.collision_enabled = false
	visual_layer.position = Vector2(-half_w, -8.0)
	for i in range(cells.size()):
		visual_layer.set_cell(Vector2i(i, 0), 0, tile_coords[i])
	add_child(visual_layer)

	# Solid physics collision matching the platform rectangle.
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width_px, 16.0)
	col.shape = rect
	add_child(col)

	# Top surface sensor to detect player landing / standing / jumping off.
	_top_sensor = Area2D.new()
	_top_sensor.collision_layer = 0
	_top_sensor.collision_mask = 2 # Player layer (also check group in callback)
	_top_sensor.monitoring = true
	_top_sensor.monitorable = false
	var sensor_col := CollisionShape2D.new()
	var sensor_rect := RectangleShape2D.new()
	sensor_rect.size = Vector2(maxf(4.0, width_px - 2.0), 6.0)
	sensor_col.shape = sensor_rect
	sensor_col.position = Vector2(0.0, -9.0)
	_top_sensor.add_child(sensor_col)
	add_child(_top_sensor)

	# Accept any CharacterBody2D on any layer by scanning mask 0xFFFFFFFF if needed.
	_top_sensor.collision_mask = 0xFFFFFFFF
	_top_sensor.body_entered.connect(_on_top_body_entered)
	_top_sensor.body_exited.connect(_on_top_body_exited)


func _on_top_body_entered(body: Node2D) -> void:
	if not (body.is_in_group("player") or body is CharacterBody2D):
		return
	_rider_count += 1
	if body is CharacterBody2D and (body as CharacterBody2D).velocity.y >= -10.0:
		var impact_scale: float = clampf((body as CharacterBody2D).velocity.y / 260.0, 0.5, 1.45)
		_spring_vel += land_impulse * impact_scale


func _on_top_body_exited(body: Node2D) -> void:
	if not (body.is_in_group("player") or body is CharacterBody2D):
		return
	_rider_count = maxi(0, _rider_count - 1)
	if _rider_count == 0:
		_spring_vel += jump_off_recoil


func _physics_process(delta: float) -> void:
	_hover_phase += delta
	var target_sag: float = weight_sag if _rider_count > 0 else 0.0
	var force: float = (target_sag - _spring_y) * spring_stiffness - _spring_vel * spring_damping
	_spring_vel += force * delta
	_spring_y = clampf(_spring_y + _spring_vel * delta, -8.0, 12.0)

	var hover_y: float = sin(_hover_phase * hover_speed) * hover_amplitude
	position = Vector2(_base_pos.x, _base_pos.y + hover_y + _spring_y)
