extends Node
## Generates Level 1 (Enchanted Forest), Level 2 (Dark Cave), and Level 3 (Ancient Ruins)
## with TileMapLayer, Parallax2D, decorations, enemies, collectibles, checkpoints, and portals.

var _ts: TileSet
var _player_scene: PackedScene
var _slime_scene: PackedScene
var _bat_scene: PackedScene
var _patrol_scene: PackedScene
var _strong_scene: PackedScene
var _boss_scene: PackedScene
var _coin_scene: PackedScene
var _gem_scene: PackedScene
var _special_scene: PackedScene
var _heart_scene: PackedScene
var _cp_scene: PackedScene
var _spikes_scene: PackedScene
var _mp_scene: PackedScene
var _portal_scene: PackedScene


func _ready() -> void:
	_ts = load("res://resources/world_tileset.tres")
	_player_scene = load("res://scenes/player/player.tscn")
	_slime_scene = load("res://scenes/enemies/slime_enemy.tscn")
	_bat_scene = load("res://scenes/enemies/flying_enemy.tscn")
	_patrol_scene = load("res://scenes/enemies/patrol_enemy.tscn")
	_strong_scene = load("res://scenes/enemies/strong_enemy.tscn")
	_boss_scene = load("res://scenes/enemies/boss_enemy.tscn")
	_coin_scene = load("res://scenes/objects/coin.tscn")
	_gem_scene = load("res://scenes/objects/gem.tscn")
	_special_scene = load("res://scenes/objects/special_item.tscn")
	_heart_scene = load("res://scenes/objects/health_pickup.tscn")
	_cp_scene = load("res://scenes/objects/checkpoint.tscn")
	_spikes_scene = load("res://scenes/objects/spikes.tscn")
	_mp_scene = load("res://scenes/objects/moving_platform.tscn")
	_portal_scene = load("res://scenes/objects/exit_portal.tscn")

	_build_level_1()
	_build_level_2()
	_build_level_3()
	print("Built all 3 playable levels successfully.")
	get_tree().quit(0)


func _create_base_level(name_str: String, id: int, bounds: Rect2i, bg_path: String) -> Dictionary:
	var root := Node2D.new()
	root.name = name_str
	root.set_script(load("res://scripts/systems/level_base.gd"))
	root.level_id = id
	root.level_name = name_str
	root.camera_bounds = bounds

	# Parallax Background
	var parallax := Parallax2D.new()
	parallax.name = "ParallaxBG"
	parallax.scroll_scale = Vector2(0.25, 0.1)
	parallax.repeat_size = Vector2(640, 0)
	parallax.repeat_times = 4
	root.add_child(parallax)
	parallax.owner = root

	var bg_sprite := Sprite2D.new()
	bg_sprite.name = "BGSprite"
	bg_sprite.texture = load(bg_path)
	bg_sprite.centered = false
	bg_sprite.scale = Vector2(2.0, 2.8)
	bg_sprite.position = Vector2(0, -140)
	bg_sprite.z_index = -10
	parallax.add_child(bg_sprite)
	bg_sprite.owner = root

	var decor := Node2D.new()
	decor.name = "Decorations"
	decor.z_index = -2
	root.add_child(decor)
	decor.owner = root

	var tilemap := TileMapLayer.new()
	tilemap.name = "Terrain"
	tilemap.tile_set = _ts
	root.add_child(tilemap)
	tilemap.owner = root

	var objects := Node2D.new()
	objects.name = "Objects"
	root.add_child(objects)
	objects.owner = root

	var enemies := Node2D.new()
	enemies.name = "Enemies"
	root.add_child(enemies)
	enemies.owner = root

	# HUD
	var hud := CanvasLayer.new()
	hud.name = "LevelHUD"
	root.add_child(hud)
	hud.owner = root

	var top_bar := PanelContainer.new()
	top_bar.name = "TopBar"
	top_bar.position = Vector2(8, 8)
	top_bar.size = Vector2(624, 24)
	hud.add_child(top_bar)
	top_bar.owner = root

	var lbl := Label.new()
	lbl.name = "StatusLabel"
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.text = name_str
	top_bar.add_child(lbl)
	lbl.owner = root

	var boss_bar := ProgressBar.new()
	boss_bar.name = "BossBar"
	boss_bar.position = Vector2(200, 38)
	boss_bar.size = Vector2(240, 12)
	boss_bar.show_percentage = false
	boss_bar.visible = false
	hud.add_child(boss_bar)
	boss_bar.owner = root

	return {
		"root": root,
		"decor": decor,
		"tilemap": tilemap,
		"objects": objects,
		"enemies": enemies,
	}


