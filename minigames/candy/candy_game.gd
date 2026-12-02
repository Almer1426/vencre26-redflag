extends MiniGame
## 5 "Jangan Ambil Permen": a stranger offers a candy that gets more and more tempting.
## Any tap reaches for it and loses; holding out until the timer ends wins. The fail shows
## an empty van driving off, never the child being taken.

const OFFER_POS := Vector2(900, 640)
const OFFER_SCALE := 1.45
const CANDY_POS := Vector2(900 - 126 * 1.45, 640 - 134 * 1.45)
const ARM_BASE := Vector2(520, 860)
const SPARKLE_OFFSETS := [Vector2(-95, -60), Vector2(88, -40), Vector2(-80, 70), Vector2(90, 78)]
const GRAB_TIME := 0.32

var _grab := -1.0
var _won_at := -1.0

@onready var _normal: Node2D = $Normal
@onready var _offer: ArtSprite = $Normal/Offer
@onready var _lure: Node2D = $Normal/Lure
@onready var _lure_ring: Ring2D = $Normal/Lure/Ring
@onready var _sparkles: Node2D = $Normal/Lure/Sparkles
@onready var _candy: ArtSprite = $Normal/Candy
@onready var _arm: ArtSprite = $Normal/Arm
@onready var _flash: ColorRect = $Normal/Flash
@onready var _warning: Node2D = $Normal/Warning
@onready var _van_layer: Node2D = $Van
@onready var _smoke: Node2D = $Van/Smoke
@onready var _van: ArtSprite = $Van/Vehicle


func start() -> void:
	Sound.loop("amb", "heartbeat", 0.5)


func stop() -> void:
	Sound.loop("amb", "")


func update_game(dt: float) -> void:
	t += dt
	if play.phase == "win" and _won_at < 0.0:
		_won_at = t
		Sound.loop("amb", "")
	if _grab >= 0.0:
		_grab += dt
		if _grab >= GRAB_TIME and play.phase == "play":
			Sound.loop("amb", "")
			Sound.sfx("fail_scratch", 0.8)
			play.fail("van")


func on_down(_pos: Vector2) -> void:
	if play.phase == "play" and _grab < 0.0:
		_grab = 0.0
		Sound.sfx("tap", 0.6)


func refresh() -> void:
	_normal.visible = true
	_van_layer.visible = false
	var won := _won_at >= 0.0
	var away := Ez.seg(t - _won_at, 0.15, 1.0) if won else 0.0
	_offer.sprite = "offer_%d" % (int(floor(t * 2.5)) % 2)
	_offer.position.x = OFFER_POS.x + 520.0 * Ez.ease_in(away)
	_offer.modulate.a = 1.0 - away
	var candy_pos := Vector2(CANDY_POS.x + 520.0 * Ez.ease_in(away), CANDY_POS.y)
	var ramp := Ez.seg(t, 0.3, 3.6) if play.phase == "play" else 0.0
	_lure.visible = not won
	if not won:
		_refresh_lure(candy_pos, ramp)
	_candy.position = candy_pos
	_candy.rotation = deg_to_rad(7.0 * sin((1.6 * t + 3.0 * ramp * ramp) * TAU))
	_candy.scale = Vector2.ONE * OFFER_SCALE * (1.0 + 0.06 * ramp * sin(t * 9.0))
	_candy.modulate.a = 1.0 - away
	_arm.visible = _grab >= 0.0
	_flash.visible = false
	if _grab >= 0.0:
		var reach := Ez.ease_out(Ez.seg(_grab, 0.0, 0.3))
		var to_candy := candy_pos - ARM_BASE
		var dist := to_candy.length()
		_arm.position = ARM_BASE - to_candy / dist * (1.0 - reach) * 470.0
		_arm.rotation = atan2(to_candy.x, -to_candy.y)
		_arm.scale = Vector2.ONE * dist / 376.0
		var flash := Ez.seg(_grab, 0.25, 0.3) * (1.0 - Ez.seg(_grab, 0.32, 0.45))
		_flash.visible = flash > 0.0
		_flash.color.a = flash
	_warning.visible = play.phase == "play"
	_warning.scale = Vector2.ONE * (1.0 + 0.06 * sin(t * 10.0))


func refresh_van(rt: float) -> void:
	_normal.visible = false
	_van_layer.visible = true
	var drive := Ez.seg(rt, 0.85, 1.85)
	var van_x := 760.0 + 1500.0 * Ez.ease_in(drive)
	_smoke.visible = drive > 0.0
	for k in _smoke.get_child_count():
		var puff: Circle2D = _smoke.get_child(k)
		var pp := fmod(rt * 3.0 + k * 0.25, 1.0)
		puff.position = Vector2(van_x - 300.0 - 60.0 * pp, 560.0 - 20.0 * pp)
		puff.radius = 10.0 + 16.0 * pp
		puff.modulate.a = 1.0 - pp
	_van.sprite = "van_open" if rt < 0.55 else "van_closed"
	_van.position = Vector2(van_x + Ez.shake(rt, 0.55, 0.3, 6.0).x, 600)


func _refresh_lure(candy_pos: Vector2, ramp: float) -> void:
	_lure_ring.visible = t > 1.2
	if _lure_ring.visible:
		var q := fmod((t - 1.2) * 1.2, 1.0)
		_lure_ring.position = candy_pos
		_lure_ring.radius = 60.0 + 70.0 * q
		_lure_ring.width = 8.0 * (1.0 - q) + 1.0
		_lure_ring.modulate.a = 1.0 - q
	for k in _sparkles.get_child_count():
		var sparkle: Node2D = _sparkles.get_child(k)
		var glint := 0.5 + 0.5 * sin(t * (5.0 + 4.0 * ramp) + k * 1.7)
		sparkle.position = candy_pos + SPARKLE_OFFSETS[k]
		sparkle.scale = Vector2.ONE * (0.55 + 0.35 * glint)
		# Canvas ignores alpha > 1, which leaves it at 1.
		sparkle.modulate.a = minf(1.0, 0.3 + 0.7 * glint * (0.4 + ramp))
