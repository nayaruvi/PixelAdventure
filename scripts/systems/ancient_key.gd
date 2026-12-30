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
	sprite.position.y = _base_y + sin(_bob_time) * 3.0
	var pulse: float = 1.0 + sin(_bob_time * 1.3) * 0.08
	sprite.scale = Vector2(pulse, pulse)
	sprite.rotation = sin(_bob_time * 0.6) * 0.12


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
	_spawn_collect_burst()
	_spawn_floating_label()

	if sprite != null:
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(sprite, "position:y", sprite.position.y - 28.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(sprite, "rotation", sprite.rotation + TAU, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(sprite, "scale", Vector2(1.55, 1.55), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(sprite, "modulate", Color(1.6, 1.45, 0.7, 1.0), 0.16)
		tw.chain().tween_property(sprite, "scale", Vector2(0.4, 0.4), 0.18)
		tw.parallel().tween_property(sprite, "modulate:a", 0.0, 0.18)
		tw.chain().tween_callback(queue_free)
	else:
		queue_free()


func _spawn_collect_burst() -> void:
	var burst := CPUParticles2D.new()
	burst.emitting = true
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = 20
	burst.lifetime = 0.48
	burst.direction = Vector2(0, -1)
	burst.spread = 180.0
	burst.initial_velocity_min = 45.0
	burst.initial_velocity_max = 120.0
	burst.gravity = Vector2(0, 160.0)
	burst.scale_amount_min = 1.5
	burst.scale_amount_max = 3.2
	burst.color = Color(1.0, 0.88, 0.3, 1.0)
	var parent_node := get_parent()
	if parent_node != null:
		parent_node.add_child(burst)
		burst.global_position = global_position
		get_tree().create_timer(0.6).timeout.connect(func():
			if is_instance_valid(burst):
				burst.queue_free()
		)


func _spawn_floating_label() -> void:
	var lbl := Label.new()
	var total_keys: int = int(GameManager.inventory.get("ancient_key", 1)) if GameManager != null else key_index
	lbl.text = "KEY %d/3! +%d" % [total_keys, score_value]
	lbl.add_theme_font_size_override("font_size", 9)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.02, 1.0))
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.z_index = 20
	var parent_node := get_parent()
	if parent_node != null:
		parent_node.add_child(lbl)
		lbl.global_position = global_position + Vector2(-24, -18)
		var tw := lbl.create_tween()
		tw.set_parallel(true)
		tw.tween_property(lbl, "position:y", lbl.position.y - 24.0, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(lbl, "modulate:a", 0.0, 0.75).set_delay(0.25)
		tw.chain().tween_callback(lbl.queue_free)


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
