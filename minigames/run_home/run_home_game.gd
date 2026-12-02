extends MiniGame
## 2 "Lari ke Rumah": Bo runs home by himself; tap to jump over strangers. Passing the
## police officer gives a short shield that knocks strangers aside.

const LENGTH := 3300.0
const RUN_SPEED := 480.0
const JUMP_TIME := 0.74
const JUMP_HEIGHT := 215.0
const SHIELD_TIME := 1.9
const KID_X := 300.0
const GROUND_Y := 584.0

var _obstacles: Array[Dictionary] = []
var _pos := 0.0
var _jump_t := -1.0
var _shield := 0.0
var _hit := false
var _won_at := -1.0

@onready var _parallax := [
	[$FarA, $FarB, 0.25],
	[$NearA, $NearB, 0.55],
	[$GroundA, $GroundB, 1.0],
]
@onready var _house: ArtSprite = $House
@onready var _obstacle_layer: Node2D = $Obstacles
@onready var _shield_lines: Node2D = $ShieldLines
@onready var _bo: ArtSprite = $Bo
@onready var _shield_fill: Circle2D = $ShieldFill
@onready var _shield_ring: Ring2D = $ShieldRing
@onready var _hearts: FloatHearts = $Hearts


func make() -> void:
	var x := 950.0
	var i := 0
	var police := 1 + int(floor(Ez.random() * 2.0))
	while x < LENGTH - 460.0:
		var who: String = "helper" if i == police else Ez.pick(["unknown", "unknown_cap"])
		_obstacles.append({"wx": x, "name": who, "knock": 0.0, "used": false})
		x += Ez.rnd(560, 820)
		i += 1


func _ready() -> void:
	for o in _obstacles:
		var holder := Node2D.new()
		var adult := ArtSprite.new()
		adult.sprite = Art.adult(o.name)
		holder.add_child(adult)
		o.node = adult
		if o.name == "helper":
			var badge := ArtSprite.new()
			badge.sprite = "badge_ok"
			badge.scale = Vector2.ONE * 0.6
			holder.add_child(badge)
			o.badge = badge
		_obstacle_layer.add_child(holder)


func update_game(dt: float) -> void:
	t += dt
	if _jump_t >= 0.0:
		_jump_t += dt
		if _jump_t >= JUMP_TIME:
			_jump_t = -1.0
	_shield = maxf(0.0, _shield - dt)
	if play.phase == "win":
		if _won_at < 0.0:
			_won_at = t
		return
	if play.phase != "play":
		return
	_pos += RUN_SPEED * dt
	for o in _obstacles:
		if o.knock > 0.0:
			o.knock += dt
			continue
		if o.name != "helper":
			o.wx -= 40.0 * dt
		var rel: float = o.wx - _pos
		if o.name == "helper":
			if not o.used and absf(rel) < 60.0:
				o.used = true
				_shield = SHIELD_TIME
				Sound.sfx("shimmer", 0.7)
			continue
		if absf(rel) < 44.0:
			if _shield > 0.0:
				o.knock = 0.001
				Sound.sfx("pop", 0.8, 0.8)
			elif _jump_y() > -110.0:
				_hit = true
				Sound.sfx("buzz_wrong", 0.5)
				play.fail("claw")
				return
	if _pos >= LENGTH:
		_pos = LENGTH
		play.win()


func on_down(_pos_tap: Vector2) -> void:
	_jump()


func has_key_action() -> bool:
	return true


func on_key() -> void:
	_jump()


func progress() -> float:
	return _pos / LENGTH


func refresh() -> void:
	for layer in _parallax:
		var offset := -fmod(_pos * layer[2], 1280.0)
		layer[0].position.x = offset
		layer[1].position.x = offset + 1280.0
	var house_x := 430.0 + LENGTH - _pos
	_house.visible = house_x < 1500.0
	_house.position.x = house_x
	for o in _obstacles:
		_refresh_obstacle(o)
	var won := _won_at >= 0.0
	var pose: String
	if won:
		pose = "react_safe"
	elif _hit:
		pose = "react_uhoh"
	elif _jump_t >= 0.0:
		pose = "react_run"
	elif play.phase == "intro":
		pose = Art.idle_pose(t)
	else:
		pose = "walk_0%d" % (int(floor(_pos / 52.0)) % 4)
	var y := GROUND_Y + _jump_y()
	_shield_lines.visible = _shield > 0.0
	if _shield > 0.0:
		var fade := Ez.seg(_shield, 0.0, 0.2) * Ez.seg(SHIELD_TIME - _shield, 0.0, 0.2)
		_shield_lines.modulate.a = 0.7 * fade
		for k in _shield_lines.get_child_count():
			var line: Node2D = _shield_lines.get_child(k)
			line.position.x = 1400.0 - fmod(t * 2600.0 + k * 397.0, 1700.0)
	_bo.sprite = Art.kid("bo", pose)
	_bo.position = Vector2(KID_X, y)
	_shield_fill.visible = _shield > 0.0
	_shield_ring.visible = _shield > 0.0
	if _shield > 0.0:
		var strength := minf(1.0, _shield / 0.2)
		var center := Vector2(KID_X, y - 78.0)
		_shield_fill.position = center
		_shield_fill.modulate.a = strength
		_shield_ring.position = center
		_shield_ring.rotation = t * 3.8
		_shield_ring.modulate.a = 0.9 * strength
	_hearts.visible = won
	_hearts.time = t - _won_at


func _refresh_obstacle(o: Dictionary) -> void:
	var sx: float = KID_X + o.wx - _pos
	var on_screen := sx >= -220.0 and sx <= 1480.0
	o.node.visible = on_screen
	if o.has("badge"):
		o.badge.visible = on_screen and not o.used and sx < 1280.0
		o.badge.position = Vector2(sx + 46.0, 380.0)
	if not on_screen:
		return
	var alpha := 1.0
	var rot := 0.0
	var dy := 0.0
	var knock_p: float = Ez.seg(o.knock, 0.0, 0.45)
	if o.knock > 0.0:
		alpha = 1.0 - knock_p
		rot = -0.4 * knock_p
		dy = -80.0 * sin(knock_p * PI)
	if o.name == "helper" and o.used:
		dy = -10.0 * absf(sin(t * 10.0))
	o.node.position = Vector2(sx + (160.0 * knock_p if o.knock > 0.0 else 0.0), GROUND_Y + dy)
	o.node.rotation = rot
	o.node.modulate.a = alpha


func _jump_y() -> float:
	return -JUMP_HEIGHT * sin(PI * _jump_t / JUMP_TIME) if _jump_t >= 0.0 else 0.0


func _jump() -> void:
	if play.phase == "play" and _jump_t < 0.0:
		_jump_t = 0.0
		Sound.sfx("boing", 0.55)
