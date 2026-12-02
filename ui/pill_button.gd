@tool
class_name PillButton
extends Node2D
## Pill-shaped button centred on the node origin (web `button()`). Hit-testing is done by
## the owning screen, matching the web build's tap areas.

@export var label := "MAIN":
	set(value):
		label = value
		queue_redraw()
@export var size := Vector2(320, 96):
	set(value):
		size = value
		queue_redraw()
@export var fill := Palette.BUTTER:
	set(value):
		fill = value
		queue_redraw()
@export var text_color := Palette.INK:
	set(value):
		text_color = value
		queue_redraw()


## `point` is in screen (stage) coordinates, like every touch a screen receives.
func contains(point: Vector2) -> bool:
	var local := point - Screen.position_on_screen(self)
	return absf(local.x) < size.x / 2.0 and absf(local.y) < size.y / 2.0


func _draw() -> void:
	var top_left := -size / 2.0
	Gfx.round_rect(self, Rect2(top_left + Vector2(4, 8), size), size.y / 2.0, Color(Palette.INK, 0.22))
	Gfx.round_rect(self, Rect2(top_left, size), size.y / 2.0, fill)
	Gfx.text(self, label, Vector2(0, size.y * 0.17), int(round(size.y * 0.42)), text_color)
