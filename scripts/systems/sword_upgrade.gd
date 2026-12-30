extends Area2D
class_name SwordUpgradePickup
## Special Royal Sword pickup placed near a Boss arena to boost Aditya's Sword damage.

signal sword_picked_up(new_damage: int)

@export var damage_bonus: int = 2
@export var score_value: int = 150

var _collected: bool = false
var _bob_time: float = 0.0
var _base_y: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var label: Label = get_node_or_null("Label") as Label


func _ready() -> void:
	if sprite != null:
		_base_y = sprite.position.y
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _collected or sprite == null:
		return
	_bob_time += delta * 4.5
	sprite.position.y = _base_y + sin(_bob_time) * 3.0


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	set_deferred("monitoring", false)

	if GameManager != null:
		GameManager.upgrade_sword(damage_bonus)
		GameManager.add_item_to_inventory("royal_sword", 1)
		GameManager.add_score(score_value)
		sword_picked_up.emit(GameManager.sword_damage)

	if AudioManager != null:
		AudioManager.play_sfx("res://assets/audio/sfx/victory.wav", 0.0)

	if label != null:
		label.text = "+%d SWORD DMG!" % damage_bonus
	if sprite != null:
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(sprite, "position:y", sprite.position.y - 16.0, 0.35)
		tw.tween_property(sprite, "modulate:a", 0.0, 0.35)
		tw.chain().tween_callback(queue_free)
	else:
		queue_free()
