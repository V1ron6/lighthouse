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
var _sweep := 0.0
var _text := "Loading"


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	add_child(_root)
	var back := ColorRect.new()
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.color = Color(0.01, 0.03, 0.07)
	_root.add_child(back)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(centre)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(520, 0)
	box.add_theme_constant_override("separation", 14)
	centre.add_child(box)
	var brand := Label.new()
	brand.text = "LIGHTHOUSE"
	brand.add_theme_font_size_override("font_size", 40)
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(brand)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 26)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.modulate = Color(0.3, 0.88, 1.0)
	box.add_child(_title)
	var track := ColorRect.new()
	track.color = Color(1, 1, 1, 0.12)
	track.custom_minimum_size = Vector2(520, 8)
	track.clip_contents = true
	box.add_child(track)
	_bar = ColorRect.new()
	_bar.color = Color(0.3, 0.88, 1.0)
	_bar.size = Vector2(160, 8)
	track.add_child(_bar)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 18)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.modulate = Color(1, 1, 1, 0.6)
	box.add_child(_hint)


func _process(delta: float) -> void:
	if not _root.visible:
		return
	_dots += delta * 2.5
	_title.text = _text + ".".repeat(int(_dots) % 4)
	_sweep = fposmod(_sweep + delta * 0.9, 1.0)
	_bar.position.x = lerpf(-160.0, 520.0, _sweep)


## Shows the loading screen, switches to the scene, then fades the screen out.
func go(path: String) -> void:
	if _busy:
		return
	_busy = true
	_text = _label_for(path)
	_hint.text = str(HINTS[randi() % HINTS.size()])
	_root.modulate.a = 1.0
	_root.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	var err := get_tree().change_scene_to_file(path)
	if err == OK:
		await get_tree().process_frame
		await get_tree().process_frame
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
