extends Control
## Missions, laid out like a quest log: the list of missions on the left, the chosen one in
## detail in the middle (title bar coloured by risk, description, objective, reward, Start),
## and the state of the base on the right with the repair button.

const MissionData := preload("res://data/mission_data.gd")
const MenuKit := preload("res://scenes/ui/menu_kit.gd")
const RISK_COLOURS := [Color(0.14, 0.42, 0.36), Color(0.55, 0.4, 0.1), Color(0.55, 0.15, 0.2)]

var _selected := ""
var _list: VBoxContainer
var _count: Label
var _detail: VBoxContainer
var _side: VBoxContainer


func _ready() -> void:
	var content := MenuKit.chrome(self, "Missions", _back)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	content.add_child(row)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(480, 0)
	left.add_theme_constant_override("separation", 8)
	row.add_child(left)
	var head := HBoxContainer.new()
	var title := MenuKit.heading("AVAILABLE MISSIONS", 20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_count = MenuKit.heading("", 16, Color(1, 1, 1, 0.6))
	head.add_child(_count)
	left.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)

	var middle := PanelContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_theme_stylebox_override("panel", MenuKit.style(Color(0, 0, 0, 0.35), Color(1, 1, 1, 0.2)))
	row.add_child(middle)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 10)
	middle.add_child(_detail)

	var right := PanelContainer.new()
	right.custom_minimum_size = Vector2(330, 0)
	right.add_theme_stylebox_override("panel", MenuKit.style(Color(0, 0, 0, 0.35), Color(1, 1, 1, 0.2)))
	row.add_child(right)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", 10)
	right.add_child(_side)

	GameManager.refresh_contracts()
	for mission in MissionData.all():
		if _selected == "" and MissionData.lock_reason(mission) == "":
			_selected = str(mission["id"])
	if _selected == "":
		_selected = str(MissionData.MISSIONS[0]["id"])

	EventBus.qubits_changed.connect(_refresh)
	EventBus.points_changed.connect(_refresh)
	EventBus.rank_changed.connect(_refresh)
	EventBus.base_health_changed.connect(_refresh)
	EventBus.core_integrity_changed.connect(_refresh)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if MenuKit.is_back(event):
		_back()


func _back() -> void:
	SceneLoader.go("res://scenes/interior/lighthouse_interior.tscn")


func _refresh(_a: Variant = null, _b: Variant = null) -> void:
	MenuKit.refresh_chip(self)
	for child in _list.get_children():
		child.queue_free()
	var open := 0
	var all := MissionData.all()
	if not GameManager.contracts.is_empty():
		_list.add_child(MenuKit.heading("DAILY CONTRACTS  (new every day)", 16, MenuKit.GOLD))
	var shown_arc := false
	for mission in all:
		var locked: bool = MissionData.lock_reason(mission) != ""
		if not locked and not GameManager.is_mission_done(str(mission["id"])):
			open += 1
		if not shown_arc and not MissionData.is_contract(str(mission["id"])):
			shown_arc = true
			_list.add_child(MenuKit.heading("MISSIONS", 16, Color(1, 1, 1, 0.6)))
		_list.add_child(_card(mission, locked))
	_count.text = "%d open / %d" % [open, all.size()]
	_build_detail()
	_build_side()


func _card(mission: Dictionary, locked: bool) -> Button:
	var button := Button.new()
	var chosen := str(mission["id"]) == _selected
	button.custom_minimum_size = Vector2(0, 84)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.add_theme_font_size_override("font_size", 19)
	var text := "%s\n%s" % [mission["name"], mission["description"]]
	if locked:
		text = "%s\n%s" % [mission["name"], MissionData.lock_reason(mission)]
		button.modulate = Color(1, 1, 1, 0.55)
	if GameManager.is_mission_done(str(mission["id"])):
		text = "[DONE] " + text
		button.modulate = Color(0.75, 1.0, 0.8, 0.85)
	button.text = text
	var edge := Color(1, 1, 1, 0.95) if chosen else Color(1, 1, 1, 0.25)
	button.add_theme_stylebox_override("normal", MenuKit.style(Color(1, 1, 1, 0.1) if chosen else Color(0, 0, 0, 0.4), edge, 2 if chosen else 1))
	button.add_theme_stylebox_override("hover", MenuKit.style(Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.7)))
	button.add_theme_stylebox_override("pressed", MenuKit.style(Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.95), 2))
	var id := str(mission["id"])
	button.pressed.connect(func():
		_selected = id
		_refresh())
	return button


func _objective(mission: Dictionary) -> String:
	return MissionData.objective_text(mission)


