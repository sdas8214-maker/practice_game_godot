extends Node2D
class_name DungeonGenerator

@export var room_scene: PackedScene = preload("res://Scenes/Environments/Dungeon/room.tscn")
@export var player_scene: PackedScene = preload("res://Scenes/Characters/Player/player.tscn")

@export var room_count: int = 1
@export var room_width: int = 72
@export var room_height: int = 40
@export var tile_size: int = 16

@export var atlas_source_ids: Array[int] = [1,2,3]

func _ready() -> void:
	generate_dungeon()


func generate_dungeon() -> void:
	print("Generating dungeon...")

	for i in range(room_count):
		var room = room_scene.instantiate()

		room.room_width = room_width
		room.room_height = room_height
		room.tile_source_id = atlas_source_ids.pick_random()
		room.is_boss_room = (i + 1) % 5 == 0

		print("Room ", i, " | Atlas source: ", room.tile_source_id)

		room.position = Vector2(
			i * room_width * tile_size,
			0
		)

		add_child(room)

		print("Dungeon generation complete.")
		
		if room != null:
			spawn_player(room)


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
