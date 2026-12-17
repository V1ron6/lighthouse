extends Control
## Plain full-screen page reader used for the intro, the radio log, colony status and
## the endings. Reads its content from GameManager.pending_story:
##   pages    Array of strings
##   title    shown at the top
##   return   scene to go to afterwards (default: the hub)
##   done     key passed to GameManager.finish_story when the last page is closed
##   choices  optional: [{label, key}]. Shown on the last page instead of Done.

const MenuKit := preload("res://scenes/ui/menu_kit.gd")
const MAIN_SCENE := "res://scenes/interior/lighthouse_interior.tscn"

var _pages: Array = []
var _index := 0
var _story: Dictionary = {}
var _title: Label
var _body: Label
var _counter: Label
var _next: Button
var _choices: VBoxContainer


func _ready() -> void:
	_story = GameManager.pending_story
	GameManager.pending_story = {}
	_pages = _pack(_story.get("pages", ["(nothing here yet)"]))

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.04, 0.09)
	add_child(bg)
	load("res://scenes/ui/menu_backdrop.gd").add_to(self)
	var dim := ColorRect.new()  # keeps long text readable over the scene
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.02, 0.05, 0.6)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 18)
	margin.add_child(root)

	_title = Label.new()
	_title.text = str(_story.get("title", ""))
	_title.add_theme_font_size_override("font_size", 30)
	_title.modulate = Color(1.0, 0.8, 0.3)
	_title.text = _title.text.to_upper()
	root.add_child(_title)
	var rule := ColorRect.new()
	rule.color = Color(0.3, 0.88, 1.0, 0.55)
	rule.custom_minimum_size = Vector2(0, 2)
	root.add_child(rule)

	var plate := PanelContainer.new()
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plate.add_theme_stylebox_override("panel", MenuKit.style(Color(0.03, 0.08, 0.14, 0.82), Color(0.3, 0.88, 1.0, 0.3), 1, 3))
	root.add_child(plate)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	plate.add_child(scroll)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_font_size_override("font_size", 24)
	scroll.add_child(_body)

	_counter = Label.new()
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_counter.modulate = Color(1.0, 0.8, 0.3)
	root.add_child(_counter)

	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 10)
	root.add_child(_choices)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	root.add_child(row)
	var skip := Button.new()
	skip.text = "Skip"
	skip.custom_minimum_size = Vector2(160, 56)
	_bar_button(skip, false)
	skip.pressed.connect(_finish)
	row.add_child(skip)
	_next = Button.new()
	_next.custom_minimum_size = Vector2(0, 56)
	_bar_button(_next, true)
	_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next.pressed.connect(_advance)
	row.add_child(_next)

	_show_page()


## Square navy bar with a cyan edge; the main action fills cyan on hover.
func _bar_button(button: Button, main: bool) -> void:
	var edge := Color(0.3, 0.88, 1.0, 0.8 if main else 0.35)
	button.add_theme_stylebox_override("normal", MenuKit.style(Color(0.03, 0.09, 0.15, 0.9), edge, 1, 3))
	button.add_theme_stylebox_override("hover", MenuKit.style(Color(0.06, 0.18, 0.28, 0.95), Color(0.3, 0.88, 1.0), 2, 3))
	button.add_theme_stylebox_override("pressed", MenuKit.style(Color(0.1, 0.28, 0.4, 1.0), Color(1.0, 0.8, 0.3), 2, 3))
	button.add_theme_stylebox_override("focus", MenuKit.style(Color(0, 0, 0, 0), Color(1.0, 0.8, 0.3), 2, 3))


## Merges short pages so each screen carries a good amount of text (about 900 characters).
## An "ENDING:" or "FINAL" title page always stands alone.
func _pack(raw: Array) -> Array:
	var packed: Array = []
	var current := ""
	for page in raw:
		var text := str(page)
		var alone := text.begins_with("ENDING:")
		if alone or (current != "" and current.length() + text.length() > 900):
			if current != "":
				packed.append(current)
			current = ""
		current = text if current == "" else current + "\n\n" + text
		if alone:
			packed.append(current)
			current = ""
	if current != "":
		packed.append(current)
	return packed


func _show_page() -> void:
	_body.text = str(_pages[_index])
	RadioVoice.narrate(_body.text)
	_counter.text = "%d / %d" % [_index + 1, _pages.size()]
	var last := _index >= _pages.size() - 1
	var choices: Array = _story.get("choices", [])
	_next.visible = not (last and not choices.is_empty())
	_next.text = "Done" if last else "Next"
	for child in _choices.get_children():
		child.queue_free()
	if last and not choices.is_empty():
		for choice in choices:
			var button := Button.new()
			button.text = str(choice["label"])
			button.custom_minimum_size = Vector2(0, 56)
			_bar_button(button, true)
			button.pressed.connect(_choose.bind(str(choice["key"])))
			_choices.add_child(button)


func _advance() -> void:
	if _index >= _pages.size() - 1:
		_finish()
		return
	_index += 1
	_show_page()


func _choose(key: String) -> void:
	GameManager.choose_ending(key)
	get_tree().reload_current_scene()


func _finish() -> void:
	RadioVoice.stop()
	GameManager.finish_story(str(_story.get("done", "")))
	SceneLoader.go(str(_story.get("return", MAIN_SCENE)))
