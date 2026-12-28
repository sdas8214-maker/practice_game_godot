extends DefaultMovement
class_name BipedMovement

var is_rolling: bool = false
var roll_speed: float = 600.0
var roll_duration: float = 0.3
var roll_cooldown: float = 0.8

var roll_timer: float = 0.0
var cooldown_timer: float = 0.0
var roll_direction: Vector2 = Vector2.ZERO

func move(direction: Vector2) -> void:
	if is_rolling:
		character.velocity = roll_direction * roll_speed
	else:
		character.velocity = direction.normalized() * character.stats.get_stat("speed")

func roll(direction: Vector2) -> bool:
	if is_rolling or cooldown_timer > 0.0:
		return false

	if direction == Vector2.ZERO:
		return false

	is_rolling = true
	roll_direction = direction.normalized()
	roll_timer = roll_duration
	cooldown_timer = roll_cooldown
	
	return true

func update(delta: float) -> void:
	if is_rolling:
		roll_timer -= delta
		if roll_timer <= 0.0:
			is_rolling = false

	if cooldown_timer > 0.0:
		cooldown_timer -= delta
