@tool
class_name Text2D
extends Node2D
## One line of Poppins text. The node origin is the text baseline and `align` decides
## whether the origin is the left edge, centre or right edge (canvas `fillText`).

@export var text := "":
	set(value):
		if value == text:
			return
		text = value
		queue_redraw()
@export var font_size := 32:
	set(value):
		font_size = value
		queue_redraw()
@export_enum("Bold:700", "Medium:500") var weight := 700:
	set(value):
		weight = value
		_font = null
		queue_redraw()
@export var color := Color.WHITE:
	set(value):
		color = value
		queue_redraw()
@export var align := HORIZONTAL_ALIGNMENT_CENTER:
	set(value):
		align = value
		queue_redraw()
## Drawn first at offset (3, 5); fully transparent means no shadow.
@export var shadow := Color(0, 0, 0, 0):
	set(value):
		shadow = value
		queue_redraw()
@export var letter_spacing := 0:
	set(value):
		letter_spacing = value
		_font = null
		queue_redraw()

var _font: Font


func _draw() -> void:
	if text.is_empty():
		return
	Gfx.text(self, text, Vector2.ZERO, font_size, color, align, weight, shadow, _get_font())


func _get_font() -> Font:
	if _font == null:
		_font = Fonts.face(weight)
		if letter_spacing != 0:
			var spaced := FontVariation.new()
			spaced.base_font = _font
			spaced.spacing_glyph = letter_spacing
			_font = spaced
	return _font
