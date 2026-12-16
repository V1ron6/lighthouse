extends PanelContainer
## The two panels in the player's room: the cheat and sandbox console ("cheats") and the save,
## load and mission desk ("saves"). Opened by lighthouse_interior.gd as an overlay.

signal closed
## Asks the interior to do something that leaves this panel: "missions" or "reload".
signal go(what: String)

const WeaponData := preload("res://data/weapon_data.gd")
const ColonyData := preload("res://data/colony_data.gd")

var kind := "cheats"
var _note: Label


func setup(panel_kind: String) -> void:
	kind = panel_kind


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	custom_minimum_size = Vector2(620, 0)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var title := Label.new()
	title.text = "CHEATS AND SANDBOX" if kind == "cheats" else "SAVE, LOAD AND MISSIONS"
	title.add_theme_color_override("font_color", Color(1.0, 0.8, 0.3))
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)
	_note = Label.new()
	_note.add_theme_font_size_override("font_size", 18)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(580, 0)
	if kind == "cheats":
		_build_cheats(box)
	else:
		_build_saves(box)
	box.add_child(_note)
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(0, 48)
	close.pressed.connect(func(): closed.emit())
	box.add_child(close)


func _grid(box: VBoxContainer) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	return grid


func _button(grid: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(290, 44)
	button.pressed.connect(action)
	grid.add_child(button)
	return button


func _say(text: String) -> void:
	_note.text = text


# --- Cheats and sandbox ---

func _build_cheats(box: VBoxContainer) -> void:
	var grid := _grid(box)
	_button(grid, "+10,000 qubits", func():
		GameManager.add_qubits(10000)
		_say("Qubits: %d" % GameManager.qubits))
	_button(grid, "Max rank", func():
		var need: int = GameManager.RANK_THRESHOLDS[GameManager.RANK_THRESHOLDS.size() - 1] - GameManager.points
		if need > 0:
			GameManager.add_points(need)
		_say("Rank: %s" % GameManager.get_rank_name()))
	_button(grid, "Unlock every weapon", func():
		for id in WeaponData.ORDER:
			if not GameManager.has_item(str(id)):
				GameManager.add_item(str(id))
		_say("Every weapon is in the vault (equip them at the Armoury)."))
	_button(grid, "Unlock every aircraft", func():
		for id in ["fighter_jet", "interceptor", "helicopter", "gunship"]:
			if not GameManager.has_item(id):
				GameManager.add_item(id)
		_say("Fighter jet, interceptor, helicopter and gunship are in the hangar."))
	_button(grid, "Repair lighthouse and core", func():
		GameManager.repair_base(GameManager.MAX_BASE_HEALTH)
		GameManager.repair_core(GameManager.MAX_CORE_INTEGRITY)
		_say("Structure and core at 100%."))
	_button(grid, "Retake every colony", func():
		for id in GameManager.fallen_colonies.duplicate():
			GameManager.mark_colony_retaken(str(id))
		_say("All colonies stand."))
	var god := _button(grid, "", func(): pass)
	_refresh_god(god)
	god.pressed.connect(func():
		GameManager.god_mode = not GameManager.god_mode
		_refresh_god(god)
		_say("God mode %s." % ("on: you and your aircraft take no damage" if GameManager.god_mode else "off")))
	_button(grid, "Clear the radio log", func():
		GameManager.radio_log.clear()
		_say("Radio log cleared."))
	var time_title := Label.new()
	time_title.text = "Time of day"
	time_title.add_theme_font_size_override("font_size", 20)
	box.add_child(time_title)
	var times := HBoxContainer.new()
	times.add_theme_constant_override("separation", 8)
	box.add_child(times)
	for entry in [["Dawn", 0.27], ["Noon", 0.5], ["Dusk", 0.73], ["Midnight", 0.0]]:
		var b := Button.new()
		b.text = str(entry[0])
		b.custom_minimum_size = Vector2(140, 44)
		var when: float = float(entry[1])
		b.pressed.connect(func():
			GameManager.day_time = when
			_say("Time set. It shows once you leave this room."))
		times.add_child(b)


func _refresh_god(button: Button) -> void:
	button.text = "God mode: ON" if GameManager.god_mode else "God mode: off"


# --- Save, load and missions ---

func _build_saves(box: VBoxContainer) -> void:
	var stats := Label.new()
	stats.add_theme_font_size_override("font_size", 20)
	var standing := ColonyData.COLONIES.size() - GameManager.fallen_colonies.size()
	stats.text = "Rank %s   |   %d points   |   %d qubits\nMissions completed %d   |   Colonies standing %d of %d\nLighthouse %d%%   |   Save file: %s" % [
		GameManager.get_rank_name(), GameManager.points, GameManager.qubits, GameManager.missions_completed, standing, ColonyData.COLONIES.size(),
		int(100.0 * GameManager.base_health / GameManager.MAX_BASE_HEALTH), "found" if GameManager.has_save() else "none yet"]
	box.add_child(stats)
	var grid := _grid(box)
	_button(grid, "Save now", func():
		GameManager.save_game()
		_say("Game saved."))
	var load_button := _button(grid, "Load last save", func():
		if GameManager.load_game():
			go.emit("reload")
		else:
			_say("There is no save to load."))
	load_button.disabled = not GameManager.has_save()
	_button(grid, "Mission select", func(): go.emit("missions"))
	_button(grid, "Abandon mission (counts as a loss)", func():
		if GameManager.mission_state == GameManager.MissionState.NONE:
			_say("No mission is running.")
		else:
			GameManager.abandon_mission()
			_say("Mission abandoned."))
