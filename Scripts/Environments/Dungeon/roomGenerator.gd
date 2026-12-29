
extends Node2D
class_name RoomGenerator

@export var room_width: int = 72
@export var room_height: int = 40

var tile_source_id: int = 0

@export var terrain_set_ids: Array[int] = [0]
var selected_terrain_set_id: int

@export var top_wall_tiles: Array[Vector2i] = [Vector2i(2, 0)]
@export var bottom_wall_tiles: Array[Vector2i] = [Vector2i(2, 5)]
@export var left_wall_tiles: Array[Vector2i] = [Vector2i(0, 2)]
@export var right_wall_tiles: Array[Vector2i] = [Vector2i(0, 2)]

@export var left_wall_alternatives: Array[int] = [1]
@export var right_wall_alternatives: Array[int] = [1]

@export var obstacle_atlas_coords: Array[Vector2i] = [
	Vector2i(6, 4),
	Vector2i(8, 4),
	Vector2i(1, 7),
	Vector2i(5, 10),
	Vector2i(2, 2)
]

@export var obstacle_count: int = 24
@export var boss_obstacle_count: int = 5

@onready var floor_layer: TileMapLayer = $FloorLayer
@onready var wall_layer: TileMapLayer = $WallLayer

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var is_boss_room: bool = false

var entrance_cell: Vector2i
var exit_cell: Vector2i


func _ready() -> void:
	rng.randomize()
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

	selected_terrain_set_id = terrain_set_ids.pick_random()

	if selected_terrain_set_id < 0 or selected_terrain_set_id >= floor_layer.tile_set.get_terrain_sets_count():
		push_error("RoomGenerator: Invalid terrain set ID: " + str(selected_terrain_set_id))
		return

	floor_layer.clear()
	wall_layer.clear()

	entrance_cell = Vector2i(0, room_height / 2)
	exit_cell = Vector2i(room_width - 1, room_height / 2)

	generate_floor()
	generate_boundaries(atlas)
	generate_obstacles(is_boss, atlas)


# --------------------------------------------------
# FLOOR AUTOTILING
# --------------------------------------------------

func generate_floor() -> void:
	var floor_cells: Array[Vector2i] = []
	var cracked_cells: Array[Vector2i] = []
	var wall_cells: Array[Vector2i] = []

	for y in range(room_height):
		for x in range(room_width):
			var cell = Vector2i(x, y)

			floor_cells.append(cell)

			if rng.randf() < 0.001:
				cracked_cells.append(cell)
				
			if rng.randf() < 0.001:
				wall_cells.append(cell)

	match tile_source_id:
		1:
			generate_source_1_floor(floor_cells, wall_cells, cracked_cells)

		2:
			generate_source_2_floor(floor_cells, wall_cells, cracked_cells)

		3:
			generate_source_3_floor(floor_cells, wall_cells, cracked_cells)

		_:
			push_error("RoomGenerator: Unsupported atlas source ID.")
	

	for cell in floor_layer.get_used_cells():
		var tile_data = floor_layer.get_cell_tile_data(cell)

		if tile_data == null:
			continue

		for physics_layer in range(floor_layer.tile_set.get_physics_layers_count()):
			if tile_data.get_collision_polygons_count(physics_layer) > 0:
				print(
					"Floor collision | Cell: ", cell,
					" | Source ID: ", floor_layer.get_cell_source_id(cell),
					" | Atlas coordinates: ", floor_layer.get_cell_atlas_coords(cell),
					" | Physics layer: ", physics_layer
				)

func generate_source_1_floor(
	floor_cells: Array[Vector2i],
	wall_cells: Array[Vector2i],
	cracked_cells: Array[Vector2i]
) -> void:
	floor_layer.set_cells_terrain_connect(floor_cells, 0, 0)
	floor_layer.set_cells_terrain_connect(wall_cells, 0, 1)
	floor_layer.set_cells_terrain_connect(cracked_cells, 0, 2)


func generate_source_2_floor(
	floor_cells: Array[Vector2i],
	wall_cells: Array[Vector2i],
	cracked_cells: Array[Vector2i]
) -> void:
	floor_layer.set_cells_terrain_connect(floor_cells, 0, 3)
	floor_layer.set_cells_terrain_connect(wall_cells, 0, 4)
	floor_layer.set_cells_terrain_connect(cracked_cells, 0, 5)


func generate_source_3_floor(
	floor_cells: Array[Vector2i],
	wall_cells: Array[Vector2i],
	cracked_cells: Array[Vector2i]
) -> void:
	floor_layer.set_cells_terrain_connect(floor_cells, 0, 6)
	floor_layer.set_cells_terrain_connect(wall_cells, 0, 7)
	floor_layer.set_cells_terrain_connect(cracked_cells, 0, 8)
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
			var obstacle_coords = obstacle_atlas_coords.pick_random()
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

	place_vertical_wall_segment(
		0, 0, midpoint,
		left_wall_tiles, left_wall_alternatives, atlas
	)

	place_vertical_wall_segment(
		0, midpoint + 4, room_height - midpoint - 4,
		left_wall_tiles, left_wall_alternatives, atlas
	)

	place_vertical_wall_segment(
		room_width, 0, midpoint,
		right_wall_tiles, right_wall_alternatives, atlas
	)

	place_vertical_wall_segment(
		room_width, midpoint + 4, room_height - midpoint - 4,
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
		tiles, room_width, true, false, atlas
	)

	if sequence.is_empty():
		return

	var x = 0

	for index in sequence:
		var coords = tiles[index]
		var size = get_wall_tile_size(coords, false, atlas)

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
	var sequence = build_tile_sequence(
		tiles, segment_length, false, true, atlas
	)

	if sequence.is_empty():
		return

	var y = start_y

	for index in sequence:
		var coords = tiles[index]
		var alternative = alternatives[index]
		var size = get_wall_tile_size(coords, true, atlas)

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
	rotated: bool,
	atlas: TileSetAtlasSource
) -> Array[int]:
	var can_fill: Array[bool] = []
	can_fill.resize(total_length + 1)
	can_fill[0] = true

	for length in range(1, total_length + 1):
		for coords in tiles:
			if not atlas.has_tile(coords):
				continue

			var size = get_wall_tile_size(coords, rotated, atlas)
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
			var size = get_wall_tile_size(tiles[i], rotated, atlas)
			var tile_length = size.x if horizontal else size.y

			if tile_length <= remaining and can_fill[remaining - tile_length]:
				candidates.append(i)

		if candidates.is_empty():
			push_error("RoomGenerator: Could not construct wall tile sequence.")
			return []

		var selected = candidates.pick_random()
		sequence.append(selected)

		var selected_size = get_wall_tile_size(
			tiles[selected],
			rotated,
			atlas
		)

		remaining -= selected_size.x if horizontal else selected_size.y

	return sequence


func get_wall_tile_size(
	coords: Vector2i,
	rotated: bool,
	atlas: TileSetAtlasSource
) -> Vector2i:
	var size = atlas.get_tile_size_in_atlas(coords)

	if rotated:
		return Vector2i(size.y, size.x)

	return size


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
		start_y <= midpoint + 2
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
	wall_layer.set_cell(
		cell,
		tile_source_id,
		atlas_coords,
		alternative_id
	)
