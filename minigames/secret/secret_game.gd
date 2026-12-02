extends MiniGame
## 3 "Jaga Rahasia": pop the personal-info bubbles before they float over to the stranger.

const BUBBLE_SCENE := preload("res://minigames/secret/secret_bubble.tscn")
const ICONS := ["icon_home", "icon_school", "icon_phone", "icon_name", "icon_address"]
const FROM := Vector2(360, 430)
const TO := Vector2(930, 410)
const TAP_REACH := 82.0
## Lila starts to worry once a bubble is this far along.
const WORRY_AT := 0.68

var _bubbles: Array[Dictionary] = []
var _won_at := -1.0
var _worry := false

@onready var _stranger: ArtSprite = $Stranger
@onready var _lila: ArtSprite = $Lila
@onready var _bubble_layer: Node2D = $Bubbles
@onready var _hearts: FloatHearts = $Hearts


func make() -> void:
	var icons := Ez.shuffle(ICONS.duplicate())
	var count := 6 if Run.speed > 1.25 else 5
	for i in count:
		var spawn := 0.25 + i * 0.68 + Ez.rnd(-0.12, 0.12)
		var arc := Ez.rnd(50, 130)
		_bubbles.append({"sp": spawn, "dur": maxf(1.7, 2.6 - i * 0.14), "icon": icons[i % 5],
				"arc": arc, "pos": FROM, "p": 0.0, "pop": -1.0, "i": i})


func _ready() -> void:
	for b in _bubbles:
		var node := BUBBLE_SCENE.instantiate()
		node.visible = false
		_bubble_layer.add_child(node)
		b.node = node


func update_game(dt: float) -> void:
	t += dt
	if play.phase == "win" and _won_at < 0.0:
		_won_at = t
	_worry = false
	for b in _bubbles:
		if b.pop >= 0.0:
			b.pop += dt
			continue
		if t < b.sp:
			continue
		_place(b)
		if b.p > WORRY_AT:
			_worry = true
		if play.phase == "play" and b.p >= 1.0:
			Sound.sfx("buzz_wrong", 0.5)
			play.fail("claw")
			return
	if play.phase == "play" and _bubbles.all(func(b): return b.pop >= 0.0):
		play.win()


func on_down(pos: Vector2) -> void:
	var best: Dictionary = {}
	var best_dist := TAP_REACH
	for b in _bubbles:
		if b.pop >= 0.0 or t < b.sp:
			continue
		var dist: float = pos.distance_to(b.pos)
		if dist < best_dist:
			best_dist = dist
			best = b
	if not best.is_empty() and play.phase == "play":
		best.pop = 0.0
		Sound.sfx("pop", 0.9, Ez.rnd(0.9, 1.2))


func refresh() -> void:
	var won := _won_at >= 0.0
	var wt := t - _won_at
	var leave := Ez.seg(wt, 0.1, 0.9) if won else 0.0
	_stranger.position = Vector2(1000.0 + 380.0 * Ez.ease_in(leave), 610.0 + 4.0 * sin(t * 3.0))
	_stranger.modulate.a = 1.0 - leave
	var pose := Art.idle_pose(t)
	if won:
		pose = "react_safe"
	elif play.phase == "fail" or _worry:
		pose = "react_uhoh"
	_lila.sprite = Art.kid("lila", pose)
	for b in _bubbles:
		var node: Node2D = b.node
		node.visible = t >= b.sp
		if not node.visible:
			continue
		node.position = b.pos
		if b.pop < 0.0:
			node.show_floating(b.icon, Ez.ease_back(Ez.seg(t, b.sp, b.sp + 0.2), 1.6))
		else:
			node.show_popping(b.pop)
	_hearts.visible = won
	_hearts.time = wt


func _place(b: Dictionary) -> void:
	var p := clampf((t - b.sp) / b.dur, 0.0, 1.0)
	b.p = p
	b.pos = Vector2(lerpf(FROM.x, TO.x, p),
			lerpf(FROM.y, TO.y, p) - sin(p * PI) * b.arc + sin(t * 4.2 + b.i * 1.7) * 9.0)
