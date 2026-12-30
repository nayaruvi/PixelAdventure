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
signal level_changed(level_id: int)
signal inventory_changed(inventory: Dictionary)
signal checkpoint_updated(position: Vector2)
signal interactable_proximity_changed(in_range: bool)

const MAX_LEVELS: int = 3
const LEVEL_SCENES: Dictionary = {
	1: "res://scenes/levels/level_1_forest.tscn",
	2: "res://scenes/levels/level_2_cave.tscn",
	3: "res://scenes/levels/level_3_ruins.tscn",
}
const LEVEL_NAMES: Dictionary = {
	1: "Enchanted Forest",
	2: "Dark Cave",
	3: "Ancient Ruins",
}
const LEVEL_BGM: Dictionary = {
	1: "res://assets/audio/music/forest_bgm.wav",
	2: "res://assets/audio/music/cave_bgm.wav",
	3: "res://assets/audio/music/ruins_bgm.wav",
}

var current_state: GameState = GameState.MENU
var current_level_id: int = 1
var unlocked_level_id: int = 1

var score: int = 0
var coins: int = 0
var gems: int = 0
var special_items: int = 0

var max_health: int = 5
var current_health: int = 5

var has_checkpoint: bool = false
var checkpoint_position: Vector2 = Vector2.ZERO
var interactable_in_range: bool = false

## Maps item_id (String) -> quantity (int).
var inventory: Dictionary = {}
## Maps level_id (int) -> best score (int).
var high_scores: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_joypad_bindings()


func _register_joypad_bindings() -> void:
	_add_joy_btn(&"move_left", JOY_BUTTON_DPAD_LEFT)
	_add_joy_btn(&"move_right", JOY_BUTTON_DPAD_RIGHT)
	_add_joy_btn(&"jump", JOY_BUTTON_A)
	_add_joy_btn(&"attack", JOY_BUTTON_X)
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
	current_health = max_health
	has_checkpoint = false
	checkpoint_position = Vector2.ZERO
	inventory.clear()

	score_changed.emit(score)
	coins_changed.emit(coins)
	gems_changed.emit(gems)
	special_items_changed.emit(special_items)
	health_changed.emit(current_health, max_health)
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
	coins_changed.emit(coins)
	add_item_to_inventory("coin", amount)
	add_score(amount * score_value)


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
	reset_level_checkpoint()
	set_game_state(GameState.VICTORY)
	if SaveManager:
		SaveManager.save_game()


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


func continue_saved_game() -> bool:
	if SaveManager == null or not SaveManager.load_game():
		return false
	current_health = max_health
	load_level(current_level_id)
	return true
