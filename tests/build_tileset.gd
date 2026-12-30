extends SceneTree
## Generates res://resources/world_tileset.tres using native Godot 4.8 TileSet APIs.

func _init() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var atlas := TileSetAtlasSource.new()
	atlas.texture = load("res://assets/environments/world_tileset.png")
	atlas.texture_region_size = Vector2i(16, 16)
	ts.add_source(atlas, 0)

	var poly := PackedVector2Array([
		Vector2(-8, -8),
		Vector2(8, -8),
		Vector2(8, 8),
		Vector2(-8, 8),
	])

	for row in range(3):
		for col in range(4):
			var coords := Vector2i(col, row)
			atlas.create_tile(coords)
			var td: TileData = atlas.get_tile_data(coords, 0)
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, poly)

	var err: Error = ResourceSaver.save(ts, "res://resources/world_tileset.tres")
	print("Saved world_tileset.tres, err=", err)
	quit(0 if err == OK else 1)
