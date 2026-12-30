extends Control
## Chola Empire Main Menu controller with ornate themed buttons, dynamic selected Chola King showcase,
## character selection, level map, inventory, settings, and save-game continuation.

const MENU_BGM: String = "res://assets/audio/music/menu_bgm.wav"
const MENU_BG_TEX: String = "res://assets/backgrounds/chola_menu_bg.png"

@onready var background_rect: TextureRect = $Background
@onready var title_label: Label = $TitleCrest/TitleLabel
@onready var ribbon_banner: PanelContainer = $TitleCrest/RibbonBanner
@onready var tagline_banner: PanelContainer = $TitleCrest/TaglineBanner
@onready var bottom_plaque: PanelContainer = $BottomPlaque

@onready var daily_btn: Button = $TopRightBar/DailyBtn
@onready var achieve_btn: Button = $TopRightBar/AchieveBtn
@onready var top_inv_btn: Button = $TopRightBar/TopInvBtn
@onready var settings_btn: Button = $TopRightBar/SettingsBtn

@onready var play_btn: Button = $CenterMenu/PlayBtn
@onready var continue_btn: Button = $CenterMenu/ContinueBtn
@onready var levels_btn: Button = $CenterMenu/LevelsBtn
@onready var heroes_btn: Button = $CenterMenu/HeroesBtn
@onready var inventory_btn: Button = $CenterMenu/InventoryBtn
@onready var quit_btn: Button = $QuitBtn

@onready var hero_portrait: TextureRect = $HeroShowcase/HeroPortrait
@onready var hero_name_plaque: PanelContainer = $HeroShowcase/HeroNamePlaque
@onready var hero_name_label: Label = $HeroShowcase/HeroNamePlaque/HeroNameLabel

@onready var info_popup: Control = $InfoPopup
@onready var info_panel: PanelContainer = $InfoPopup/Panel
@onready var popup_title: Label = $InfoPopup/Panel/VBox/PopupTitle
@onready var popup_body: Label = $InfoPopup/Panel/VBox/PopupBody
@onready var popup_close_btn: Button = $InfoPopup/Panel/VBox/PopupCloseBtn

@onready var settings_overlay: Control = $SettingsMenu
@onready var inventory_overlay: Control = $InventoryPanel
@onready var test_levels_panel: PanelContainer = $TestLevelsPanel
@onready var test_level1_btn: Button = $TestLevelsPanel/VBox/TestLevel1Btn
@onready var test_level2_btn: Button = $TestLevelsPanel/VBox/TestLevel2Btn
@onready var test_level3_btn: Button = $TestLevelsPanel/VBox/TestLevel3Btn

var _anim_time: float = 0.0
var _base_title_y: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	if GameManager != null:
		GameManager.set_game_state(GameManager.GameState.MENU)
		GameManager.character_changed.connect(func(_cid): _refresh_hero_showcase())
	if AudioManager != null:
		AudioManager.play_music(MENU_BGM)

	_load_background()
	_apply_ornate_theme()
	_populate_buttons()
	_refresh_hero_showcase()

	if title_label != null:
		_base_title_y = title_label.position.y

	var has_save: bool = SaveManager != null and SaveManager.has_save_data()
	continue_btn.disabled = not has_save

	for btn in [play_btn, continue_btn, levels_btn, heroes_btn, inventory_btn, daily_btn, achieve_btn, top_inv_btn, settings_btn, quit_btn, test_level1_btn, test_level2_btn, test_level3_btn]:
		btn.focus_entered.connect(_on_button_focus)

	play_btn.pressed.connect(_on_play_pressed)
	continue_btn.pressed.connect(_on_continue_pressed)
	levels_btn.pressed.connect(_on_levels_pressed)
	heroes_btn.pressed.connect(_on_heroes_pressed)
	inventory_btn.pressed.connect(_on_inventory_pressed)
	top_inv_btn.pressed.connect(_on_inventory_pressed)
	daily_btn.pressed.connect(_on_daily_pressed)
	achieve_btn.pressed.connect(_on_achieve_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)
	popup_close_btn.pressed.connect(_on_popup_closed)
	test_level1_btn.pressed.connect(func(): _on_quick_test_level(1))
	test_level2_btn.pressed.connect(func(): _on_quick_test_level(2))
	test_level3_btn.pressed.connect(func(): _on_quick_test_level(3))

	if settings_overlay != null:
		settings_overlay.visible = false
		if settings_overlay.has_signal("closed"):
			settings_overlay.closed.connect(_on_settings_closed)

	if inventory_overlay != null:
		inventory_overlay.visible = false
		if inventory_overlay.has_signal("closed"):
			inventory_overlay.closed.connect(_on_inventory_closed)

	if has_save:
		continue_btn.grab_focus()
	else:
		play_btn.grab_focus()


