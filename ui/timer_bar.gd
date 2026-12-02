@tool
class_name TimerBar
extends Node2D
## Full-width bar along the top edge (web `drawTimer`): time left or run progress.

const BAR := Rect2(24, 10, 1232, 14)

@export_range(0.0, 1.0) var fraction := 1.0:
	set(value):
		fraction = value
		queue_redraw()
## Fixed fill colour. Transparent means "teal, turning berry when under 32 %".
@export var fill := Color(0, 0, 0, 0):
	set(value):
		fill = value
		queue_redraw()


func _draw() -> void:
	Gfx.round_rect(self, BAR, 7, Color(Palette.INK, 0.22))
	var col := fill if fill.a > 0.0 else (Palette.TEAL if fraction > 0.32 else Palette.BERRY)
	var w := maxf(BAR.size.y, BAR.size.x * clampf(fraction, 0.0, 1.0))
	Gfx.round_rect(self, Rect2(BAR.position, Vector2(w, BAR.size.y)), 7, col)
