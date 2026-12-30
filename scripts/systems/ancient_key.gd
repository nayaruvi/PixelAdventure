extends Area2D
class_name AncientKey
## Collectible Ancient Key for Level 1. Collect 3 keys to unlock the Mystery Box.

signal key_collected(key_index: int)

@export var key_index: int = 1
@export var score_value: int = 100

var _collected: bool = false
var _bob_time: float = 0.0
var _base_y: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D


const KEY_TEXTURE: Texture2D = preload("res://assets/objects/ancient_key.png")


func _ready() -> void:
	if sprite != null:
		if sprite.texture == null:
			sprite.texture = KEY_TEXTURE
		_base_y = sprite.position.y
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _collected or sprite == null:
		return
	_bob_time += delta * 4.0
	sprite.position.y = _base_y + sin(_bob_time) * 2.5


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	set_deferred("monitoring", false)

	if GameManager != null:
		GameManager.add_special_item("ancient_key", 1, score_value)
	if AudioManager != null:
		AudioManager.play_sfx("res://assets/audio/sfx/gem.wav", 0.06)

	key_collected.emit(key_index)

	if sprite != null:
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(sprite, "position:y", sprite.position.y - 12.0, 0.24)
		tw.tween_property(sprite, "modulate:a", 0.0, 0.24)
		tw.chain().tween_callback(queue_free)
	else:
		queue_free()


func _create_key_texture() -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var gold := Color(1.0, 0.84, 0.18, 1.0)
	var shine := Color(1.0, 0.96, 0.65, 1.0)
	var outline := Color(0.45, 0.26, 0.04, 1.0)

	# Key ring (left side)
	var ring_pixels := [
		Vector2i(3, 5), Vector2i(4, 5), Vector2i(5, 5),
		Vector2i(2, 6), Vector2i(6, 6),
		Vector2i(2, 7), Vector2i(6, 7),
		Vector2i(2, 8), Vector2i(6, 8),
		Vector2i(3, 9), Vector2i(4, 9), Vector2i(5, 9),
	]
	for p in ring_pixels:
		img.set_pixelv(p, gold)
	img.set_pixel(3, 6, shine)
	img.set_pixel(4, 6, shine)

	# Key shaft
	for x in range(7, 14):
		img.set_pixel(x, 7, gold)
		img.set_pixel(x, 8, outline)
	img.set_pixel(8, 7, shine)

	# Key teeth
	img.set_pixel(11, 9, gold)
	img.set_pixel(11, 10, gold)
	img.set_pixel(13, 9, gold)
	img.set_pixel(13, 10, gold)

	return ImageTexture.create_from_image(img)
