extends RefCounted
class_name DefaultStats

var character: Character

var base_stats = {
	"speed": 300.0,
	"jump_velocity": -400.0,
	"attack_damage": 25.0,
	"defense": 0.0,
	"max_health": 100.0,
	"current_health": 100.0
}

var modifiers = {}

func _init(owner: Character) -> void:
	character = owner

func get_stat(stat_name: String) -> float:
	var value: float = base_stats.get(stat_name, 0.0)

	for modifier in modifiers.get(stat_name, []):
		value += modifier

	return value
	
func set_stat(stat_name: String, value: float) -> void:
	base_stats[stat_name] = value

func add_modifier(stat_name: String, amount: float) -> void:
	if not modifiers.has(stat_name):
		modifiers[stat_name] = []

	modifiers[stat_name].append(amount)

func remove_modifier(stat_name: String, amount: float) -> void:
	if modifiers.has(stat_name):
		modifiers[stat_name].erase(amount)
