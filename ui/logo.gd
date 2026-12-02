@tool
class_name Logo
extends Node2D
## "RedFlag" wordmark with the waving flag (web `drawLogo`), centred on the node origin.
## Scale the node to size it.

## Drives the flag's eight-frame wave.
@export var time := 0.0:
	set(value):
		time = value
		queue_redraw()

var _spaced: FontVariation


func _draw() -> void:
	if _spaced == null:
		_spaced = FontVariation.new()
		_spaced.base_font = Fonts.BOLD
		_spaced.spacing_glyph = -2
	var red_w := Fonts.width("Red", 128)
	var total := 112.0 + red_w + Fonts.width("Flag", 128)
	var x0 := -total / 2.0
	Gfx.sprite(self, "flag_%d" % (int(floor(time * 9.0)) % 8), Vector2(x0 + 4, 0))
	Gfx.text(self, "Red", Vector2(x0 + 112, 40), 128, Palette.RED, HORIZONTAL_ALIGNMENT_LEFT, 700, Color(0, 0, 0, 0), _spaced)
	Gfx.text(self, "Flag", Vector2(x0 + 112 + red_w - 2, 40), 128, Palette.INK, HORIZONTAL_ALIGNMENT_LEFT, 700, Color(0, 0, 0, 0), _spaced)
