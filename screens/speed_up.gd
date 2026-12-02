class_name SpeedUp
extends Screen
## "LEBIH CEPAT!" interlude every three games: raises the run speed and switches the music
## to the 150 bpm loop (web `SpeedUp`).

const DURATION := 1.75

@onready var _lines: Node2D = $Lines
@onready var _kid_left: ArtSprite = $KidLeft
@onready var _kid_right: ArtSprite = $KidRight
@onready var _banner: Node2D = $Banner
@onready var _title: Node2D = $Banner/Pivot/Title
@onready var _speed_text: Text2D = $SpeedText


func enter() -> void:
	var pair := Ez.shuffle(Palette.KIDS.duplicate())
	_kid_left.sprite = Art.kid(pair[0], "react_run")
	_kid_right.sprite = Art.kid(pair[1], "react_run")
	Run.speed_up()
	Sound.sfx("speed_up", 0.75)
	Sound.loop("music", "")
	after(0.95, Sound.loop.bind("music", "music_150", 0.42))
	var shown := "%.2f" % Run.speed
	if shown.ends_with("0"):
		shown = shown.left(-1)
	_speed_text.text = "Kecepatan x" + shown


func update(_dt: float) -> void:
	if t >= DURATION:
		Run.go(Run.make_play(Run.take_next_game()))


func refresh() -> void:
	for k in _lines.get_child_count():
		var line: Node2D = _lines.get_child(k)
		line.position.x = 1500.0 - fmod(t * 3200.0 + k * 431.0, 1900.0)
	_banner.position.x = (1.0 - Ez.ease_out(Ez.seg(t, 0.0, 0.22))) * 1400.0
	_title.scale = Vector2.ONE * (1.0 + 0.05 * sin(t * 28.0))
	_speed_text.modulate.a = Ez.seg(t, 0.4, 0.6)
