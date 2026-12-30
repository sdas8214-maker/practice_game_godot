
extends Node2D
class_name RoomGenerator

@export var room_width: int = 72
@export var room_height: int = 40

var tile_source_id: int = 1
var footprint_layers: Dictionary = {}

@export var terrain_set_ids: Array[int] = [0]
var selected_terrain_set_id: int

@export var top_wall_tiles: Array[Vector2i] = [Vector2i(2, 0)]
@export var bottom_wall_tiles: Array[Vector2i] = [Vector2i(2, 5)]
@export var left_wall_tiles: Array[Vector2i] = [Vector2i(0, 2)]
@export var right_wall_tiles: Array[Vector2i] = [Vector2i(0, 2)]

@export var left_wall_alternatives: Array[int] = [1]
@export var right_wall_alternatives: Array[int] = [1]

@export var obstacle_atlas_coords: Array[Vector2i] = [
	Vector2i(1, 7),
	Vector2i(5, 10)
]

@export var obstacle_count: int = 24
@export var boss_obstacle_count: int = 5

@onready var floor_layer: TileMapLayer = $FloorLayer
@onready var wall_layer: TileMapLayer = $WallLayer

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var is_boss_room: bool = false
var close_entrance := false

var entrance_cell: Vector2i
var exit_cell: Vector2i


func _ready() -> void:
	generate_room(is_boss_room)


func generate_room(is_boss: bool = false) -> void:
	if floor_layer.tile_set == null or wall_layer.tile_set == null:
		push_error("RoomGenerator: TileSet is not assigned.")
		return

	if wall_layer.tile_set != floor_layer.tile_set:
		push_error("RoomGenerator: Floor and wall layers use different TileSets.")
		return


	var atlas = floor_layer.tile_set.get_source(tile_source_id) as TileSetAtlasSource

	if atlas == null:
		push_error("RoomGenerator: Invalid atlas source ID: " + str(tile_source_id))
		return

	selected_terrain_set_id = terrain_set_ids[rng.randi_range(0, terrain_set_ids.size() - 1)]

	if selected_terrain_set_id < 0 or selected_terrain_set_id >= floor_layer.tile_set.get_terrain_sets_count():
		push_error("RoomGenerator: Invalid terrain set ID: " + str(selected_terrain_set_id))
		return

	for layer in footprint_layers.values():
		layer.clear()
	floor_layer.clear()
	wall_layer.clear()

	entrance_cell = Vector2i(0, room_height / 2)
	exit_cell = Vector2i(room_width - 1, room_height / 2)

	generate_floor(atlas)
	generate_boundaries(atlas)
	generate_obstacles(is_boss, atlas)


# --------------------------------------------------
# FLOOR AUTOTILING
# --------------------------------------------------

func generate_floor(atlas: TileSetAtlasSource) -> void:
	# Terrain connect treats every atlas anchor as one cell, even for 32px art.
	var tiles: Array[Vector2i] = []
	var floor_id := (tile_source_id - 1) * 3
	for i in atlas.get_tiles_count():
		var coords := atlas.get_tile_id(i)
		if atlas.get_tile_size_in_atlas(coords) != Vector2i(2, 2):
			continue
		var data := atlas.get_tile_data(coords, 0)
		if data.terrain_set == selected_terrain_set_id and data.terrain == floor_id and data.get_collision_polygons_count(0) == 0:
			tiles.append(coords)

	if tiles.is_empty():
		push_error("RoomGenerator: No walkable 2x2 floor tiles.")
		return

	var layer := _layer_for_size(floor_layer, Vector2i(2, 2))
	for y in range(0, room_height, 2):
		for x in range(0, room_width, 2):
			var cell := Vector2i(x, y)
			if x + 1 >= room_width or y + 1 >= room_height:
				# Fill an odd final row or column with single floor cells.
				for dy in mini(2, room_height - y):
					for dx in mini(2, room_width - x):
						floor_layer.set_cell(cell + Vector2i(dx, dy), tile_source_id, Vector2i(1, 6))
				continue
			var coords := _pick_floor_tile(layer, cell, tiles)
			var flip := TileSetAtlasSource.TRANSFORM_FLIP_H if rng.randf() < 0.5 else 0
			layer.set_cell(cell, tile_source_id, coords, flip)


