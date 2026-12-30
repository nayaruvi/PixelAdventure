extends Control
class_name StoryCutscene
## Animated pixel-art story cutscene player for the Chola Empire campaign.
## Plays before Level 1 (Vijayalaya's mission + Pandya ambush),
## before Level 2 (Secret Dark Cave + Pallava blockade), and before Level 3 (Thanjavur battle).

const ADITYA_PORTRAIT: String = "res://assets/characters/chola_kings/king_4_portrait.png"
const VIJAYALAYA_PORTRAIT: String = "res://assets/characters/chola_kings/king_1_portrait.png"
const PANDYA_PORTRAIT: String = "res://assets/characters/chola_kings/king_5_portrait.png"
const BOSS_PORTRAIT: String = "res://assets/characters/chola_kings/king_6_portrait.png"

const CHAPTERS: Dictionary = {
	1: {
		"target_level": 1,
		"slides": [
			{
				"bg": "res://assets/backgrounds/cutscene_palace.png",
				"left": VIJAYALAYA_PORTRAIT,
				"right": ADITYA_PORTRAIT,
				"speaker": "KING VIJAYALAYA CHOLA I",
				"text": "My son Aditya, the Mutharaiyar rulers hold Thanjavur. March forth and conquer Thanjavur as our Chola headquarters!",
				"duration": 5.5,
			},
			{
				"bg": "res://assets/backgrounds/cutscene_forest_ambush.png",
				"left": ADITYA_PORTRAIT,
				"right": PANDYA_PORTRAIT,
				"speaker": "CHOLA CHRONICLES — CHAPTER 1",
				"text": "Aditya accepts the mission and rides toward Thanjavur. In the Enchanted Forest, Pandya forces block his path! Defeat them to break through!",
				"duration": 5.5,
			},
		],
	},
	2: {
		"target_level": 2,
		"slides": [
			{
				"bg": "res://assets/backgrounds/cutscene_cave_passage.png",
				"left": ADITYA_PORTRAIT,
				"right": BOSS_PORTRAIT,
				"speaker": "CHOLA CHRONICLES — CHAPTER 2",
				"text": "With the Pandya army defeated, Aditya discovers a secret Dark Cave leading to Thanjavur — but Pallava warriors emerge to stop his advance!",
				"duration": 5.5,
			},
		],
	},
	3: {
		"target_level": 3,
		"slides": [
			{
				"bg": "res://assets/backgrounds/ruins_bg.png",
				"left": ADITYA_PORTRAIT,
				"right": BOSS_PORTRAIT,
				"speaker": "CHOLA CHRONICLES — FINALE",
				"text": "Emerging from the secret cave, Aditya reaches the gates of Thanjavur! Defeat the Mutharaiyar ruler and raise the Chola Tiger Flag!",
				"duration": 5.5,
			},
		],
	},
}

@onready var bg_rect: TextureRect = $BGViewport/Background
@onready var left_actor: TextureRect = $Actors/LeftActor
@onready var right_actor: TextureRect = $Actors/RightActor
@onready var dialogue_panel: PanelContainer = $DialoguePanel
@onready var speaker_label: Label = $DialoguePanel/VBox/SpeakerLabel
@onready var body_label: Label = $DialoguePanel/VBox/BodyLabel
@onready var next_btn: Button = $DialoguePanel/VBox/Footer/NextBtn
@onready var skip_btn: Button = $DialoguePanel/VBox/Footer/SkipBtn

var _chapter_id: int = 1
var _slides: Array = []
var _slide_idx: int = 0
var _target_level: int = 1
var _tween: Tween = null
var _auto_timer: float = 0.0
var _finished: bool = false


func _ready() -> void:
	get_tree().paused = false
	if AudioManager != null:
		AudioManager.play_music("res://assets/audio/music/menu_bgm.wav")

	if dialogue_panel != null:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.05, 0.04, 0.92)
		sb.border_color = Color(0.9, 0.72, 0.28, 1.0)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		dialogue_panel.add_theme_stylebox_override("panel", sb)

	next_btn.pressed.connect(_on_next_pressed)
	skip_btn.pressed.connect(_on_skip_pressed)

	_chapter_id = GameManager.pending_cutscene_id if GameManager != null else 1
	var chapter: Dictionary = CHAPTERS.get(_chapter_id, CHAPTERS[1])
	_target_level = int(chapter.get("target_level", 1))
	_slides = chapter.get("slides", [])
	_show_slide(0)
	next_btn.grab_focus()


func _process(delta: float) -> void:
	if _finished or _slides.is_empty():
		return
	_auto_timer -= delta
	if _auto_timer <= 0.0:
		_on_next_pressed()


func _unhandled_input(event: InputEvent) -> void:
	if _finished:
		return
	if event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
		_on_next_pressed()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_on_skip_pressed()
		get_viewport().set_input_as_handled()


func _show_slide(idx: int) -> void:
	if idx >= _slides.size():
		_finish_cutscene()
		return

	_slide_idx = idx
	var slide: Dictionary = _slides[idx]
	_auto_timer = float(slide.get("duration", 5.5))

	if bg_rect != null and GameManager != null:
		bg_rect.texture = GameManager.load_texture_safe(String(slide.get("bg", "")))
		bg_rect.scale = Vector2(1.0, 1.0)
		bg_rect.position = Vector2.ZERO

	if left_actor != null and GameManager != null:
		left_actor.texture = GameManager.load_texture_safe(String(slide.get("left", "")))
		left_actor.modulate.a = 0.0
	if right_actor != null and GameManager != null:
		right_actor.texture = GameManager.load_texture_safe(String(slide.get("right", "")))
		right_actor.modulate.a = 0.0

	speaker_label.text = String(slide.get("speaker", ""))
	body_label.text = String(slide.get("text", ""))
	body_label.visible_ratio = 0.0
	next_btn.text = "NEXT >" if idx < _slides.size() - 1 else "BEGIN BATTLE >"

	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel(true)
	if bg_rect != null:
		_tween.tween_property(bg_rect, "scale", Vector2(1.08, 1.08), 5.0)
	if left_actor != null:
		_tween.tween_property(left_actor, "modulate:a", 1.0, 0.5)
	if right_actor != null:
		_tween.tween_property(right_actor, "modulate:a", 1.0, 0.6)
	_tween.tween_property(body_label, "visible_ratio", 1.0, 1.8)


func _on_next_pressed() -> void:
	if _finished:
		return
	if body_label.visible_ratio < 0.95:
		if _tween != null and _tween.is_valid():
			_tween.kill()
		body_label.visible_ratio = 1.0
		if left_actor != null:
			left_actor.modulate.a = 1.0
		if right_actor != null:
			right_actor.modulate.a = 1.0
		return
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	_show_slide(_slide_idx + 1)


func _on_skip_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	_finish_cutscene()


func _finish_cutscene() -> void:
	if _finished:
		return
	_finished = true
	if GameManager != null:
		GameManager.load_level(_target_level)
