extends CharacterBody2D
class_name Character

var visuals: DefaultVisuals
var movement: DefaultMovement
var combat: DefaultCombat
var health: DefaultHealth
var stats: DefaultStats
var equipped_weapon: Weapon

@onready var animation_player: AnimationPlayer = $Visuals/AnimationPlayer
@onready var animated_sprite_2d: AnimatedSprite2D = $Visuals/AnimatedSprite2D
@onready var weapon_holder: Node2D = $Visuals/WeaponHolder
@onready var weapon_pivot: WeaponPivot = $Visuals/WeaponHolder/WeaponPivot

func equip_weapon(weapon_scene: PackedScene) -> void:
	if equipped_weapon != null:
		equipped_weapon.queue_free()

	equipped_weapon = weapon_scene.instantiate()
	weapon_pivot.add_child(equipped_weapon)
	weapon_pivot.equipped_weapon = equipped_weapon
	equipped_weapon.setup(animation_player, animated_sprite_2d)

func _ready() -> void:
	visuals = DefaultVisuals.new(animation_player,animated_sprite_2d)

func _physics_process(delta: float) -> void:
	move_and_slide()

func action(component: String, action_name: String, args: Array = []) -> Variant:
	var target = get(component)
	
	if target != null and target.has_method(action_name):
		return target.callv(action_name, args)
	else:
		push_warning("Action not found: " + action_name)
		return null

func async_action(component: String, action_name: String, args: Array = []) -> Variant:
	var target = get(component)

	if target != null and target.has_method(action_name):
		return await target.callv(action_name, args)

	push_warning("Action not found: " + action_name)
	return null
			


	
	
