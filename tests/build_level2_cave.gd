extends Node
## Builds the complete 6-area Level 2: Dark Cave Battlefield (Pallava Forces).

func _ready() -> void:
	var ts: TileSet = load("res://resources/world_tileset.tres")
	var player_scn: PackedScene = load("res://scenes/player/player.tscn")
	var patrol_scn: PackedScene = load("res://scenes/enemies/patrol_enemy.tscn")
	var strong_scn: PackedScene = load("res://scenes/enemies/strong_enemy.tscn")
	var boss_scn: PackedScene = load("res://scenes/enemies/boss_enemy.tscn")
	var coin_scn: PackedScene = load("res://scenes/objects/coin.tscn")
	var gem_scn: PackedScene = load("res://scenes/objects/gem.tscn")
	var special_scn: PackedScene = load("res://scenes/objects/special_item.tscn")
	var heart_scn: PackedScene = load("res://scenes/objects/health_pickup.tscn")
	var cp_scn: PackedScene = load("res://scenes/objects/checkpoint.tscn")
	var spikes_scn: PackedScene = load("res://scenes/objects/spikes.tscn")
	var mp_scn: PackedScene = load("res://scenes/objects/moving_platform.tscn")
	var portal_scn: PackedScene = load("res://scenes/objects/exit_portal.tscn")
	var brazier_scn: PackedScene = load("res://scenes/objects/chola_brazier.tscn")
	var box_scn: PackedScene = load("res://scenes/objects/mystery_box.tscn")
	var rock_trap_scn: PackedScene = load("res://scenes/objects/falling_rock_trap.tscn")
	var arrow_trap_scn: PackedScene = load("res://scenes/objects/arrow_trap.tscn")
	var key_scn: PackedScene = load("res://scenes/objects/ancient_key.tscn")
	var sword_up_scn: PackedScene = load("res://scenes/objects/sword_upgrade.tscn")

	var root := Node2D.new()
	root.name = "Dark Cave"
	root.set_script(load("res://scripts/systems/level_base.gd"))
	root.level_id = 2
	root.level_name = "Dark Cave"
	root.camera_bounds = Rect2i(0, -160, 3840, 520)

	# Parallax Background
	var parallax := Parallax2D.new()
	parallax.name = "ParallaxBG"
	parallax.scroll_scale = Vector2(0.22, 0.1)
	parallax.repeat_size = Vector2(640, 0)
	parallax.repeat_times = 6
	root.add_child(parallax)
	parallax.owner = root

	var bg_sprite := Sprite2D.new()
	bg_sprite.name = "BGSprite"
	bg_sprite.texture = load("res://assets/backgrounds/cave_bg.png")
	bg_sprite.centered = false
	bg_sprite.scale = Vector2(2.0, 2.8)
	bg_sprite.position = Vector2(0, -140)
	bg_sprite.z_index = -10
	parallax.add_child(bg_sprite)
	bg_sprite.owner = root

	# Distant Thanjavur skyline visible at Area 6 Cave Exit
	var thanjavur_view := Sprite2D.new()
	thanjavur_view.name = "ThanjavurHorizon"
	thanjavur_view.texture = load("res://assets/backgrounds/ruins_bg.png")
	thanjavur_view.centered = false
	thanjavur_view.position = Vector2(3420, -40)
	thanjavur_view.scale = Vector2(1.4, 1.9)
	thanjavur_view.z_index = -8
	root.add_child(thanjavur_view)
	thanjavur_view.owner = root

	# Atmospheric cave particles (warm floating dust/embers)
	var particles := CPUParticles2D.new()
	particles.name = "CaveParticles"
	particles.position = Vector2(1900, 140)
	particles.amount = 48
	particles.lifetime = 4.0
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = Vector2(1900, 140)
	particles.gravity = Vector2(0, -6)
	particles.initial_velocity_min = 4.0
	particles.initial_velocity_max = 12.0
	particles.color = Color(0.95, 0.72, 0.38, 0.45)
	root.add_child(particles)
	particles.owner = root

	var decor := Node2D.new()
	decor.name = "Decorations"
	decor.z_index = -2
	root.add_child(decor)
	decor.owner = root

	var tm := TileMapLayer.new()
	tm.name = "Terrain"
	tm.tile_set = ts
	root.add_child(tm)
	tm.owner = root

	var objects := Node2D.new()
	objects.name = "Objects"
	root.add_child(objects)
	objects.owner = root

	var enemies := Node2D.new()
	enemies.name = "Enemies"
	root.add_child(enemies)
	enemies.owner = root

	var CAVE_TOP := Vector2i(0, 1)
	var CAVE_WALL := Vector2i(1, 1)
	var CRYSTAL := Vector2i(2, 1)
	var BRIDGE := Vector2i(3, 1)
	var RUIN_TOP := Vector2i(0, 2)
	var RUIN_BRICK := Vector2i(1, 2)

	# Cave ceiling (Areas 1-5; opens up at Area 6 Cave Exit!)
	_fill_rect(tm, 0, 1, 218, 2, CAVE_WALL, CAVE_WALL)
	# Hanging stalactites
	for sx in [12, 28, 46, 62, 78, 102, 120, 148, 168, 192, 208]:
		tm.set_cell(Vector2i(sx, 3), 0, CAVE_WALL)
		if sx % 2 == 0:
			tm.set_cell(Vector2i(sx, 4), 0, CAVE_WALL)

	# --- AREA 1: CAVE ENTRANCE (x: 0..40) ---
	_fill_rect(tm, 0, 18, 40, 5, CAVE_TOP, CAVE_WALL)
	_fill_rect(tm, 16, 14, 6, 1, CRYSTAL, CRYSTAL)
	_fill_rect(tm, 28, 12, 6, 1, BRIDGE, BRIDGE)

	# --- AREA 2: UNDERGROUND PASSAGE (x: 40..84) ---
	_fill_rect(tm, 40, 5, 44, 3, CAVE_WALL, CAVE_WALL) # Low tunnel ceiling
	_fill_rect(tm, 40, 18, 16, 5, CAVE_TOP, CAVE_WALL)
	_fill_rect(tm, 60, 18, 12, 5, CAVE_TOP, CAVE_WALL)
	_fill_rect(tm, 76, 18, 8, 5, CAVE_TOP, CAVE_WALL)
	_fill_rect(tm, 48, 14, 5, 1, CRYSTAL, CRYSTAL)
	_fill_rect(tm, 66, 13, 5, 1, BRIDGE, BRIDGE)

	# --- AREA 3: UNDERGROUND LAKE (x: 84..132) ---
	_fill_rect(tm, 84, 18, 10, 5, CAVE_TOP, CAVE_WALL)
	_fill_rect(tm, 122, 18, 10, 5, CAVE_TOP, CAVE_WALL)
	# Wide, easy stone bridges & 1 archer ledge over lake
	_fill_rect(tm, 95, 17, 11, 1, BRIDGE, BRIDGE)
	_fill_rect(tm, 108, 16, 11, 1, BRIDGE, BRIDGE)
	_fill_rect(tm, 106, 12, 6, 1, CRYSTAL, CRYSTAL) # Single archer ledge

	# Underground Lake Water Visual + Waterfall
	var water := ColorRect.new()
	water.name = "UndergroundLakeWater"
	water.position = Vector2(1472, 294)
	water.size = Vector2(512, 70)
	water.color = Color(0.14, 0.52, 0.78, 0.65)
	water.z_index = -1
	decor.add_child(water)
	water.owner = root
	for wy in [140, 204, 268]:
		_add_prop(decor, "res://assets/environments/waterfall.png", Vector2(1680, wy), root)

	# --- AREA 4: PALLAVA OUTPOST (x: 132..178) ---
	_fill_rect(tm, 132, 18, 46, 5, RUIN_TOP, RUIN_BRICK)
	_fill_rect(tm, 144, 14, 7, 1, RUIN_TOP, RUIN_TOP)
	_fill_rect(tm, 160, 12, 7, 1, RUIN_TOP, RUIN_TOP)
	# Outpost wall pillar for ArrowTraps
	_fill_rect(tm, 154, 13, 2, 5, RUIN_BRICK, RUIN_BRICK)

	# --- AREA 5: GUARDIAN CHAMBER (x: 178..216) ---
	_fill_rect(tm, 178, 18, 38, 5, RUIN_TOP, RUIN_BRICK)
	_fill_rect(tm, 186, 13, 6, 1, CRYSTAL, CRYSTAL)
	_fill_rect(tm, 202, 13, 6, 1, CRYSTAL, CRYSTAL)

	# --- AREA 6: CAVE EXIT (x: 216..240) ---
	_fill_rect(tm, 216, 18, 24, 5, CAVE_TOP, CAVE_WALL)
	_fill_rect(tm, 222, 15, 5, 1, BRIDGE, BRIDGE)
	_fill_rect(tm, 229, 13, 11, 5, CAVE_TOP, CAVE_WALL)
	_fill_rect(tm, 238, 5, 2, 8, CAVE_WALL, CAVE_WALL) # Right boundary

	# Decorations: Braziers, Crystals, Pillars
	for bx in [100, 420, 740, 1380, 2180, 2600, 2940, 3360]:
		_spawn(decor, brazier_scn, Vector2(bx, 260), root)
	for cx in [200, 560, 960, 1980, 2900, 3400]:
		_add_prop(decor, "res://assets/environments/cave_crystal.png", Vector2(cx, 276), root)
	for px in [2140, 2400, 2860, 3440]:
		_add_prop(decor, "res://assets/environments/ruins_pillar.png", Vector2(px, 264), root)

	# Player Spawn (Area 1)
	_spawn(root, player_scn, Vector2(64, 260), root)

	# Moving Platforms (Area 2 & Area 3)
	var mp1 := _spawn(objects, mp_scn, Vector2(890, 260), root) as MovingPlatform
	mp1.move_offset = Vector2(96, 0)
	mp1.speed = 42.0
	mp1.pause_duration = 0.7
	var mp2 := _spawn(objects, mp_scn, Vector2(1890, 248), root) as MovingPlatform
	mp2.move_offset = Vector2(72, 0)
	mp2.speed = 40.0
	mp2.pause_duration = 0.7

	# Traps: Falling Rocks (Area 2), Spikes (Area 2 & 3), Arrow Traps (Area 4)
	_spawn(objects, rock_trap_scn, Vector2(780, 128), root)
	_spawn(objects, rock_trap_scn, Vector2(1080, 128), root)
	_spawn(objects, spikes_scn, Vector2(912, 288), root)
	_spawn(objects, spikes_scn, Vector2(1180, 288), root)
	var at1 := _spawn(objects, arrow_trap_scn, Vector2(2460, 268), root) as ArrowTrap
	at1.direction = Vector2.LEFT
	var at2 := _spawn(objects, arrow_trap_scn, Vector2(2480, 220), root) as ArrowTrap
	at2.direction = Vector2.RIGHT

	# Collectibles, MysteryBox, Health, Checkpoint, ExitPortal
	for cx in [160, 184, 520, 544, 1560, 1760, 2240, 2264, 3580]:
		_spawn(objects, coin_scn, Vector2(cx, 268), root)
	_spawn(objects, gem_scn, Vector2(1740, 168), root)
	_spawn(objects, heart_scn, Vector2(1390, 268), root)
	_spawn(objects, key_scn, Vector2(2610, 168), root)
	_spawn(objects, heart_scn, Vector2(2790, 268), root)

	_spawn(objects, cp_scn, Vector2(2760, 288), root)
	_spawn(objects, sword_up_scn, Vector2(2980, 268), root)

	var portal := _spawn(objects, portal_scn, Vector2(3740, 208), root) as ExitPortal
	portal.level_id = 2
	portal.next_level_scene = "res://scenes/levels/level_3_ruins.tscn"
	portal.requires_interact = true
	portal.required_keys = 2

	# --- 5 PALLAVA HUMAN WARRIOR TYPES ---
	# 1. Pallava Sword Soldiers (Area 1 & Area 2)
	_spawn_sword(enemies, patrol_scn, Vector2(320, 270), root)
	_spawn_sword(enemies, patrol_scn, Vector2(540, 270), root)
	_spawn_sword(enemies, patrol_scn, Vector2(1020, 270), root)

	# 2. Single Pallava Archer (Area 3 elevated ledge, slower & easier)
	_spawn_archer(enemies, patrol_scn, Vector2(1740, 176), root)

	# 3. Pallava Shield Guard (Area 4 Outpost)
	var guard := _spawn(enemies, strong_scn, Vector2(2320, 268), root) as EnemyBase
	guard.custom_sheet_path = "pallava_guard"
	guard.max_health = 7
	guard.knockback_resistance = 0.8
	guard.attack_damage = 2

	# 4. Pallava Spear Warrior (Area 4 Outpost)
	var spear := _spawn(enemies, patrol_scn, Vector2(2640, 270), root) as EnemyBase
	spear.custom_sheet_path = "pallava_guard"
	spear.max_health = 4
	spear.attack_range = 34.0
	spear.chase_speed = 95.0

	# 5. Pallava King Boss (Area 5 Guardian Chamber)
	var boss := _spawn(enemies, boss_scn, Vector2(3240, 264), root) as EnemyBase
	boss.custom_sheet_path = "pallava_king"
	boss.custom_sprite_scale = 0.85
	boss.max_health = 18
	boss.attack_damage = 2
	boss.score_value = 1200

	var ps := PackedScene.new()
	ps.pack(root)
	var err: Error = ResourceSaver.save(ps, "res://scenes/levels/level_2_cave.tscn")
	print("Saved Level 2 Dark Cave Battlefield, err=", err)
	root.queue_free()
	get_tree().quit(0 if err == OK else 1)


