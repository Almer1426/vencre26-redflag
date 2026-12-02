@tool
class_name Band
extends Node2D
## Mini-game title pill that slides in from the left and out again (web `drawBand`).
## Place the node at (0, 40); `show_time()` moves it horizontally.

@export var number := 1:
	set(value):
		number = value
		queue_redraw()
@export var label := "":
	set(value):
		label = value
		queue_redraw()
@export var accent := Palette.MANGO:
	set(value):
		accent = value
		queue_redraw()


## `lt` is seconds since the mini-game screen opened.
func show_time(lt: float) -> void:
	visible = lt <= 2.25
	var x := 44.0
	if lt < 0.38:
		x = lerpf(-720.0, 44.0, Ez.ease_back(lt / 0.38, 1.4))
	elif lt > 1.9:
		x = lerpf(44.0, -720.0, Ez.ease_in((lt - 1.9) / 0.35))
	position.x = x


func _draw() -> void:
	var w := 104.0 + Fonts.width(label, 34) + 40.0
	Gfx.round_rect(self, Rect2(4, 8, w, 80), 40, Color(Palette.INK, 0.18))
	Gfx.round_rect(self, Rect2(0, 0, w, 80), 40, Palette.CREAM)
	Gfx.circle(self, Vector2(40, 40), 28, accent)
	Gfx.text(self, str(number), Vector2(40, 52), 32, Palette.CREAM)
	Gfx.text(self, label, Vector2(84, 52), 34, Palette.INK, HORIZONTAL_ALIGNMENT_LEFT)
