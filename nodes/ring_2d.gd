@tool
class_name Ring2D
extends Node2D
## Circle outline centred on the node origin; optionally dashed like canvas `setLineDash`.

@export var radius := 30.0:
	set(value):
		radius = value
		queue_redraw()
@export var width := 4.0:
	set(value):
		width = value
		queue_redraw()
@export var color := Color.WHITE:
	set(value):
		color = value
		queue_redraw()
## Dash and gap lengths along the circumference; (0, 0) draws a solid ring.
@export var dash := Vector2.ZERO:
	set(value):
		dash = value
		queue_redraw()


func _draw() -> void:
	if dash.x <= 0.0:
		Gfx.ring(self, Vector2.ZERO, radius, color, width)
		return
	var length := TAU * radius
	var start := 0.0
	while start < length:
		var end := minf(start + dash.x, length)
		draw_arc(Vector2.ZERO, radius, start / radius, end / radius, 8, color, width, true)
		start += dash.x + dash.y
