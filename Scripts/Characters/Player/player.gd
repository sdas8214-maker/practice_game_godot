extends Character

const DEFAULT_WEAPON = preload("res://Scenes/Weapons/sword.tscn")
func _ready() -> void:
	super._ready()
	
	stats = DefaultStats.new(self)
	movement = BipedMovement.new(self)
	combat = DefaultCombat.new(self)
	health = DefaultHealth.new(self)
	
	equip_weapon(DEFAULT_WEAPON)
	
func _process(delta: float) -> void:
	var direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if direction.x < 0:
		visuals.animated_sprite_2d.flip_h = true
		weapon_holder.scale.x = -1
	elif direction.x > 0:
		visuals.animated_sprite_2d.flip_h = false
		weapon_holder.scale.x = 1

	action("movement", "update", [delta])
	action("movement", "move", [direction])
	
	if not movement.is_rolling and not combat.is_attacking:
		var desired_animation = "idle" if direction == Vector2.ZERO else "walk"

		if visuals.animated_sprite_2d.animation != desired_animation:
			visuals.play_animation(desired_animation)
		
	if Input.is_action_just_pressed("ui_accept"):
		if action("movement", "roll", [direction]):
			visuals.play_animation("roll")

	if Input.is_action_just_pressed("attack"):
		async_action("combat", "attack")

	if Input.is_action_just_pressed("special_attack"):
		async_action("combat", "special_attack")
