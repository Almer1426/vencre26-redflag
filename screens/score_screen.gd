class_name ScoreScreen
extends Screen
## Between mini-games: the score ticks up or a heart breaks while two kids cheer or worry
## (web `ScoreScreen`). Tapping after 0.6 s skips ahead.

const LOST_TINT := Color("#F6E3E7")
const HEART_SCALE := 1.55 / 1.6

var _first := false
var _lost := false
var _score_before := 0
var _score_after := 0
var _lives_before := 3
var _lives_after := 3
var _pair: Array = []
var _duration := 1.5
var _beat := 0.5

@onready var _background: ColorRect = $Background
@onready var _flash: ColorRect = $Flash
@onready var _kid_left: ArtSprite = $KidLeft
@onready var _kid_right: ArtSprite = $KidRight
@onready var _old_score: Text2D = $OldScore
@onready var _new_score: Node2D = $NewScore
@onready var _new_score_text: Text2D = $NewScore/Text
@onready var _plus_one: Node2D = $PlusOne
@onready var _hearts: Node2D = $Hearts
@onready var _message: Text2D = $Message


func setup(first: bool) -> void:
	_first = first
	var last := Run.last
	_lost = not first and not last.is_empty() and not last.won
	_score_before = 0 if first else last.prev_score
	_score_after = Run.score
	_lives_before = 3 if first else last.prev_lives
	_lives_after = Run.lives
	_pair = Ez.shuffle(Palette.KIDS.duplicate()).slice(0, 2)
	if first:
		_duration = 1.5
	elif _lost:
		_duration = 1.9
	else:
		_duration = maxf(1.05, 1.5 / sqrt(Run.speed))
	_beat = 0.4 if Run.speed > 1.0 else 0.5


func enter() -> void:
	if Run.lives > 0:
		Run.queue_next_game()
	if _lost:
		Sound.sfx("lose_life", 0.8)
	elif not _first:
		after(0.24, Sound.sfx.bind("score_up", 0.6))
	_background.color = LOST_TINT if _lost else Palette.GROUND
	_new_score_text.text = str(_score_after)
	if _lost:
		_message.text = "Nyawa berkurang!" if Run.lives > 0 else "Nyawa habis!"
		_message.color = Palette.BERRY
	elif _first:
		_message.text = "Siap?"
		_message.color = Palette.TEAL
	_message.visible = _lost or _first


func update(_dt: float) -> void:
	if t >= _duration:
		Run.after_score()


func on_down(_pos: Vector2) -> void:
	if t > 0.6:
		Run.after_score()


func refresh() -> void:
	_flash.visible = _lost
	_flash.color.a = 0.35 * (1.0 - Ez.seg(t, 0.0, 0.25))
	var left_pose := "react_uhoh"
	var right_pose := "react_uhoh"
	if not (_lost or Run.lives <= 0):
		left_pose = "react_safe" if int(floor(t / (_beat / 2.0))) % 2 == 0 else "idle_01"
		right_pose = "idle_01" if left_pose == "react_safe" else "react_safe"
	var bob := 0.0 if _lost else -10.0 * absf(sin(t * PI / (_beat / 2.0)))
	var jitter := sin(t * 80.0) * 3.0 if _lost else 0.0
	_kid_left.sprite = Art.kid(_pair[0], left_pose)
	_kid_left.position = Vector2(250.0 + jitter, 612.0 + bob)
	_kid_right.sprite = Art.kid(_pair[1], right_pose)
	_kid_right.position = Vector2(1030.0 - jitter, 612.0 + bob)
	_refresh_score()
	for i in _hearts.get_child_count():
		var heart: ArtSprite = _hearts.get_child(i)
		if i < _lives_after:
			heart.sprite = "heart_full"
		elif i < _lives_before:
			heart.sprite = "heart_break_%d" % mini(7, int(floor(Ez.seg(t, 0.2, 0.75) * 8.0)))
		else:
			heart.sprite = "heart_empty"
		heart.scale = Vector2.ONE * HEART_SCALE
	if _lost:
		_message.modulate.a = Ez.seg(t, 0.45, 0.6)
	elif _first:
		_message.modulate.a = Ez.seg(t, 0.2, 0.4)


func _refresh_score() -> void:
	if _score_after == _score_before:
		_old_score.text = str(_score_after)
		_old_score.position.y = 392.0
		_old_score.modulate.a = 1.0
		_new_score.visible = false
		_plus_one.visible = false
		return
	var q := Ez.seg(t, 0.12, 0.3)
	_old_score.visible = q < 1.0
	_old_score.text = str(_score_before)
	_old_score.position.y = 392.0 - 90.0 * Ez.ease_in(q)
	_old_score.modulate.a = 1.0 - q
	var grow := Ez.ease_back(Ez.seg(t, 0.24, 0.48), 2.0)
	_new_score.visible = grow > 0.0
	_new_score.scale = Vector2.ONE * grow
	var badge := Ez.seg(t, 0.36, 0.5) * (1.0 - Ez.seg(t, _duration - 0.25, _duration))
	_plus_one.visible = badge > 0.0
	_plus_one.modulate.a = badge
	_plus_one.scale = Vector2.ONE * Ez.ease_back(Ez.seg(t, 0.36, 0.5), 2.0)
