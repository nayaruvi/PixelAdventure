extends Control
## Main Menu controller with animated title, Continue/New Game, Level Select, Settings, and Quit.

const MENU_BGM: String = "res://assets/audio/music/menu_bgm.wav"

@onready var title_label: Label = $CenterContainer/VBox/TitleBox/TitleLabel
@onready var continue_btn: Button = $CenterContainer/VBox/Buttons/ContinueBtn
@onready var play_btn: Button = $CenterContainer/VBox/Buttons/PlayBtn
@onready var levels_btn: Button = $CenterContainer/VBox/Buttons/LevelsBtn
@onready var settings_btn: Button = $CenterContainer/VBox/Buttons/SettingsBtn
@onready var quit_btn: Button = $CenterContainer/VBox/Buttons/QuitBtn
@onready var settings_overlay: Control = $SettingsMenu

var _anim_time: float = 0.0
var _base_title_y: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	if GameManager != null:
		GameManager.set_game_state(GameManager.GameState.MENU)
	if AudioManager != null:
		AudioManager.play_music(MENU_BGM)

	if title_label != null:
		_base_title_y = title_label.position.y

	var has_save: bool = SaveManager != null and SaveManager.has_save_data()
	continue_btn.disabled = not has_save
	continue_btn.visible = true

	for btn in [continue_btn, play_btn, levels_btn, settings_btn, quit_btn]:
		btn.focus_entered.connect(_on_button_focus)

	continue_btn.pressed.connect(_on_continue_pressed)
	play_btn.pressed.connect(_on_play_pressed)
	levels_btn.pressed.connect(_on_levels_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)

	if settings_overlay != null:
		settings_overlay.visible = false
		if settings_overlay.has_signal("closed"):
			settings_overlay.closed.connect(_on_settings_closed)

	if has_save:
		continue_btn.grab_focus()
	else:
		play_btn.grab_focus()


func _process(delta: float) -> void:
	if title_label != null:
		_anim_time += delta * 2.4
		title_label.position.y = _base_title_y + sin(_anim_time) * 3.0


func _on_button_focus() -> void:
	if AudioManager != null:
		AudioManager.play_ui_move()


func _on_continue_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	if GameManager != null:
		GameManager.continue_saved_game()


func _on_play_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	if GameManager != null:
		GameManager.start_new_game(1)
		GameManager.load_level(1)


func _on_levels_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	get_tree().change_scene_to_file("res://scenes/menus/level_select.tscn")


func _on_settings_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	if settings_overlay != null:
		settings_overlay.visible = true
		if settings_overlay.has_method("refresh_values"):
			settings_overlay.refresh_values()


func _on_settings_closed() -> void:
	if settings_overlay != null:
		settings_overlay.visible = false
	play_btn.grab_focus()


func _on_quit_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_back()
	get_tree().quit()
