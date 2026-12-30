extends Node
## Global game state, progression, score, health, and inventory coordinator.
## Registered as an Autoload singleton (GameManager).

enum GameState {
	MENU,
	PLAYING,
	PAUSED,
	GAME_OVER,
	VICTORY,
}

signal game_state_changed(new_state: GameState)
signal score_changed(new_score: int)
signal coins_changed(new_coins: int)
signal gems_changed(new_gems: int)
signal special_items_changed(new_count: int)
signal health_changed(current_health: int, max_health: int)
signal lives_changed(current_lives: int, max_lives: int)
signal level_changed(level_id: int)
signal inventory_changed(inventory: Dictionary)
signal checkpoint_updated(position: Vector2)
signal interactable_proximity_changed(in_range: bool)
signal character_changed(character_id: int)
signal spear_range_changed(new_range: float)
signal knife_cooldown_changed(remaining: float, duration: float)
signal sword_upgraded(new_level: int, new_damage: int)

const MAX_LEVELS: int = 3
const LEVEL_SCENES: Dictionary = {
	1: "res://scenes/levels/level_1_forest.tscn",
	2: "res://scenes/levels/level_2_cave.tscn",
	3: "res://scenes/levels/level_3_ruins.tscn",
}
const ADITYA_CHARACTER_ID: int = 3
const OPENING_STORY: String = "Vijayalaya Chola I calls his son Aditya Chola I and entrusts him with a sacred mission: march across the southern realms and capture Thanjavur from the Mutharaiyar rulers."
const LEVEL_NAMES: Dictionary = {
	1: "Enchanted Forest",
	2: "Dark Cave",
	3: "Thanjavur Ruins",
}
const LEVEL_BGM: Dictionary = {
	1: "res://assets/audio/music/forest_bgm.wav",
	2: "res://assets/audio/music/cave_bgm.wav",
	3: "res://assets/audio/music/ruins_bgm.wav",
}
const CHOLA_KINGS: Array[Dictionary] = [
	{
		"id": 0,
		"name": "Rajaraja Chola I",
		"title": "Emperor of Tanjore",
		"portrait": "res://assets/characters/chola_kings/king_1_portrait.png",
		"sheet": "res://assets/characters/chola_kings/king_1_sheet.png",
		"unlock_coins": 0,
	},
	{
		"id": 1,
		"name": "Rajendra Chola I",
		"title": "Gangaikonda Conqueror",
		"portrait": "res://assets/characters/chola_kings/king_2_portrait.png",
		"sheet": "res://assets/characters/chola_kings/king_2_sheet.png",
		"unlock_coins": 5,
	},
	{
		"id": 2,
		"name": "Karikala Chola",
		"title": "Prince of the Tiger Trident",
		"portrait": "res://assets/characters/chola_kings/king_3_portrait.png",
		"sheet": "res://assets/characters/chola_kings/king_3_sheet.png",
		"unlock_coins": 10,
	},
	{
		"id": 3,
		"name": "Sembiyan Mahadevi",
		"title": "Queen Mother of Chola",
		"portrait": "res://assets/characters/chola_kings/queen_1_portrait.png",
		"sheet": "res://assets/characters/chola_kings/queen_1_sheet.png",
		"unlock_coins": 0,
	},
	{
		"id": 4,
		"name": "Vanavan Mahadevi",
		"title": "Queen of the Tiger Shield",
		"portrait": "res://assets/characters/chola_kings/queen_2_portrait.png",
		"sheet": "res://assets/characters/chola_kings/queen_2_sheet.png",
		"unlock_coins": 5,
	},
	{
		"id": 5,
		"name": "Lokamadevi",
		"title": "Empress of the Golden Bow",
		"portrait": "res://assets/characters/chola_kings/queen_3_portrait.png",
		"sheet": "res://assets/characters/chola_kings/queen_3_sheet.png",
		"unlock_coins": 10,
	},
]
const PLAYER_ANIM_SPEC: Array[Dictionary] = [
	{"name": &"idle", "row": 0, "frames": 4, "speed": 6.0, "loop": true},
	{"name": &"walk", "row": 1, "frames": 4, "speed": 8.0, "loop": true},
	{"name": &"run", "row": 2, "frames": 6, "speed": 12.0, "loop": true},
	{"name": &"jump", "row": 3, "frames": 2, "speed": 10.0, "loop": false},
	{"name": &"double_jump", "row": 4, "frames": 4, "speed": 16.0, "loop": false},
	{"name": &"fall", "row": 5, "frames": 2, "speed": 8.0, "loop": true},
	{"name": &"land", "row": 6, "frames": 2, "speed": 14.0, "loop": false},
	{"name": &"attack", "row": 7, "frames": 4, "speed": 16.0, "loop": false},
	{"name": &"hurt", "row": 8, "frames": 2, "speed": 10.0, "loop": false},
	{"name": &"death", "row": 9, "frames": 4, "speed": 8.0, "loop": false},
]

