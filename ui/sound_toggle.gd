@tool
class_name SoundToggle
extends Node2D
## Round speaker button (web `soundToggle`); redraws when the mute state changes.

const SPEAKER := [Vector2(-12, -6), Vector2(-5, -6), Vector2(4, -14), Vector2(4, 14), Vector2(-5, 6), Vector2(-12, 6)]
const HIT_RADIUS := 36.0

## Dark variant for the game-over screen.
@export var dark := false:
	set(value):
		dark = value
		queue_redraw()

var _shown_muted := false


## `point` is in screen (stage) coordinates, like every touch a screen receives.
func is_hit(point: Vector2) -> bool:
	return point.distance_to(Screen.position_on_screen(self)) < HIT_RADIUS


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if Sound.muted != _shown_muted:
		queue_redraw()


func _draw() -> void:
	var muted := false if Engine.is_editor_hint() else Sound.muted
	_shown_muted = muted
	Gfx.circle(self, Vector2(2, 4), 30, Color(Palette.INK, 0.18))
	Gfx.circle(self, Vector2.ZERO, 30, Color("#2B3442") if dark else Palette.CREAM)
	var c := Palette.CREAM if dark else Palette.INK
	var o := Vector2(-4, 0)
	var speaker := PackedVector2Array()
	for p in SPEAKER:
		speaker.append(o + p)
	draw_colored_polygon(speaker, c)
	draw_polyline(speaker + PackedVector2Array([speaker[0]]), c, 1.0, true)
	if muted:
		Gfx.round_polyline(self, PackedVector2Array([o + Vector2(10, -8), o + Vector2(22, 8)]), c, 3.5)
		Gfx.round_polyline(self, PackedVector2Array([o + Vector2(22, -8), o + Vector2(10, 8)]), c, 3.5)
	else:
		for r in [9.0, 16.0]:
			Gfx.round_polyline(self, _arc_points(o + Vector2(6, 0), r, -0.9, 0.9), c, 3.5)


func _arc_points(center: Vector2, radius: float, from: float, to: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 13:
		points.append(center + Vector2.from_angle(lerpf(from, to, i / 12.0)) * radius)
	return points
