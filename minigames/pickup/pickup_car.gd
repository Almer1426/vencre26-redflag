extends Node2D
## One car of "Jemputan Sekolah", layered like the web build: back, driver, body frame,
## heart sticker (the carer's car only) and the arm offering sweets.

const CAR_Y := 710.0
const CAR_SCALE := 0.95
const BUBBLE_OFFSET := Vector2(96, 452 - 710)

@onready var _body: Node2D = $Body
@onready var _driver: ArtSprite = $Body/Driver
@onready var _shell: ArtSprite = $Body/Shell
@onready var _heart: ArtSprite = $Body/Heart
@onready var _arm: ArtSprite = $Body/Arm
@onready var _bubble: Node2D = $Bubble
@onready var _bubble_shape: Polygon2D = $Bubble/Shape
@onready var _highlight: RoundRect2D = $Highlight
@onready var _badge_ok: ArtSprite = $BadgeOk
@onready var _badge_no: ArtSprite = $BadgeNo


func _ready() -> void:
	_bubble_shape.polygon = _speech_bubble()


func show_car(x: float, color: String, frame: int, driver: String, bounce: float, is_parent: bool, arm: int) -> void:
	_body.position = Vector2(x, CAR_Y)
	_driver.sprite = "driver_" + driver
	_driver.position.y = bounce
	_shell.sprite = "car_%s_%d" % [color, frame]
	_heart.visible = is_parent
	_arm.visible = arm >= 0
	if arm >= 0:
		_arm.sprite = "car_arm_%d" % arm
	_bubble.visible = arm == 2
	_bubble.position = Vector2(x, CAR_Y) + BUBBLE_OFFSET
	_highlight.visible = false
	_badge_ok.visible = false
	_badge_no.visible = false


## Pulsing outline and tick on the carer's car once it is chosen.
func show_chosen(x: float, alpha: float, badge_scale: float) -> void:
	_highlight.visible = true
	_highlight.position = Vector2(x - 150.0 * CAR_SCALE - 10.0, CAR_Y - 145.0 * CAR_SCALE - 8.0)
	_highlight.modulate.a = alpha
	_show_badge(_badge_ok, x, badge_scale)


func show_wrong(x: float, badge_scale: float) -> void:
	_show_badge(_badge_no, x, badge_scale)


func _show_badge(badge: ArtSprite, x: float, badge_scale: float) -> void:
	badge.visible = true
	badge.position = Vector2(x, 560)
	badge.scale = Vector2.ONE * badge_scale


## The web build's speech-bubble path (16 px corners, tail at the bottom left).
func _speech_bubble() -> PackedVector2Array:
	var points := PackedVector2Array()
	points.append_array(_corner(Vector2(62, -38), -PI / 2.0))
	points.append_array(_corner(Vector2(62, 22), 0.0))
	points.append_array(PackedVector2Array([Vector2(-6, 38), Vector2(-28, 62), Vector2(-24, 38)]))
	points.append_array(_corner(Vector2(-62, 22), PI / 2.0))
	points.append_array(_corner(Vector2(-62, -38), PI))
	return points


func _corner(center: Vector2, start: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 9:
		points.append(center + Vector2.from_angle(start + PI / 2.0 * i / 8.0) * 16.0)
	return points