func _spawn_sword(parent: Node, scn: PackedScene, pos: Vector2, root: Node) -> EnemyBase:
	var e := _spawn(parent, scn, pos, root) as EnemyBase
	e.custom_sheet_path = "pallava_guard"
	e.max_health = 3
	e.move_speed = 55.0
	e.chase_speed = 88.0
	return e


func _spawn_archer(parent: Node, scn: PackedScene, pos: Vector2, root: Node) -> EnemyBase:
	var e := _spawn(parent, scn, pos, root) as EnemyBase
	e.custom_sheet_path = "pallava_guard"
	e.max_health = 2
	e.throws_stone = true
	e.projectile_texture_path = "res://assets/weapons/spiked_mace.png"
	e.stone_throw_range = 170.0
	e.stone_cooldown = 3.2
	e.move_speed = 25.0
	e.chase_speed = 35.0
	return e


func _fill_rect(tm: TileMapLayer, x0: int, y0: int, w: int, h: int, top_tile: Vector2i, fill_tile: Vector2i) -> void:
	for x in range(x0, x0 + w):
		tm.set_cell(Vector2i(x, y0), 0, top_tile)
		for y in range(y0 + 1, y0 + h):
			tm.set_cell(Vector2i(x, y), 0, fill_tile)


func _spawn(parent: Node, scn: PackedScene, pos: Vector2, root: Node) -> Node:
	var inst := scn.instantiate()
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
