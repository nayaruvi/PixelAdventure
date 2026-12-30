extends Area2D
class_name CollectibleItem
## Reusable collectible for Coins, Gems, Special Relics, and Health Pickups.

enum CollectibleType {
	COIN,
	GEM,
	SPECIAL,
	HEART,
}

signal collected(item_type: CollectibleType)

@export var item_type: CollectibleType = CollectibleType.COIN
@export var item_id: String = "relic"
@export var score_value: int = 10
@export var heal_amount: int = 1

var _collected: bool = false
var _bob_time: float = 0.0
var _base_y: float = 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	_base_y = sprite.position.y if sprite else 0.0
	body_entered.connect(_on_body_entered)
	_play_type_animation()


func _process(delta: float) -> void:
	if _collected or sprite == null:
		return
	_bob_time += delta * 4.0
	sprite.position.y = _base_y + sin(_bob_time) * 2.0


func _play_type_animation() -> void:
	if sprite == null:
		return
	match item_type:
		CollectibleType.COIN:
			if GameManager != null:
				var coin_tex := GameManager.load_texture_safe("res://assets/ui/realistic_coin_sheet.png")
				if coin_tex != null:
					var cf := SpriteFrames.new()
					if cf.has_animation(&"default"):
						cf.remove_animation(&"default")
					cf.add_animation(&"coin")
					cf.set_animation_speed(&"coin", 7.0)
					cf.set_animation_loop(&"coin", true)
					for col in range(4):
						var at := AtlasTexture.new()
						at.atlas = coin_tex
						at.region = Rect2(col * 64, 0, 64, 64)
						cf.add_frame(&"coin", at)
					sprite.sprite_frames = cf
					sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
					sprite.scale = Vector2(0.28, 0.28)
			sprite.play(&"coin")
		CollectibleType.GEM:
			if GameManager != null:
				var tex: Texture2D = GameManager.load_texture_safe("res://assets/objects/diamond.png")
				if tex != null:
					var sf := SpriteFrames.new()
					sf.add_animation(&"gem")
					sf.add_frame(&"gem", tex)
					sprite.sprite_frames = sf
			sprite.play(&"gem")
		CollectibleType.SPECIAL:
			sprite.play(&"special")
		CollectibleType.HEART:
			sprite.play(&"heart")


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	set_deferred("monitoring", false)

	match item_type:
		CollectibleType.COIN:
			if GameManager != null:
				GameManager.add_coin(1, score_value)
			_play_sfx("res://assets/audio/sfx/coin.wav")
		CollectibleType.GEM:
			if GameManager != null:
				GameManager.add_gem(1, score_value)
			_play_sfx("res://assets/audio/sfx/gem.wav")
		CollectibleType.SPECIAL:
			if GameManager != null:
				GameManager.add_special_item(item_id, 1, score_value)
			_play_sfx("res://assets/audio/sfx/gem.wav")
		CollectibleType.HEART:
			if body.has_method("heal"):
				body.heal(heal_amount)
			_play_sfx("res://assets/audio/sfx/pickup_heart.wav")

	collected.emit(item_type)

	if sprite != null:
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(sprite, "position:y", sprite.position.y - 10.0, 0.22)
		tw.tween_property(sprite, "modulate:a", 0.0, 0.22)
		tw.chain().tween_callback(queue_free)
	else:
		queue_free()


func _play_sfx(path: String) -> void:
	if AudioManager != null:
		AudioManager.play_sfx(path, 0.06)
