extends Control
## Pause Menu overlay supporting Resume, Restart Level, Settings, and Main Menu.

@onready var resume_btn: Button = $Panel/VBox/ResumeBtn
@onready var restart_btn: Button = $Panel/VBox/RestartBtn
@onready var settings_btn: Button = $Panel/VBox/SettingsBtn
@onready var main_menu_btn: Button = $Panel/VBox/MainMenuBtn
@onready var settings_overlay: Control = $SettingsMenu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for btn in [resume_btn, restart_btn, settings_btn, main_menu_btn]:
		btn.focus_entered.connect(func():
			if AudioManager != null:
				AudioManager.play_ui_move()
		)

	resume_btn.pressed.connect(_on_resume)
	restart_btn.pressed.connect(_on_restart)
	settings_btn.pressed.connect(_on_settings)
	main_menu_btn.pressed.connect(_on_main_menu)

	if settings_overlay != null:
		settings_overlay.visible = false
		if settings_overlay.has_signal("closed"):
			settings_overlay.closed.connect(_on_settings_closed)


func open_pause() -> void:
	visible = true
	if settings_overlay != null:
		settings_overlay.visible = false
	if GameManager != null:
		GameManager.pause_game()
	resume_btn.grab_focus()


func close_pause() -> void:
	visible = false
	if settings_overlay != null:
		settings_overlay.visible = false
	if GameManager != null:
		GameManager.resume_game()


func _on_resume() -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	close_pause()


func _on_restart() -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	get_tree().paused = false
	if GameManager != null:
		GameManager.reset_level_checkpoint()
		GameManager.set_health(GameManager.max_health)
		GameManager.set_game_state(GameManager.GameState.PLAYING)
	get_tree().reload_current_scene()


func _on_settings() -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	if settings_overlay != null:
		settings_overlay.visible = true
		if settings_overlay.has_method("refresh_values"):
			settings_overlay.refresh_values()


func _on_settings_closed() -> void:
	if settings_overlay != null:
		settings_overlay.visible = false
	resume_btn.grab_focus()


func _on_main_menu() -> void:
	if AudioManager != null:
		AudioManager.play_ui_back()
	get_tree().paused = false
	if SaveManager != null:
		SaveManager.save_game()
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")
