extends CanvasLayer
class_name GameHUD
## Reusable In-Game HUD featuring the ornate Chola King user info card (avatar, name, HP, coins, gems, level),
## top-right relics/score/bag/pause bar, boss health bar, and menu overlays.

@onready var user_card: PanelContainer = $UserCard
@onready var avatar_frame: PanelContainer = $UserCard/VBox/TopRow/AvatarFrame
@onready var avatar_icon: TextureRect = $UserCard/VBox/TopRow/AvatarFrame/AvatarIcon
@onready var king_name_label: Label = $UserCard/VBox/TopRow/InfoCol/KingNameLabel
@onready var heart_icon: TextureRect = $UserCard/VBox/TopRow/InfoCol/HpRow/HeartIcon
@onready var health_label: Label = $UserCard/VBox/TopRow/InfoCol/HpRow/HealthLabel
@onready var coin_icon: TextureRect = $UserCard/VBox/TopRow/InfoCol/CoinRow/CoinIcon
@onready var coins_label: Label = $UserCard/VBox/TopRow/InfoCol/CoinRow/CoinsLabel
@onready var gem_icon: TextureRect = $UserCard/VBox/TopRow/InfoCol/GemRow/GemIcon
@onready var gems_label: Label = $UserCard/VBox/TopRow/InfoCol/GemRow/GemsLabel
@onready var shield_icon: TextureRect = $UserCard/VBox/BottomRow/ShieldIcon
@onready var level_label: Label = $UserCard/VBox/BottomRow/LevelCol/LevelLabel
@onready var health_bar: ProgressBar = $UserCard/VBox/BottomRow/LevelCol/HealthBar

@onready var top_right_bar: PanelContainer = $TopRightBar
@onready var stats_label: Label = $TopRightBar/HBox/StatsLabel
@onready var bag_btn: Button = $TopRightBar/HBox/BagBtn
@onready var pause_hint: Label = $TopRightBar/HBox/PauseHint
@onready var range_box: PanelContainer = $RangeBox
@onready var range_slider: HSlider = $RangeBox/HBox/RangeSlider
@onready var range_value: Label = $RangeBox/HBox/RangeValue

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
		GameManager.lives_changed.connect(_on_lives_changed)
		GameManager.score_changed.connect(func(_s): _refresh_stats())
		GameManager.coins_changed.connect(func(_c): _refresh_stats())
		GameManager.gems_changed.connect(func(_g): _refresh_stats())
		GameManager.special_items_changed.connect(func(_r): _refresh_stats())
		GameManager.inventory_changed.connect(func(_inv): _refresh_stats())
		GameManager.game_state_changed.connect(_on_game_state_changed)
		GameManager.character_changed.connect(func(_cid): _refresh_avatar())
		GameManager.spear_range_changed.connect(_on_spear_range_changed)

	if range_slider != null:
		range_slider.value_changed.connect(_on_range_slider_changed)

	_load_hud_icons()
	_apply_chola_hud_theme()
	_refresh_all()


func _load_hud_icons() -> void:
	if GameManager == null:
		return
	if heart_icon != null:
		heart_icon.texture = GameManager.load_texture_safe("res://assets/ui/hud_icons/heart.png")
	if coin_icon != null:
		coin_icon.texture = GameManager.load_texture_safe("res://assets/ui/hud_icons/coin.png")
	if gem_icon != null:
		gem_icon.texture = GameManager.load_texture_safe("res://assets/ui/hud_icons/gem.png")
	if shield_icon != null:
		shield_icon.texture = GameManager.load_texture_safe("res://assets/ui/hud_icons/shield.png")


