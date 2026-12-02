extends MiniGame
## 6 "Jemputan Sekolah": three cars pull up at school. Tap Mum's car (Mum at the wheel and a
## heart sticker); the other drivers are strangers, some holding out sweets.

const CAR_SCENE := preload("res://minigames/pickup/pickup_car.tscn")
const SLOTS := [252.0, 612.0, 972.0]
const COLORS := ["blue", "orange", "purple", "green", "white"]
const CAR_SCALE := 0.95
## Portrait on the reminder card is clipped to this circle (card-local units).
const PORTRAIT_CENTER := Vector2(44, 42)
const PORTRAIT_RADIUS := 30.0
const PORTRAIT_ORIGIN := Vector2(14, 12)
const PORTRAIT_SIZE := 60.0

var _cars: Array[Dictionary] = []
var _chosen := -1
var _won_at := -1.0
var _arrived_sfx := false
var _drove := false

@onready var _tomas: ArtSprite = $Tomas
@onready var _car_layer: Node2D = $Cars
@onready var _hearts: FloatHearts = $Hearts
@onready var _reminder: Node2D = $Reminder
@onready var _portrait: Polygon2D = $Reminder/Portrait


func make() -> void:
	var colors := Ez.shuffle(COLORS.duplicate())
	var right := int(floor(Ez.random() * 3.0))
	var strangers := Ez.shuffle(["unknown", "unknown_cap", "masked"])
	var order := Ez.shuffle([0, 1, 2])
	for i in SLOTS.size():
		var is_parent := i == right
		var driver: String = "carer" if is_parent else strangers.pop_back()
		var offer := not is_parent and Ez.random() < 0.6
		_cars.append({"cx": SLOTS[i], "color": colors[i], "parent": is_parent, "driver": driver,
				"arrive": 0.1 + order.find(i) * 0.22, "offer": offer, "x": SLOTS[i] + 1400.0,
				"roll": 0.0, "wrong": -1.0})


func _ready() -> void:
	for c in _cars:
		var node := CAR_SCENE.instantiate()
		_car_layer.add_child(node)
		c.node = node
	_build_portrait()


func update_game(dt: float) -> void:
	t += dt
	if not _arrived_sfx and play.phase == "play":
		_arrived_sfx = true
		Sound.sfx("engine_arrive", 0.45)
	if play.phase == "win" and _won_at < 0.0:
		_won_at = t
	for i in _cars.size():
		var c := _cars[i]
		var next_x := _car_x(i)
		c.roll += absf(next_x - c.x)
		c.x = next_x
	if _won_at >= 0.0 and t - _won_at > 1.55 and not _drove:
		_drove = true
		Sound.sfx("engine_drive_away", 0.5)


func on_down(pos: Vector2) -> void:
	if play.phase != "play":
		return
	for i in _cars.size():
		var c := _cars[i]
		if absf(pos.x - c.x) < 150.0 * CAR_SCALE and pos.y > 520.0 and pos.y < 720.0 and t > c.arrive + 0.3:
			_chosen = i
			if c.parent:
				Sound.sfx("car_horn", 0.35)
				play.win()
			else:
				c.wrong = t
				Sound.sfx("buzz_wrong", 0.5)
				play.fail("claw")
			return


func refresh() -> void:
	var won := _won_at >= 0.0
	var wt := t - _won_at
	_refresh_tomas(won, wt)
	for i in _cars.size():
		_refresh_car(i, won, wt)
	_hearts.visible = won
	if won:
		_hearts.position = Vector2(_cars[_chosen].x + 100.0, 560)
		_hearts.time = wt
	_reminder.visible = play.phase != "intro"
	_reminder.modulate.a = Ez.seg(t, 0.0, 0.25) * (1.0 - Ez.seg(wt, 0.0, 0.3) if won else 1.0)
	_reminder.position = Vector2(44, 136 if play.t < 2.3 else 40)


func _refresh_tomas(won: bool, wt: float) -> void:
	var x := 232.0
	var pose := Art.idle_pose(t)
	var tuck := 0.0
	if won:
		x = lerpf(232.0, _cars[_chosen].x - 90.0, Ez.ease_in_out(Ez.seg(wt, 0.0, 0.75)))
		pose = Art.walk_pose(wt) if wt < 0.75 else "react_safe"
		tuck = Ez.seg(wt, 0.95, 1.2)
	elif play.phase == "fail":
		pose = "react_uhoh"
	_tomas.sprite = Art.kid("tomas", pose)
	_tomas.position = Vector2(x, 588.0 - 10.0 * tuck)
	_tomas.scale = Vector2.ONE * 0.9 * (1.0 - 0.12 * tuck)
	_tomas.modulate.a = 1.0 - tuck


func _refresh_car(i: int, won: bool, wt: float) -> void:
	var c := _cars[i]
	var node: Node2D = c.node
	node.visible = c.x <= 1500.0
	if not node.visible:
		return
	var chosen := i == _chosen
	var frame := int(floor(c.roll / 37.0)) % 4
	var arm := -1
	if c.offer and t > c.arrive + 0.9 and not (won and chosen):
		var offered: float = t - c.arrive - 0.95
		if offered > 0.0:
			frame = 4 if offered < 0.12 else 5
			arm = mini(2, int(floor((offered - 0.12) / 0.08)))
	if won and chosen:
		var d := wt - 0.75
		if d > 0.0 and d < 0.75:
			if d < 0.08:
				frame = 6
			elif d < 0.16:
				frame = 7
			elif d < 0.55:
				frame = 8
			elif d < 0.63:
				frame = 7
			else:
				frame = 6
	var bounce := -5.0 * absf(sin(wt * 10.0)) if c.parent and won else 0.0
	node.show_car(c.x, c.color, frame, c.driver, bounce, c.parent, arm)
	if chosen and won and wt < 1.6:
		node.show_chosen(c.x, 0.75 + 0.25 * sin(t * 12.0), Ez.ease_back(Ez.seg(wt, 0.0, 0.2), 2.0))
	if c.wrong >= 0.0:
		node.show_wrong(c.x, Ez.ease_back(Ez.seg(t, c.wrong, c.wrong + 0.2), 2.0))


func _car_x(i: int) -> float:
	var c := _cars[i]
	var x: float = c.cx + 1400.0 * (1.0 - Ez.ease_out(Ez.seg(t, c.arrive, c.arrive + 0.85)))
	if i == _chosen and _won_at >= 0.0:
		x -= 1700.0 * Ez.ease_in(Ez.seg(t - _won_at, 1.6, 2.3))
	return x


func _build_portrait() -> void:
	var texture := Art.texture("portrait_carer")
	var to_uv := Vector2(texture.get_width(), texture.get_height()) / PORTRAIT_SIZE
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 48:
		var p := PORTRAIT_CENTER + Vector2.from_angle(TAU * i / 48.0) * PORTRAIT_RADIUS
		points.append(p)
		uvs.append((p - PORTRAIT_ORIGIN) * to_uv)
	_portrait.texture = texture
	_portrait.polygon = points
	_portrait.uv = uvs