var selected_character_id: int = 0
var total_coins_collected: int = 0
var spear_range: float = 240.0
var sword_level: int = 1
var sword_damage: int = 1
var pending_cutscene_id: int = 1
var _sprite_frames_cache: Dictionary = {}

var current_state: GameState = GameState.MENU
var current_level_id: int = 1
var unlocked_level_id: int = 1

var score: int = 0
var coins: int = 0
var gems: int = 0
var special_items: int = 0

var max_health: int = 5
var current_health: int = 5
var max_lives: int = 3
var current_lives: int = 3

var has_checkpoint: bool = false
var checkpoint_position: Vector2 = Vector2.ZERO
var interactable_in_range: bool = false

## Maps item_id (String) -> quantity (int).
var inventory: Dictionary = {}
## Maps level_id (int) -> best score (int).
var high_scores: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_custom_actions()
	_register_joypad_bindings()


func _register_custom_actions() -> void:
	if not InputMap.has_action(&"throw_knife"):
		InputMap.add_action(&"throw_knife")
		for key_code in [KEY_F, KEY_Q]:
			var kev := InputEventKey.new()
			kev.keycode = key_code
			InputMap.action_add_event(&"throw_knife", kev)


func _register_joypad_bindings() -> void:
	_add_joy_btn(&"move_left", JOY_BUTTON_DPAD_LEFT)
	_add_joy_btn(&"move_right", JOY_BUTTON_DPAD_RIGHT)
	_add_joy_btn(&"jump", JOY_BUTTON_A)
	_add_joy_btn(&"attack", JOY_BUTTON_X)
	_add_joy_btn(&"throw_knife", JOY_BUTTON_B)
	_add_joy_btn(&"interact", JOY_BUTTON_Y)
	_add_joy_btn(&"run", JOY_BUTTON_RIGHT_SHOULDER)
	_add_joy_btn(&"pause", JOY_BUTTON_START)


func _add_joy_btn(action: StringName, button: JoyButton) -> void:
	if not InputMap.has_action(action):
		return
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func set_game_state(new_state: GameState) -> void:
	if current_state == new_state:
		return
	current_state = new_state
	get_tree().paused = (new_state == GameState.PAUSED)
	game_state_changed.emit(new_state)


func start_new_game(level_id: int = 1) -> void:
	reset_run_state()
	current_level_id = clampi(level_id, 1, MAX_LEVELS)
	set_game_state(GameState.PLAYING)
	level_changed.emit(current_level_id)


func reset_run_state() -> void:
	score = 0
	coins = 0
	gems = 0
	special_items = 0
	sword_level = 1
	sword_damage = 1
	current_health = max_health
	current_lives = max_lives
	has_checkpoint = false
	checkpoint_position = Vector2.ZERO
	inventory.clear()

	score_changed.emit(score)
	coins_changed.emit(coins)
	gems_changed.emit(gems)
	special_items_changed.emit(special_items)
	health_changed.emit(current_health, max_health)
	lives_changed.emit(current_lives, max_lives)
	inventory_changed.emit(inventory.duplicate())


func reset_level_checkpoint() -> void:
	has_checkpoint = false
	checkpoint_position = Vector2.ZERO


func set_checkpoint(pos: Vector2) -> void:
	has_checkpoint = true
	checkpoint_position = pos
	checkpoint_updated.emit(pos)


func add_score(amount: int) -> void:
	if amount <= 0:
		return
	score += amount
	score_changed.emit(score)


func add_coin(amount: int = 1, score_value: int = 10) -> void:
	coins += amount
	total_coins_collected += amount
	coins_changed.emit(coins)
	add_item_to_inventory("coin", amount)
	add_score(amount * score_value)
	if SaveManager != null:
		SaveManager.save_game()


func add_gem(amount: int = 1, score_value: int = 50) -> void:
	gems += amount
	gems_changed.emit(gems)
	add_item_to_inventory("gem", amount)
	add_score(amount * score_value)


func add_special_item(item_id: String, amount: int = 1, score_value: int = 150) -> void:
	special_items += amount
	special_items_changed.emit(special_items)
	add_item_to_inventory(item_id, amount)
	add_score(amount * score_value)


func add_item_to_inventory(item_id: String, amount: int = 1) -> void:
	if item_id.is_empty() or amount <= 0:
		return
	inventory[item_id] = int(inventory.get(item_id, 0)) + amount
	inventory_changed.emit(inventory.duplicate())


func set_health(new_health: int) -> void:
	var clamped: int = clampi(new_health, 0, max_health)
	if clamped == current_health:
		return
	current_health = clamped
	health_changed.emit(current_health, max_health)