func _pick_floor_tile(layer: TileMapLayer, cell: Vector2i, tiles: Array[Vector2i]) -> Vector2i:
	# Rows are placed left to right, with two cells between anchors.
	var left := layer.get_cell_atlas_coords(cell + Vector2i(-2, 0))
	var above := layer.get_cell_atlas_coords(cell + Vector2i(0, -2))
	var special := Vector2i(1, 11)
	if rng.randf() < 0.004 and left != special and above != special:
		return special

	var choices := tiles.duplicate()
	choices.erase(left)
	choices.erase(above)
	if choices.is_empty():
		choices = tiles

	# Discourage diagonal runs without forcing a repeating grid.
	var weights := PackedFloat32Array()
	var upper_left := layer.get_cell_atlas_coords(cell + Vector2i(-2, -2))
	var upper_right := layer.get_cell_atlas_coords(cell + Vector2i(2, -2))
	for tile in choices:
		weights.append(0.5 if tile == upper_left or tile == upper_right else 1.0)
	return choices[rng.rand_weighted(weights)]


# --------------------------------------------------
# OBSTACLES
# --------------------------------------------------

func generate_obstacles(is_boss: bool, atlas: TileSetAtlasSource) -> void:
	if obstacle_atlas_coords.is_empty():
		push_error("RoomGenerator: No obstacle tiles configured.")
		return

	for coords in obstacle_atlas_coords:
		if not atlas.has_tile(coords):
			push_error("RoomGenerator: Invalid obstacle tile: " + str(coords))
			return

	var count = boss_obstacle_count if is_boss else obstacle_count
	var occupied_cells: Dictionary = {}

	for i in range(count):
		var placed = false

		for attempt in range(50):
			var obstacle_coords = obstacle_atlas_coords[rng.randi_range(0, obstacle_atlas_coords.size() - 1)]
			var obstacle_size = atlas.get_tile_size_in_atlas(obstacle_coords)

			var max_x = room_width - obstacle_size.x - 4
			var max_y = room_height - obstacle_size.y - 4

			if max_x < 3 or max_y < 3:
				continue

			var start_x = rng.randi_range(3, max_x)
			var start_y = rng.randi_range(3, max_y)

			if not can_place_obstacle(
				start_x,
				start_y,
				obstacle_size,
				occupied_cells
			):
				continue

			for x in range(obstacle_size.x):
				for y in range(obstacle_size.y):
					occupied_cells[Vector2i(start_x + x, start_y + y)] = true

			place_tile(Vector2i(start_x, start_y), obstacle_coords)

			placed = true
			break

		if not placed:
			push_warning("RoomGenerator: Could not place obstacle " + str(i + 1))


# --------------------------------------------------
# BOUNDARIES
# --------------------------------------------------

func generate_boundaries(atlas: TileSetAtlasSource) -> void:
	if top_wall_tiles.is_empty() or bottom_wall_tiles.is_empty():
		push_error("RoomGenerator: Top or bottom wall tiles are missing.")
		return

	if left_wall_tiles.is_empty() or right_wall_tiles.is_empty():
		push_error("RoomGenerator: Left or right wall tiles are missing.")
		return

	if left_wall_tiles.size() != left_wall_alternatives.size():
		push_error("RoomGenerator: Left wall coordinates and alternatives must match.")
		return

	if right_wall_tiles.size() != right_wall_alternatives.size():
		push_error("RoomGenerator: Right wall coordinates and alternatives must match.")
		return

	place_horizontal_wall(0, top_wall_tiles, atlas)
	place_horizontal_wall(room_height, bottom_wall_tiles, atlas)

	var midpoint = room_height / 2

	if close_entrance:
		place_vertical_wall_segment(0, midpoint, 4, left_wall_tiles, left_wall_alternatives, atlas)

	place_vertical_wall_segment(
		0, 1, midpoint - 1,
		left_wall_tiles, left_wall_alternatives, atlas
	)

	place_vertical_wall_segment(
		0, midpoint + 4, room_height - midpoint - 5,
		left_wall_tiles, left_wall_alternatives, atlas
	)

	place_vertical_wall_segment(
		room_width, 1, midpoint - 1,
		right_wall_tiles, right_wall_alternatives, atlas
	)

	place_vertical_wall_segment(
		room_width, midpoint + 4, room_height - midpoint - 5,
		right_wall_tiles, right_wall_alternatives, atlas
	)


# --------------------------------------------------
# WALL PLACEMENT
# --------------------------------------------------

func place_horizontal_wall(
	y: int,
	tiles: Array[Vector2i],
	atlas: TileSetAtlasSource
) -> void:
	var sequence = build_tile_sequence(
		tiles, room_width, true, atlas
	)

	if sequence.is_empty():
		return

	var x = 0

	for index in sequence:
		var coords = tiles[index]
		var size = atlas.get_tile_size_in_atlas(coords)

		var tile_y = y
		if y == room_height:
			tile_y = room_height - size.y

		place_tile(Vector2i(x, tile_y), coords)
		x += size.x


