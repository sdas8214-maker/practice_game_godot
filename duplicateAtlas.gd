
@tool
extends EditorScript

const ORIGINAL_SOURCE_ID: int = 1
const NEW_SOURCE_ID: int = 3

const NEW_TEXTURE: Texture2D = preload(
	"res://Assets/Tilesets/sandstone.png"
)


func _run() -> void:
	var selected_nodes = EditorInterface.get_selection().get_selected_nodes()

	if selected_nodes.is_empty():
		push_error("Select a TileMapLayer first.")
		return

	var layer = selected_nodes[0] as TileMapLayer

	if layer == null or layer.tile_set == null:
		push_error("Selected node must be a TileMapLayer with a TileSet.")
		return

	var tile_set = layer.tile_set

	if not tile_set.has_source(ORIGINAL_SOURCE_ID):
		push_error("Original atlas source not found.")
		return

	if tile_set.has_source(NEW_SOURCE_ID):
		push_error("New atlas source ID already exists.")
		return

	var original = tile_set.get_source(
		ORIGINAL_SOURCE_ID
	) as TileSetAtlasSource

	if original == null:
		push_error("Original source is not an Atlas Source.")
		return

	var duplicate = original.duplicate(true) as TileSetAtlasSource

	if duplicate == null:
		push_error("Could not duplicate Atlas Source.")
		return

	duplicate.texture = NEW_TEXTURE

	tile_set.add_source(duplicate, NEW_SOURCE_ID)

	var error = ResourceSaver.save(
		tile_set,
		tile_set.resource_path
	)

	if error != OK:
		push_error("Could not save TileSet: " + str(error))
		return

	print("Atlas source duplicated successfully: ", NEW_SOURCE_ID)
