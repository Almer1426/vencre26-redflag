@tool
class_name RuleCard
extends Node2D
## Safety-rule card that springs up from the bottom after a result (web `drawRule`).

const CHECK := [Vector2(-11, 0), Vector2(-4, 8), Vector2(10, -8)]

@export var message := "":
	set(value):
		message = value
		queue_redraw()
@export var ok := true:
	set(value):
		ok = value
		queue_redraw()
## Entrance progress 0..1.
@export_range(0.0, 1.0) var progress := 1.0:
	set(value):
		progress = value
		queue_redraw()


func _draw() -> void:
	if progress <= 0.0:
		return
	var w := Fonts.width(message, 28, 500) + 116.0
	var x := 640.0 - w / 2.0
	var y := lerpf(780.0, 616.0, Ez.ease_back(clampf(progress, 0.0, 1.0), 1.3))
	Gfx.round_rect(self, Rect2(x + 4, y + 8, w, 68), 34, Color(Palette.INK, 0.2))
	Gfx.round_rect(self, Rect2(x, y, w, 68), 34, Palette.CREAM)
	var badge := Vector2(x + 40, y + 34)
	Gfx.circle(self, badge, 22, Palette.TEAL if ok else Palette.BERRY)
	if ok:
		var points := PackedVector2Array()
		for p in CHECK:
			points.append(badge + p)
		Gfx.round_polyline(self, points, Palette.CREAM, 5.5)
	else:
		Gfx.round_polyline(self, PackedVector2Array([badge + Vector2(-9, -9), badge + Vector2(9, 9)]), Palette.CREAM, 5.5)
		Gfx.round_polyline(self, PackedVector2Array([badge + Vector2(9, -9), badge + Vector2(-9, 9)]), Palette.CREAM, 5.5)
	Gfx.text(self, message, Vector2(x + 76, y + 44), 28, Palette.INK, HORIZONTAL_ALIGNMENT_LEFT, 500)
