@tool
class_name Vignette
extends Node2D
## Screen-edge darkening of the web `vignette()`: clear inside radius 300 around the
## screen centre, ramping to black at radius 780.

const CENTER := Vector2(640, 360)
const INNER := 300.0
const OUTER := 780.0
const SEGMENTS := 72

@export_range(0.0, 1.0) var strength := 0.8:
	set(value):
		strength = value
		queue_redraw()


func _draw() -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var clear := Color(0, 0, 0, 0)
	var dark := Color(0, 0, 0, strength)
	for i in SEGMENTS:
		var dir := Vector2.from_angle(TAU * i / SEGMENTS)
		points.append(CENTER + dir * INNER)
		points.append(CENTER + dir * OUTER)
		colors.append(clear)
		colors.append(dark)
		var a := i * 2
		var b := ((i + 1) % SEGMENTS) * 2
		indices.append_array([a, a + 1, b + 1, a, b + 1, b])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors)
