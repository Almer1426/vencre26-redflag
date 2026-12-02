extends Node2D
## Root node. Owns the current screen and advances it like the web frame loop (delta capped
## at 50 ms, so a hitch or returning from the background slows time instead of skipping),
## routes touches and keys, handles the Android back button and draws tap ripples on top.

const DT_MAX := 0.05
const DEBUG_DT := 1.0 / 60.0
const DESIGN_SIZE := Vector2(1280, 720)

var screen: Screen

var _clock := 0.0
var _fixed_dt := 0.0
var _capture_dir := ""
var _capture_name := "shot"
var _capture_times: Array[float] = []
var _events: Array[Dictionary] = []

@onready var _stage: Control = $Stage
@onready var _host: Node2D = $Stage/ScreenHost
@onready var _ripples: TapRipples = $Stage/TapRipples


func _ready() -> void:
	# The game is a fixed 1280x720 stage. On screens with another aspect ratio the stretch
	# mode "expand" grows the viewport, and the stage is centred and clipped, leaving bars in
	# the clear colour (#1A222D, the web page's letterbox colour).
	get_viewport().size_changed.connect(_center_stage)
	_center_stage()
	Run.attach(self)
	var first: Screen = _debug_setup() if OS.is_debug_build() else null
	go(first if first != null else Run.instance(Run.TITLE))


func go(next: Screen) -> void:
	if screen != null:
		_host.remove_child(screen)
		screen.queue_free()
	screen = next
	next.t = 0.0
	_host.add_child(next)
	next.enter()
	if not _capture_dir.is_empty():
		var detail: String = next.game.name if next is Play else ""
		print("[%6.2f] %s %s  score=%d lives=%d speed=%s" % [_clock, next.name, detail, Run.score, Run.lives, Run.speed])


func _process(delta: float) -> void:
	var dt := _fixed_dt if _fixed_dt > 0.0 else minf(DT_MAX, delta)
	_clock += dt
	_play_debug_events()
	screen.t += dt
	screen.update(dt)
	# update() may have switched screens; the new one is drawn at t = 0 this same frame.
	screen.refresh()
	_ripples.step(dt)
	Art.collect()
	_capture_if_due()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var pos: Vector2 = event.position - _stage.position
		if event.pressed:
			_touch_down(pos)
		else:
			screen.on_up(pos)
	elif event is InputEventScreenDrag:
		screen.on_move(event.position - _stage.position, true)
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_M:
				Sound.set_muted(not Sound.muted)
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				screen.on_key()


func _exit_tree() -> void:
	Art.release_held()
	Gfx.release()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android back: leave the run for the title screen, or close the app from the title.
		if screen is Title:
			get_tree().quit()
		else:
			Run.go_title()


func _touch_down(pos: Vector2) -> void:
	_ripples.add(pos)
	screen.on_down(pos)


func _center_stage() -> void:
	var visible_size := get_viewport().get_visible_rect().size
	_stage.position = ((visible_size - DESIGN_SIZE) / 2.0).floor()


# ---------------------------------------------------------------- debug harness
# Debug builds only. Lets a run start on any screen with a seeded RNG, scripted input and
# timed screenshots, e.g.:
#   godot -- --scene=play-3 --seed=7 --events=down@1.6@1010,622 --capture=C:/shots --at=1.0,2.5


func _debug_setup() -> Screen:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var pair := arg.substr(2).split("=", true, 1)
			args[pair[0]] = pair[1]
	if args.is_empty():
		return null
	if args.has("seed"):
		Ez.seed_random(int(args.seed))
	Run.score = int(args.get("score", "0"))
	Run.lives = int(args.get("lives", "3"))
	Run.speed = float(args.get("speed", "1"))
	Run.played = int(args.get("played", "0"))
	if args.has("best"):
		Run.best = int(args.best)
	if args.has("capture"):
		_capture_dir = args.capture
		_capture_name = args.get("name", "shot")
		_fixed_dt = DEBUG_DT
		for at in args.get("at", "0").split(","):
			_capture_times.append(float(at))
	for spec in args.get("events", "").split(";", false):
		var parts: PackedStringArray = spec.split("@")
		var event := {"kind": parts[0], "at": float(parts[1]), "pos": Vector2(640, 400)}
		if parts.size() > 2:
			var xy := parts[2].split(",")
			event.pos = Vector2(float(xy[0]), float(xy[1]))
		_events.append(event)
	return _debug_screen(args.get("scene", "title"))


func _debug_screen(scene_name: String) -> Screen:
	match scene_name:
		"score-first":
			return Run.make_score(true)
		"score-won":
			Run.last = {"won": true, "prev_score": Run.score - 1, "prev_lives": Run.lives, "sped_up": false}
			return Run.make_score(false)
		"score-lost":
			Run.last = {"won": false, "prev_score": Run.score, "prev_lives": Run.lives + 1, "sped_up": false}
			return Run.make_score(false)
		"speedup":
			return Run.instance(Run.SPEED_UP)
		"gameover":
			return Run.make_game_over()
	if scene_name.begins_with("play-"):
		return Run.make_play(int(scene_name.substr(5)))
	return Run.instance(Run.TITLE)


func _play_debug_events() -> void:
	while not _events.is_empty() and _clock >= _events[0].at - 0.0001:
		var event: Dictionary = _events.pop_front()
		match event.kind:
			"down":
				_touch_down(event.pos)
			"move":
				screen.on_move(event.pos, true)
			"up":
				screen.on_up(event.pos)
			"key":
				screen.on_key()
			"press", "release":
				# Real OS path: a mouse click in window pixels, turned into a touch by Godot's
				# emulation and mapped through the stretch transform.
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.pressed = event.kind == "press"
				click.position = event.pos
				click.global_position = event.pos
				Input.parse_input_event(click)
			"back":
				_notification(NOTIFICATION_WM_GO_BACK_REQUEST)


func _capture_if_due() -> void:
	if _capture_times.is_empty() or _clock < _capture_times[0] - 0.0001:
		return
	var at: float = _capture_times.pop_front()
	await RenderingServer.frame_post_draw
	var path := "%s/%s_%05.2f.png" % [_capture_dir, _capture_name, at]
	var err := get_viewport().get_texture().get_image().save_png(path)
	if err != OK:
		push_error("Could not save capture %s (error %d)" % [path, err])
	if _capture_times.is_empty():
		get_tree().quit()
