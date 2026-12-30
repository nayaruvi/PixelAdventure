extends Control
## Level Selection menu displaying unlock status and best high scores per level.

@onready var level1_btn: Button = $CenterContainer/VBox/LevelButtons/Level1Btn
@onready var level2_btn: Button = $CenterContainer/VBox/LevelButtons/Level2Btn
@onready var level3_btn: Button = $CenterContainer/VBox/LevelButtons/Level3Btn
@onready var back_btn: Button = $CenterContainer/VBox/BackBtn


func _ready() -> void:
	if SaveManager != null and SaveManager.has_save_data():
		SaveManager.load_game()

	var unlocked: int = GameManager.unlocked_level_id if GameManager != null else 1
	var scores: Dictionary = GameManager.high_scores if GameManager != null else {}

	_setup_level_button(level1_btn, 1, "1. Enchanted Forest (Pandya)", unlocked, scores)
	_setup_level_button(level2_btn, 2, "2. Dark Cave (Pallava)", unlocked, scores)
	_setup_level_button(level3_btn, 3, "3. Thanjavur Ruins (Mutharaiyar)", unlocked, scores)

	for btn in [level1_btn, level2_btn, level3_btn, back_btn]:
		btn.focus_entered.connect(func():
			if AudioManager != null:
				AudioManager.play_ui_move()
		)

	level1_btn.pressed.connect(func(): _start_level(1))
	level2_btn.pressed.connect(func(): _start_level(2))
	level3_btn.pressed.connect(func(): _start_level(3))
	back_btn.pressed.connect(_on_back_pressed)

	level1_btn.grab_focus()


func _setup_level_button(btn: Button, lvl_id: int, title: String, unlocked: int, scores: Dictionary) -> void:
	var is_unlocked: bool = lvl_id <= unlocked
	btn.disabled = not is_unlocked
	var best: int = int(scores.get(lvl_id, 0))
	if is_unlocked:
		btn.text = "%s   [Best: %d]" % [title, best]
	else:
		btn.text = "%s   [LOCKED]" % title


func _start_level(lvl_id: int) -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	if GameManager != null:
		GameManager.start_new_game(lvl_id)
		GameManager.load_level(lvl_id)


func _on_back_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_back()
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		_on_back_pressed()
		get_viewport().set_input_as_handled()
