extends Area2D
class_name CheckpointFlag
## Checkpoint flag that saves the player's respawn position when touched.

signal activated(checkpoint_pos: Vector2)

var is_activated: bool = false
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if sprite != null:
		sprite.play(&"inactive")


func _on_body_entered(body: Node2D) -> void:
	if is_activated or not body.is_in_group("player"):
		return
	activate()


func activate() -> void:
	if is_activated:
		return
	is_activated = true
	if sprite != null:
		sprite.play(&"active")
	if GameManager != null:
		GameManager.set_checkpoint(global_position)
	if SaveManager != null:
		SaveManager.save_game()
	if AudioManager != null:
		AudioManager.play_sfx("res://assets/audio/sfx/checkpoint.wav", 0.02)
	activated.emit(global_position)
