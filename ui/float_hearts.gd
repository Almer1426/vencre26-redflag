@tool
class_name FloatHearts
extends Node2D
## Three small hearts that float up and fade, staggered (web `floatHearts`).
## Place the node where the first heart starts.

@export var count := 3
## Seconds into the animation; hearts start rising at `delay`.
@export var time := 0.0:
	set(value):
		time = value
		queue_redraw()
@export var delay := 0.05:
	set(value):
		delay = value
		queue_redraw()


func _draw() -> void:
	for k in count:
		var hp := Ez.seg(time, delay + k * 0.12, delay + 0.95 + k * 0.12)
		if hp > 0.0 and hp < 1.0:
			Gfx.sprite(self, "heart_small", Vector2(k * 24, -110.0 * hp), 0.8, 1.0 - hp)
