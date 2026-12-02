@tool
class_name ArtSprite
extends Node2D
## One sprite from the web art set, drawn at its design size around its anchor point
## (feet for characters, centre for icons), exactly like the web `spr()`.
## Use position/rotation/scale/modulate as usual; a negative scale.x mirrors it.

@export var sprite := "":
	set(value):
		if value == sprite:
			return
		sprite = value
		_texture = Art.texture(value) if Art.has(value) else null
		queue_redraw()

var _texture: Texture2D


func _draw() -> void:
	if _texture != null:
		draw_texture_rect(_texture, Art.rect(sprite), false)


func _validate_property(property: Dictionary) -> void:
	if property.name == "sprite":
		property.hint = PROPERTY_HINT_ENUM_SUGGESTION
		property.hint_string = ",".join(AssetIndex.SPRITES.keys())
