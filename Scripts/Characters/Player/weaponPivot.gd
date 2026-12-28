extends Node2D
class_name WeaponPivot

var equipped_weapon: Weapon

func open_combo_window() -> void:
	if equipped_weapon != null:
		equipped_weapon.open_combo_window()

func close_combo_window() -> void:
	if equipped_weapon != null:
		equipped_weapon.close_combo_window()
