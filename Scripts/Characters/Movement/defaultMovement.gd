extends RefCounted
class_name DefaultMovement

var character: Character

func _init(owner: Character) -> void:
	character = owner
