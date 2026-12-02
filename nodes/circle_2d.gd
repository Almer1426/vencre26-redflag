@tool
class_name Circle2D
extends Node2D
## Filled anti-aliased circle centred on the node origin.

@export var radius := 30.0:
	set(value):
		radius = value
		queue_redraw()
@export var color := Color.WHITE:
	set(value):
		color = value
		queue_redraw()


func _draw() -> void:
	Gfx.circle(self, Vector2.ZERO, radius, color)
