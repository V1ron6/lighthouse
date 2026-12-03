extends Node
## Graphics quality and the FPS counter. Presets trade looks for speed on weak devices.
## Saved to user://graphics.cfg and applied at start-up and whenever changed.
##   Low     render at 60% size, no anti-aliasing (old laptops, cheap phones)
##   Medium  render at 80% size, no anti-aliasing
##   High    full size, 2x anti-aliasing
## Open the Settings panel (title screen or Audio console) to change it.

const PATH := "user://graphics.cfg"
const PRESETS := {
	"Low": {"scale": 0.6, "msaa": Viewport.MSAA_DISABLED},
	"Medium": {"scale": 0.8, "msaa": Viewport.MSAA_DISABLED},
	"High": {"scale": 1.0, "msaa": Viewport.MSAA_2X},
}
const ORDER: Array[String] = ["Low", "Medium", "High"]

var preset := "Medium"
var show_fps := false
var _label: Label


func _ready() -> void:
	_load()
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(8, 4)
	_label.add_theme_font_size_override("font_size", 16)
	_label.modulate = Color(0.6, 1.0, 0.7)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_label)
	apply()


func _process(_delta: float) -> void:
	_label.visible = show_fps
	if show_fps:
		_label.text = "%d fps" % Engine.get_frames_per_second()


func set_preset(preset_name: String) -> void:
	if PRESETS.has(preset_name):
		preset = preset_name
		apply()
		save()


func set_show_fps(on: bool) -> void:
	show_fps = on
	save()


## Pushes the preset onto the root viewport.
func apply() -> void:
	var data: Dictionary = PRESETS[preset]
	var root := get_tree().root
	root.scaling_3d_scale = float(data["scale"])
	root.msaa_3d = int(data["msaa"])


func save() -> void:
	var config := ConfigFile.new()
	config.set_value("graphics", "preset", preset)
	config.set_value("graphics", "show_fps", show_fps)
	config.save(PATH)


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	var saved := str(config.get_value("graphics", "preset", "Medium"))
	if PRESETS.has(saved):
		preset = saved
	show_fps = bool(config.get_value("graphics", "show_fps", false))
