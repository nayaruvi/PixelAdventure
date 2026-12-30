extends Node2D
class_name FallingRockTrap
## Cave trap that shakes briefly when the player passes underneath, then drops a damaging rock.

@export var damage: int = 1
@export var fall_speed: float = 280.0
@export var reset_delay: float = 3.0

var _triggered: bool = false
var _falling: bool = false
var _start_rock_pos: Vector2 = Vector2.ZERO

@onready var rock: Area2D = $Rock
@onready var trigger_area: Area2D = $TriggerArea


func _ready() -> void:
	_start_rock_pos = rock.position
	trigger_area.body_entered.connect(_on_trigger_entered)
	rock.body_entered.connect(_on_rock_hit)


func _physics_process(delta: float) -> void:
	if _falling:
		rock.position.y += fall_speed * delta
		if rock.position.y > 260.0:
			_reset_trap()


func _on_trigger_entered(body: Node2D) -> void:
	if _triggered or not body.is_in_group("player"):
		return
	_triggered = true
	# Brief shake telegraph before dropping
	var tw := create_tween()
	tw.tween_property(rock, "position:x", _start_rock_pos.x - 2.0, 0.06)
	tw.tween_property(rock, "position:x", _start_rock_pos.x + 2.0, 0.06)
	tw.tween_property(rock, "position:x", _start_rock_pos.x, 0.06)
	tw.tween_callback(func(): _falling = true)


func _on_rock_hit(body: Node2D) -> void:
	if not _falling:
		return
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(damage, rock.global_position)
		_reset_trap()
	elif body is TileMapLayer or body is StaticBody2D:
		_reset_trap()


func _reset_trap() -> void:
	_falling = false
	rock.visible = false
	rock.set_deferred("monitoring", false)
	await get_tree().create_timer(reset_delay).timeout
	if is_inside_tree():
		rock.position = _start_rock_pos
		rock.visible = true
		rock.monitoring = true
		_triggered = false
