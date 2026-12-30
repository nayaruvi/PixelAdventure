extends Area2D
class_name ThrowingKnife
## Small throwing knife unlocked from the Mystery Box.
## Always travels straight horizontally in the facing direction and deals 5 damage.

@export var speed: float = 460.0
@export var damage: int = 5
@export var max_distance: float = 560.0

var _dir: float = 1.0
var _distance_traveled: float = 0.0
var _shooter: Node = null
var _hit: bool = false

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func setup(spawn_pos: Vector2, facing_dir: float, dmg: int = 5, owner_node: Node = null) -> void:
	global_position = spawn_pos
	_dir = 1.0 if facing_dir >= 0.0 else -1.0
	damage = dmg
	_shooter = owner_node
	if sprite != null:
		sprite.flip_h = (_dir < 0.0)


func _physics_process(delta: float) -> void:
	if _hit:
		return
	var step: float = speed * delta
	global_position.x += _dir * step
	_distance_traveled += step
	if _distance_traveled >= max_distance:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _hit or body == null or body == _shooter:
		return
	if body.has_method("take_damage"):
		_hit = true
		body.take_damage(damage, global_position)
		queue_free()
	elif body is TileMapLayer or body is StaticBody2D:
		_hit = true
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _hit or area == null:
		return
	var victim: Node = area.get_parent()
	if victim != null and victim != _shooter and victim.has_method("take_damage"):
		_hit = true
		victim.take_damage(damage, global_position)
		queue_free()
