extends Area2D
class_name MysteryBox
## Mystery Box that requires 3 Ancient Keys to open and rewards the Wooden Sword.

signal box_opened(reward_id: String)

@export var required_keys: int = 3
@export var reward_id: String = "throwing_knife"
@export var melee_damage_bonus: int = 0
@export var score_value: int = 200

var _player_inside: bool = false
var _opened: bool = false
var _player_ref: Node = null

@onready var sprite: Sprite2D = $Sprite2D
@onready var prompt_label: Label = $PromptLabel


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if prompt_label != null:
		prompt_label.visible = false
	_update_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if _opened or not _player_inside:
		return
	if event.is_action_pressed("interact", false):
		get_viewport().set_input_as_handled()
		_try_open()


func _on_body_entered(body: Node2D) -> void:
	if _opened or not body.is_in_group("player"):
		return
	_player_inside = true
	_player_ref = body
	_update_prompt()
	if prompt_label != null:
		prompt_label.visible = true
	if GameManager != null:
		GameManager.set_interactable_in_range(true)


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_inside = false
		_player_ref = null
		if prompt_label != null and not _opened:
			prompt_label.visible = false
		if GameManager != null:
			GameManager.set_interactable_in_range(false)


func _get_key_count() -> int:
	if GameManager == null:
		return 0
	return int(GameManager.inventory.get("ancient_key", 0))


func _update_prompt() -> void:
	if prompt_label == null or _opened:
		return
	var keys: int = _get_key_count()
	if keys >= required_keys:
		prompt_label.text = "Tap OPEN"
		prompt_label.modulate = Color(1.0, 0.9, 0.35, 1.0)
	else:
		prompt_label.text = "Need %d Keys (%d/%d)" % [required_keys, keys, required_keys]
		prompt_label.modulate = Color(1.0, 0.65, 0.45, 1.0)


func _try_open() -> void:
	var keys: int = _get_key_count()
	if keys < required_keys:
		_update_prompt()
		if AudioManager != null:
			AudioManager.play_sfx("res://assets/audio/sfx/ui_back.wav", 0.05)
		return

	_opened = true
	if GameManager != null:
		GameManager.set_interactable_in_range(false)
		GameManager.add_item_to_inventory(reward_id, 1)
		GameManager.add_score(score_value)

	if _player_ref != null and "attack_damage" in _player_ref and melee_damage_bonus > 0:
		_player_ref.attack_damage += melee_damage_bonus

	if AudioManager != null:
		AudioManager.play_sfx("res://assets/audio/sfx/victory.wav", 0.0)

	if sprite != null:
		sprite.modulate = Color(1.2, 1.1, 0.7, 1.0)

	if prompt_label != null:
		prompt_label.visible = true
		prompt_label.text = "Throwing Knife! (5 DMG)"
		prompt_label.modulate = Color(0.45, 1.0, 0.55, 1.0)
		var tw := create_tween()
		tw.tween_interval(2.5)
		tw.tween_property(prompt_label, "modulate:a", 0.0, 0.5)

	box_opened.emit(reward_id)
