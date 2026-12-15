extends ColorRect
## Login: type a username (or pick one already on this computer). The game calls you by it
## everywhere, and each username keeps its own save. Emits `done` once someone is logged in.

signal done

var _field: LineEdit
var _note: Label
var _can_cancel := false


## Set `can_cancel` before adding to the tree when someone is already logged in (Switch user).
func setup(can_cancel: bool) -> void:
	_can_cancel = can_cancel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.0, 0.02, 0.06, 0.72)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 0)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 26)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	var title := Label.new()
	title.text = "LOGIN"
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)
	var prompt := Label.new()
	prompt.text = "Who is keeping the light? You will be called by this name everywhere, even in your room."
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.modulate = Color(1, 1, 1, 0.8)
	box.add_child(prompt)

	_field = LineEdit.new()
	_field.placeholder_text = "Username"
	_field.max_length = GameManager.NAME_MAX
	_field.custom_minimum_size = Vector2(0, 52)
	_field.add_theme_font_size_override("font_size", 24)
	_field.text = GameManager.player_name
	_field.text_submitted.connect(func(_text): _submit())
	box.add_child(_field)
	_note = Label.new()
	_note.modulate = Color(1.0, 0.6, 0.5)
	box.add_child(_note)

	var go := Button.new()
	go.text = "Continue"
	go.custom_minimum_size = Vector2(0, 56)
	go.add_theme_font_size_override("font_size", 24)
	go.pressed.connect(_submit)
	box.add_child(go)

	if not GameManager.known_users.is_empty():
		var others := Label.new()
		others.text = "On this computer"
		others.modulate = Color(0.45, 0.85, 1.0)
		box.add_child(others)
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 8)
		row.add_theme_constant_override("v_separation", 8)
		box.add_child(row)
		for user in GameManager.known_users:
			var pick := Button.new()
			pick.text = str(user)
			pick.custom_minimum_size = Vector2(0, 40)
			pick.pressed.connect(_choose.bind(str(user)))
			row.add_child(pick)
	if _can_cancel:
		var cancel := Button.new()
		cancel.text = "Cancel"
		cancel.pressed.connect(queue_free)
		box.add_child(cancel)
	_field.grab_focus.call_deferred()


func _choose(user: String) -> void:
	_field.text = user
	_submit()


func _submit() -> void:
	if not GameManager.login(_field.text):
		_note.text = "Enter a name with letters or numbers."
		return
	Sfx.play("click")
	done.emit()
	queue_free()
