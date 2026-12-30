extends Area2D
class_name MysteryBox
## Mystery Box that requires 3 Ancient Keys to open and rewards the Wooden Sword.

signal box_opened(reward_id: String)

@export var required_keys: int = 3
@export var reward_id: String = "throwing_knife"
@export var reward_amount: int = 2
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
	if _get_key_count() >= required_keys:
		_try_open()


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
		if sprite != null:
			var base_x: float = sprite.position.x
			var shake_tw := create_tween()
			shake_tw.tween_property(sprite, "position:x", base_x - 4.0, 0.05)
			shake_tw.tween_property(sprite, "position:x", base_x + 4.0, 0.05)
			shake_tw.tween_property(sprite, "position:x", base_x - 2.0, 0.05)
			shake_tw.tween_property(sprite, "position:x", base_x, 0.05)
		if AudioManager != null:
			AudioManager.play_sfx("res://assets/audio/sfx/ui_back.wav", 0.05)
		return

	_opened = true
	if GameManager != null:
		GameManager.set_interactable_in_range(false)
		GameManager.add_item_to_inventory(reward_id, reward_amount)
		GameManager.add_score(score_value)

	if _player_ref != null and "attack_damage" in _player_ref and melee_damage_bonus > 0:
		_player_ref.attack_damage += melee_damage_bonus

	if AudioManager != null:
		AudioManager.play_sfx("res://assets/audio/sfx/victory.wav", 0.0)

	_play_open_animation()

	if prompt_label != null:
		prompt_label.visible = true
		prompt_label.text = "%dx THROWING KNIVES UNLOCKED! (5 DMG)" % reward_amount
		prompt_label.modulate = Color(1.0, 0.92, 0.4, 1.0)
		var tw := create_tween()
		tw.tween_interval(2.8)
		tw.tween_property(prompt_label, "modulate:a", 0.0, 0.5)

	box_opened.emit(reward_id)


func _play_open_animation() -> void:
	# 1. Squash & elastic pop on the Mystery Box sprite
	if sprite != null:
		var base_scale: Vector2 = sprite.scale
		var box_tw := create_tween()
		box_tw.tween_property(sprite, "scale", Vector2(base_scale.x * 1.22, base_scale.y * 0.78), 0.1)
		box_tw.tween_property(sprite, "scale", Vector2(base_scale.x * 1.32, base_scale.y * 1.28), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		box_tw.parallel().tween_property(sprite, "modulate", Color(1.35, 1.25, 0.75, 1.0), 0.2)
		box_tw.tween_property(sprite, "scale", base_scale, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	# 2. Three Ancient Keys spiral down into the box
	var key_tex: Texture2D = GameManager.load_texture_safe("res://assets/objects/ancient_key.png") if GameManager != null else null
	if key_tex != null:
		for i in range(required_keys):
			var k := Sprite2D.new()
			k.texture = key_tex
			k.z_index = 15
			add_child(k)
			var start_angle: float = (float(i) / float(required_keys)) * TAU
			k.position = Vector2(cos(start_angle) * 28.0, -34.0 + sin(start_angle) * 10.0)
			var ktw := k.create_tween()
			ktw.set_parallel(true)
			ktw.tween_property(k, "position", Vector2.ZERO, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			ktw.tween_property(k, "rotation", TAU, 0.34)
			ktw.tween_property(k, "scale", Vector2(0.3, 0.3), 0.34)
			ktw.chain().tween_callback(k.queue_free)

	# 3. Golden treasure particle fountain
	var burst := CPUParticles2D.new()
	burst.emitting = true
	burst.one_shot = true
	burst.explosiveness = 0.9
	burst.amount = 30
	burst.lifetime = 0.75
	burst.direction = Vector2(0, -1)
	burst.spread = 65.0
	burst.initial_velocity_min = 70.0
	burst.initial_velocity_max = 165.0
	burst.gravity = Vector2(0, 220.0)
	burst.scale_amount_min = 1.8
	burst.scale_amount_max = 3.6
	burst.color = Color(1.0, 0.88, 0.28, 1.0)
	add_child(burst)
	get_tree().create_timer(1.0).timeout.connect(func():
		if is_instance_valid(burst):
			burst.queue_free()
	)

	# 4. Reward Throwing Knives (2x) rise out of the box with a golden glow
	var reward_tex: Texture2D = GameManager.load_texture_safe("res://assets/weapons/throwing_knife.png") if GameManager != null else null
	if reward_tex != null:
		var count: int = maxi(reward_amount, 1)
		for i in range(count):
			var knife := Sprite2D.new()
			knife.texture = reward_tex
			knife.z_index = 18
			knife.scale = Vector2(0.4, 0.4)
			knife.modulate = Color(1.3, 1.25, 0.9, 1.0)
			var x_offset: float = 0.0 if count == 1 else (-12.0 + float(i) * 24.0)
			add_child(knife)
			var rtw := knife.create_tween()
			rtw.tween_property(knife, "position", Vector2(x_offset, -38.0), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			rtw.parallel().tween_property(knife, "scale", Vector2(1.75, 1.75), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			rtw.parallel().tween_property(knife, "rotation", TAU * (1.0 if i % 2 == 0 else -1.0), 0.45)
			rtw.tween_interval(0.9)
			rtw.tween_property(knife, "position:y", -54.0, 0.4)
			rtw.parallel().tween_property(knife, "modulate:a", 0.0, 0.4)
			rtw.chain().tween_callback(knife.queue_free)
