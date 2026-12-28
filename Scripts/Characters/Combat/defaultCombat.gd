extends RefCounted
class_name DefaultCombat

var character: Character
var is_attacking: bool = false

func _init(owner: Character) -> void:
	character = owner

func attack() -> void:
	await perform_attack(false)

func special_attack() -> void:
	await perform_attack(true)

func perform_attack(special: bool) -> void:
	if character.equipped_weapon == null:
		return

	if is_attacking:
		await character.equipped_weapon.attack(special)
		return

	is_attacking = true
	await character.equipped_weapon.attack(special)
	is_attacking = false
