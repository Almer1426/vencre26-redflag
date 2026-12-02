class_name ClawCutaway
extends Node2D
## Fail cutaway: the masked figure's claw snaps up a bubble in the dark (web `drawClaw`).
## Per the art spec, a child is never shown being grabbed; the camera cuts to this instead.

@onready var _devour: ArtSprite = $Devour


## `rt` counts from the moment the cutaway appears.
func show_time(rt: float) -> void:
	_devour.sprite = "devour_%d" % mini(7, int(floor(maxf(0.0, rt - 0.03) * 10.0)))
	_devour.position = Vector2(640, 690) + Ez.shake(rt, 0.42, 0.3, 12.0)
