class_name GameOver
extends Screen
## Run over: the claw reaches for the camera, then the final score, record and buttons
## (web `GameOver`).

const INTRO := 0.75
const INPUT_DELAY := 0.9
const KIDS := [["nita", 130.0], ["bo", 250.0], ["tomas", 1030.0], ["ade", 1150.0]]

var _new_best := false

@onready var _intro: Node2D = $Intro
@onready var _zoom: Node2D = $Intro/Zoom
@onready var _reach: ArtSprite = $Intro/Zoom/Reach
@onready var _hud: Hud = $Intro/Hud
@onready var _final: Node2D = $Final
@onready var _texts: Node2D = $Final/Texts
@onready var _score: Text2D = $Final/Texts/Score
@onready var _best_text: Text2D = $Final/Texts/Best
@onready var _new_best_badge: Node2D = $Final/NewBest
@onready var _buttons: Node2D = $Final/Buttons
@onready var _again: PillButton = $Final/Buttons/Again
@onready var _sound_toggle: SoundToggle = $Final/SoundToggle
@onready var _kids: Node2D = $Final/Kids


func setup() -> void:
	_new_best = Run.score > Run.best
	if _new_best:
		Run.best = Run.score
		SaveData.best = Run.best


func enter() -> void:
	Sound.loop("music", "")
	Sound.loop("amb", "")
	Sound.sfx("impact", 0.7)
	Sound.sfx("riser", 0.4)
	after(0.9, Sound.sfx.bind("jingle", 0.7))
	_hud.set_state(Run.score, 0, Run.speed > 1.0)
	_score.text = str(Run.score)
	_best_text.text = "Rekor: %d" % Run.best
	_best_text.visible = not _new_best


func on_down(pos: Vector2) -> void:
	if t < INPUT_DELAY:
		return
	if _again.contains(pos):
		Sound.sfx("pop", 0.7)
		Run.start_run()
	elif absf(pos.x - 640.0) < 130.0 and absf(pos.y - 654.0) < 25.0:
		Sound.sfx("pop", 0.5)
		Run.go_title()
	elif _sound_toggle.is_hit(pos):
		Sound.set_muted(not Sound.muted)


func on_key() -> void:
	if t > INPUT_DELAY:
		Run.start_run()


func refresh() -> void:
	_intro.visible = t < INTRO
	_final.visible = t >= INTRO
	if t < INTRO:
		_reach.sprite = "reach_%d" % mini(5, int(floor(t * 12.0)))
		_zoom.scale = Vector2.ONE * lerpf(1.0, 2.9, Ez.ease_in(Ez.seg(t, 0.45, 0.75)))
		return
	var a := Ez.seg(t, 0.75, 1.05)
	_texts.modulate.a = a
	_new_best_badge.visible = _new_best
	if _new_best:
		_new_best_badge.scale = Vector2.ONE * Ez.ease_back(Ez.seg(t, 1.0, 1.3), 2.0)
	_buttons.modulate.a = Ez.seg(t, 0.95, 1.2)
	for i in _kids.get_child_count():
		var kid: Node2D = _kids.get_child(i)
		kid.position.x = KIDS[i][1] + sin(t * 70.0 + i) * 2.0
		kid.modulate.a = a
