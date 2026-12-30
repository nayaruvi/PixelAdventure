extends Control
## Character Selection screen for choosing one of the Six Kings of Chola before starting a New Game.

const MENU_BG_TEX: String = "res://assets/backgrounds/chola_menu_bg.png"

@onready var background_rect: TextureRect = $Background
@onready var selected_plaque: PanelContainer = $CenterContainer/VBox/SelectedPlaque
@onready var selected_label: Label = $CenterContainer/VBox/SelectedPlaque/SelectedLabel
@onready var kings_grid: GridContainer = $CenterContainer/VBox/KingsGrid
@onready var back_btn: Button = $CenterContainer/VBox/Actions/BackBtn
@onready var start_btn: Button = $CenterContainer/VBox/Actions/StartBtn

var _cards: Array[Button] = []
var _badges: Array[Label] = []
var _portraits: Array[TextureRect] = []
var _selected_id: int = 0
var _last_click_id: int = -1
var _last_click_msec: int = 0

var _normal_style: StyleBoxFlat
var _selected_style: StyleBoxFlat
var _hover_style: StyleBoxFlat


func _ready() -> void:
	get_tree().paused = false
	_load_background()
	_init_styles()

	if GameManager != null:
		_selected_id = GameManager.selected_character_id

	_build_king_cards()
	_refresh_selection_ui()

	back_btn.pressed.connect(_on_back_pressed)
	start_btn.pressed.connect(_on_start_pressed)
	back_btn.focus_entered.connect(_play_move_sfx)
	start_btn.focus_entered.connect(_play_move_sfx)

	if _selected_id >= 0 and _selected_id < _cards.size():
		_cards[_selected_id].grab_focus()
	else:
		start_btn.grab_focus()


func _load_background() -> void:
	if background_rect == null:
		return
	var tex: Texture2D = null
	if GameManager != null:
		tex = GameManager.load_texture_safe(MENU_BG_TEX)
		if tex == null:
			tex = GameManager.load_texture_safe("res://assets/backgrounds/forest_sky.png")
	background_rect.texture = tex


func _make_box(bg: Color, border: Color, bw: int = 2, radius: int = 6, pad_h: int = 8, pad_v: int = 4) -> StyleBoxFlat:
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


func _style_action_button(btn: Button, bg: Color) -> void:
	var gold := Color(0.88, 0.68, 0.25, 1.0)
	btn.add_theme_stylebox_override("normal", _make_box(bg, gold, 2, 5, 10, 4))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.14), Color(1.0, 0.88, 0.42, 1.0), 2, 5, 10, 4))
	btn.add_theme_stylebox_override("focus", _make_box(bg.lightened(0.14), Color(1.0, 0.88, 0.42, 1.0), 2, 5, 10, 4))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.18), gold, 2, 5, 10, 4))


func _init_styles() -> void:
	_normal_style = _make_box(Color(0.12, 0.08, 0.05, 0.86), Color(0.62, 0.47, 0.2, 0.85), 1, 6, 4, 4)
	_hover_style = _make_box(Color(0.22, 0.14, 0.07, 0.92), Color(0.95, 0.78, 0.34, 0.95), 2, 6, 4, 4)
	_selected_style = _make_box(Color(0.36, 0.13, 0.06, 0.95), Color(1.0, 0.84, 0.32, 1.0), 2, 6, 4, 4)

	if selected_plaque != null:
		selected_plaque.add_theme_stylebox_override(
			"panel",
			_make_box(Color(0.48, 0.1, 0.1, 0.92), Color(0.88, 0.68, 0.25, 1.0), 1, 4, 14, 3)
		)

	_style_action_button(back_btn, Color(0.16, 0.1, 0.06, 0.95))
	_style_action_button(start_btn, Color(0.52, 0.1, 0.1, 0.96))


