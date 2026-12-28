extends Weapon
class_name Axe

func _ready() -> void:
	super._ready()
	damage = 40

func get_attack_animation() -> String:
	return "axe_swing"
