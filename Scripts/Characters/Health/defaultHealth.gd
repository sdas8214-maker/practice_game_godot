extends RefCounted
class_name DefaultHealth

var character: Character

func _init(owner: Character) -> void:
	character = owner

func take_damage(amount: float) -> void:
	var current = character.stats.get_stat("current_health")
	character.stats.set_stat("current_health", maxf(current - amount, 0.0))

	if character.stats.get_stat("current_health") == 0.0:
		die()

func heal(amount: float) -> void:
	var current = character.stats.get_stat("current_health")
	var maximum = character.stats.get_stat("max_health")

	character.stats.set_stat("current_health", minf(current + amount, maximum))

func die() -> void:
	character.queue_free()
