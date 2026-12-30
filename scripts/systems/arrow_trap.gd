extends Node2D
class_name ArrowTrap
## Outpost trap that fires stone/iron arrows horizontally on a timer.

@export var fire_interval: float = 2.4
@export var arrow_speed: float = 190.0
@export var direction: Vector2 = Vector2.LEFT
@export var damage: int = 1

var _timer: float = 1.0
var _arrows: Array[Dictionary] = []


func _ready() -> void:
	_timer = fire_interval * 0.5


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = fire_interval
		_spawn_arrow()

	for i in range(_arrows.size() - 1, -1, -1):
		var entry: Dictionary = _arrows[i]
		var raw_arrow: Variant = entry["node"]
		if not is_instance_valid(raw_arrow):
			_arrows.remove_at(i)
			continue
		var arrow: Area2D = raw_arrow as Area2D
		arrow.position += (entry["vel"] as Vector2) * delta
		entry["life"] = float(entry["life"]) - delta
		if float(entry["life"]) <= 0.0:
			arrow.queue_free()
			_arrows.remove_at(i)


func _spawn_arrow() -> void:
	var arrow := Area2D.new()
	arrow.collision_layer = 4
	arrow.collision_mask = 3
	arrow.position = direction * 10.0

	var shaft := ColorRect.new()
	shaft.size = Vector2(12, 3)
	shaft.position = Vector2(-6, -1.5)
	shaft.color = Color(0.86, 0.72, 0.42, 1.0)
	arrow.add_child(shaft)

	var tip := ColorRect.new()
	tip.size = Vector2(4, 5)
	tip.position = Vector2(-8 if direction.x < 0 else 4, -2.5)
	tip.color = Color(0.95, 0.35, 0.35, 1.0)
	arrow.add_child(tip)

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(12, 4)
	col.shape = shape
	arrow.add_child(col)

	arrow.body_entered.connect(func(body: Node2D):
		if body.is_in_group("player") and body.has_method("take_damage"):
			body.take_damage(damage, arrow.global_position)
			arrow.queue_free()
		elif body is TileMapLayer or body is StaticBody2D:
			arrow.queue_free()
	)

	add_child(arrow)
	_arrows.append({
		"node": arrow,
		"vel": direction.normalized() * arrow_speed,
		"life": 2.2,
	})