func _fill_rect(tm: TileMapLayer, x0: int, y0: int, w: int, h: int, top_tile: Vector2i, fill_tile: Vector2i) -> void:
	for x in range(x0, x0 + w):
		tm.set_cell(Vector2i(x, y0), 0, top_tile)
		for y in range(y0 + 1, y0 + h):
			tm.set_cell(Vector2i(x, y), 0, fill_tile)


func _spawn(parent: Node, scene: PackedScene, pos: Vector2, root: Node) -> Node:
	var inst := scene.instantiate()
	inst.position = pos
	parent.add_child(inst)
	inst.owner = root
	return inst


func _add_prop(parent: Node, tex_path: String, pos: Vector2, root: Node) -> void:
	var sp := Sprite2D.new()
	sp.texture = load(tex_path)
	sp.position = pos
	parent.add_child(sp)
	sp.owner = root


func _save_scene(root: Node, path: String) -> void:
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, path)
	print("Saved ", path, " err=", err)
	root.queue_free()


func _build_level_1() -> void:
	var d := _create_base_level("Enchanted Forest", 1, Rect2i(0, -160, 2400, 500), "res://assets/backgrounds/forest_sky.png")
	var root: Node2D = d["root"]
	var tm: TileMapLayer = d["tilemap"]
	var obj: Node2D = d["objects"]
	var enm: Node2D = d["enemies"]
	var dec: Node2D = d["decor"]

	var GRASS := Vector2i(0, 0)
	var DIRT := Vector2i(1, 0)
	var WOOD := Vector2i(2, 0)
	var MOSS := Vector2i(3, 0)

	# Ground segments with platforming gaps
	_fill_rect(tm, 0, 18, 36, 5, GRASS, DIRT)
	_fill_rect(tm, 40, 18, 18, 5, GRASS, DIRT)
	_fill_rect(tm, 62, 18, 28, 5, GRASS, DIRT)
	_fill_rect(tm, 94, 18, 56, 5, GRASS, DIRT)

	# Elevated platforms & secret upper path
	_fill_rect(tm, 14, 14, 6, 1, WOOD, WOOD)
	_fill_rect(tm, 26, 12, 6, 1, WOOD, WOOD)
	_fill_rect(tm, 36, 15, 5, 1, MOSS, MOSS)
	_fill_rect(tm, 46, 13, 6, 1, WOOD, WOOD)
	_fill_rect(tm, 54, 10, 8, 1, MOSS, MOSS) # Secret upper ledge
	_fill_rect(tm, 72, 14, 6, 1, WOOD, WOOD)
	_fill_rect(tm, 102, 14, 8, 1, WOOD, WOOD)
	_fill_rect(tm, 118, 11, 7, 1, MOSS, MOSS)

	# Decorations (trees & waterfall)
	for tx in [80, 260, 480, 1120, 1650, 2100]:
		_add_prop(dec, "res://assets/environments/forest_tree.png", Vector2(tx, 264), root)
	for wy in [140, 204, 268]:
		_add_prop(dec, "res://assets/environments/waterfall.png", Vector2(900, wy), root)

	# Player
	_spawn(root, _player_scene, Vector2(64, 264), root)

	# Enemies
	_spawn(enm, _slime_scene, Vector2(320, 272), root)
	_spawn(enm, _slime_scene, Vector2(740, 272), root)
	_spawn(enm, _bat_scene, Vector2(820, 170), root)
	_spawn(enm, _patrol_scene, Vector2(1260, 270), root)
	_spawn(enm, _slime_scene, Vector2(1700, 272), root)
	_spawn(enm, _bat_scene, Vector2(1920, 165), root)

	# Collectibles & Secrets
	for cx in [160, 184, 208, 430, 454, 1160, 1184, 1800, 1824]:
		_spawn(obj, _coin_scene, Vector2(cx, 268), root)
	_spawn(obj, _gem_scene, Vector2(460, 170), root)
	_spawn(obj, _special_scene, Vector2(912, 136), root) # Secret above waterfall
	_spawn(obj, _gem_scene, Vector2(1940, 152), root)
	_spawn(obj, _heart_scene, Vector2(1220, 268), root)

	# Hazards & Checkpoint & Exit
	_spawn(obj, _spikes_scene, Vector2(1060, 288), root)
	_spawn(obj, _spikes_scene, Vector2(1076, 288), root)
	_spawn(obj, _cp_scene, Vector2(1210, 288), root)

	var portal := _spawn(obj, _portal_scene, Vector2(2320, 288), root) as ExitPortal
	portal.next_level_scene = "res://scenes/levels/level_2_cave.tscn"
	portal.requires_interact = true

	_save_scene(root, "res://scenes/levels/level_1_forest.tscn")


