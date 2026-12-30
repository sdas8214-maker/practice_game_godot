extends Node2D
class_name Weapon

@onready var attack_area: Area2D = $AttackArea

@export var damage: float
@export var attack_animations: Array[String]
@export var special_attack_animations: Array[String]
@export var attack_damage_multipliers: Array[float]
@export var special_attack_damage_multipliers: Array[float]
@export var attack_hit_intervals: Dictionary
@export var combo_return_animation: StringName

var current_attack_animations: Array[String]
var current_attack_type: bool = false
var attack_type_changed: bool = false

var is_attacking: bool = false
var combo_window_open: bool = false
var combo_queued: bool = false
var combo_index: int = 0
var return_start_y := 0.0
var next_combo_index := 0

var current_damage_multipliers: Array[float]



var hit_cooldowns: Dictionary = {}
var hit_targets: Array[Character] = []

var animation_player: AnimationPlayer
var animated_sprite_2d: AnimatedSprite2D

func _ready() -> void:
	attack_area.monitoring = false

func setup(weapon_pivot: AnimationPlayer, sprite: AnimatedSprite2D) -> void:
	animation_player = weapon_pivot
	animated_sprite_2d = sprite

func is_returning() -> bool:
	return not combo_return_animation.is_empty() and animation_player.current_animation == combo_return_animation

func can_resume_combo() -> bool:
	# The pivot descends from a negative local Y to zero.
	return is_returning() and get_parent().position.y <= return_start_y * 0.5

func attack(special: bool = false) -> void:
	if is_attacking:
		if special != current_attack_type:
			current_attack_type = special
			current_attack_animations = special_attack_animations if special else attack_animations
			current_damage_multipliers = special_attack_damage_multipliers if special else attack_damage_multipliers
			combo_index = 0
			attack_type_changed = true
			combo_queued = true
			return

		# Buffer a quick second tap even before the animation opens its window.
		if (combo_window_open or (not special and not combo_return_animation.is_empty())) and combo_index < current_attack_animations.size() - 1:
			combo_queued = true

		return

	current_attack_type = special
	current_attack_animations = special_attack_animations if special else attack_animations
	current_damage_multipliers = special_attack_damage_multipliers if special else attack_damage_multipliers
	var resume_combo := not special and can_resume_combo()
	combo_index = next_combo_index if resume_combo else 0

	if current_attack_animations.is_empty():
		return

	is_attacking = true

	while true:
		combo_window_open = false
		hit_targets.clear()

		var animation_name = current_attack_animations[combo_index]

		animation_player.play(animation_name, 0.08 if is_returning() else -1.0)
		animated_sprite_2d.play(animation_name)

		await animation_player.animation_finished

		if attack_type_changed:
			attack_type_changed = false
			combo_queued = false
			continue

		if combo_queued and combo_index < current_attack_animations.size() - 1:
			combo_index += 1
			combo_queued = false
		else:
			break

	if not current_attack_type and not combo_return_animation.is_empty() and combo_index + 1 < current_attack_animations.size():
		next_combo_index = combo_index + 1
		return_start_y = get_parent().position.y
		animation_player.play(combo_return_animation)
	combo_index = 0
	combo_queued = false
	combo_window_open = false
	attack_type_changed = false
	is_attacking = false

func process_damage() -> void:
	var current_damage = damage * current_damage_multipliers[combo_index]
	var animation_name = current_attack_animations[combo_index]
	var hit_interval: float = attack_hit_intervals.get(animation_name, 0.0)

	for target in attack_area.get_overlapping_bodies():
		if not target is Character:
			continue

		if hit_interval > 0.0:
			if hit_cooldowns.has(target):
				continue

			hit_cooldowns[target] = true
			get_tree().create_timer(hit_interval).timeout.connect(
				func(): hit_cooldowns.erase(target)
			)
		else:
			if target in hit_targets:
				continue

			hit_targets.append(target)

		target.health.take_damage(current_damage)

func open_combo_window() -> void:
	combo_window_open = true

func close_combo_window() -> void:
	combo_window_open = false
