extends Control
## Victory overlay displaying level summary, rewards, Next Level, and Main Menu.

@onready var summary_label: Label = $Panel/VBox/SummaryLabel
@onready var next_btn: Button = $Panel/VBox/NextBtn
@onready var menu_btn: Button = $Panel/VBox/MenuBtn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	next_btn.pressed.connect(_on_next)
	menu_btn.pressed.connect(_on_menu)


func open_victory() -> void:
	visible = true
	if AudioManager != null:
		AudioManager.play_sfx("res://assets/audio/sfx/victory.wav", 0.0)

	if GameManager != null:
		var lvl_name: String = GameManager.get_level_name(GameManager.current_level_id)
		summary_label.text = "%s Completed!\nScore: %d  |  Coins: %d  |  Gems: %d  |  Relics: %d" % [
			lvl_name,
			GameManager.score,
			GameManager.coins,
			GameManager.gems,
			GameManager.special_items,
		]
		next_btn.visible = GameManager.current_level_id < GameManager.MAX_LEVELS
	if next_btn.visible:
		next_btn.grab_focus()
	else:
		menu_btn.grab_focus()


func _on_next() -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	get_tree().paused = false
	if GameManager != null:
		GameManager.load_level(GameManager.current_level_id + 1)


func _on_menu() -> void:
	if AudioManager != null:
		AudioManager.play_ui_back()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")