func _build_level_2() -> void:
	var d := _create_base_level("Dark Cave", 2, Rect2i(0, -160, 2560, 520), "res://assets/backgrounds/cave_bg.png")
	var root: Node2D = d["root"]
	var tm: TileMapLayer = d["tilemap"]
	var obj: Node2D = d["objects"]
	var enm: Node2D = d["enemies"]
	var dec: Node2D = d["decor"]

	var CAVE_TOP := Vector2i(0, 1)
	var CAVE_WALL := Vector2i(1, 1)
	var CRYSTAL_STONE := Vector2i(2, 1)
	var BRIDGE := Vector2i(3, 1)

	# Cave ceiling & floor
	_fill_rect(tm, 0, 2, 160, 2, CAVE_WALL, CAVE_WALL)
	_fill_rect(tm, 0, 18, 36, 5, CAVE_TOP, CAVE_WALL)
	_fill_rect(tm, 76, 18, 32, 5, CAVE_TOP, CAVE_WALL)
	_fill_rect(tm, 114, 18, 46, 5, CAVE_TOP, CAVE_WALL)

	# Multi-height cave platforms & secret treasure room
	_fill_rect(tm, 18, 14, 6, 1, CRYSTAL_STONE, CRYSTAL_STONE)
	_fill_rect(tm, 28, 11, 6, 1, BRIDGE, BRIDGE)
	_fill_rect(tm, 52, 9, 12, 1, CRYSTAL_STONE, CRYSTAL_STONE) # Secret treasure ledge
	_fill_rect(tm, 86, 14, 7, 1, BRIDGE, BRIDGE)
	_fill_rect(tm, 124, 13, 8, 1, CRYSTAL_STONE, CRYSTAL_STONE)

	# Moving platforms across chasm
	var mp1 := _spawn(obj, _mp_scene, Vector2(640, 260), root) as MovingPlatform
	mp1.move_offset = Vector2(180, 0)
	var mp2 := _spawn(obj, _mp_scene, Vector2(960, 232), root) as MovingPlatform
	mp2.move_offset = Vector2(160, -24)

	# Crystal decorations
	for cx in [120, 340, 520, 1320, 1880, 2240]:
		_add_prop(dec, "res://assets/environments/cave_crystal.png", Vector2(cx, 276), root)

	_spawn(root, _player_scene, Vector2(64, 264), root)

	# Enemies
	_spawn(enm, _bat_scene, Vector2(360, 180), root)
	_spawn(enm, _patrol_scene, Vector2(460, 270), root)
	_spawn(enm, _bat_scene, Vector2(880, 165), root)
	_spawn(enm, _strong_scene, Vector2(1480, 268), root)
	_spawn(enm, _patrol_scene, Vector2(2040, 270), root)

	# Collectibles & Secrets
	for cx in [180, 204, 1340, 1364, 2120, 2144]:
		_spawn(obj, _coin_scene, Vector2(cx, 268), root)
	_spawn(obj, _gem_scene, Vector2(880, 120), root)
	_spawn(obj, _special_scene, Vector2(940, 120), root) # Secret treasure room
	_spawn(obj, _heart_scene, Vector2(1300, 268), root)

	# Hazards & Checkpoint & Exit
	_spawn(obj, _spikes_scene, Vector2(260, 288), root)
	_spawn(obj, _spikes_scene, Vector2(1680, 288), root)
	_spawn(obj, _spikes_scene, Vector2(1696, 288), root)
	_spawn(obj, _cp_scene, Vector2(1260, 288), root)

	var portal := _spawn(obj, _portal_scene, Vector2(2460, 288), root) as ExitPortal
	portal.next_level_scene = "res://scenes/levels/level_3_ruins.tscn"
	portal.requires_interact = true

	_save_scene(root, "res://scenes/levels/level_2_cave.tscn")


