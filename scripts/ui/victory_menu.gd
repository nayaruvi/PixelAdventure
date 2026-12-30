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
		var lvl_id: int = GameManager.current_level_id
		var lvl_name: String = GameManager.get_level_name(lvl_id)
		var story_line: String = ""
		match lvl_id:
			1:
				story_line = "Pandya forces defeated! Aditya enters the Dark Cave."
			2:
				story_line = "Pallava guardian defeated! The passage to Thanjavur opens."
			3:
				story_line = "Thanjavur captured! The Chola Tiger Flag rises!"
		summary_label.text = "%s Completed!\n%s\nScore: %d  |  Coins: %d  |  Gems: %d  |  Relics: %d" % [
			lvl_name,
			story_line,
			GameManager.score,
			GameManager.coins,
			GameManager.gems,
			GameManager.special_items,
		]
		next_btn.visible = lvl_id < GameManager.MAX_LEVELS
	if next_btn.visible:
		next_btn.grab_focus()
	else:
		menu_btn.grab_focus()


func _on_next() -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	get_tree().paused = false
	if GameManager != null:
		GameManager.play_cutscene_for_level(GameManager.current_level_id + 1)


func _on_menu() -> void:
	if AudioManager != null:
		AudioManager.play_ui_back()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")
