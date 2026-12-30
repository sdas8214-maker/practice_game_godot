extends Node2D
class_name DungeonGenerator

const ROOMS_PER_THEME := 6
const THEME_NAMES := {1: "Blue Stone", 2: "Volcanic", 3: "Sandstone"}

@export var room_scene: PackedScene = preload("res://Scenes/Environments/Dungeon/room.tscn")
@export var player_scene: PackedScene = preload("res://Scenes/Characters/Player/player.tscn")
@export var room_width: int = 72
@export var room_height: int = 40
@export var tile_size: int = 16
@export var atlas_source_ids: Array[int] = [1, 2, 3]

var run_seed := randi()
var rooms: Dictionary[int, RoomGenerator] = {}
var current_index := -1
var player: CharacterBody2D
var room_label := Label.new()


func _ready() -> void:
	if atlas_source_ids.is_empty():
		push_error("DungeonGenerator needs at least one theme.")
		set_physics_process(false)
		return

	var hud := CanvasLayer.new()
	hud.layer = 2
	add_child(hud)
	hud.add_child(room_label)
	room_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	room_label.position.y = 12
	room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	room_label.add_theme_constant_override("outline_size", 5)
	room_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_enter_room(0)
	var character := player_scene.instantiate()
	add_child(character)
	player = character.get_node("Player")
	var floor_layer := rooms[0].floor_layer
	player.global_position = floor_layer.to_global(floor_layer.map_to_local(Vector2i(5, room_height / 2)))
	player.get_node("Camera2D").reset_smoothing()


func _physics_process(_delta: float) -> void:
	# The boundary walls only allow crossing at the shared doorway.
	var index := maxi(0, floori(to_local(player.global_position).x / (room_width * tile_size)))
	if index != current_index:
		_enter_room(index)


func _enter_room(index: int) -> void:
	current_index = index
	# Keep both neighboring doorways open for seamless movement and dashes.
	for key in rooms.keys():
		if absi(key - index) > 1:
			rooms[key].queue_free()
			rooms.erase(key)
	for neighbor in range(maxi(0, index - 1), index + 2):
		if not rooms.has(neighbor):
			_create_room(neighbor)

	var room := rooms[index]
	var title := "Boss Room" if room.is_boss_room else "Room %d / 5" % (index % ROOMS_PER_THEME + 1)
	room_label.text = "%s   ·   %s" % [THEME_NAMES.get(room.tile_source_id, "Dungeon"), title]


func _create_room(index: int) -> void:
	var room := room_scene.instantiate() as RoomGenerator
	room.room_width = room_width
	room.room_height = room_height
	room.tile_source_id = atlas_source_ids[(index / ROOMS_PER_THEME) % atlas_source_ids.size()]
	room.is_boss_room = index % ROOMS_PER_THEME == ROOMS_PER_THEME - 1
	room.close_entrance = index == 0
	# Recreate the same floor and obstacles when the player backtracks.
	room.rng.seed = hash([run_seed, index])
	room.position.x = index * room_width * tile_size
	rooms[index] = room
	add_child(room)
