extends AnimatableBody2D
class_name MovingPlatform
## Smoothly oscillating moving platform that carries CharacterBody2D riders.

@export var move_offset: Vector2 = Vector2(96.0, 0.0)
@export var speed: float = 55.0
@export var pause_duration: float = 0.4

var _start_pos: Vector2 = Vector2.ZERO
var _target_pos: Vector2 = Vector2.ZERO
var _going_to_target: bool = true
var _pause_timer: float = 0.0


func _ready() -> void:
	sync_to_physics = true
	_start_pos = position
	_target_pos = _start_pos + move_offset


func _physics_process(delta: float) -> void:
	if move_offset.is_zero_approx():
		return
	if _pause_timer > 0.0:
		_pause_timer = maxf(_pause_timer - delta, 0.0)
		return

	var dest: Vector2 = _target_pos if _going_to_target else _start_pos
	var next_pos: Vector2 = position.move_toward(dest, speed * delta)
	position = next_pos

	if position.distance_to(dest) < 0.5:
		position = dest
		_going_to_target = not _going_to_target
		_pause_timer = pause_duration
