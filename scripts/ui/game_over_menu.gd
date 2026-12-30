extends Control
## Game Over overlay with Retry and Main Menu actions.

@onready var retry_btn: Button = $Panel/VBox/RetryBtn
@onready var menu_btn: Button = $Panel/VBox/MenuBtn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	retry_btn.pressed.connect(_on_retry)
	menu_btn.pressed.connect(_on_menu)


func open_game_over() -> void:
	visible = true
	if AudioManager != null:
		AudioManager.play_sfx("res://assets/audio/sfx/game_over.wav", 0.0)
	retry_btn.grab_focus()


func _on_retry() -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	get_tree().paused = false
	if GameManager != null:
		GameManager.set_health(GameManager.max_health)
		GameManager.set_game_state(GameManager.GameState.PLAYING)
	get_tree().reload_current_scene()


func _on_menu() -> void:
	if AudioManager != null:
		AudioManager.play_ui_back()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")
