class_name TapRipples
extends Node2D
## White ring that expands under every touch, drawn above all screens (web `ripples`).

const LIFE := 0.35

var _ripples: Array[Dictionary] = []


func add(pos: Vector2) -> void:
	_ripples.append({"pos": pos, "t": 0.0})


func step(dt: float) -> void:
	for i in range(_ripples.size() - 1, -1, -1):
		_ripples[i].t += dt
		if _ripples[i].t > LIFE:
			_ripples.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for r in _ripples:
		var q: float = r.t / LIFE
		Gfx.ring(self, r.pos, 18.0 + 40.0 * q, Color(1, 1, 1, 0.85 * (1.0 - q)), 5.0 * (1.0 - q) + 1.0)
