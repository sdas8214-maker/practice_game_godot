extends DefaultMovement
class_name BipedMovement

var dash_speed := 1500.0
var dash_duration := 0.2
var dash_cooldown := 0.8
var cooldown_timer := 0.0

func move(direction: Vector2) -> void:
	character.velocity = direction.normalized() * character.stats.get_stat("speed")

func dash(direction: Vector2) -> void:
	cooldown_timer = dash_cooldown
	var ticks := maxi(1, roundi(dash_duration * Engine.physics_ticks_per_second))
	for tick in ticks:
		await character.get_tree().physics_frame
		character.velocity = direction.normalized() * dash_speed
	await character.get_tree().physics_frame
	character.velocity = Vector2.ZERO

func update(delta: float) -> void:
	cooldown_timer = maxf(0.0, cooldown_timer - delta)
