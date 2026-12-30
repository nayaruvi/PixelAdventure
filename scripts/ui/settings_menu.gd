extends Control
## Reusable Settings menu for Master/Music/SFX audio buses and Fullscreen toggle.

signal closed

@onready var master_slider: HSlider = $Panel/VBox/MasterRow/MasterSlider
@onready var master_val: Label = $Panel/VBox/MasterRow/MasterVal
@onready var music_slider: HSlider = $Panel/VBox/MusicRow/MusicSlider
@onready var music_val: Label = $Panel/VBox/MusicRow/MusicVal
@onready var sfx_slider: HSlider = $Panel/VBox/SFXRow/SFXSlider
@onready var sfx_val: Label = $Panel/VBox/SFXRow/SFXVal
@onready var fullscreen_check: CheckBox = $Panel/VBox/FullscreenCheck
@onready var back_btn: Button = $Panel/VBox/BackBtn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	refresh_values()

	master_slider.value_changed.connect(_on_master_changed)
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	back_btn.pressed.connect(_on_back_pressed)


func refresh_values() -> void:
	if AudioManager != null:
		master_slider.set_value_no_signal(AudioManager.master_volume)
		music_slider.set_value_no_signal(AudioManager.music_volume)
		sfx_slider.set_value_no_signal(AudioManager.sfx_volume)
	_update_labels()
	fullscreen_check.set_pressed_no_signal(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	if visible:
		master_slider.grab_focus()


func _on_master_changed(val: float) -> void:
	if AudioManager != null:
		AudioManager.set_master_volume(val)
	_update_labels()


func _on_music_changed(val: float) -> void:
	if AudioManager != null:
		AudioManager.set_music_volume(val)
	_update_labels()


func _on_sfx_changed(val: float) -> void:
	if AudioManager != null:
		AudioManager.set_sfx_volume(val)
		AudioManager.play_ui_move()
	_update_labels()


func _on_fullscreen_toggled(toggled_on: bool) -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if toggled_on else DisplayServer.WINDOW_MODE_WINDOWED
	)
	if AudioManager != null:
		AudioManager.play_ui_confirm()


func _on_back_pressed() -> void:
	if SaveManager != null:
		SaveManager.save_settings()
	if AudioManager != null:
		AudioManager.play_ui_back()
	closed.emit()


func _update_labels() -> void:
	master_val.text = "%d%%" % int(round(master_slider.value * 100.0))
	music_val.text = "%d%%" % int(round(music_slider.value * 100.0))
	sfx_val.text = "%d%%" % int(round(sfx_slider.value * 100.0))
