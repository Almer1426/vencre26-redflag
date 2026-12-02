class_name Gfx
## Drawing primitives of game.js (spr, txt, fillRR, circle, ring) for use inside `_draw()`.
## Positions are in the calling node's local space.

static var _box: StyleBoxFlat


## Drops the shared style box so nothing is reported as leaked when the app quits.
static func release() -> void:
	_box = null


static func sprite(ci: CanvasItem, sprite_name: String, pos: Vector2, scale: float = 1.0,
		alpha: float = 1.0, rotation: float = 0.0) -> void:
	if alpha <= 0.003:
		return
	ci.draw_set_transform(pos, rotation, Vector2(scale, scale))
	ci.draw_texture_rect(Art.held_texture(sprite_name), Art.rect(sprite_name), false,
			Color(1, 1, 1, minf(alpha, 1.0)))
	ci.draw_set_transform(Vector2.ZERO)


## Text with its baseline at `pos.y`; `align` is where `pos.x` sits (web `txt()`).
static func text(ci: CanvasItem, s: String, pos: Vector2, size: int, color: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, weight: int = 700,
		shadow: Color = Color(0, 0, 0, 0), font: Font = null) -> void:
	if font == null:
		font = Fonts.face(weight)
	var x := pos.x
	if align != HORIZONTAL_ALIGNMENT_LEFT:
		var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		x -= w * (0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else 1.0)
	if shadow.a > 0.0:
		ci.draw_string(font, Vector2(x + 3, pos.y + 5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, shadow)
	ci.draw_string(font, Vector2(x, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Filled rounded rectangle; the radius is clamped to half the shorter side like canvas arcTo.
static func round_rect(ci: CanvasItem, rect: Rect2, radius: float, color: Color) -> void:
	if color.a <= 0.0:
		return
	if _box == null:
		_box = StyleBoxFlat.new()
		_box.anti_aliasing = true
	_box.bg_color = color
	_box.set_corner_radius_all(int(round(minf(radius, minf(rect.size.x, rect.size.y) / 2.0))))
	ci.draw_style_box(_box, rect)


## Rounded-rectangle stroke centred on the outline, like canvas `stroke()`.
static func round_rect_outline(ci: CanvasItem, rect: Rect2, radius: float, color: Color,
		width: float) -> void:
	var points := round_rect_points(rect, radius)
	points.append(points[0])
	ci.draw_polyline(points, color, width, true)


static func round_rect_points(rect: Rect2, radius: float, steps: int = 8) -> PackedVector2Array:
	var r := minf(radius, minf(rect.size.x, rect.size.y) / 2.0)
	var corners := [
		[rect.position + Vector2(rect.size.x - r, r), -PI / 2.0],
		[rect.end - Vector2(r, r), 0.0],
		[rect.position + Vector2(r, rect.size.y - r), PI / 2.0],
		[rect.position + Vector2(r, r), PI],
	]
	var points := PackedVector2Array()
	for corner in corners:
		for i in steps + 1:
			points.append(corner[0] + Vector2.from_angle(corner[1] + PI / 2.0 * i / steps) * r)
	return points


static func circle(ci: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	if color.a > 0.0:
		ci.draw_circle(center, radius, color, true, -1.0, true)


static func ring(ci: CanvasItem, center: Vector2, radius: float, color: Color, width: float) -> void:
	if color.a > 0.0:
		ci.draw_arc(center, radius, 0.0, TAU, maxi(24, int(radius * 0.8)), color, width, true)


## Stroke with round caps and joins (canvas lineCap/lineJoin = 'round').
static func round_polyline(ci: CanvasItem, points: PackedVector2Array, color: Color, width: float) -> void:
	ci.draw_polyline(points, color, width, true)
	for p in points:
		ci.draw_circle(p, width / 2.0, color, true, -1.0, true)
