extends MiniGame
## 1 "Antar ke Orang Tua": drag Nita to her carer without bumping into a stranger.

const WALK_SPEED := 600.0
## Nita walks to a point below the finger so the finger never hides her.
const FINGER_OFFSET := 70.0
const STRANGER_REACH := 74.0
const PARENT_REACH := 105.0

var _kid_pos := Vector2(150, 560)
var _face := 1
var _walk := 0.0
var _moving := false
var _parent_pos := Vector2.ZERO
var _strangers: Array[Dictionary] = []
var _has_target := false
var _target := Vector2.ZERO
var _won_at := -1.0
var _hit_at := -1.0

@onready var _goal: Node2D = $Goal
@onready var _goal_fill: Circle2D = $Goal/Fill
@onready var _goal_ring: Ring2D = $Goal/Ring
@onready var _actors: Node2D = $Actors
@onready var _carer: Node2D = $Actors/Carer
@onready var _carer_sprite: ArtSprite = $Actors/Carer/Sprite
@onready var _nita: ArtSprite = $Actors/Nita
@onready var _hearts: FloatHearts = $Hearts
@onready var _target_ring: Ring2D = $TargetRing


func make() -> void:
	_parent_pos.x = Ez.rnd(1070, 1150)
	_parent_pos.y = Ez.rnd(500, 610)
	var count := 3 if Run.speed > 1.25 else 2
	for i in count:
		var lane := 0.5 if count == 1 else float(i) / (count - 1)
		var bx := lerpf(440, 880, lane) + Ez.rnd(-30, 30)
		var who: String = Ez.pick(["unknown", "unknown_cap"])
		var by := Ez.rnd(480, 640)
		var amp := Ez.rnd(60, 110)
		var freq := Ez.rnd(0.7, 1.2)
		var phase := Ez.rnd(0, 6.28)
		_strangers.append({"name": who, "bx": bx, "by": by, "amp": amp, "f": freq, "ph": phase, "pos": Vector2(bx, 560)})
	_place_strangers()


func _ready() -> void:
	for s in _strangers:
		var sprite := ArtSprite.new()
		sprite.sprite = Art.adult(s.name)
		_actors.add_child(sprite)
		s.node = sprite


func update_game(dt: float) -> void:
	t += dt
	if play.phase == "play":
		_place_strangers()
	if play.phase != "play":
		_moving = false
		if play.phase == "win" and _won_at < 0.0:
			_won_at = t
		return
	_moving = false
	if _has_target:
		var to_target := _target - _kid_pos
		var dist := to_target.length()
		if dist > 3.0:
			_kid_pos += to_target / dist * minf(dist, WALK_SPEED * dt)
			_moving = true
			if absf(to_target.x) > 6.0:
				_face = -1 if to_target.x < 0.0 else 1
	_kid_pos = Vector2(clampf(_kid_pos.x, 60, 1220), clampf(_kid_pos.y, 440, 695))
	if _moving:
		_walk += dt
	for s in _strangers:
		if Vector2(_kid_pos.x - s.pos.x, (_kid_pos.y - s.pos.y) * 1.6).length() < STRANGER_REACH:
			_hit_at = t
			Sound.sfx("buzz_wrong", 0.5)
			play.fail("claw")
			return
	if Vector2(_kid_pos.x - _parent_pos.x, (_kid_pos.y - _parent_pos.y) * 1.5).length() < PARENT_REACH:
		_won_at = t
		play.win()


func on_down(pos: Vector2) -> void:
	_has_target = true
	_target = pos + Vector2(0, FINGER_OFFSET)


func on_move(pos: Vector2) -> void:
	if _has_target:
		_target = pos + Vector2(0, FINGER_OFFSET)


func on_up(_pos: Vector2) -> void:
	_has_target = false


func refresh() -> void:
	var pulse := sin(t * 6.0)
	_goal.position = _parent_pos + Vector2(0, 4)
	_goal_fill.radius = 74.0 + 6.0 * pulse
	_goal_ring.radius = 74.0 + 6.0 * pulse
	var won := _won_at >= 0.0
	var wt := t - _won_at
	for s in _strangers:
		s.node.position = s.pos
	_carer.position = _parent_pos
	_carer_sprite.position.y = -18.0 * absf(sin(wt * 9.0)) * exp(-wt * 2.6) if won else 0.0
	var pose := Art.idle_pose(t)
	if won:
		pose = "react_safe"
	elif _hit_at >= 0.0:
		pose = "react_uhoh"
	elif _moving:
		pose = Art.walk_pose(_walk)
	_nita.sprite = Art.kid("nita", pose)
	_nita.position = _kid_pos
	_nita.scale = Vector2(-0.92 if _face < 0 and not won else 0.92, 0.92)
	_hearts.visible = won
	_hearts.position = _parent_pos + Vector2(-55, -180)
	_hearts.time = wt
	_target_ring.visible = _has_target and play.phase == "play"
	_target_ring.position = _target - Vector2(0, FINGER_OFFSET)


func _place_strangers() -> void:
	for s in _strangers:
		s.pos = Vector2(s.bx + sin(t * s.f * 1.3 + s.ph * 2.0) * 34.0,
				clampf(s.by + sin(t * s.f * 2.0 + s.ph) * s.amp, 450, 690))
