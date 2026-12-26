extends ColorRect
## Login: type a username (or pick one already on this computer). The game calls you by it
## everywhere, and each username keeps its own save. Emits `done` once someone is logged in.

const Accounts := preload("res://scripts/accounts.gd")

signal done

var _field: LineEdit
var _pass: LineEdit
var _note: Label
var _can_cancel := false
var _users_box: VBoxContainer
var _confirm := ""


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
	_field.text_submitted.connect(func(_text): _pass.grab_focus())
	box.add_child(_field)
	_pass = LineEdit.new()
	_pass.placeholder_text = "Password (new users: choose one, %d+ characters)" % Accounts.MIN_LENGTH
	_pass.secret = true
	_pass.max_length = Accounts.MAX_LENGTH
	_pass.custom_minimum_size = Vector2(0, 52)
	_pass.add_theme_font_size_override("font_size", 24)
	_pass.text_submitted.connect(func(_text): _submit())
	box.add_child(_pass)
	_note = Label.new()
	_note.modulate = Color(1.0, 0.6, 0.5)
	box.add_child(_note)

	var go := Button.new()
	go.text = "Continue"
	go.custom_minimum_size = Vector2(0, 56)
	go.add_theme_font_size_override("font_size", 24)
	go.pressed.connect(_submit)
	box.add_child(go)

	_users_box = VBoxContainer.new()
	_users_box.add_theme_constant_override("separation", 8)
	box.add_child(_users_box)
	_fill_users()
	if _can_cancel:
		var cancel := Button.new()
		cancel.text = "Cancel"
		cancel.pressed.connect(queue_free)
		box.add_child(cancel)
	_field.grab_focus.call_deferred()


## The list of users on this computer, each with a delete button (asks twice).
func _fill_users() -> void:
	for child in _users_box.get_children():
		child.queue_free()
	if GameManager.known_users.is_empty():
		return
	var others := Label.new()
	others.text = "On this computer"
	others.modulate = Color(0.45, 0.85, 1.0)
	_users_box.add_child(others)
	for user in GameManager.known_users:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_users_box.add_child(row)
		var pick := Button.new()
		pick.text = str(user)
		pick.custom_minimum_size = Vector2(0, 40)
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.pressed.connect(_choose.bind(str(user)))
		row.add_child(pick)
		var current := str(user).to_lower() == GameManager.player_name.to_lower()
		var del := Button.new()
		del.custom_minimum_size = Vector2(0, 40)
		if current:
			del.text = "In use"
			del.disabled = true
		elif _confirm == str(user):
			del.text = "Delete save too? Press again"
			del.modulate = Color(1.0, 0.5, 0.45)
			del.pressed.connect(_delete.bind(str(user)))
		else:
			del.text = "Delete"
			del.pressed.connect(_ask_delete.bind(str(user)))
		row.add_child(del)


func _ask_delete(user: String) -> void:
	Sfx.play("click")
	_confirm = user
	_fill_users()


func _delete(user: String) -> void:
	Sfx.play("click")
	_confirm = ""
	if GameManager.delete_user(user):
		_note.text = "Deleted %s and their save." % user
	_fill_users()


func _choose(user: String) -> void:
	_field.text = user
	if Accounts.has_password(user) and _pass.text == "":
		_note.text = "Enter the password for %s." % user
		_pass.grab_focus()
		return
	_submit()


func _submit() -> void:
	var cleaned := GameManager.clean_name(_field.text)
	if cleaned == "":
		_note.text = "Enter a name with letters or numbers."
		return
	var matched := ""
	for existing in GameManager.known_users:
		if str(existing).to_lower() == cleaned.to_lower():
			matched = str(existing)
	var is_new := matched == ""
	if is_new:
		if not Accounts.valid_password(_pass.text):
			_note.text = "New user: choose a password of %d to %d characters." % [Accounts.MIN_LENGTH, Accounts.MAX_LENGTH]
			_pass.grab_focus()
			return
	elif not Accounts.verify(matched, _pass.text):
		_note.text = "Wrong password for %s." % matched
		_pass.text = ""
		_pass.grab_focus()
		return
	if not GameManager.login(cleaned):
		_note.text = "Enter a name with letters or numbers."
		return
	if is_new:
		Accounts.set_password(GameManager.player_name, _pass.text)
	Sfx.play("click")
	done.emit()
	queue_free()