func _build_king_cards() -> void:
	for child in kings_grid.get_children():
		child.queue_free()
	_cards.clear()
	_badges.clear()
	_portraits.clear()

	if GameManager == null:
		return

	for king in GameManager.CHOLA_KINGS:
		var cid: int = int(king.get("id", 0))
		var card := Button.new()
		card.custom_minimum_size = Vector2(166, 108)
		card.focus_mode = Control.FOCUS_ALL
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 6)
		margin.add_theme_constant_override("margin_right", 6)
		margin.add_theme_constant_override("margin_top", 4)
		margin.add_theme_constant_override("margin_bottom", 4)
		card.add_child(margin)

		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 1)
		margin.add_child(vbox)

		var portrait := TextureRect.new()
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		portrait.custom_minimum_size = Vector2(68, 68)
		portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.texture = GameManager.load_texture_safe(String(king.get("portrait", "")))
		vbox.add_child(portrait)
		_portraits.append(portrait)

		var name_lbl := Label.new()
		name_lbl.text = String(king.get("name", "Chola King"))
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 9)
		name_lbl.add_theme_color_override("font_color", Color(0.99, 0.9, 0.56, 1.0))
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(name_lbl)

		var title_lbl := Label.new()
		title_lbl.text = String(king.get("title", ""))
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_lbl.add_theme_font_size_override("font_size", 7)
		title_lbl.add_theme_color_override("font_color", Color(0.9, 0.84, 0.72, 0.92))
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(title_lbl)

		var badge := Label.new()
		badge.text = "★ CHOSEN"
		badge.position = Vector2(6, 4)
		badge.add_theme_font_size_override("font_size", 7)
		badge.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34, 1.0))
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(badge)
		_badges.append(badge)

		card.pressed.connect(func(): _on_card_pressed(cid))
		card.focus_entered.connect(func(): _on_card_focused(cid))
		kings_grid.add_child(card)
		_cards.append(card)


func _on_card_focused(cid: int) -> void:
	_play_move_sfx()
	if GameManager != null and GameManager.is_character_unlocked(cid):
		_select_character(cid)
	else:
		_selected_id = cid
		_refresh_selection_ui()


func _on_card_pressed(cid: int) -> void:
	if GameManager != null and not GameManager.is_character_unlocked(cid):
		if AudioManager != null:
			AudioManager.play_ui_back()
		_selected_id = cid
		_refresh_selection_ui()
		return
	var now: int = Time.get_ticks_msec()
	var is_double_click: bool = (_last_click_id == cid and (now - _last_click_msec) < 400)
	_last_click_id = cid
	_last_click_msec = now

	_select_character(cid)
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	if is_double_click:
		_on_start_pressed()


func _select_character(cid: int) -> void:
	_selected_id = cid
	if GameManager != null:
		GameManager.set_selected_character(cid)
	_refresh_selection_ui()


func _refresh_selection_ui() -> void:
	var total_coins: int = GameManager.total_coins_collected if GameManager != null else 0
	for i in range(_cards.size()):
		var card: Button = _cards[i]
		var unlocked: bool = GameManager.is_character_unlocked(i) if GameManager != null else true
		var is_sel: bool = (i == _selected_id)
		var style: StyleBoxFlat = _selected_style if is_sel else _normal_style
		card.add_theme_stylebox_override("normal", style)
		card.add_theme_stylebox_override("hover", _selected_style if is_sel else _hover_style)
		card.add_theme_stylebox_override("pressed", _selected_style)
		card.add_theme_stylebox_override("focus", _selected_style if is_sel else _hover_style)
		if i < _portraits.size():
			_portraits[i].modulate = Color(1, 1, 1, 1) if unlocked else Color(0.32, 0.32, 0.38, 0.85)
		if i < _badges.size():
			if not unlocked and GameManager != null:
				var req: int = int(GameManager.get_character_info(i).get("unlock_coins", 0))
				_badges[i].text = "LOCKED (%d/%d)" % [mini(total_coins, req), req]
				_badges[i].add_theme_color_override("font_color", Color(1.0, 0.45, 0.38, 1.0))
				_badges[i].visible = true
			elif is_sel:
				_badges[i].text = "★ CHOSEN"
				_badges[i].add_theme_color_override("font_color", Color(1.0, 0.86, 0.34, 1.0))
				_badges[i].visible = true
			else:
				_badges[i].visible = false

	if GameManager != null and selected_label != null:
		var info: Dictionary = GameManager.get_character_info(_selected_id)
		var is_cur_unlocked: bool = GameManager.is_character_unlocked(_selected_id)
		if is_cur_unlocked:
			selected_label.text = "Selected: %s — %s  |  Coins: %d" % [
				String(info.get("name", "")),
				String(info.get("title", "")),
				total_coins,
			]
		else:
			var req: int = int(info.get("unlock_coins", 0))
			selected_label.text = "LOCKED: %s — Collect %d Coins to Unlock (%d/%d)" % [
				String(info.get("name", "")),
				req,
				mini(total_coins, req),
				req,
			]
		start_btn.disabled = not is_cur_unlocked


func _on_start_pressed() -> void:
	if GameManager != null and not GameManager.is_character_unlocked(_selected_id):
		if AudioManager != null:
			AudioManager.play_ui_back()
		return
	if AudioManager != null:
		AudioManager.play_ui_confirm()
	if GameManager != null:
		GameManager.set_selected_character(_selected_id)
		GameManager.start_new_game(1)
		GameManager.load_level(1)


func _on_back_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_back()
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")


func _play_move_sfx() -> void:
	if AudioManager != null:
		AudioManager.play_ui_move()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		_on_back_pressed()
		get_viewport().set_input_as_handled()