func _apply_chola_hud_theme() -> void:
	var gold := Color(0.86, 0.66, 0.24, 1.0)
	var dark_brown := Color(0.12, 0.08, 0.04, 0.9)

	if user_card != null:
		var card_sb := StyleBoxFlat.new()
		card_sb.bg_color = dark_brown
		card_sb.border_color = gold
		card_sb.set_border_width_all(2)
		card_sb.set_corner_radius_all(6)
		card_sb.content_margin_left = 6
		card_sb.content_margin_right = 6
		card_sb.content_margin_top = 5
		card_sb.content_margin_bottom = 5
		user_card.add_theme_stylebox_override("panel", card_sb)

	if top_right_bar != null:
		var bar_sb := StyleBoxFlat.new()
		bar_sb.bg_color = dark_brown
		bar_sb.border_color = gold
		bar_sb.set_border_width_all(1)
		bar_sb.set_corner_radius_all(5)
		bar_sb.content_margin_left = 6
		bar_sb.content_margin_right = 6
		bar_sb.content_margin_top = 2
		bar_sb.content_margin_bottom = 2
		top_right_bar.add_theme_stylebox_override("panel", bar_sb)

	if range_box != null:
		var rng_sb := StyleBoxFlat.new()
		rng_sb.bg_color = dark_brown
		rng_sb.border_color = gold
		rng_sb.set_border_width_all(1)
		rng_sb.set_corner_radius_all(4)
		rng_sb.content_margin_left = 6
		rng_sb.content_margin_right = 6
		rng_sb.content_margin_top = 2
		rng_sb.content_margin_bottom = 2
		range_box.add_theme_stylebox_override("panel", rng_sb)

	if avatar_frame != null:
		var av_sb := StyleBoxFlat.new()
		av_sb.bg_color = Color(0.06, 0.05, 0.05, 0.96)
		av_sb.border_color = gold
		av_sb.set_border_width_all(1)
		av_sb.set_corner_radius_all(4)
		av_sb.content_margin_left = 2
		av_sb.content_margin_right = 2
		av_sb.content_margin_top = 2
		av_sb.content_margin_bottom = 2
		avatar_frame.add_theme_stylebox_override("panel", av_sb)

	if health_bar != null:
		var hp_bg := StyleBoxFlat.new()
		hp_bg.bg_color = Color(0.1, 0.07, 0.05, 0.95)
		hp_bg.border_color = gold
		hp_bg.set_border_width_all(1)
		hp_bg.set_corner_radius_all(3)
		var hp_fill := StyleBoxFlat.new()
		hp_fill.bg_color = Color(0.26, 0.78, 0.16, 1.0)
		hp_fill.set_corner_radius_all(2)
		health_bar.add_theme_stylebox_override("background", hp_bg)
		health_bar.add_theme_stylebox_override("fill", hp_fill)

	if bag_btn != null:
		var btn_sb := StyleBoxFlat.new()
		btn_sb.bg_color = Color(0.32, 0.19, 0.08, 0.95)
		btn_sb.border_color = gold
		btn_sb.set_border_width_all(1)
		btn_sb.set_corner_radius_all(4)
		btn_sb.content_margin_left = 5
		btn_sb.content_margin_right = 5
		btn_sb.content_margin_top = 1
		btn_sb.content_margin_bottom = 1
		var btn_hover := btn_sb.duplicate() as StyleBoxFlat
		btn_hover.bg_color = Color(0.45, 0.27, 0.1, 0.98)
		btn_hover.border_color = Color(1.0, 0.86, 0.36, 1.0)
		bag_btn.add_theme_stylebox_override("normal", btn_sb)
		bag_btn.add_theme_stylebox_override("hover", btn_hover)
		bag_btn.add_theme_stylebox_override("focus", btn_hover)
		bag_btn.add_theme_stylebox_override("pressed", btn_sb)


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


func show_boss_bar(boss: EnemyBase, boss_title: String = "") -> void:
	if boss == null or boss_box == null or boss_bar == null:
		return
	var title_lbl := boss_box.get_node_or_null("VBox/BossName") as Label
	if title_lbl != null and not boss_title.is_empty():
		title_lbl.text = boss_title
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
	_on_lives_changed(GameManager.current_lives, GameManager.max_lives)
	_refresh_stats()
	_refresh_avatar()
	_on_spear_range_changed(GameManager.spear_range)
	if range_box != null:
		range_box.visible = (GameManager.current_level_id != 1)
	if level_label != null:
		level_label.text = "LEVEL %d - %s" % [
			GameManager.current_level_id,
			GameManager.get_level_name(GameManager.current_level_id),
		]


func _on_range_slider_changed(val: float) -> void:
	if range_value != null:
		range_value.text = str(int(val))
	if GameManager != null:
		GameManager.set_spear_range(val)


func _on_spear_range_changed(new_range: float) -> void:
	if range_slider != null and not is_equal_approx(range_slider.value, new_range):
		range_slider.set_value_no_signal(new_range)
	if range_value != null:
		range_value.text = str(int(new_range))


func _refresh_avatar() -> void:
	if GameManager == null:
		return
	var info: Dictionary = GameManager.get_selected_character()
	if avatar_icon != null:
		avatar_icon.texture = GameManager.load_texture_safe(String(info.get("portrait", "")))
		avatar_icon.tooltip_text = String(info.get("name", ""))
	if king_name_label != null:
		king_name_label.text = String(info.get("name", "CHOLA KING")).to_upper()


func _on_health_changed(cur: int, max_hp: int) -> void:
	if health_bar != null:
		health_bar.max_value = max_hp
		health_bar.value = cur


func _on_lives_changed(cur_lives: int, max_lives_val: int) -> void:
	if health_label != null:
		health_label.text = "%d / %d" % [cur_lives, max_lives_val]


func _refresh_stats() -> void:
	if GameManager == null:
		return
	if coins_label != null:
		coins_label.text = str(GameManager.coins)
	if gems_label != null:
		gems_label.text = str(GameManager.gems)
	if stats_label != null:
		if GameManager.current_level_id == 1:
			var keys: int = int(GameManager.inventory.get("ancient_key", 0))
			stats_label.text = "Keys: %d/3  Score: %d" % [keys, GameManager.score]
		else:
			stats_label.text = "Relics: %d  Score: %d" % [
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
