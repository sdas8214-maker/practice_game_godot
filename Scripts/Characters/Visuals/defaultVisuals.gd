extends RefCounted
class_name DefaultVisuals

var animation_player: AnimationPlayer
var animated_sprite_2d: AnimatedSprite2D

func _init(player: AnimationPlayer, sprite: AnimatedSprite2D) -> void:
	animation_player = player
	animated_sprite_2d = sprite
	animated_sprite_2d.animation_looped.connect(_on_animation_looped)
	
func _on_animation_looped() -> void:
	if animated_sprite_2d.animation == "idle":
		animated_sprite_2d.frame = 1
	
func play_animation(animation_name: String) -> float:
	animation_player.play(animation_name)
	animated_sprite_2d.play(animation_name)
	return animation_player.current_animation_length

func scale_sprite(sprite: Sprite2D, target_size: Vector2) -> void:
	var texture_size = sprite.texture.get_size()
	var scale_factor = minf(
		target_size.x / texture_size.x,
		target_size.y / texture_size.y
	)
	sprite.scale = Vector2.ONE * scale_factor
