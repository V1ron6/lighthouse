extends ColorRect
## Account screen (Stage 92): change this user's local password, and optionally back the save up
## to (or restore it from) a cloud server. The game never needs the server to play.
## Emits `changed` after a restore so the title screen can refresh its Load button.

const Accounts := preload("res://scripts/accounts.gd")
const CloudBackup := preload("res://scripts/cloud_backup.gd")

signal changed

var _old: LineEdit
var _new: LineEdit
var _url: LineEdit
var _cloud_pass: LineEdit
var _create: CheckBox
var _note: Label
var _cloud = null
var _busy := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.0, 0.02, 0.06, 0.78)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_cloud = CloudBackup.new()
	add_child(_cloud)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	# The content is taller than a 720p window, so it scrolls; Close sits at the top and Esc also closes.
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(620.0, minf(620.0, get_viewport_rect().size.y * 0.88))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 26)
	scroll.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "ACCOUNT: %s" % GameManager.display_name()
	title.add_theme_font_size_override("font_size", 28)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_button(head, "Close  [Esc]", queue_free)

	box.add_child(_heading("Password on this computer"))
	var state := Label.new()
	state.text = "A password is set." if Accounts.has_password(GameManager.player_name) else "No password yet. Anyone on this computer can open this save."
	state.modulate = Color(1, 1, 1, 0.75)
	state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(state)
	_old = _field(box, "Current password (leave empty if none)", true)
	_new = _field(box, "New password (%d+ characters)" % Accounts.MIN_LENGTH, true)
	_button(box, "Set password", _set_password)

	box.add_child(_heading("Cloud backup (optional)"))
	var help := Label.new()
	help.text = "Needs your own backup server (see backend/README.md). Your password is sent to that server, so use an https address. It is never stored here."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.modulate = Color(1, 1, 1, 0.65)
	box.add_child(help)
	_url = _field(box, "Server address, e.g. https://backup.example.com", false)
	_url.text = CloudBackup.saved_url()
	if CloudBackup.is_baked():
		_url.visible = false
		help.text = "Back up your save to the Lighthouse server. Your cloud password is sent to it and never stored here."
	_cloud_pass = _field(box, "Cloud password (6+ characters)", true)
	_create = CheckBox.new()
	_create.text = "Create a new cloud account with this username"
	box.add_child(_create)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var up := _button(row, "Back up now", _back_up)
	up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var down := _button(row, "Restore from cloud", _restore)
	down.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.modulate = Color(0.55, 0.9, 1.0)
	_note.custom_minimum_size = Vector2(0, 44)
	box.add_child(_note)
	_button(box, "Close", queue_free)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()


func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 20)
	label.modulate = Color(0.45, 0.85, 1.0)
	return label


func _field(parent: Node, hint: String, secret: bool) -> LineEdit:
	var edit := LineEdit.new()
	edit.placeholder_text = hint
	edit.secret = secret
	edit.custom_minimum_size = Vector2(0, 42)
	parent.add_child(edit)
	return edit


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 46)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _say(text: String, good: bool = true) -> void:
	_note.text = text
	_note.modulate = Color(0.55, 0.9, 1.0) if good else Color(1.0, 0.6, 0.5)


func _set_password() -> void:
	Sfx.play("click")
	var user := GameManager.player_name
	if not Accounts.verify(user, _old.text):
		_say("The current password is wrong.", false)
		return
	if not Accounts.set_password(user, _new.text):
		_say("The new password needs %d to %d characters." % [Accounts.MIN_LENGTH, Accounts.MAX_LENGTH], false)
		return
	_old.text = ""
	_new.text = ""
	_say("Password saved. You will need it next time you log in.")


## Signs in to the cloud with the typed address and password. Returns true on success.
func _connect() -> bool:
	if _busy:
		return false
	if _cloud_pass.text.length() < 6:
		_say("Enter your cloud password (6+ characters).", false)
		return false
	_busy = true
	_cloud.set_url(_url.text)
	_say("Connecting...")
	var result: Dictionary = await _cloud.sign_in(GameManager.player_name, _cloud_pass.text, _create.button_pressed)
	_busy = false
	if not bool(result["ok"]):
		_say(str(result["error"]), false)
		return false
	CloudBackup.remember_url(_url.text.strip_edges())
	return true


func _back_up() -> void:
	Sfx.play("click")
	if not FileAccess.file_exists(GameManager.save_path()):
		_say("There is no save to back up yet. Start a game first.", false)
		return
	if not await _connect():
		return
	_busy = true
	_say("Uploading...")
	var text := FileAccess.get_file_as_string(GameManager.save_path())
	var result: Dictionary = await _cloud.upload(text)
	_busy = false
	if bool(result["ok"]):
		_say("Backed up. %s" % Time.get_datetime_string_from_system(false, true))
	else:
		_say(str(result["error"]), false)


func _restore() -> void:
	Sfx.play("click")
	if not await _connect():
		return
	_busy = true
	_say("Downloading...")
	var result: Dictionary = await _cloud.download()
	_busy = false
	if not bool(result["ok"]):
		_say(str(result["error"]), false)
		return
	var text := str(result.get("save", ""))
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_say("The backup could not be read.", false)
		return
	var path := GameManager.save_path()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_say("Could not write the save on this computer.", false)
		return
	file.store_string(text)
	file.close()
	_say("Restored. Your old save was kept as a .bak file next to it.")
	changed.emit()
