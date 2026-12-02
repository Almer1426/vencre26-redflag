extends MiniGame
## 4 "Pintu Rumah": someone knocks. Peek through the window, match the visitor with the photos
## on the wall, then open (people you know) or lock (strangers).

## [frame sprite, who is in the photo]
const PHOTOS := [["frame_a", "carer"], ["frame_b", "teacher"], ["frame_c", "helper"]]
const BUTTONS := {"lock": Vector2(870, 622), "peek": Vector2(1010, 622), "open": Vector2(1150, 622)}
const BUTTON_REACH := 62.0
const KNOCKS := [0.0, 0.3]
const DOOR_X := 446.0
const DOOR_Y := 38.0

var _known := false
var _who := ""
var _photo := -1
var _peek_at := -1.0
var _open_at := -1.0
var _lock_at := -1.0
var _won_at := -1.0
var _pressed := ""
var _press_at := -1.0
var _knocked := {}

@onready var _photos: Node2D = $Photos
@onready var _door_closed: ArtSprite = $DoorClosed
@onready var _padlock: ArtSprite = $Padlock
@onready var _door_open: Node2D = $DoorOpen
@onready var _door_clip: Control = $DoorOpen/Clip
@onready var _door_visitor: ArtSprite = $DoorOpen/Clip/Visitor
@onready var _door_hearts: FloatHearts = $DoorOpen/Hearts
@onready var _window_closed: ArtSprite = $WindowClosed
@onready var _window_open: Node2D = $WindowOpen
@onready var _window_clip: Control = $WindowOpen/Clip
@onready var _window_visitor: ArtSprite = $WindowOpen/Clip/Visitor
@onready var _window_badge: ArtSprite = $WindowOpen/Badge
@onready var _buttons: Node2D = $Buttons
@onready var _knock_labels := [$Knock0, $Knock1]


func make() -> void:
	_known = Ez.random() < 0.5
	if _known:
		_who = Ez.pick(["carer", "teacher", "helper"])
	else:
		_who = Ez.pick(["unknown", "unknown_cap", "masked"])
	for i in PHOTOS.size():
		if PHOTOS[i][1] == _who:
			_photo = i


func _ready() -> void:
	_door_visitor.sprite = Art.adult(_who)
	_window_visitor.sprite = Art.adult(_who)


func update_game(dt: float) -> void:
	t += dt
	if play.phase == "win" and _won_at < 0.0:
		_won_at = t
	if play.phase == "play":
		for k in KNOCKS:
			if not _knocked.has(k) and t >= k:
				_knocked[k] = true
				Sound.sfx("knock", 0.9)


func on_down(pos: Vector2) -> void:
	if play.phase != "play":
		return
	if _is_hit("peek", pos) and _peek_at < 0.0:
		_peek_at = t
		_press("peek")
		Sound.sfx("whoosh", 0.6)
	elif _is_hit("open", pos):
		_press("open")
		_open_at = t
		if _known:
			Sound.sfx("door_slam", 0.4, 1.4)
			play.win()
		else:
			Sound.sfx("buzz_wrong", 0.5)
			play.fail("claw")
	elif _is_hit("lock", pos):
		_press("lock")
		_lock_at = t
		Sound.sfx("pop", 0.8, 0.7)
		if not _known:
			play.win()
		else:
			play.fail("soft", "Itu orang yang kamu kenal! Cocokkan dengan foto.")


func refresh() -> void:
	var shake_x := 0.0
	for k in KNOCKS:
		shake_x += Ez.shake(t, k, 0.25, 7.0).x
	_refresh_photos()
	var door_open := _open_at >= 0.0 and _known
	_door_open.visible = door_open
	_door_closed.visible = not door_open
	_padlock.visible = not door_open and _lock_at >= 0.0
	if door_open:
		var since := t - _open_at
		var bounce := -20.0 * absf(sin(since * 9.0)) * exp(-since * 2.5)
		_door_visitor.position = Vector2(690, 606.0 + bounce) - _door_clip.position
		_door_hearts.time = since
	else:
		_door_closed.position.x = DOOR_X + shake_x
		if _lock_at >= 0.0:
			_padlock.position = Vector2(DOOR_X + 341.0 * 0.97 + shake_x, DOOR_Y + 310.0 * 0.97)
			_padlock.scale = Vector2.ONE * 1.15 * Ez.ease_back(Ez.seg(t, _lock_at, _lock_at + 0.2), 2.0)
	var window_shut := _peek_at < 0.0 or door_open
	_window_closed.visible = window_shut
	_window_open.visible = not window_shut
	if not window_shut:
		var leave := 300.0 * Ez.ease_in(Ez.seg(t, _lock_at + 0.15, _lock_at + 0.6)) if _lock_at >= 0.0 else 0.0
		_window_visitor.position = Vector2(1040.0 + leave, 520) - _window_clip.position
		_window_badge.visible = not _known
		_window_badge.scale = Vector2.ONE * Ez.ease_back(Ez.seg(t, _peek_at + 0.3, _peek_at + 0.55), 2.0)
	_refresh_buttons()
	_refresh_knocks()


func _refresh_photos() -> void:
	for i in _photos.get_child_count():
		var photo: Node2D = _photos.get_child(i)
		var highlight: Node2D = photo.get_node("Highlight")
		var badge: ArtSprite = photo.get_node("Badge")
		var matched := _peek_at >= 0.0 and _known and i == _photo
		var q := Ez.seg(t, _peek_at + 0.25, _peek_at + 0.5) if matched else 0.0
		highlight.visible = matched
		highlight.modulate.a = q
		badge.visible = q > 0.0
		badge.scale = Vector2.ONE * 0.9 * Ez.ease_back(Ez.seg(t, _peek_at + 0.35, _peek_at + 0.6), 2.0)


func _refresh_buttons() -> void:
	var fade := 1.0
	if play.phase != "play" and play.phase != "intro":
		fade = 1.0 - Ez.seg(play.rt, 0.0, 0.2)
	_buttons.modulate.a = fade
	for key in BUTTONS:
		var button: Node2D = _buttons.get_node(String(key).capitalize())
		var press := 1.0 - Ez.seg(t, _press_at, _press_at + 0.25) if _pressed == key else 0.0
		var s := 1.0 - 0.08 * press
		button.get_node("Shadow").radius = 54.0 * s
		button.get_node("Face").radius = 54.0 * s
		button.get_node("Icon").scale = Vector2.ONE * (0.95 * s if key == "lock" else s)
		if key == "peek":
			var ring: Ring2D = button.get_node("Ring")
			ring.visible = _peek_at < 0.0 and play.phase == "play"
			ring.radius = 60.0 + 6.0 * sin(t * 8.0)


func _refresh_knocks() -> void:
	for i in KNOCKS.size():
		var k: float = KNOCKS[i]
		var label: Node2D = _knock_labels[i]
		var p := Ez.seg(t, k, k + 0.55)
		label.visible = p > 0.0 and p < 1.0
		label.scale = Vector2.ONE * Ez.ease_back(Ez.seg(t, k, k + 0.16), 2.4)
		label.modulate.a = 1.0 - Ez.seg(t, k + 0.35, k + 0.55)


func _is_hit(key: String, pos: Vector2) -> bool:
	return pos.distance_to(BUTTONS[key]) < BUTTON_REACH


func _press(key: String) -> void:
	_pressed = key
	_press_at = t
