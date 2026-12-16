extends RefCounted
## Remappable keys. A leaf script (no dependencies) so anything can preload it.
## Keys are stored in user://keybinds.cfg; arrow keys, the mouse and Esc stay fixed.

const PATH := "user://keybinds.cfg"

## action id -> [default key, label shown in the controls screen]
const ACTIONS := {
	"forward": [KEY_W, "Move forward / climb / throttle up"],
	"back": [KEY_S, "Move back / brake / descend"],
	"left": [KEY_A, "Move or turn left"],
	"right": [KEY_D, "Move or turn right"],
	"use": [KEY_E, "Use / talk / enter / board"],
	"swap_weapon": [KEY_Q, "Next weapon"],
	"sprint": [KEY_SHIFT, "Sprint"],
	"crouch": [KEY_CTRL, "Crouch"],
	"throttle_up": [KEY_R, "Throttle up (aircraft)"],
	"throttle_down": [KEY_F, "Throttle down / coast"],
	"brake": [KEY_B, "Brake (aircraft)"],
	"assist": [KEY_T, "Flight assist"],
	"land": [KEY_L, "Auto-land"],
	"launch": [KEY_G, "Launch assist"],
	"map": [KEY_M, "Minimap zoom"],
	"pause": [KEY_P, "Pause menu"],
}
## Actions that live in Godot's InputMap (the player reads them with is_action_pressed).
const MAPPED := {"forward": "move_forward", "back": "move_back", "left": "move_left", "right": "move_right", "swap_weapon": "swap_weapon"}

## Key A is the main binding; Key B is an optional second one (0 = none).
static var _keys: Dictionary = {}
static var _alt: Dictionary = {}
static var _loaded := false


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	for id in ACTIONS:
		_keys[id] = int(ACTIONS[id][0])
		_alt[id] = 0
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	for id in ACTIONS:
		var saved: int = int(config.get_value("keys", id, _keys[id]))
		if saved > 0:
			_keys[id] = saved
		_alt[id] = int(config.get_value("alt", id, 0))


static func key(action: String) -> int:
	_ensure()
	return int(_keys.get(action, 0))


static func alt(action: String) -> int:
	_ensure()
	return int(_alt.get(action, 0))


## True when this key code is bound to the action in either slot.
static func matches(code: int, action: String) -> bool:
	return code > 0 and (code == key(action) or code == alt(action))


static func held(action: String) -> bool:
	if Input.is_key_pressed(key(action) as Key):
		return true
	var second := alt(action)
	return second > 0 and Input.is_key_pressed(second as Key)


## True for a fresh press (not a repeat) of a key bound to this action.
static func hit(event: InputEvent, action: String) -> bool:
	var pressed_key := event as InputEventKey
	return pressed_key != null and pressed_key.pressed and not pressed_key.echo and matches(int(pressed_key.keycode), action)


static func label(action: String) -> String:
	return OS.get_keycode_string(key(action) as Key)


## Text for the second slot; "..." when empty.
static func label_alt(action: String) -> String:
	var second := alt(action)
	return OS.get_keycode_string(second as Key) if second > 0 else "..."


static func describe(action: String) -> String:
	return str(ACTIONS[action][1])


## Binds a key to slot 0 (Key A) or slot 1 (Key B). If another binding already uses the key,
## the two swap, so two actions never share a key. Code 0 clears Key B.
static func set_key(action: String, code: int, slot: int = 0) -> void:
	_ensure()
	if slot == 0 and code <= 0:
		return
	var old: int = int(_keys[action]) if slot == 0 else int(_alt[action])
	if code > 0:
		for other in ACTIONS:
			if other == action:
				continue
			if int(_keys[other]) == code:
				_keys[other] = old if old > 0 else int(ACTIONS[other][0])
			if int(_alt[other]) == code:
				_alt[other] = old
		# The same key in the other slot of this action would be pointless: clear it.
		if slot == 0 and int(_alt[action]) == code:
			_alt[action] = 0
		if slot == 1 and int(_keys[action]) == code:
			return
	if slot == 0:
		_keys[action] = code
	else:
		_alt[action] = maxi(code, 0)
	save()
	sync_input_map()


static func reset() -> void:
	_ensure()
	for id in ACTIONS:
		_keys[id] = int(ACTIONS[id][0])
		_alt[id] = 0
	save()
	sync_input_map()


static func save() -> void:
	var config := ConfigFile.new()
	for id in ACTIONS:
		config.set_value("keys", id, int(_keys[id]))
		config.set_value("alt", id, int(_alt[id]))
	config.save(PATH)


## Writes the movement keys into the InputMap (replacing any old key events).
static func sync_input_map() -> void:
	_ensure()
	for id in MAPPED:
		var map_name: String = MAPPED[id]
		if not InputMap.has_action(map_name):
			InputMap.add_action(map_name)
		for existing in InputMap.action_get_events(map_name):
			if existing is InputEventKey:
				InputMap.action_erase_event(map_name, existing)
		var ev := InputEventKey.new()
		ev.keycode = key(id) as Key
		InputMap.action_add_event(map_name, ev)
		if alt(id) > 0:
			var ev2 := InputEventKey.new()
			ev2.keycode = alt(id) as Key
			InputMap.action_add_event(map_name, ev2)