func place_vertical_wall_segment(
	x: int,
	start_y: int,
	segment_length: int,
	tiles: Array[Vector2i],
	alternatives: Array[int],
	atlas: TileSetAtlasSource
) -> void:
	# The flipped side wall is still 1x2. Cap odd spans with a single brick.
	if segment_length <= 0:
		return
	if segment_length % 2 == 1:
		place_tile(Vector2i(mini(x, room_width - 1), start_y), Vector2i(0, 1))
		start_y += 1
		segment_length -= 1

	var sequence = build_tile_sequence(
		tiles, segment_length, false, atlas
	)

	if sequence.is_empty():
		return

	var y = start_y

	for index in sequence:
		var coords = tiles[index]
		var alternative = alternatives[index]
		var size = atlas.get_tile_size_in_atlas(coords)

		var tile_x = x
		if x == room_width:
			tile_x = room_width - size.x

		place_tile(Vector2i(tile_x, y), coords, alternative)
		y += size.y


# --------------------------------------------------
# TILE PACKING
# --------------------------------------------------

func build_tile_sequence(
	tiles: Array[Vector2i],
	total_length: int,
	horizontal: bool,
	atlas: TileSetAtlasSource
) -> Array[int]:
	var can_fill: Array[bool] = []
	can_fill.resize(total_length + 1)
	can_fill[0] = true

	for length in range(1, total_length + 1):
		for coords in tiles:
			if not atlas.has_tile(coords):
				continue

			var size = atlas.get_tile_size_in_atlas(coords)
			var tile_length = size.x if horizontal else size.y

			if tile_length <= length and can_fill[length - tile_length]:
				can_fill[length] = true
				break

	if not can_fill[total_length]:
		push_error(
			"RoomGenerator: Wall tiles cannot exactly fill segment of length "
			+ str(total_length)
		)
		return []

	var sequence: Array[int] = []
	var remaining = total_length

	while remaining > 0:
		var candidates: Array[int] = []

		for i in range(tiles.size()):
			var size = atlas.get_tile_size_in_atlas(tiles[i])
			var tile_length = size.x if horizontal else size.y

			if tile_length <= remaining and can_fill[remaining - tile_length]:
				candidates.append(i)

		if candidates.is_empty():
			push_error("RoomGenerator: Could not construct wall tile sequence.")
			return []

		var selected = candidates[rng.randi_range(0, candidates.size() - 1)]
		sequence.append(selected)

		var selected_size = atlas.get_tile_size_in_atlas(tiles[selected])

		remaining -= selected_size.x if horizontal else selected_size.y

	return sequence


# --------------------------------------------------
# OBSTACLE VALIDATION
# --------------------------------------------------

func can_place_obstacle(
	start_x: int,
	start_y: int,
	size: Vector2i,
	occupied_cells: Dictionary
) -> bool:
	var midpoint = room_height / 2

	var overlaps_doorway = (
		start_y < midpoint + 4
		and start_y + size.y > midpoint - 2
		and (
			start_x < 7
			or start_x + size.x > room_width - 7
		)
	)

	if overlaps_doorway:
		return false

	for x in range(size.x):
		for y in range(size.y):
			var cell = Vector2i(start_x + x, start_y + y)

			if occupied_cells.has(cell):
				return false

	return true


# --------------------------------------------------
# TILE PLACEMENT
# --------------------------------------------------

func place_tile(
	cell: Vector2i,
	atlas_coords: Vector2i,
	alternative_id: int = 0
) -> void:
	var atlas := wall_layer.tile_set.get_source(tile_source_id) as TileSetAtlasSource
	var size := atlas.get_tile_size_in_atlas(atlas_coords)
	_layer_for_size(wall_layer, size).set_cell(
		cell,
		tile_source_id,
		atlas_coords,
		alternative_id
	)

# Godot centers a tile and its physics shapes on a single cell. Shift each
# footprint together so the supplied cell always means its top-left corner.
func _layer_for_size(base: TileMapLayer, size: Vector2i) -> TileMapLayer:
	if size == Vector2i.ONE:
		return base
	var key := Vector3i(size.x, size.y, int(base == wall_layer))
	if not footprint_layers.has(key):
		var layer := TileMapLayer.new()
		layer.name = "Tiles%dx%d" % [size.x, size.y]
		layer.tile_set = base.tile_set
		layer.position = Vector2((size - Vector2i.ONE) * base.tile_set.tile_size) * 0.5
		base.add_child(layer)
		footprint_layers[key] = layer
	return footprint_layers[key]
