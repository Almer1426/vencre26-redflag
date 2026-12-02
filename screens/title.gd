class_name Title
extends Screen
## Title screen: logo, tagline, hearts, the MAIN button and the five kids bouncing in.

@onready var _sparkles: Node2D = $Sparkles
@onready var _logo: Logo = $Logo
@onready var _tagline: Text2D = $Tagline
@onready var _hearts: Node2D = $Hearts
@onready var _play_button: PillButton = $PlayButton
@onready var _best: Text2D = $Best
@onready var _kids: Node2D = $Kids
@onready var _sound_toggle: SoundToggle = $SoundToggle
@onready var _keys_hint: Text2D = $KeysHint


func _ready() -> void:
	# Keyboard hints only make sense where there is a keyboard.
	_keys_hint.visible = not OS.has_feature("mobile")


func enter() -> void:
	Sound.loop("music", "music_menu", 0.35)
	Sound.loop("amb", "")


func on_down(pos: Vector2) -> void:
	if _sound_toggle.is_hit(pos):
		Sound.set_muted(not Sound.muted)
		return
	if _play_button.contains(pos):
		Sound.sfx("pop", 0.7)
		Run.start_run()


func on_key() -> void:
	Run.start_run()


func refresh() -> void:
	for k in _sparkles.get_child_count():
		var sparkle: Node2D = _sparkles.get_child(k)
		var a := k / 10.0 * PI * 2.0 + t * 0.15
		var r := 330.0 + 20.0 * sin(t * 1.3 + k)
		sparkle.position = Vector2(640.0 + cos(a) * r * 1.5, 250.0 + sin(a) * r * 0.55)
		sparkle.scale = Vector2.ONE * (0.45 + 0.15 * sin(t * 3.0 + k))
	_logo.time = t
	_logo.scale = Vector2.ONE * lerpf(0.6, 0.85, Ez.ease_back(Ez.seg(t, 0.0, 0.4), 1.6))
	_tagline.modulate.a = Ez.seg(t, 0.2, 0.5)
	for i in _hearts.get_child_count():
		var hp := Ez.ease_back(Ez.seg(t, 0.35 + 0.08 * i, 0.55 + 0.08 * i), 2.2)
		var heart: Node2D = _hearts.get_child(i)
		heart.visible = hp > 0.0
		heart.scale = Vector2.ONE * 0.6 * hp
	_play_button.scale = Vector2.ONE * (1.0 + 0.03 * sin(t * 5.0))
	_best.visible = Run.best > 0
	_best.text = "Rekor: %d" % Run.best
	for i in _kids.get_child_count():
		var kid: ArtSprite = _kids.get_child(i)
		var p := Ez.seg(t, 0.2 + 0.12 * i, 0.75 + 0.12 * i)
		kid.position.y = lerpf(-60.0, 664.0, Ez.ease_bounce(p))
		kid.sprite = Art.kid(Palette.KIDS[i], Art.idle_pose(t, i * 0.13))
