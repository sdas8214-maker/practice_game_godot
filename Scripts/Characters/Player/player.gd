extends Character

const DEFAULT_WEAPON = preload("res://Scenes/Weapons/sword.tscn")
const DASH_WINDUP := 0.4
const DASH_RECOVERY := 0.25
# Light levels at each sprite frame, plus the level at the end of the clip.
const WINDUP_LIGHT := [0.0, 0.02, 0.08, 0.26, 0.72, 0.9, 1.0, 1.0, 0.85, 0.85]
const RECOVERY_LIGHT := [0.85, 1.0, 1.0, 0.93, 0.74, 0.38, 0.16, 0.06, 0.0, 0.0, 0.0, 0.0]

var is_dashing := false
var dash_trail := Line2D.new()
var swing_trail: Line2D
var swing_samples: Array[float] = []
var effect_light := ColorRect.new()
var ground_shadow := Polygon2D.new()

func _ready() -> void:
	super._ready()
	stats = DefaultStats.new(self)
	movement = BipedMovement.new(self)
	combat = DefaultCombat.new(self)
	health = DefaultHealth.new(self)
	
	equip_weapon(DEFAULT_WEAPON)
	ground_shadow.polygon = PackedVector2Array([
		Vector2(-160, -64), Vector2(160, -64), Vector2(160, 64), Vector2(-160, 64)
	])
	ground_shadow.position = Vector2(0, 34)
	ground_shadow.z_index = -2
	ground_shadow.material = ShaderMaterial.new()
	ground_shadow.material.shader = preload("res://Scripts/Characters/Visuals/ground_shadow.gdshader")
	add_child(ground_shadow)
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

	swing_trail = dash_trail.duplicate() as Line2D
	swing_trail.width = 15.0
	swing_trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	swing_trail.z_index = z_index
	add_child(swing_trail)
	animation_player.mixer_applied.connect(_update_swing_effect)

	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(effect_light)
	effect_light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	effect_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect_light.material = ShaderMaterial.new()
	effect_light.material.shader = preload("res://Scripts/Characters/Visuals/dash_light.gdshader")
	effect_light.hide()

func _update_swing_effect() -> void:
	if is_dashing:
		return
	var t := animation_player.current_animation_position
	var intensity := 0.0
	match animation_player.current_animation:
		"sword_swing_1":
			intensity = smoothstep(0.07, 0.18, t) * (1.0 - smoothstep(0.24, 0.38, t))
		"sword_swing_2":
			var progress := t / animation_player.current_animation_length
			intensity = smoothstep(0.28, 0.53, progress) * (1.0 - smoothstep(0.66, 0.87, progress))
			intensity = maxf(intensity, 0.5 * smoothstep(0.72, 0.83, progress) * (1.0 - smoothstep(0.9, 1.0, progress)))
		"idle", "walk":
			# The first swing blends back to the resting pivot after the combo window.
			intensity = 0.65 * smoothstep(0.0, 20.0, weapon_pivot.position.length())

	if intensity <= 0.0:
		swing_trail.clear_points()
		swing_samples.clear()
		_clear_effect_light()
		return

	var point := weapon_pivot.global_position
	var last := swing_trail.get_point_count() - 1
	if last >= 0 and point.distance_to(swing_trail.get_point_position(last)) > 95.0:
		# Avoid drawing across the player when turning mid-swing.
		swing_trail.clear_points()
		swing_samples.clear()
	swing_samples.append(t)
	swing_trail.add_point(point)
	while swing_samples[0] < t - 0.12:
		swing_samples.pop_front()
		swing_trail.remove_point(0)
	swing_trail.modulate.a = intensity
	_set_effect_light(weapon_pivot.get_global_transform_with_canvas().origin, intensity * 0.75)

func _update_dash_light() -> void:
	var intensity := 0.85
	if animated_sprite_2d.animation != &"dash":
		var levels := WINDUP_LIGHT if animated_sprite_2d.animation == &"dash_start" else RECOVERY_LIGHT
		var index := mini(animated_sprite_2d.frame, levels.size() - 2)
		intensity = lerpf(levels[index], levels[index + 1], animated_sprite_2d.frame_progress)
	var center := animated_sprite_2d.get_global_transform_with_canvas() * Vector2(0, -22)
	_set_effect_light(center, intensity)

func _set_effect_light(center: Vector2, intensity: float) -> void:
	var viewport_size := get_viewport_rect().size
	var feet := ground_shadow.get_global_transform_with_canvas()
	var offset := Vector2.ZERO
	if not is_dashing:
		var source := feet.affine_inverse() * center
		# A low, outstretched umbrella casts a longer shadow than a raised one.
		var height := maxf(30.0, -source.y)
		offset = Vector2(-source.x * 55.0 / height, 12.0).limit_length(64.0) * intensity
	for surface in [ground_shadow, effect_light]:
		surface.material.set_shader_parameter("cast_offset", offset)
		surface.material.set_shader_parameter("orb_light", intensity if is_dashing else 0.0)
	effect_light.material.set_shader_parameter("feet_uv", feet.origin / viewport_size)
	effect_light.material.set_shader_parameter("local_per_uv", viewport_size / feet.get_scale())
	effect_light.material.set_shader_parameter("center", center / viewport_size)
	effect_light.modulate.a = intensity
	effect_light.visible = intensity > 0.0

func _clear_effect_light() -> void:
	effect_light.hide()
	ground_shadow.material.set_shader_parameter("cast_offset", Vector2.ZERO)
	ground_shadow.material.set_shader_parameter("orb_light", 0.0)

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
		var desired_animation: StringName = &"idle" if direction == Vector2.ZERO else &"walk"
		# Let the body move while the umbrella holds its follow-up pose.
		var body_changed := animated_sprite_2d.animation != desired_animation
		if body_changed:
			animated_sprite_2d.play(desired_animation)
		if not equipped_weapon.holding_combo_pose() and (body_changed or animation_player.assigned_animation != desired_animation):
			animation_player.play(desired_animation)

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
	swing_trail.clear_points()
	swing_samples.clear()
	_clear_effect_light()
	equipped_weapon.combo_grace = null
	velocity = Vector2.ZERO
	animation_player.stop()
	weapon_holder.hide()
	await _play_dash_phase(&"dash_start", DASH_WINDUP)

	animated_sprite_2d.play("dash")
	_sample_trail()
	await movement.dash(direction)

	await _play_dash_phase(&"dash_recovery", DASH_RECOVERY)
	_clear_effect_light()
	weapon_holder.show()
	is_dashing = false
