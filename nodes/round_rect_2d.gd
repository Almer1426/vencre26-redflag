@tool
class_name RoundRect2D
extends Node2D
## Rounded rectangle with its top-left corner at the node origin (web `fillRR`).
## Optional flat ink shadow offset by (4, 8), the card style used across the game.

@export var size := Vector2(100, 40):
	set(value):
		size = value
		queue_redraw()
@export var radius := 20.0:
	set(value):
		radius = value
		queue_redraw()
@export var color := Color.WHITE:
	set(value):
		color = value
		queue_redraw()
## Opacity of the ink shadow; 0 disables it.
@export_range(0.0, 1.0) var shadow_alpha := 0.0:
	set(value):
		shadow_alpha = value
		queue_redraw()
## When > 0, only a stroke of this width is drawn, centred on the outline.
@export var outline_width := 0.0:
	set(value):
		outline_width = value
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if outline_width > 0.0:
		Gfx.round_rect_outline(self, rect, radius, color, outline_width)
		return
	if shadow_alpha > 0.0:
		Gfx.round_rect(self, Rect2(Vector2(4, 8), size), radius, Color(Palette.INK, shadow_alpha))
	Gfx.round_rect(self, rect, radius, color)
