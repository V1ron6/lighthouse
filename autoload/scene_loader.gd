extends CanvasLayer
## Every scene change goes through SceneLoader.go(path). The "Loading" screen is drawn first
## (two frames), then the scene is built, so while the world builds (it can take a few seconds,
## especially the grounds and the lighthouse) the player sees a loading screen, not a frozen game.

const HINTS := [
	"Tip: the telescope on the roof shows you the colonies.",
	"Tip: your room is on floor 16: settings, saves and the sandbox.",
	"Tip: colonies trade with you. Buy low, sell high.",
	"Tip: keep the power core alive and the light stays on.",
	"Tip: rebind keys from the Controls screen.",
	"Tip: the gate opens when you walk up to it.",
]

var _busy := false
var _root: Control
var _title: Label
var _hint: Label
var _bar: ColorRect
var _dots := 0.0
var _track: ColorRect
var _knob: ColorRect
var _percent: Label
var _progress := 0.0
var _finishing := false
var _queued := ""
var _text := "Loading"


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	add_child(_root)
	var back := ColorRect.new()
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.color = Color(0.01, 0.03, 0.09)
	_root.add_child(back)
	# A soft pool of light from above, and thin scan lines.
	var glow := ColorRect.new()
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;\nvoid fragment() {\n\tfloat beam = exp(-pow((UV.x - 0.5) * 5.0, 2.0)) * (1.0 - UV.y) * 0.22;\n\tfloat lines = 0.04 * step(0.5, fract(UV.y * 180.0));\n\tCOLOR = vec4(0.25, 0.6, 1.0, beam + lines);\n}\n"
	var glow_mat := ShaderMaterial.new()
	glow_mat.shader = shader
	glow.material = glow_mat
	_root.add_child(glow)

	# Top right: the logo.
	var brand := Label.new()
	brand.text = "LIGHTHOUSE"
	brand.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	brand.offset_left = -360.0
	brand.offset_right = -40.0
	brand.offset_top = 28.0
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	brand.add_theme_font_size_override("font_size", 34)
	brand.modulate = Color(1, 1, 1, 0.9)
	_root.add_child(brand)
	_hint = Label.new()
	_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_hint.offset_left = -520.0
	_hint.offset_right = -40.0
	_hint.offset_top = 72.0
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", 16)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.modulate = Color(1, 1, 1, 0.5)
	_root.add_child(_hint)

	# Bottom: the label with diamonds, and a long bar with a glowing end and the percent.
	_title = Label.new()
	_title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_title.offset_top = -140.0
	_title.offset_bottom = -104.0
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 22)
	_title.modulate = Color(0.75, 0.9, 1.0)
	_root.add_child(_title)
	_track = ColorRect.new()
	_track.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_track.offset_left = 80.0
	_track.offset_right = -80.0
	_track.offset_top = -80.0
	_track.offset_bottom = -77.0
	_track.color = Color(1, 1, 1, 0.25)
	_root.add_child(_track)
	_bar = ColorRect.new()
	_bar.color = Color(0.4, 0.8, 1.0)
	_bar.size = Vector2(0, 3)
	_track.add_child(_bar)
	_knob = ColorRect.new()
	_knob.color = Color(1, 1, 1)
	_knob.size = Vector2(10, 10)
	_track.add_child(_knob)
	_percent = Label.new()
	_percent.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_percent.offset_left = -200.0
	_percent.offset_right = -80.0
	_percent.offset_top = -108.0
	_percent.offset_bottom = -84.0
	_percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_percent.add_theme_font_size_override("font_size", 14)
	_percent.modulate = Color(1, 1, 1, 0.7)
	_root.add_child(_percent)


func _process(delta: float) -> void:
	if not _root.visible:
		return
	_dots += delta * 2.5
	_title.text = "<>  <>  <>   %s%s   <>  <>  <>" % [_text, ".".repeat(int(_dots) % 4)]
	# The real build time is unknown, so the bar eases toward 90% and jumps to 100% when done.
	if _finishing:
		_progress = minf(_progress + delta * 3.0, 1.0)
	else:
		_progress += (0.9 - _progress) * delta * 0.7
	var width := _track.size.x * _progress
	_bar.size.x = width
	_knob.position = Vector2(width - 5.0, -3.5)
	_percent.text = "%d%%" % int(_progress * 100.0)


## Shows the loading screen, switches to the scene, then fades the screen out.
func go(path: String) -> void:
	if _busy:
		# A scene asked for another one while loading (the intro story does this from the
		# interior's _ready). Remember it and go there as soon as this load is done.
		_queued = path
		return
	_busy = true
	_text = _label_for(path)
	_hint.text = str(HINTS[randi() % HINTS.size()])
	_root.modulate.a = 1.0
	_progress = 0.0
	_finishing = false
	_root.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	var err := get_tree().change_scene_to_file(path)
	if err == OK:
		await get_tree().process_frame
		await get_tree().process_frame
	_finishing = true
	await get_tree().create_timer(0.35).timeout
	if _queued != "":
		var next := _queued
		_queued = ""
		_busy = false
		go(next)  # keep the loading screen up, no flicker in between
		return
	var fade := create_tween()
	fade.tween_property(_root, "modulate:a", 0.0, 0.3)
	await fade.finished
	_root.visible = false
	_busy = false


func _label_for(path: String) -> String:
	if path.contains("lighthouse_interior"):
		return "Entering the lighthouse"
	if path.contains("base_defence"):
		return "Heading out to the grounds"
	if path.contains("colony_town"):
		return "Docking at the colony"
	if path.contains("telescope"):
		return "Climbing to the telescope"
	if path.contains("mission"):
		return "Preparing the mission"
	if path.contains("market") or path.contains("armoury") or path.contains("loans"):
		return "Opening the shop"
	if path.contains("title"):
		return "Returning to the title"
	return "Loading"
