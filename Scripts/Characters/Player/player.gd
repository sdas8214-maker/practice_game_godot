extends Character

const DEFAULT_WEAPON = preload("res://Scenes/Weapons/sword.tscn")
const DASH_WINDUP := 0.4
const DASH_RECOVERY := 0.25
# Light levels at each sprite frame, plus the level at the end of the clip.
const WINDUP_LIGHT := [0.0, 0.02, 0.08, 0.26, 0.72, 0.9, 1.0, 1.0, 0.85, 0.85]
const RECOVERY_LIGHT := [0.85, 1.0, 1.0, 0.93, 0.74, 0.38, 0.16, 0.06, 0.0, 0.0, 0.0, 0.0]

var is_dashing := false
var dash_trail := Line2D.new()
var dash_light := ColorRect.new()

func _ready() -> void:
	super._ready()
	stats = DefaultStats.new(self)
	movement = BipedMovement.new(self)
	combat = DefaultCombat.new(self)
	health = DefaultHealth.new(self)
	
	equip_weapon(DEFAULT_WEAPON)
	dash_trail.top_level = true
	# Top-level points use world coordinates. Draw above the dungeon floor.
	dash_trail.z_as_relative = false
	dash_trail.z_index = 1
	dash_trail.width = 24.0
	dash_trail.width_curve = Curve.new()
	dash_trail.width_curve.add_point(Vector2.ZERO)
	dash_trail.width_curve.add_point(Vector2.ONE)
	dash_trail.gradient = Gradient.new()
	dash_trail.gradient.colors = PackedColorArray([Color("00bca000"), Color.WHITE])
	dash_trail.gradient.add_point(0.8, Color("78fff0"))
	add_child(dash_trail)

	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(dash_light)
	dash_light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dash_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dash_light.material = ShaderMaterial.new()
	dash_light.material.shader = preload("res://Scripts/Characters/Visuals/dash_light.gdshader")
	dash_light.hide()

func _update_dash_light() -> void:
	var intensity := 0.85
	if animated_sprite_2d.animation != &"dash":
		var levels := WINDUP_LIGHT if animated_sprite_2d.animation == &"dash_start" else RECOVERY_LIGHT
		var index := mini(animated_sprite_2d.frame, levels.size() - 2)
		intensity = lerpf(levels[index], levels[index + 1], animated_sprite_2d.frame_progress)
	var center := animated_sprite_2d.get_global_transform_with_canvas() * Vector2(0, -22)
	dash_light.material.set_shader_parameter("center", center / get_viewport_rect().size)
	dash_light.modulate.a = intensity
	dash_light.visible = intensity > 0.0

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if animated_sprite_2d.animation == &"dash":
		_sample_trail()
	if dash_trail.get_point_count() > 0 and (
		animated_sprite_2d.animation != &"dash" or dash_trail.get_point_count() > 7
	):
		dash_trail.remove_point(0)

func _sample_trail() -> void:
	# The orb sits slightly above and left of the sprite frame center.
	var center := Vector2(4 if animated_sprite_2d.flip_h else -4, -22)
	dash_trail.add_point(animated_sprite_2d.to_global(center))
	
func _process(delta: float) -> void:
	movement.update(delta)
	if is_dashing:
		_update_dash_light()
		return

	var direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if direction.x < 0:
		visuals.animated_sprite_2d.flip_h = true
		weapon_holder.scale.x = -1
	elif direction.x > 0:
		visuals.animated_sprite_2d.flip_h = false
		weapon_holder.scale.x = 1

	if not combat.is_attacking and Input.is_action_just_pressed("ui_accept") and movement.cooldown_timer <= 0.0:
		if direction == Vector2.ZERO:
			direction = Vector2.LEFT if animated_sprite_2d.flip_h else Vector2.RIGHT
		_dash(direction)
		return

	movement.move(direction)
	if not combat.is_attacking:
		var desired_animation = "idle" if direction == Vector2.ZERO else "walk"
		if animated_sprite_2d.animation != desired_animation:
			visuals.play_animation(desired_animation)

	if Input.is_action_just_pressed("attack"):
		async_action("combat", "attack")

	if Input.is_action_just_pressed("special_attack"):
		async_action("combat", "special_attack")

func _play_dash_phase(clip: StringName, seconds: float) -> void:
	var frames := animated_sprite_2d.sprite_frames
	var duration := 0.0
	for index in frames.get_frame_count(clip):
		duration += frames.get_frame_duration(clip, index)
	duration /= frames.get_animation_speed(clip)
	animated_sprite_2d.play(clip, duration / seconds)
	await animated_sprite_2d.animation_finished

func _dash(direction: Vector2) -> void:
	is_dashing = true
	velocity = Vector2.ZERO
	animation_player.stop()
	weapon_holder.hide()
	await _play_dash_phase(&"dash_start", DASH_WINDUP)

	animated_sprite_2d.play("dash")
	_sample_trail()
	await movement.dash(direction)

	await _play_dash_phase(&"dash_recovery", DASH_RECOVERY)
	dash_light.hide()
	weapon_holder.show()
	is_dashing = false
