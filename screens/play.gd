class_name Play
extends Screen
## Hosts one mini-game (web `Play`): intro card, timer or progress bar, HUD, title band, the
## result stamp and rule card, and the fail cutaways. Game time runs `Run.speed` times faster
## than real time; result animations run in real time.

const CLAW_DELAY := 0.45

var game: MiniGame
## "intro" -> "play" -> "win" | "fail"
var phase := "intro"
## Game seconds spent playing.
var gt := 0.0
## Real seconds since the result.
var rt := 0.0
## "claw" (cutaway), "van" (candy game) or "soft" (time-out, gentle mistake).
var fail_kind := ""
var fail_message := ""

var _intro_duration := 1.35
var _cues := {}

@onready var _claw: ClawCutaway = $Claw
@onready var _fail_flash: ColorRect = $FailFlash
@onready var _timer_bar: TimerBar = $TimerBar
@onready var _progress_bar: TimerBar = $ProgressBar
@onready var _hud: Hud = $Hud
@onready var _band: Band = $Band
@onready var _intro: Node2D = $Intro
@onready var _intro_dim: ColorRect = $Intro/Dim
@onready var _verb: Node2D = $Intro/Verb
@onready var _verb_text: Text2D = $Intro/Verb/Text
@onready var _hint: Text2D = $Intro/Hint
@onready var _result_dim: ColorRect = $ResultDim
@onready var _stamp: ArtSprite = $Stamp
@onready var _rule: RuleCard = $Rule


func setup(scene: PackedScene) -> void:
	game = scene.instantiate()
	game.play = self
	$GameHolder.add_child(game)
	game.make()
	_intro_duration = maxf(0.85, 1.35 / sqrt(Run.speed))


func _ready() -> void:
	_band.number = game.number
	_band.label = game.title
	_band.accent = game.accent
	_verb_text.text = game.verb
	_verb_text.font_size = 104 if game.verb.length() > 9 else 128
	_hint.text = game.hint


func enter() -> void:
	Sound.sfx("whoosh", 0.5)


func win() -> void:
	if phase != "play":
		return
	phase = "win"
	rt = 0.0
	Sound.sfx("ding", 0.5)


func fail(kind: String, message: String = "") -> void:
	if phase != "play":
		return
	phase = "fail"
	rt = 0.0
	fail_kind = kind
	fail_message = message
	game.stop()


func update(dt: float) -> void:
	if phase == "intro":
		if t >= _intro_duration:
			phase = "play"
			game.start()
		return
	var gdt := dt * Run.speed
	if phase == "play":
		gt += gdt
		game.update_game(gdt)
		if phase == "play" and game.duration > 0.0 and gt >= game.duration:
			if game.timeout_wins:
				win()
			else:
				Sound.sfx("buzz_wrong", 0.5)
				fail("soft", "Waktu habis! " + game.rule)
		return
	rt += dt
	if phase == "win":
		game.update_game(gdt)
	if phase == "fail":
		if fail_kind == "claw":
			_cue("impact", CLAW_DELAY, Sound.sfx.bind("impact", 0.7))
			_cue("scratch", 0.87, Sound.sfx.bind("fail_scratch", 0.6))
		elif fail_kind == "van":
			_cue("slam", 0.55, Sound.sfx.bind("door_slam", 0.8))
			_cue("engine", 0.8, Sound.sfx.bind("engine_drive_away", 0.6))
		_cue("buzz", _result_at(), Sound.sfx.bind("buzz_wrong", 0.45))
	if rt >= _total():
		_finish()


func on_down(pos: Vector2) -> void:
	if phase == "play":
		game.on_down(pos)


func on_move(pos: Vector2, held: bool) -> void:
	if phase == "play" and held:
		game.on_move(pos)


func on_up(pos: Vector2) -> void:
	game.on_up(pos)


func on_key() -> void:
	if phase != "play":
		return
	if game.has_key_action():
		game.on_key()
	else:
		game.on_down(Vector2(640, 400))
		game.on_up(Vector2(640, 400))


func refresh() -> void:
	var claw_cut := phase == "fail" and fail_kind == "claw" and rt > CLAW_DELAY
	_claw.visible = claw_cut
	game.visible = not claw_cut
	if claw_cut:
		_claw.show_time(rt - CLAW_DELAY)
	elif phase == "fail" and fail_kind == "van":
		game.refresh_van(rt)
	else:
		game.refresh()

	_fail_flash.visible = phase == "fail" and fail_kind != "van" and rt < CLAW_DELAY
	_fail_flash.color.a = 0.28 * (1.0 - Ez.seg(rt, 0.0, CLAW_DELAY))

	_timer_bar.visible = phase == "play" and game.duration > 0.0
	if _timer_bar.visible:
		_timer_bar.fraction = 1.0 - gt / game.duration
		_timer_bar.fill = Palette.TEAL if game.timeout_wins else Color(0, 0, 0, 0)
	var progress := game.progress()
	_progress_bar.visible = phase == "play" and progress >= 0.0
	if _progress_bar.visible:
		_progress_bar.fraction = progress

	_hud.set_state(Run.score, Run.lives, Run.speed > 1.0, Run.lives - 1 if phase == "fail" else -1, rt)
	_band.show_time(t)
	_refresh_intro()
	_refresh_result(claw_cut)


func _refresh_intro() -> void:
	_intro.visible = phase == "intro"
	if not _intro.visible:
		return
	var a := 1.0 - Ez.seg(t, _intro_duration - 0.18, _intro_duration)
	_intro_dim.color.a = 0.42 * a
	_verb.modulate.a = a
	_verb.scale = Vector2.ONE * Ez.ease_back(Ez.seg(t, 0.05, 0.35), 2.0)
	_hint.modulate.a = a * Ez.seg(t, 0.2, 0.4)


func _refresh_result(claw_cut: bool) -> void:
	var ended := phase == "win" or phase == "fail"
	var lt := rt - _result_at()
	var showing := ended and lt >= 0.0
	_result_dim.visible = showing and claw_cut
	_result_dim.color.a = 0.45 * Ez.seg(lt, 0.0, 0.2)
	var stamp_p := Ez.seg(lt, 0.0, 0.38) if showing else 0.0
	_stamp.visible = stamp_p > 0.0
	_stamp.sprite = "stamp_ok" if phase == "win" else "stamp_no"
	_stamp.scale = Vector2.ONE * Ez.ease_back(stamp_p, 2.2)
	_stamp.rotation = deg_to_rad(lerpf(-18.0, 0.0, stamp_p))
	_rule.visible = showing
	_rule.ok = phase == "win"
	_rule.message = fail_message if not fail_message.is_empty() else game.rule
	_rule.progress = Ez.seg(lt, 0.2, 0.52) if showing else 0.0


func _cue(key: String, at: float, action: Callable) -> void:
	if rt >= at and not _cues.has(key):
		_cues[key] = true
		action.call()


func _total() -> float:
	if phase == "win":
		return game.win_hold + 1.55
	match fail_kind:
		"claw":
			return CLAW_DELAY + 1.4 + 1.5
		"van":
			return 2.1 + 1.5
	return 0.3 + 1.6


func _result_at() -> float:
	if phase == "win":
		return game.win_hold
	match fail_kind:
		"claw":
			return 1.85
		"van":
			return 2.1
	return 0.3


func _finish() -> void:
	game.stop()
	Run.record_result(phase == "win")
	Run.go(Run.make_score(false))