func _process(delta: float) -> void:
	if title_label != null:
		_anim_time += delta * 2.2
		title_label.position.y = _base_title_y + sin(_anim_time) * 2.0


func _load_background() -> void:
	if background_rect == null:
		return
	var tex: Texture2D = _safe_tex(MENU_BG_TEX)
	if tex == null:
		tex = _safe_tex("res://assets/backgrounds/forest_sky.png")
	background_rect.texture = tex


func _safe_tex(path: String) -> Texture2D:
	if GameManager != null:
		return GameManager.load_texture_safe(path)
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _make_box(bg: Color, border: Color, bw: int = 2, radius: int = 5, pad_h: int = 8, pad_v: int = 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _style_button(btn: Button, bg: Color, border: Color = Color(0.86, 0.66, 0.24, 1.0)) -> void:
	var normal := _make_box(bg, border, 2, 5, 8, 4)
	var hover := _make_box(bg.lightened(0.14), Color(1.0, 0.88, 0.42, 1.0), 2, 5, 8, 4)
	var pressed := _make_box(bg.darkened(0.18), Color(0.95, 0.78, 0.32, 1.0), 2, 5, 8, 4)
	var disabled := _make_box(Color(0.16, 0.16, 0.18, 0.72), Color(0.35, 0.35, 0.38, 0.7), 1, 5, 8, 4)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)


func _apply_ornate_theme() -> void:
	var gold := Color(0.86, 0.66, 0.24, 1.0)
	var dark_brown := Color(0.14, 0.09, 0.05, 0.9)

	if ribbon_banner != null:
		ribbon_banner.add_theme_stylebox_override("panel", _make_box(Color(0.52, 0.1, 0.1, 0.95), gold, 1, 4, 14, 3))
	if tagline_banner != null:
		tagline_banner.add_theme_stylebox_override("panel", _make_box(dark_brown, gold, 1, 4, 12, 2))
	if bottom_plaque != null:
		bottom_plaque.add_theme_stylebox_override("panel", _make_box(dark_brown, gold, 1, 4, 10, 3))
	if hero_name_plaque != null:
		hero_name_plaque.add_theme_stylebox_override("panel", _make_box(dark_brown, gold, 1, 4, 8, 2))
	if info_panel != null:
		info_panel.add_theme_stylebox_override("panel", _make_box(Color(0.11, 0.08, 0.06, 0.96), gold, 2, 6, 12, 10))

	_style_button(play_btn, Color(0.48, 0.1, 0.1, 0.95))
	_style_button(continue_btn, Color(0.44, 0.26, 0.08, 0.95))
	_style_button(levels_btn, Color(0.1, 0.32, 0.16, 0.95))
	_style_button(heroes_btn, Color(0.09, 0.23, 0.4, 0.95))
	_style_button(inventory_btn, Color(0.26, 0.12, 0.36, 0.95))
	_style_button(quit_btn, Color(0.5, 0.11, 0.11, 0.95))
	_style_button(popup_close_btn, Color(0.44, 0.26, 0.08, 0.95))

	for top_btn in [daily_btn, achieve_btn, top_inv_btn, settings_btn]:
		_style_button(top_btn, dark_brown)
	if test_levels_panel != null:
		test_levels_panel.add_theme_stylebox_override("panel", _make_box(Color(0.11, 0.08, 0.06, 0.92), gold, 2, 6, 8, 6))
	_style_button(test_level1_btn, Color(0.12, 0.34, 0.16, 0.95))
	_style_button(test_level2_btn, Color(0.11, 0.22, 0.38, 0.95))
	_style_button(test_level3_btn, Color(0.38, 0.16, 0.10, 0.95))


func _populate_buttons() -> void:
	_build_center_btn_content(play_btn, "res://assets/ui/menu_icons/swords.png", "ADVENTURE MODE", "Play as Aditya Chola I")
	_build_center_btn_content(continue_btn, "res://assets/ui/menu_icons/play.png", "CONTINUE QUEST", "Resume your saved journey")
	_build_center_btn_content(levels_btn, "res://assets/ui/menu_icons/map.png", "WORLD MAP", "Explore all kingdoms")
	_build_center_btn_content(heroes_btn, "res://assets/ui/menu_icons/crown.png", "ADITYA CHOLA I", "Son of Vijayalaya Chola I")
	_build_center_btn_content(inventory_btn, "res://assets/ui/menu_icons/chest.png", "INVENTORY", "Weapons, Armor & Items")

	_build_top_btn_content(daily_btn, "res://assets/ui/menu_icons/gift.png", "REWARD")
	_build_top_btn_content(achieve_btn, "res://assets/ui/menu_icons/trophy.png", "FEATS")
	_build_top_btn_content(top_inv_btn, "res://assets/ui/menu_icons/chest.png", "BAG")
	_build_top_btn_content(settings_btn, "res://assets/ui/menu_icons/gear.png", "SETTINGS")


