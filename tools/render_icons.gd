extends SceneTree
## Rasterises the icon SVGs into the PNG sizes Android and Google Play ask for.
## Run from the project root:
##   godot --headless --path . --script res://tools/render_icons.gd

const OUTPUTS := [
	# [source svg, output png, size in px]
	["res://icon.svg", "res://assets/icon/main_192.png", 192],
	["res://assets/icon/adaptive_foreground.svg", "res://assets/icon/adaptive_foreground_432.png", 432],
	["res://assets/icon/adaptive_background.svg", "res://assets/icon/adaptive_background_432.png", 432],
	["res://assets/icon/adaptive_monochrome.svg", "res://assets/icon/adaptive_monochrome_432.png", 432],
	# Play Console "App icon": 512 x 512 PNG.
	["res://icon.svg", "res://build/store/icon_512.png", 512],
]


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/store"))
	for output in OUTPUTS:
		var svg := FileAccess.get_file_as_string(output[0])
		if svg.is_empty():
			push_error("Cannot read %s" % output[0])
			continue
		var image := Image.new()
		# All icon sources use a 432 x 432 canvas.
		var err := image.load_svg_from_string(svg, float(output[2]) / 432.0)
		if err != OK:
			push_error("Cannot rasterise %s (error %d)" % [output[0], err])
			continue
		err = image.save_png(ProjectSettings.globalize_path(output[1]))
		if err != OK:
			push_error("Cannot write %s (error %d)" % [output[1], err])
			continue
		print("%s -> %s (%dx%d)" % [output[0], output[1], image.get_width(), image.get_height()])
	quit()
