extends PanelContainer
## The controls screen: every key, grouped by what you are doing. Opens from the title screen,
## the pause menu and the settings panel.

signal closed

const Keybinds := preload("res://scripts/keybinds.gd")

const SECTIONS := [
	["On foot", [
		["W A S D", "Move"],
		["Mouse", "Look (click to capture, Esc to release)"],
		["Left click / Space", "Fire"],
		["Q", "Next weapon"],
		["1-4", "Pick weapon slot"],
		["E", "Use / talk / enter / board"],
		["Shift / Ctrl", "Sprint (forward) / crouch"],
		["Right mouse (hold)", "Zoom in (the rail sniper zooms most)"],
		["Esc", "Pause, or release the mouse"],
		["F11 / Alt+Enter", "Fullscreen on or off"],
	]],
	["Lighthouse interior", [
		["W A S D", "Walk"],
		["E", "Use a console, talk to someone, take the lift"],
		["Mouse", "Look"],
	]],
	["Land vehicles", [
		["W", "Accelerate"],
		["S", "Brake, then reverse"],
		["F", "Coast"],
		["A / D", "Steer (needs speed)"],
		["Space / click", "Fire the cannon"],
		["E", "Get out (stop near the base)"],
	]],
	["Jets", [
		["W", "Throttle up (falls back when released)"],
		["S / B", "Brake"],
		["R / F", "Throttle up / down"],
		["A / D", "Turn"],
		["Up / Down arrows", "Nose down / nose up"],
		["T / L", "Flight assist / auto-land"],
		["Space / click", "Fire"],
		["M", "Minimap zoom (shown while flying or driving)"],
	]],
	["Helicopter", [
		["W", "Climb (let go and it hovers)"],
		["S / F", "Descend"],
		["B", "Brake"],
		["A / D", "Turn"],
		["Up / Down arrows", "Tilt forward / back"],
		["T / L", "Flight assist / auto-land"],
		["Space / click", "Fire"],
	]],
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	custom_minimum_size = Vector2(640, 520)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var title := Label.new()
	title.text = "CONTROLS"
	title.add_theme_font_size_override("font_size", 24)
	box.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 410)
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	_build_rebind(list)
	var note := Label.new()
	note.text = "The lists below follow your current keys."
	note.modulate = Color(1, 1, 1, 0.6)
	list.add_child(note)
	for section in SECTIONS:
		var head := Label.new()
		head.text = str(section[0]).to_upper()
		head.add_theme_font_size_override("font_size", 18)
		head.modulate = Color(0.45, 0.85, 1.0)
		list.add_child(head)
		for entry in section[1]:
			var row := HBoxContainer.new()
			var key := Label.new()
			key.text = _live(str(entry[0]))
			key.custom_minimum_size = Vector2(200, 0)
			key.modulate = Color(1.0, 0.85, 0.5)
			row.add_child(key)
			var what := Label.new()
			what.text = str(entry[1])
			row.add_child(what)
			list.add_child(row)
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 6)
		list.add_child(gap)
	var done := Button.new()
	done.text = "Done"
	done.custom_minimum_size = Vector2(0, 46)
	done.pressed.connect(_close)
	box.add_child(done)


var _waiting := ""
var _buttons := {}


func _build_rebind(list: VBoxContainer) -> void:
	var head := Label.new()
	head.text = "REBIND KEYS  (click a key, then press the new one; Esc cancels)"
	head.add_theme_font_size_override("font_size", 18)
	head.modulate = Color(0.45, 0.85, 1.0)
	list.add_child(head)
	for id in Keybinds.ACTIONS:
		var row := HBoxContainer.new()
		var button := Button.new()
		button.custom_minimum_size = Vector2(200, 30)
		button.pressed.connect(_start_wait.bind(str(id)))
		row.add_child(button)
		_buttons[str(id)] = button
		var what := Label.new()
		what.text = Keybinds.describe(str(id))
		row.add_child(what)
		list.add_child(row)
	var reset := Button.new()
	reset.text = "Reset all keys to default"
	reset.pressed.connect(func():
		Keybinds.reset()
		_waiting = ""
		_refresh())
	list.add_child(reset)
	_refresh()


func _refresh() -> void:
	for id in _buttons:
		var button: Button = _buttons[id]
		button.text = "press a key..." if _waiting == id else Keybinds.label(id)


func _start_wait(id: String) -> void:
	_waiting = id
	_refresh()


func _input(event: InputEvent) -> void:
	if _waiting == "":
		return
	var pressed_key := event as InputEventKey
	if pressed_key == null or not pressed_key.pressed or pressed_key.echo:
		return
	get_viewport().set_input_as_handled()
	if pressed_key.keycode != KEY_ESCAPE:
		Keybinds.set_key(_waiting, int(pressed_key.keycode))
	_waiting = ""
	_refresh()


## Swaps the default key names in the written lists for whatever is bound now.
func _live(text: String) -> String:
	var L := func(id: String) -> String: return Keybinds.label(id)
	match text:
		"W A S D":
			return "%s %s %s %s" % [L.call("forward"), L.call("left"), L.call("back"), L.call("right")]
		"A / D":
			return "%s / %s" % [L.call("left"), L.call("right")]
		"W":
			return L.call("forward")
		"S":
			return L.call("back")
		"F":
			return L.call("throttle_down")
		"E":
			return L.call("use")
		"Q":
			return L.call("swap_weapon")
		"M":
			return L.call("map")
		"B":
			return L.call("brake")
		"S / B":
			return "%s / %s" % [L.call("back"), L.call("brake")]
		"R / F":
			return "%s / %s" % [L.call("throttle_up"), L.call("throttle_down")]
		"S / F":
			return "%s / %s" % [L.call("back"), L.call("throttle_down")]
		"T / L":
			return "%s / %s" % [L.call("assist"), L.call("land")]
		"Shift / Ctrl":
			return "%s / %s" % [L.call("sprint"), L.call("crouch")]
	return text


func _close() -> void:
	closed.emit()
	queue_free()