func _build_detail() -> void:
	for child in _detail.get_children():
		child.queue_free()
	var mission := MissionData.get_mission(_selected)
	if mission.is_empty():
		return
	var lock_text := MissionData.lock_reason(mission)
	var locked: bool = lock_text != ""
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", MenuKit.style(RISK_COLOURS[clampi(int(mission["risk"]) - 1, 0, 2)], Color(0, 0, 0, 0), 0))
	var bar_box := VBoxContainer.new()
	bar.add_child(bar_box)
	bar_box.add_child(MenuKit.heading(str(mission["name"]).to_upper(), 28, Color(1, 1, 1)))
	bar_box.add_child(MenuKit.heading("%s   Risk %d / 3" % [str(mission["type"]).capitalize(), int(mission["risk"])], 17, Color(1, 1, 1, 0.8)))
	_detail.add_child(bar)
	var description := MenuKit.heading(str(mission["description"]), 20, Color(1, 1, 1, 0.9))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(description)
	_detail.add_child(MenuKit.heading("OBJECTIVE", 15, Color(1, 1, 1, 0.55)))
	var goal := HBoxContainer.new()
	var box := Panel.new()
	box.custom_minimum_size = Vector2(18, 18)
	box.add_theme_stylebox_override("panel", MenuKit.style(Color(0, 0, 0, 0), Color(1, 1, 1, 0.8), 2, 0))
	goal.add_child(box)
	goal.add_child(MenuKit.heading("  " + _objective(mission), 20))
	_detail.add_child(goal)
	var extras := PackedStringArray()
	if float(mission.get("time_limit", 0.0)) > 0.0:
		extras.append("Time limit: %d s" % int(mission["time_limit"]))
	for id in mission.get("mods", []):
		extras.append("%s: %s" % [MissionData.MODS[id][0], MissionData.MODS[id][2]])
	var par := MissionData.par_time(mission)
	extras.append("Bonus: flawless (never hurt) +20%%%s" % ("   swift (under %d s) +20%%" % int(par) if par > 0.0 else ""))
	extras.append("A random modifier may be added when you start.")
	var extra_label := MenuKit.heading("\n".join(extras), 16, Color(1, 1, 1, 0.7))
	extra_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(extra_label)
	_detail.add_child(MenuKit.heading("REWARD", 15, Color(1, 1, 1, 0.55)))
	_detail.add_child(MenuKit.heading("%d qubits     %d points" % [int(mission["reward_qubits"]), int(mission["reward_points"])], 20, MenuKit.GOLD))
	if GameManager.is_mission_done(_selected):
		_detail.add_child(MenuKit.heading("COMPLETED. Replays pay %d%% qubits and no rank points." % int(GameManager.REPEAT_QUBIT_SHARE * 100.0), 16, Color(0.6, 1.0, 0.7)))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.add_child(spacer)
	var start := Button.new()
	start.text = "Start mission" if not locked else lock_text
	start.disabled = locked
	start.custom_minimum_size = Vector2(0, 60)
	start.add_theme_font_size_override("font_size", 24)
	start.pressed.connect(_start_mission.bind(_selected))
	_detail.add_child(start)


func _build_side() -> void:
	for child in _side.get_children():
		child.queue_free()
	_side.add_child(MenuKit.heading("THE LIGHTHOUSE", 20))
	_side.add_child(MenuKit.heading("%s   %d pts" % [GameManager.get_rank_name(), GameManager.points], 17, Color(1, 1, 1, 0.7)))
	_side.add_child(MenuKit.heading("Base  %d / %d" % [GameManager.base_health, GameManager.MAX_BASE_HEALTH], 17))
	_side.add_child(MenuKit.bar(float(GameManager.base_health) / float(GameManager.MAX_BASE_HEALTH), Color(0.45, 0.95, 0.45), 290.0))
	_side.add_child(MenuKit.heading("Power core  %s" % GameManager.core_text(), 17))
	_side.add_child(MenuKit.bar(float(GameManager.core_integrity) / float(GameManager.MAX_CORE_INTEGRITY), MenuKit.CYAN, 290.0))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(spacer)
	var cost := GameManager.repair_cost()
	var repair := Button.new()
	repair.custom_minimum_size = Vector2(0, 56)
	repair.text = "Base is fully repaired" if cost == 0 else "Repair base and core (%d qubits)" % cost
	repair.disabled = cost == 0 or GameManager.qubits < cost
	repair.pressed.connect(_repair)
	_side.add_child(repair)


func _repair() -> void:
	GameManager.repair_all()
	GameManager.save_game()


func _start_mission(mission_id: String) -> void:
	# Missions are played out in the grounds, at the mission's marked site.
	GameManager.start_mission(mission_id)
	GameManager.grounds_visit = true
	SceneLoader.go("res://scenes/base/base_defence.tscn")
