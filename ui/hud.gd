@tool
class_name Hud
extends Node2D
## Top-right card with the speed bolt, three hearts and the score (web `drawHud`).
## Its width follows the score digits, so it is laid out in code.

const HEART_STEP := 46.0
const RIGHT := 1236.0
const TOP := 40.0
const HEIGHT := 80.0
const HEART_SCALE := 0.82 / 1.6

@export var score := 0:
	set(value):
		score = value
		queue_redraw()
@export_range(0, 3) var lives := 3:
	set(value):
		lives = value
		queue_redraw()
## Shows the bolt once the run has sped up.
@export var fast := false:
	set(value):
		fast = value
		queue_redraw()

## Heart that pulses while a mini-game is being lost (-1 = none) and the pulse clock.
var danger_index := -1
var danger_time := 0.0


func set_state(new_score: int, new_lives: int, is_fast: bool, new_danger_index: int = -1,
		new_danger_time: float = 0.0) -> void:
	score = new_score
	lives = new_lives
	fast = is_fast
	danger_index = new_danger_index
	danger_time = new_danger_time
	queue_redraw()


func _draw() -> void:
	var num := str(score)
	var col_w := maxf(Fonts.width(num, 40), Fonts.width("SKOR", 16)) + 8.0
	var bolt_w := 40.0 if fast else 0.0
	var w := 22.0 + bolt_w + 3.0 * HEART_STEP + 18.0 + 3.0 + 18.0 + col_w + 22.0
	var x := RIGHT - w
	Gfx.round_rect(self, Rect2(x + 4, TOP + 8, w, HEIGHT), 40, Color(Palette.INK, 0.18))
	Gfx.round_rect(self, Rect2(x, TOP, w, HEIGHT), 40, Palette.CREAM)
	var hx := x + 22.0
	if fast:
		Gfx.sprite(self, "bolt", Vector2(hx + 14, TOP + 40), 1.05)
		hx += bolt_w
	for i in 3:
		var center := Vector2(hx + HEART_STEP * i + HEART_STEP / 2.0, TOP + 38)
		var heart := "heart_full" if i < lives else "heart_empty"
		if i == danger_index:
			heart = "heart_danger_%d" % (int(floor(danger_time * 18.0)) % 8)
		Gfx.sprite(self, heart, center, HEART_SCALE)
	var dx := hx + 3.0 * HEART_STEP + 18.0
	draw_rect(Rect2(dx, TOP + 18, 3, HEIGHT - 36), Palette.EMPTY_L)
	var nx := dx + 3.0 + 18.0 + col_w / 2.0
	Gfx.text(self, "SKOR", Vector2(nx, TOP + 30), 16, Palette.WARM)
	Gfx.text(self, num, Vector2(nx, TOP + 66), 40, Palette.INK)
