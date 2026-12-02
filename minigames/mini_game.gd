class_name MiniGame
extends Node2D
## One of the six mini-games (web `G_*` objects). The Play screen owns the flow; a mini-game
## only reports `play.win()` / `play.fail(kind)`. Its clock `t` runs at game speed.
##
## Lifecycle: `make()` (state, before entering the tree) -> `_ready()` (nodes) -> each frame
## `update_game(dt)` while playing or celebrating, then `refresh()`.

@export var number := 1
@export var title := ""
@export var accent := Color.WHITE
## Big word on the intro card, e.g. "SERET!".
@export var verb := ""
@export_multiline var hint := ""
## Safety rule shown on the result card.
@export_multiline var rule := ""
## Seconds of game time before time-out; 0 means no timer.
@export var duration := 0.0
## Seconds the win animation plays before the result stamp.
@export var win_hold := 1.2
## When true, lasting until the timer ends is the win (candy game).
@export var timeout_wins := false

var play: Play
var t := 0.0


func make() -> void:
	pass


func start() -> void:
	pass


func stop() -> void:
	pass


func update_game(_dt: float) -> void:
	pass


func refresh() -> void:
	pass


func on_down(_pos: Vector2) -> void:
	pass


func on_move(_pos: Vector2) -> void:
	pass


func on_up(_pos: Vector2) -> void:
	pass


## True when Space/Enter has its own action instead of a tap at the screen centre.
func has_key_action() -> bool:
	return false


func on_key() -> void:
	pass


## Run progress 0..1 for games with a progress bar instead of a timer; < 0 means none.
func progress() -> float:
	return -1.0


## Games with a "van" fail draw it here instead of the normal scene.
func refresh_van(_rt: float) -> void:
	pass