func _build_level_3() -> void:
	var d := _create_base_level("Ancient Ruins", 3, Rect2i(0, -180, 2720, 540), "res://assets/backgrounds/ruins_bg.png")
	var root: Node2D = d["root"]
	var tm: TileMapLayer = d["tilemap"]
	var obj: Node2D = d["objects"]
	var enm: Node2D = d["enemies"]
	var dec: Node2D = d["decor"]

	var RUIN_TOP := Vector2i(0, 2)
	var RUIN_BRICK := Vector2i(1, 2)
	var RUIN_GOLD := Vector2i(2, 2)
	var RUIN_MOSS := Vector2i(3, 2)

	# Courtyard, platforming section, and Boss Arena
	_fill_rect(tm, 0, 18, 42, 5, RUIN_TOP, RUIN_BRICK)
	_fill_rect(tm, 48, 16, 12, 6, RUIN_MOSS, RUIN_BRICK)
	_fill_rect(tm, 66, 14, 14, 8, RUIN_TOP, RUIN_BRICK)
	_fill_rect(tm, 86, 18, 84, 5, RUIN_TOP, RUIN_BRICK) # Pre-boss + Boss Arena

	# Elevated ruin platforms & secret chamber
	_fill_rect(tm, 22, 14, 6, 1, RUIN_GOLD, RUIN_GOLD)
	_fill_rect(tm, 68, 9, 10, 1, RUIN_GOLD, RUIN_GOLD) # Secret chamber
	_fill_rect(tm, 118, 13, 6, 1, RUIN_MOSS, RUIN_MOSS) # Arena left dodge ledge
	_fill_rect(tm, 146, 13, 6, 1, RUIN_MOSS, RUIN_MOSS) # Arena right dodge ledge

	# Boss Arena boundary wall on far right
	_fill_rect(tm, 168, 4, 2, 15, RUIN_BRICK, RUIN_BRICK)

	# Moving platform
	var mp := _spawn(obj, _mp_scene, Vector2(1290, 240), root) as MovingPlatform
	mp.move_offset = Vector2(96, 0)

	# Pillars
	for px in [160, 420, 1480, 1820, 2460]:
		_add_prop(dec, "res://assets/environments/ruins_pillar.png", Vector2(px, 264), root)

	_spawn(root, _player_scene, Vector2(64, 264), root)

	# Enemies + Final Boss
	_spawn(enm, _patrol_scene, Vector2(360, 270), root)
	_spawn(enm, _strong_scene, Vector2(560, 268), root)
	_spawn(enm, _bat_scene, Vector2(920, 150), root)
	_spawn(enm, _strong_scene, Vector2(1620, 268), root)
	_spawn(enm, _boss_scene, Vector2(2240, 264), root)

	# Collectibles & Secrets
	for cx in [180, 204, 1520, 1544]:
		_spawn(obj, _coin_scene, Vector2(cx, 268), root)
	_spawn(obj, _gem_scene, Vector2(1140, 120), root)
	_spawn(obj, _special_scene, Vector2(1180, 120), root)
	_spawn(obj, _heart_scene, Vector2(1740, 268), root)

	# Hazards & Checkpoint & Exit Portal (unlocks on boss defeat)
	_spawn(obj, _spikes_scene, Vector2(460, 288), root)
	_spawn(obj, _cp_scene, Vector2(1710, 288), root)

	var portal := _spawn(obj, _portal_scene, Vector2(2580, 288), root) as ExitPortal
	portal.requires_interact = true

	_save_scene(root, "res://scenes/levels/level_3_ruins.tscn")
