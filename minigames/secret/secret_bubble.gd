extends Node2D
## One floating bubble of "Jaga Rahasia" carrying a piece of personal info.

@onready var _shell: ArtSprite = $Shell
@onready var _icon: ArtSprite = $Icon
@onready var _sparkles: Node2D = $Sparkles


## Still floating; `grow` is the 0..1 pop-in scale.
func show_floating(icon_name: String, grow: float) -> void:
	_shell.visible = true
	_shell.sprite = "bubble_0"
	_shell.scale = Vector2.ONE * 0.8 * grow
	_icon.visible = true
	_icon.sprite = icon_name
	_icon.scale = Vector2.ONE * 0.71 * grow
	_sparkles.visible = false


## Burst animation, `pop_t` seconds after the tap.
func show_popping(pop_t: float) -> void:
	var frame := 1 + int(floor(pop_t * 14.0))
	_shell.visible = frame <= 4
	if _shell.visible:
		_shell.sprite = "bubble_%d" % frame
		_shell.scale = Vector2.ONE * 0.9
	_icon.visible = false
	var spread := Ez.seg(pop_t, 0.0, 0.3)
	_sparkles.visible = spread < 1.0
	for a in _sparkles.get_child_count():
		var sparkle: Node2D = _sparkles.get_child(a)
		var angle := a * PI / 2.0 + 0.6
		sparkle.position = Vector2(cos(angle), sin(angle)) * 60.0 * spread
		sparkle.modulate.a = 1.0 - spread
