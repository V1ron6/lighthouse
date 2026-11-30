extends RefCounted
## The game's own icon set (assets/icons/*.svg, white strokes so they can be tinted).

static func get_icon(name: String) -> Texture2D:
	var path := "res://assets/icons/%s.svg" % name
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null