func _build_center_btn_content(btn: Button, icon_path: String, title_text: String, sub_text: String) -> void:
	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 10)
	hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	btn.add_child(hbox)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(4, 0)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(spacer)

	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(22, 22)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = _safe_tex(icon_path)
	hbox.add_child(icon)

	var text_box := VBoxContainer.new()
	text_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_box.add_theme_constant_override("separation", 0)
	hbox.add_child(text_box)

	var lbl := Label.new()
	lbl.text = title_text
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.99, 0.9, 0.56, 1.0))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_box.add_child(lbl)

	var sub := Label.new()
	sub.text = sub_text
	sub.add_theme_font_size_override("font_size", 7)
	sub.add_theme_color_override("font_color", Color(0.86, 0.88, 0.92, 0.9))
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_box.add_child(sub)


func _build_top_btn_content(btn: Button, icon_path: String, label_text: String) -> void:
	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 1)
	btn.add_child(vbox)

	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(18, 18)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = _safe_tex(icon_path)
	vbox.add_child(icon)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 6)
	lbl.add_theme_color_override("font_color", Color(0.96, 0.88, 0.68, 1.0))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(lbl)


func _refresh_hero_showcase() -> void:
	if GameManager == null:
		return
	var info: Dictionary = GameManager.get_selected_character()
	if hero_portrait != null:
		hero_portrait.texture = _safe_tex(String(info.get("portrait", "")))
	if hero_name_label != null:
		hero_name_label.text = String(info.get("name", "CHOLA KING")).to_upper()


func _on_button_focus() -> void:
	if AudioManager != null:
		AudioManager.play_ui_move()


func _on_play_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	if GameManager != null:
		GameManager.set_selected_character(GameManager.ADITYA_CHARACTER_ID)
		GameManager.start_new_game(1)
		GameManager.play_cutscene_for_level(1)


func _on_continue_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	if GameManager != null:
		GameManager.continue_saved_game()


func _on_levels_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	get_tree().change_scene_to_file("res://scenes/menus/level_select.tscn")


func _on_heroes_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	_show_info(
		"ADITYA CHOLA I",
		"Son of Vijayalaya Chola I.\n\nMission: Vijayalaya Chola I sends Aditya Chola I to capture Thanjavur from the Mutharaiyar rulers.\n\n1. Enchanted Forest — Pandya Forces\n2. Dark Cave — Pallava Forces\n3. Thanjavur Ruins — Mutharaiyar Forces"
	)


func _on_inventory_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	if inventory_overlay != null and inventory_overlay.has_method("open_panel"):
		inventory_overlay.open_panel()


func _on_inventory_closed() -> void:
	if inventory_overlay != null:
		inventory_overlay.visible = false
	play_btn.grab_focus()


func _on_daily_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	_show_info("ROYAL TREASURY", "Embark on Adventure Mode to collect gold coins, gems, and ancient Chola relics across all kingdoms!")


func _on_achieve_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	var unlocked: int = GameManager.unlocked_level_id if GameManager != null else 1
	var best1: int = int(GameManager.high_scores.get(1, 0)) if GameManager != null else 0
	var best2: int = int(GameManager.high_scores.get(2, 0)) if GameManager != null else 0
	var best3: int = int(GameManager.high_scores.get(3, 0)) if GameManager != null else 0
	_show_info(
		"CHOLA CHRONICLES",
		"Kingdoms Unlocked: %d / 3\nEnchanted Forest Best: %d\nDark Cave Best: %d\nAncient Ruins Best: %d" % [unlocked, best1, best2, best3]
	)


func _show_info(title_txt: String, body_txt: String) -> void:
	if info_popup == null:
		return
	popup_title.text = title_txt
	popup_body.text = body_txt
	info_popup.visible = true
	popup_close_btn.grab_focus()


func _on_popup_closed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_back()
	if info_popup != null:
		info_popup.visible = false
	play_btn.grab_focus()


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


func _on_quick_test_level(lvl_id: int) -> void:
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	if GameManager != null:
		GameManager.start_new_game(lvl_id)
		GameManager.load_level(lvl_id)


func _on_quit_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_back()
	get_tree().quit()
