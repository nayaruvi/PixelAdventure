extends Node
## Persistent save/load manager for game progression and player settings.
## Registered as an Autoload singleton (SaveManager).

const SAVE_PATH: String = "user://save_data.json"
const SETTINGS_PATH: String = "user://settings.json"


func _ready() -> void:
	load_settings()
	apply_settings()
	if has_save_data():
		var data: Dictionary = _read_json(SAVE_PATH)
		if not data.is_empty() and GameManager != null:
			GameManager.total_coins_collected = int(data.get("total_coins_collected", 0))


func save_game() -> bool:
	var data: Dictionary = {
		"version": 2,
		"unlocked_level_id": GameManager.unlocked_level_id,
		"current_level_id": GameManager.current_level_id,
		"selected_character_id": GameManager.selected_character_id,
		"total_coins_collected": GameManager.total_coins_collected,
		"sword_level": GameManager.sword_level,
		"sword_damage": GameManager.sword_damage,
		"score": GameManager.score,
		"coins": GameManager.coins,
		"gems": GameManager.gems,
		"special_items": GameManager.special_items,
		"has_checkpoint": GameManager.has_checkpoint,
		"checkpoint_x": GameManager.checkpoint_position.x,
		"checkpoint_y": GameManager.checkpoint_position.y,
		"inventory": GameManager.inventory,
		"high_scores": _serialize_int_keys(GameManager.high_scores),
	}
	return _write_json(SAVE_PATH, data)


func load_game() -> bool:
	if not has_save_data():
		return false
	var data: Dictionary = _read_json(SAVE_PATH)
	if data.is_empty():
		return false

	GameManager.unlocked_level_id = clampi(int(data.get("unlocked_level_id", 1)), 1, GameManager.MAX_LEVELS)
	GameManager.current_level_id = clampi(int(data.get("current_level_id", 1)), 1, GameManager.MAX_LEVELS)
	GameManager.total_coins_collected = int(data.get("total_coins_collected", 0))
	GameManager.set_selected_character(int(data.get("selected_character_id", 0)))
	GameManager.sword_level = maxi(1, int(data.get("sword_level", 1)))
	GameManager.sword_damage = maxi(1, int(data.get("sword_damage", 1)))
	GameManager.score = int(data.get("score", 0))
	GameManager.coins = int(data.get("coins", 0))
	GameManager.gems = int(data.get("gems", 0))
	GameManager.special_items = int(data.get("special_items", 0))
	GameManager.has_checkpoint = bool(data.get("has_checkpoint", false))
	GameManager.checkpoint_position = Vector2(
		float(data.get("checkpoint_x", 0.0)),
		float(data.get("checkpoint_y", 0.0))
	)

	var loaded_inv: Variant = data.get("inventory", {})
	GameManager.inventory = loaded_inv.duplicate() if loaded_inv is Dictionary else {}

	var loaded_scores: Variant = data.get("high_scores", {})
	GameManager.high_scores = _deserialize_int_keys(loaded_scores) if loaded_scores is Dictionary else {}
	return true


func has_save_data() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	return not _read_json(SAVE_PATH).is_empty()


func delete_save_data() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func save_settings() -> bool:
	var is_fullscreen: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	var data: Dictionary = {
		"master_volume": AudioManager.master_volume,
		"music_volume": AudioManager.music_volume,
		"sfx_volume": AudioManager.sfx_volume,
		"fullscreen": is_fullscreen,
	}
	return _write_json(SETTINGS_PATH, data)


func load_settings() -> Dictionary:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return {}
	var data: Dictionary = _read_json(SETTINGS_PATH)
	if data.is_empty():
		return {}
	AudioManager.master_volume = clampf(float(data.get("master_volume", 1.0)), 0.0, 1.0)
	AudioManager.music_volume = clampf(float(data.get("music_volume", 0.8)), 0.0, 1.0)
	AudioManager.sfx_volume = clampf(float(data.get("sfx_volume", 0.9)), 0.0, 1.0)
	return data


func apply_settings() -> void:
	AudioManager.apply_volumes()
	var data: Dictionary = _read_json(SETTINGS_PATH) if FileAccess.file_exists(SETTINGS_PATH) else {}
	if bool(data.get("fullscreen", false)):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _write_json(path: String, data: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("SaveManager: Failed to open '%s' for writing." % path)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	return true


func _read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text: String = file.get_as_text()
	var json := JSON.new()
	if json.parse(text) != OK:
		push_warning("SaveManager: Corrupted JSON in '%s'." % path)
		return {}
	if json.data is Dictionary:
		return json.data
	return {}


func _serialize_int_keys(dict: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in dict.keys():
		out[str(k)] = dict[k]
	return out


func _deserialize_int_keys(dict: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in dict.keys():
		out[int(k)] = int(dict[k])
	return out
