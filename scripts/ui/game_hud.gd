extends CanvasLayer
class_name GameHUD
## Reusable In-Game HUD managing health, collectibles, score, level name,
## boss health bar, inventory toggle, pause menu, game over, and victory overlays.

@onready var health_bar: ProgressBar = $TopBar/HBox/HealthBar
@onready var health_label: Label = $TopBar/HBox/HealthLabel
@onready var stats_label: Label = $TopBar/HBox/StatsLabel
@onready var level_label: Label = $TopBar/HBox/LevelLabel
@onready var bag_btn: Button = $TopBar/HBox/BagBtn
@onready var pause_hint: Label = $TopBar/HBox/PauseHint
@onready var boss_box: Control = $BossBox
@onready var boss_bar: ProgressBar = $BossBox/VBox/BossBar

@onready var pause_menu: Control = $PauseMenu
@onready var inventory_panel: Control = $InventoryPanel
@onready var game_over_menu: Control = $GameOverMenu
@onready var victory_menu: Control = $VictoryMenu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if pause_menu != null:
		pause_menu.visible = false
	if inventory_panel != null:
		inventory_panel.visible = false
		if inventory_panel.has_signal("closed"):
			inventory_panel.closed.connect(_on_inventory_closed)
	if game_over_menu != null:
		game_over_menu.visible = false
	if victory_menu != null:
		victory_menu.visible = false
	if boss_box != null:
		boss_box.visible = false
	if bag_btn != null:
		bag_btn.pressed.connect(toggle_inventory)

	if GameManager != null:
		GameManager.health_changed.connect(_on_health_changed)
		GameManager.score_changed.connect(func(_s): _refresh_stats())
		GameManager.coins_changed.connect(func(_c): _refresh_stats())
		GameManager.gems_changed.connect(func(_g): _refresh_stats())
		GameManager.special_items_changed.connect(func(_r): _refresh_stats())
		GameManager.game_state_changed.connect(_on_game_state_changed)

	_refresh_all()


func _unhandled_input(event: InputEvent) -> void:
	if game_over_menu != null and game_over_menu.visible:
		return
	if victory_menu != null and victory_menu.visible:
		return

	if event.is_action_pressed("pause"):
		if inventory_panel != null and inventory_panel.visible:
			inventory_panel._on_close()
		elif pause_menu != null and pause_menu.visible:
			pause_menu.close_pause()
		elif pause_menu != null:
			pause_menu.open_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory"):
		if pause_menu != null and pause_menu.visible:
			return
		toggle_inventory()
		get_viewport().set_input_as_handled()


func toggle_inventory() -> void:
	if inventory_panel == null:
		return
	if inventory_panel.visible:
		inventory_panel._on_close()
	else:
		get_tree().paused = true
		inventory_panel.open_panel()


func _on_inventory_closed() -> void:
	if pause_menu == null or not pause_menu.visible:
		get_tree().paused = false


func show_boss_bar(boss: EnemyBase) -> void:
	if boss == null or boss_box == null or boss_bar == null:
		return
	boss_box.visible = true
	boss_bar.max_value = boss.max_health
	boss_bar.value = boss.current_health
	boss.health_changed.connect(func(cur: int, max_hp: int):
		boss_bar.max_value = max_hp
		boss_bar.value = cur
	)
	boss.died.connect(func(_e): boss_box.visible = false)


func _refresh_all() -> void:
	if GameManager == null:
		return
	_on_health_changed(GameManager.current_health, GameManager.max_health)
	_refresh_stats()
	if level_label != null:
		level_label.text = GameManager.get_level_name(GameManager.current_level_id)


func _on_health_changed(cur: int, max_hp: int) -> void:
	if health_bar != null:
		health_bar.max_value = max_hp
		health_bar.value = cur
	if health_label != null:
		health_label.text = "HP %d/%d" % [cur, max_hp]


func _refresh_stats() -> void:
	if stats_label == null or GameManager == null:
		return
	stats_label.text = "Coins: %d  Gems: %d  Relics: %d  Score: %d" % [
		GameManager.coins,
		GameManager.gems,
		GameManager.special_items,
		GameManager.score,
	]


func _on_game_state_changed(new_state: GameManager.GameState) -> void:
	if pause_hint != null:
		pause_hint.text = "PAUSED" if new_state == GameManager.GameState.PAUSED else "[Esc] Pause"
	if new_state == GameManager.GameState.VICTORY and victory_menu != null:
		get_tree().paused = true
		victory_menu.open_victory()
	elif new_state == GameManager.GameState.GAME_OVER and game_over_menu != null:
		get_tree().paused = true
		game_over_menu.open_game_over()