func heal(amount: int) -> void:
	if amount > 0:
		set_health(current_health + amount)


func lose_life() -> int:
	current_lives = maxi(current_lives - 1, 0)
	lives_changed.emit(current_lives, max_lives)
	return current_lives


func pause_game() -> void:
	if current_state == GameState.PLAYING:
		set_game_state(GameState.PAUSED)


func resume_game() -> void:
	if current_state == GameState.PAUSED:
		set_game_state(GameState.PLAYING)


func toggle_pause() -> void:
	if current_state == GameState.PLAYING:
		pause_game()
	elif current_state == GameState.PAUSED:
		resume_game()


func trigger_game_over() -> void:
	set_game_state(GameState.GAME_OVER)


func complete_level(level_id: int) -> void:
	var prev_best: int = int(high_scores.get(level_id, 0))
	if score > prev_best:
		high_scores[level_id] = score
	if level_id >= unlocked_level_id and level_id < MAX_LEVELS:
		unlocked_level_id = level_id + 1
	if sword_level <= level_id:
		upgrade_sword(1)
	reset_level_checkpoint()
	set_game_state(GameState.VICTORY)
	if SaveManager:
		SaveManager.save_game()


func upgrade_sword(bonus: int = 1) -> void:
	sword_level += 1
	sword_damage += maxi(1, bonus)
	sword_upgraded.emit(sword_level, sword_damage)


func get_key_count() -> int:
	return int(inventory.get("ancient_key", 0))


func get_level_name(level_id: int) -> String:
	return String(LEVEL_NAMES.get(level_id, "Level %d" % level_id))


func set_interactable_in_range(in_range: bool) -> void:
	if interactable_in_range == in_range:
		return
	interactable_in_range = in_range
	interactable_proximity_changed.emit(in_range)


func load_level(level_id: int) -> void:
	var clamped: int = clampi(level_id, 1, MAX_LEVELS)
	var scene_path: String = String(LEVEL_SCENES.get(clamped, ""))
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		return
	current_level_id = clamped
	get_tree().paused = false
	set_game_state(GameState.PLAYING)
	level_changed.emit(current_level_id)
	get_tree().change_scene_to_file(scene_path)


func play_cutscene_for_level(level_id: int) -> void:
	pending_cutscene_id = clampi(level_id, 1, MAX_LEVELS)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menus/story_cutscene.tscn")


func continue_saved_game() -> bool:
	if SaveManager == null or not SaveManager.load_game():
		return false
	current_health = max_health
	load_level(current_level_id)
	return true


func is_character_unlocked(char_id: int) -> bool:
	var info: Dictionary = get_character_info(char_id)
	var req: int = int(info.get("unlock_coins", 0))
	return total_coins_collected >= req


func set_selected_character(char_id: int) -> void:
	var clamped: int = clampi(char_id, 0, CHOLA_KINGS.size() - 1)
	if not is_character_unlocked(clamped):
		return
	if selected_character_id == clamped:
		return
	selected_character_id = clamped
	character_changed.emit(selected_character_id)


func set_spear_range(new_range: float) -> void:
	var clamped: float = clampf(new_range, 80.0, 500.0)
	if is_equal_approx(spear_range, clamped):
		return
	spear_range = clamped
	spear_range_changed.emit(spear_range)


func emit_knife_cooldown(remaining: float, duration: float) -> void:
	knife_cooldown_changed.emit(remaining, duration)


func get_selected_character() -> Dictionary:
	return CHOLA_KINGS[clampi(selected_character_id, 0, CHOLA_KINGS.size() - 1)]


func get_character_info(char_id: int) -> Dictionary:
	return CHOLA_KINGS[clampi(char_id, 0, CHOLA_KINGS.size() - 1)]


func load_texture_safe(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res := load(res_path)
		if res is Texture2D:
			return res
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func build_character_sprite_frames(char_id: int = -1) -> SpriteFrames:
	var cid: int = selected_character_id if char_id < 0 else clampi(char_id, 0, CHOLA_KINGS.size() - 1)
	if _sprite_frames_cache.has(cid):
		return _sprite_frames_cache[cid] as SpriteFrames

	var info: Dictionary = get_character_info(cid)
	var sheet_tex: Texture2D = load_texture_safe(String(info.get("sheet", "")))
	if sheet_tex == null:
		return null

	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")

	for spec in PLAYER_ANIM_SPEC:
		var anim_name: StringName = spec["name"]
		var row: int = int(spec["row"])
		var count: int = int(spec["frames"])
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, float(spec["speed"]))
		frames.set_animation_loop(anim_name, bool(spec["loop"]))
		for col in range(count):
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet_tex
			atlas.region = Rect2(col * 128, row * 128, 128, 128)
			frames.add_frame(anim_name, atlas)

	_sprite_frames_cache[cid] = frames
	return frames
