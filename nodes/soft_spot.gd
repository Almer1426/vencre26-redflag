@tool
class_name SoftSpot
extends Node2D
## Radial glow that fades linearly from `color` at the centre to transparent at `radius`
## (web `softSpot`). Scale the node vertically for the web's elliptical spots.

const SEGMENTS := 72

@export var radius := 300.0:
	set(value):
		radius = value
		queue_redraw()
## Centre colour; its alpha is the glow strength.
@export var color := Color(1, 1, 1, 0.7):
	set(value):
		color = value
		queue_redraw()


func _draw() -> void:
	var points := PackedVector2Array([Vector2.ZERO])
	var colors := PackedColorArray([color])
	var indices := PackedInt32Array()
	var edge := Color(color, 0.0)
	for i in SEGMENTS:
		points.append(Vector2.from_angle(TAU * i / SEGMENTS) * radius)
		colors.append(edge)
		indices.append_array([0, i + 1, (i + 1) % SEGMENTS + 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors)
