extends Node2D
class_name LevelBase
## Reusable base controller for all playable levels.
## Manages camera bounds, GameHUD, biome BGM, checkpoint respawn, pitfall recovery, and boss encounters.

const GAME_HUD_SCENE: PackedScene = preload("res://scenes/ui/game_hud.tscn")

@export var level_id: int = 1
@export var level_name: String = "Level"
@export var camera_bounds: Rect2i = Rect2i(0, -160, 2600, 400)
@export var fall_kill_y: float = 440.0

var _initial_spawn: Vector2 = Vector2.ZERO
var _respawning: bool = false
var _boss_bar_shown: bool = false

@onready var player: PlayerController = get_node_or_null("Player") as PlayerController
@onready var exit_portal: ExitPortal = get_node_or_null("Objects/ExitPortal") as ExitPortal
var game_hud: GameHUD = null


func _ready() -> void:
	if GameManager != null:
		GameManager.current_level_id = level_id
		GameManager.set_game_state(GameManager.GameState.PLAYING)
		if AudioManager != null and GameManager.LEVEL_BGM.has(level_id):
			AudioManager.play_music(GameManager.LEVEL_BGM[level_id])

	# Replace legacy LevelHUD if present in packed level scenes
	var old_hud := get_node_or_null("LevelHUD")
	if old_hud != null:
		old_hud.queue_free()

	if GAME_HUD_SCENE != null:
		game_hud = GAME_HUD_SCENE.instantiate() as GameHUD
		add_child(game_hud)

	if player != null:
		_initial_spawn = player.global_position
		if GameManager != null and GameManager.has_checkpoint and GameManager.checkpoint_position != Vector2.ZERO:
			player.global_position = GameManager.checkpoint_position
		player.set_camera_limits(
			camera_bounds.position.x,
			camera_bounds.position.y,
			camera_bounds.position.x + camera_bounds.size.x,
			camera_bounds.position.y + camera_bounds.size.y
		)
		player.died.connect(_on_player_died)

	_convert_floating_platforms()

	if exit_portal != null:
		exit_portal.level_id = level_id

	var boss := get_node_or_null("Enemies/BossEnemy") as EnemyBase
	if boss != null:
		var boss_title: String = "PANDYA BIG KING"
		if level_id == 2:
			boss_title = "PALLAVA GUARDIAN"
		elif level_id == 3:
			boss_title = "MUTHARAIYAR RULER"
		if boss.detection_area != null:
			boss.detection_area.body_entered.connect(func(body: Node2D):
				if not _boss_bar_shown and body.is_in_group("player") and game_hud != null:
					_boss_bar_shown = true
					game_hud.show_boss_bar(boss, boss_title)
			)
		boss.health_changed.connect(func(_c: int, _m: int):
			if not _boss_bar_shown and game_hud != null:
				_boss_bar_shown = true
				game_hud.show_boss_bar(boss, boss_title)
		)
		boss.died.connect(func(_e):
			if exit_portal != null:
				exit_portal.visible = true
				exit_portal.monitoring = true
		)
		if exit_portal != null:
			exit_portal.visible = false
			exit_portal.monitoring = false


func _process(_delta: float) -> void:
	if player != null and not _respawning and player.global_position.y > fall_kill_y:
		_respawn_player_after_fall()


func _convert_floating_platforms() -> void:
	var terrain := get_node_or_null("Terrain") as TileMapLayer
	if terrain == null or terrain.tile_set == null:
		return

	var used_cells: Array[Vector2i] = terrain.get_used_cells()
	var cell_set: Dictionary = {}
	for c in used_cells:
		cell_set[c] = true

	# Collect isolated horizontal floating strips above the ground (y < 17).
	var visited: Dictionary = {}
	var strips: Array = []
	for c in used_cells:
		if visited.has(c) or c.y >= 17:
			continue
		if cell_set.has(c + Vector2i(0, -1)) or cell_set.has(c + Vector2i(0, 1)):
			continue
		# Walk left to find start of contiguous horizontal strip
		var start_x: int = c.x
		while cell_set.has(Vector2i(start_x - 1, c.y)) \
				and not cell_set.has(Vector2i(start_x - 1, c.y - 1)) \
				and not cell_set.has(Vector2i(start_x - 1, c.y + 1)):
			start_x -= 1
		var strip: Array[Vector2i] = []
		var x: int = start_x
		while cell_set.has(Vector2i(x, c.y)) \
				and not cell_set.has(Vector2i(x, c.y - 1)) \
				and not cell_set.has(Vector2i(x, c.y + 1)):
			var cell := Vector2i(x, c.y)
			visited[cell] = true
			strip.append(cell)
			x += 1
		if strip.size() >= 2 and strip.size() <= 14:
			strips.append(strip)

	if strips.is_empty():
		return

	var platform_container := Node2D.new()
	platform_container.name = "FloatingPlatforms"
	add_child(platform_container)

	for strip in strips:
		var atlas_coords: Array[Vector2i] = []
		for cell in strip:
			atlas_coords.append(terrain.get_cell_atlas_coords(cell))
			terrain.erase_cell(cell)

		var first_local: Vector2 = terrain.map_to_local(strip[0])
		var last_local: Vector2 = terrain.map_to_local(strip[strip.size() - 1])
		var center_world: Vector2 = terrain.to_global((first_local + last_local) * 0.5)

		var plat := FloatingPlatform.new()
		platform_container.add_child(plat)
		plat.setup_from_tiles(terrain.tile_set, strip, atlas_coords, center_world)


func _respawn_player_after_fall() -> void:
	if player == null or player.current_state == PlayerController.State.DEAD:
		return
	player.take_damage(1, player.global_position + Vector2(0, 20))
	if player.current_health > 0:
		player.global_position = _get_respawn_position()
		player.velocity = Vector2.ZERO


func _on_player_died() -> void:
	if _respawning:
		return
	_respawning = true
	await get_tree().create_timer(1.2).timeout
	if is_instance_valid(player) and GameManager.current_state == GameManager.GameState.PLAYING:
		player.respawn(_get_respawn_position())
	_respawning = false


func _get_respawn_position() -> Vector2:
	if GameManager != null and GameManager.has_checkpoint:
		return GameManager.checkpoint_position
	return _initial_spawn
