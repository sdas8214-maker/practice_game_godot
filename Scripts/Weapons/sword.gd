extends Weapon
class_name Sword

func _ready() -> void:
	super._ready()

	damage = 25.0

	attack_animations = [
		"sword_swing_1",
		"sword_swing_2"
	]

	special_attack_animations = [
		"sword_swing_3"
	]

	attack_damage_multipliers = [
		1.0,
		1.5
	]

	special_attack_damage_multipliers = [
		2.0
	]

	attack_hit_intervals = {
		"sword_swing_1": 0.0,
		"sword_swing_2": 0.5,
		"sword_swing_3": 0.3
	}
