extends Area2D
class_name ExitPortal
## Level exit door/portal that completes the current level or transitions to the next.

signal portal_entered(level_id: int, next_scene: String)

@export var level_id: int = 1
@export_file("*.tscn") var next_level_scene: String = ""
@export var requires_interact: bool = false
@export var required_keys: int = 0
@export var custom_door_texture: Texture2D = null

var _player_inside: bool = false
var _triggered: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var prompt_label: Label = get_node_or_null("PromptLabel") as Label


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if custom_door_texture != null:
		if sprite != null:
			sprite.visible = false
		var door_sp := Sprite2D.new()
		door_sp.name = "DoorSprite"
		door_sp.texture = custom_door_texture
		var door_scale: float = 1.15
		door_sp.scale = Vector2(door_scale, door_scale)
		var h: float = custom_door_texture.get_height() * door_scale
		door_sp.position = Vector2(0.0, -h * 0.5)
		add_child(door_sp)
		if prompt_label != null:
			prompt_label.position.y = -h - 18.0
	elif sprite != null:
		sprite.play(&"idle")
	if prompt_label != null:
		prompt_label.visible = false
	if GameManager != null:
		GameManager.special_items_changed.connect(func(_c): _update_prompt())
		GameManager.inventory_changed.connect(func(_i): _update_prompt())


func _unhandled_input(event: InputEvent) -> void:
	if _triggered or not requires_interact or not _player_inside:
		return
	if event.is_action_pressed("interact", false):
		get_viewport().set_input_as_handled()
		trigger_portal()


func _on_body_entered(body: Node2D) -> void:
	if _triggered or not body.is_in_group("player"):
		return
	_player_inside = true
	_update_prompt()
	if prompt_label != null and requires_interact:
		prompt_label.visible = true
	if requires_interact and GameManager != null:
		GameManager.set_interactable_in_range(true)
	if not requires_interact:
		trigger_portal()


func _update_prompt() -> void:
	if prompt_label == null:
		return
	if required_keys > 0 and GameManager != null:
		var keys: int = GameManager.get_key_count()
		if keys < required_keys:
			prompt_label.text = "LOCKED! NEED %d KEYS (%d/%d)" % [required_keys, keys, required_keys]
			prompt_label.modulate = Color(1.0, 0.45, 0.35, 1.0)
			return
	prompt_label.text = "[E] / INTERACT"
	prompt_label.modulate = Color(1.0, 0.94, 0.6, 1.0)


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_inside = false
		if prompt_label != null:
			prompt_label.visible = false
		if GameManager != null:
			GameManager.set_interactable_in_range(false)


func trigger_portal() -> void:
	if _triggered:
		return
	if required_keys > 0 and GameManager != null and GameManager.get_key_count() < required_keys:
		_update_prompt()
		if AudioManager != null:
			AudioManager.play_ui_back()
		return
	_triggered = true
	if GameManager != null:
		GameManager.set_interactable_in_range(false)
	if AudioManager != null:
		AudioManager.play_sfx("res://assets/audio/sfx/portal.wav", 0.0)
	if GameManager != null:
		GameManager.complete_level(level_id)
	portal_entered.emit(level_id, next_level_scene)
