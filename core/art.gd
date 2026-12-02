class_name Art
## Lookup for the sprites extracted from the web build, plus background preloading.
##
## The web build rasterises every sprite at boot. Keeping all 213 textures resident would
## cost ~170 MB of GPU memory on a phone, so screens load what they use and the next
## mini-game is preloaded in the background while the score screen is showing (`warm`).

const ART_DIR := "res://assets/art/"

## Strong references for textures drawn immediately (Gfx.sprite). A draw command does not
## keep its texture alive, so without this the texture is freed before the frame renders.
## Only small UI sprites go through here; scene sprites are held by their ArtSprite node.
static var _held := {}
## Preloaded textures for the upcoming screen, kept alive until the next `warm` call.
static var _warm := {}
## Sprite -> resource path still loading in the background.
static var _pending := {}


static func texture(sprite: String) -> Texture2D:
	if _pending.has(sprite):
		# Blocks only if the background load has not finished yet.
		var tex := ResourceLoader.load_threaded_get(_pending[sprite]) as Texture2D
		_pending.erase(sprite)
		_warm[sprite] = tex
		return tex
	return load(ART_DIR + sprite + ".svg") as Texture2D


static func held_texture(sprite: String) -> Texture2D:
	var tex: Texture2D = _held.get(sprite)
	if tex == null:
		tex = texture(sprite)
		_held[sprite] = tex
	return tex


## Starts loading every sprite matching `patterns` (globs such as "kid_nita_*") in the
## background and releases the previous preload set.
static func warm(patterns: Array) -> void:
	collect(true)
	var keep := {}
	for sprite in expand(patterns):
		if _warm.has(sprite):
			keep[sprite] = _warm[sprite]
			continue
		var path: String = ART_DIR + sprite + ".svg"
		var err := ResourceLoader.load_threaded_request(path, "Texture2D")
		if err == OK:
			_pending[sprite] = path
		else:
			push_warning("Could not preload %s (error %d)" % [path, err])
	_warm = keep


## Moves finished background loads into the preload set. With `wait`, also blocks on the
## unfinished ones (used before a new set replaces the old one).
static func collect(wait: bool = false) -> void:
	for sprite in _pending.keys():
		var path: String = _pending[sprite]
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED or (wait and status == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
			_warm[sprite] = ResourceLoader.load_threaded_get(path)
			_pending.erase(sprite)
		elif status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			push_warning("Background load of %s failed" % path)
			_pending.erase(sprite)


static func release_held() -> void:
	collect(true)
	_held.clear()
	_warm.clear()


static func expand(patterns: Array) -> PackedStringArray:
	var names := PackedStringArray()
	for sprite in AssetIndex.SPRITES:
		for pattern in patterns:
			if sprite.match(pattern):
				names.append(sprite)
				break
	return names


static func has(sprite: String) -> bool:
	return AssetIndex.SPRITES.has(sprite)


## Sprite rect in design units, relative to its anchor point.
static func rect(sprite: String) -> Rect2:
	var g: Array = AssetIndex.SPRITES[sprite]
	return Rect2(-g[2], -g[3], g[0], g[1])


static func kid(kid_name: String, pose: String) -> String:
	return "kid_%s_%s" % [kid_name, pose]


static func adult(adult_name: String) -> String:
	return "masked_idle_00" if adult_name == "masked" else "adult_" + adult_name


## Two-frame idle at 4 fps (web `idleFr`).
static func idle_pose(t: float, offset: float = 0.0) -> String:
	return "idle_0%d" % (int(floor((t + offset) * 4.0)) % 2)


## Four-frame walk cycle (web `walkFr`).
static func walk_pose(t: float, fps: float = 10.0) -> String:
	return "walk_0%d" % (int(floor(t * fps)) % 4)
