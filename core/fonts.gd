class_name Fonts
## Poppins Bold (700) and Medium (500), the two faces embedded in the web build.

const BOLD: FontFile = preload("res://assets/fonts/poppins_bold.ttf")
const MEDIUM: FontFile = preload("res://assets/fonts/poppins_medium.ttf")


static func face(weight: int) -> Font:
	return MEDIUM if weight == 500 else BOLD


## Advance width of a single line (web `tw()`).
static func width(text: String, size: int, weight: int = 700) -> float:
	return face(weight).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
