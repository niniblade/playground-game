extends Node2D

## Player — animated pixel engineer
## Visual only; position is controlled by main.gd via tweens.

@onready var sprite: AnimatedSprite2D = $Sprite

func _ready() -> void:
	sprite.play("default")  # idle animation


func celebrate() -> void:
	var tw = create_tween()
	tw.tween_property(self, "scale", Vector2(1.3, 0.8), 0.1)
	tw.tween_property(self, "scale", Vector2(0.9, 1.2), 0.1)
	tw.tween_property(self, "scale", Vector2(1.0, 1.0), 0.1)


func hurt() -> void:
	var tw = create_tween()
	tw.tween_property(sprite, "modulate", Color.RED, 0.08)
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.08)
	tw.tween_property(sprite, "modulate", Color.RED, 0.08)
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.08)


func set_moving(is_moving: bool) -> void:
	if is_moving:
		sprite.play("run")
	else:
		sprite.play("default")


func face_left() -> void:
	sprite.flip_h = true


func face_right() -> void:
	sprite.flip_h = false
