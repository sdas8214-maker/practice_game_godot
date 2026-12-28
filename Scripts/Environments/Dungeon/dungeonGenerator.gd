extends Node2D
class_name DungeonGenerator

@export var room_scene: PackedScene
@export var player_scene: PackedScene

@export var room_count: int = 1
@export var room_width: int = 72
@export var room_height: int = 40
@export var tile_size: int = 16

func _ready() -> void:
	generate_dungeon()


func generate_dungeon() -> void:
	var first_room: RoomGenerator

	for i in range(room_count):
		var room = room_scene.instantiate() as RoomGenerator

		room.room_width = room_width
		room.room_height = room_height
		room.is_boss_room = (i + 1) % 5 == 0

		room.position = Vector2(
			i * room_width * tile_size,
			0
		)

		add_child(room)

		if i == 0:
			first_room = room

	if first_room != null:
		spawn_player(first_room)


func spawn_player(room: RoomGenerator) -> void:
	if player_scene == null:
		push_error("DungeonGenerator: Player scene is not assigned.")
		return

	var player = player_scene.instantiate() as Node2D
	add_child(player)

	var spawn_cell = Vector2i(5, room_height / 2)

	player.global_position = room.floor_layer.to_global(
		room.floor_layer.map_to_local(spawn_cell)
	)
