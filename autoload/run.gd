extends Node
## State of the current run (web `RUN`) and the flow between screens: title, score,
## mini-game, speed-up and game over.

const TITLE := "res://screens/title.tscn"
const SCORE := "res://screens/score_screen.tscn"
const SPEED_UP := "res://screens/speed_up.tscn"
const GAME_OVER := "res://screens/game_over.tscn"
const PLAY := "res://screens/play.tscn"
const MINIGAMES := [
	"res://minigames/parent/parent_game.tscn",
	"res://minigames/run_home/run_home_game.tscn",
	"res://minigames/secret/secret_game.tscn",
	"res://minigames/door/door_game.tscn",
	"res://minigames/candy/candy_game.tscn",
	"res://minigames/pickup/pickup_game.tscn",
]
## Sprites each mini-game uses (same order as MINIGAMES), preloaded during the score screen.
const MINIGAME_ART := [
	["bg_park", "kid_nita_*", "adult_carer", "adult_unknown*", "heart_small"],
	["bg_sky", "bg_far", "bg_near", "ground", "house", "kid_bo_*", "adult_helper", "adult_unknown*", "badge_ok", "heart_small"],
	["bg_park", "adult_unknown", "kid_lila_*", "bubble_*", "icon_home", "icon_school", "icon_phone", "icon_name", "icon_address", "sparkle", "heart_small"],
	["bg_interior", "portrait_*", "frame_*", "door_*", "window_*", "padlock", "icon_window", "icon_door", "badge_*", "adult_*", "masked_idle_00", "heart_small"],
	["bg_park", "offer_*", "candy", "candy_dropped", "player_arm", "sparkle", "van_*"],
	["bg_school", "kid_tomas_*", "car_*", "driver_*", "sweet", "badge_*", "portrait_carer", "heart_small"],
]
## Sprites of the Play screen itself: HUD, result stamps and the claw cutaway.
const PLAY_ART := ["heart_full", "heart_empty", "heart_danger_*", "bolt", "stamp_*", "devour_*"]
const SPEED_STEP := 1.15
const SPEED_MAX := 2.4

var score := 0
var lives := 3
var speed := 1.0
var played := 0
var best := 0
## Outcome of the mini-game that just ended (web `RUN.last`); empty before the first one.
var last := {}

var _bag: Array = []
var _last_id := -1
## Mini-game already drawn from the bag for the next Play screen (-1 = none yet).
var _queued := -1
var _host: Node


func _ready() -> void:
	best = SaveData.best


## Main registers itself as the owner of the current screen.
func attach(host: Node) -> void:
	_host = host


func go(screen: Node) -> void:
	_host.go(screen)


func go_title() -> void:
	go(instance(TITLE))


func start_run() -> void:
	score = 0
	lives = 3
	speed = 1.0
	played = 0
	_bag = []
	_last_id = -1
	_queued = -1
	last = {}
	Sound.loop("music", "music_120", 0.42)
	go(make_score(true))


## Called when a score screen ends: game over, a speed-up every third game, or the next game.
func after_score() -> void:
	if lives <= 0:
		go(make_game_over())
		return
	if played > 0 and played % 3 == 0 and not last.is_empty() and not last.sped_up:
		last.sped_up = true
		go(instance(SPEED_UP))
		return
	go(make_play(take_next_game()))


## Draws the next mini-game early and preloads its art while the score screen plays, so the
## switch to the game does not stall on texture loading.
func queue_next_game() -> void:
	if _queued < 0:
		_queued = next_game()
	Art.warm(MINIGAME_ART[_queued] + PLAY_ART)


func take_next_game() -> int:
	var id := _queued if _queued >= 0 else next_game()
	_queued = -1
	return id


func record_result(won: bool) -> void:
	last = {"won": won, "prev_score": score, "prev_lives": lives, "sped_up": false}
	played += 1
	if won:
		score += 1
	else:
		lives -= 1


func speed_up() -> void:
	# Same rounding as the web build: +(speed * 1.15).toFixed(3).
	speed = minf(SPEED_MAX, float("%.3f" % (speed * SPEED_STEP)))


## Shuffle-bag of the six games; a new bag never starts with the game just played.
func next_game() -> int:
	if _bag.is_empty():
		_bag = Ez.shuffle([0, 1, 2, 3, 4, 5])
		if _bag[0] == _last_id:
			_bag.push_back(_bag.pop_front())
	var id: int = _bag.pop_front()
	_last_id = id
	return id


func make_play(game_index: int) -> Node:
	var play: Node = instance(PLAY)
	play.setup(load(MINIGAMES[game_index]))
	return play


func make_score(first: bool) -> Node:
	var screen: Node = instance(SCORE)
	screen.setup(first)
	return screen


func make_game_over() -> Node:
	var screen: Node = instance(GAME_OVER)
	screen.setup()
	return screen


func instance(path: String) -> Node:
	return (load(path) as PackedScene).instantiate()
