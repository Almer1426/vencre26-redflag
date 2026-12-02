class_name Screen
extends Node2D
## Base for full-screen states (the web build's scenes). Main advances `t`, then calls
## `update()` for logic and `refresh()` to bring the nodes in line with the new state.

## Seconds since this screen was entered.
var t := 0.0


## Where `node` sits in the coordinates of the screen that contains it (the 1280x720 stage
## space touches arrive in), wherever the stage itself is placed in the window.
static func position_on_screen(node: Node2D) -> Vector2:
	var ancestor := node.get_parent()
	while ancestor != null and not ancestor is Screen:
		ancestor = ancestor.get_parent()
	if ancestor == null:
		return node.global_position
	return (ancestor as Node2D).to_local(node.global_position)


func enter() -> void:
	pass


func update(_dt: float) -> void:
	pass


func refresh() -> void:
	pass


func on_down(_pos: Vector2) -> void:
	pass


func on_move(_pos: Vector2, _held: bool) -> void:
	pass


func on_up(_pos: Vector2) -> void:
	pass


## Space/Enter. Defaults to the web fallback: a tap in the middle of the screen.
func on_key() -> void:
	on_down(Vector2(640, 400))
	on_up(Vector2(640, 400))


## Runs `action` after `seconds` of real time (the web build's setTimeout), but only while
## this screen is still showing: leaving early (e.g. Android back) cancels it.
func after(seconds: float, action: Callable) -> void:
	var timer := Timer.new()
	timer.one_shot = true
	timer.timeout.connect(action)
	add_child(timer)
	timer.start(seconds)
