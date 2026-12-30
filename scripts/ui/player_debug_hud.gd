extends CanvasLayer
## Live debug overlay for the Player Test Scene.

@export var player_path: NodePath
@onready var info_label: Label = $Panel/InfoLabel
var _player: PlayerController


func _ready() -> void:
	if not player_path.is_empty():
		_player = get_node_or_null(player_path) as PlayerController


func _process(_delta: float) -> void:
	if _player == null:
		return
	var anim: String = String(_player.sprite.animation) if _player.sprite else "-"
	var facing_str: String = "Right" if _player._facing > 0.0 else "Left"
	info_label.text = (
		"State: %s | Anim: %s | Facing: %s\n" % [_player.get_state_name(), anim, facing_str]
		+ "HP: %d/%d | Vel: (%d, %d)\n" % [_player.current_health, _player.max_health, int(_player.velocity.x), int(_player.velocity.y)]
		+ "Controls: A/D Move | Shift Run | W/Up Jump/2xJump | Space Attack | R Respawn"
	)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		get_tree().reload_current_scene()
