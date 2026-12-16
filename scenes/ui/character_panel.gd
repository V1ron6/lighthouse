extends ColorRect
## Character screen, opened from the desk machine in your room. Weapons grid on the left (tap one
## for details, Equip / Unequip), the selected weapon's stats beside it, a silhouette in the
## middle, and on the right your name, rank, progress and what you command.

signal closed

const ItemData := preload("res://data/item_data.gd")
const WeaponData := preload("res://data/weapon_data.gd")
const MenuKit := preload("res://scenes/ui/menu_kit.gd")
const Icons := preload("res://scripts/icons.gd")
const GOLD := Color(0.85, 0.72, 0.42)
const DIM := Color(1, 1, 1, 0.55)

var _selected := "energy_rifle"
var _slot_buttons := {}
var _details: VBoxContainer
var _loadout_label: Label


## The silhouette in the middle: a plain figure drawn from polygons.
class Silhouette extends Control:
	func _draw() -> void:
		var colour := Color(0.85, 0.72, 0.42, 0.95)
		var w := size.x
		var h := size.y
		var cx := w * 0.5
		var unit := minf(w / 2.2, h / 5.0)
		var top := (h - unit * 4.6) * 0.5
		draw_circle(Vector2(cx, top + unit * 0.45), unit * 0.42, colour)
		# Neck, torso, arms, hips and legs.
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - unit * 0.15, top + unit * 0.8), Vector2(cx + unit * 0.15, top + unit * 0.8),
			Vector2(cx + unit * 0.25, top + unit * 1.0), Vector2(cx - unit * 0.25, top + unit * 1.0)]), colour)
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - unit * 0.75, top + unit * 1.0), Vector2(cx + unit * 0.75, top + unit * 1.0),
			Vector2(cx + unit * 0.55, top + unit * 2.35), Vector2(cx + unit * 0.45, top + unit * 2.55),
			Vector2(cx - unit * 0.45, top + unit * 2.55), Vector2(cx - unit * 0.55, top + unit * 2.35)]), colour)
		for side in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([
				Vector2(cx + side * unit * 0.72, top + unit * 1.05), Vector2(cx + side * unit * 1.0, top + unit * 1.15),
				Vector2(cx + side * unit * 1.1, top + unit * 2.4), Vector2(cx + side * unit * 0.88, top + unit * 2.45),
				Vector2(cx + side * unit * 0.68, top + unit * 1.55)]), colour)
			draw_colored_polygon(PackedVector2Array([
				Vector2(cx + side * unit * 0.05, top + unit * 2.5), Vector2(cx + side * unit * 0.5, top + unit * 2.5),
				Vector2(cx + side * unit * 0.42, top + unit * 3.8), Vector2(cx + side * unit * 0.45, top + unit * 4.3),
				Vector2(cx + side * unit * 0.6, top + unit * 4.5), Vector2(cx + side * unit * 0.0, top + unit * 4.5),
				Vector2(cx + side * unit * 0.12, top + unit * 3.8)]), colour)
		# A thin floor line under the feet.
		draw_line(Vector2(cx - unit * 1.2, top + unit * 4.6), Vector2(cx + unit * 1.2, top + unit * 4.6), Color(colour, 0.35), 2.0)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.03, 0.03, 0.04, 0.96)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var back := Button.new()
	back.text = "<   CHARACTER"
	back.flat = true
	back.position = Vector2(48, 28)
	back.add_theme_font_size_override("font_size", 26)
	back.pressed.connect(_close)
	add_child(back)
	var rule := ColorRect.new()
	rule.color = Color(1, 1, 1, 0.25)
	rule.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	rule.offset_top = 86.0
	rule.offset_bottom = 87.0
	rule.offset_left = 48.0
	rule.offset_right = -48.0
	add_child(rule)

	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 56.0
	row.offset_right = -56.0
	row.offset_top = 104.0
	row.offset_bottom = -64.0
	row.add_theme_constant_override("separation", 26)
	add_child(row)

	# Left: the weapon grid.
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(300, 0)
	left.add_theme_constant_override("separation", 10)
	row.add_child(left)
	left.add_child(MenuKit.heading("WEAPONS", 26, Color(1, 1, 1)))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	left.add_child(grid)
	for id in WeaponData.ORDER:
		grid.add_child(_slot(str(id)))
	for id in WeaponData.MELEE:
		if not WeaponData.ORDER.has(id):
			grid.add_child(_slot(str(id)))
	_loadout_label = MenuKit.heading("", 15, DIM)
	left.add_child(_loadout_label)

	# Middle-left: details of the selected weapon.
	_details = VBoxContainer.new()
	_details.custom_minimum_size = Vector2(330, 0)
	_details.add_theme_constant_override("separation", 8)
	row.add_child(_details)

	# Middle: silhouette.
	var figure := Silhouette.new()
	figure.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	figure.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(figure)

	# Right: who you are.
	row.add_child(_build_profile())

	var hint := MenuKit.heading("Esc   Back", 15, DIM)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left = 56.0
	hint.offset_top = -44.0
	hint.offset_bottom = -14.0
	add_child(hint)
	var chip := MenuKit.heading("%d qubits" % GameManager.qubits, 18, MenuKit.CYAN)
	chip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	chip.offset_left = -300.0
	chip.offset_right = -56.0
	chip.offset_top = -44.0
	chip.offset_bottom = -14.0
	chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(chip)
	_refresh()


func _slot(id: String) -> Control:
	var button := Button.new()
	button.custom_minimum_size = Vector2(88, 88)
	button.toggle_mode = false
	button.pressed.connect(func():
		_selected = id
		_refresh())
	var texture := Icons.get_icon(id)
	if texture != null:
		button.icon = texture
		button.expand_icon = true
	else:
		button.text = _short(id)
	_slot_buttons[id] = button
	return button


func _short(id: String) -> String:
	var parts := id.split("_")
	var out := ""
	for part in parts:
		out += str(part).substr(0, 1).to_upper()
	return out


func _owned(id: String) -> bool:
	return id == "energy_rifle" or id == "machete" or GameManager.has_item(id)


func _refresh() -> void:
	for id in _slot_buttons:
		var button: Button = _slot_buttons[id]
		var owned := _owned(str(id))
		var chosen: bool = str(id) == _selected
		var equipped := GameManager.is_equipped(str(id))
		var border := Color(1, 1, 1, 0.95) if chosen else (GOLD if equipped else Color(1, 1, 1, 0.2))
		var fill := Color(0.12, 0.12, 0.14, 0.95) if owned else Color(0.04, 0.04, 0.05, 0.9)
		var style := MenuKit.style(fill, border, 2 if (chosen or equipped) else 1, 2)
		for state in ["normal", "hover", "pressed", "focus"]:
			button.add_theme_stylebox_override(state, style)
		button.modulate = Color(1, 1, 1, 1.0 if owned else 0.35)
	_loadout_label.text = "Equipped %d of %d   (gold border = equipped)" % [GameManager.loadout.size(), GameManager.LOADOUT_SLOTS]
	_build_details()


func _stats(id: String) -> Array:
	if WeaponData.MELEE.has(id):
		var m: Dictionary = WeaponData.MELEE[id]
		return [
			["Damage", str(int(m["damage"])), float(m["damage"]) / 80.0],
			["Speed", "%.1f/s" % (1.0 / float(m["interval"])), (1.0 / float(m["interval"])) / 3.0],
			["Reach", "%.1f m" % float(m["reach"]), float(m["reach"]) / 3.0],
		]
	var st: Dictionary = WeaponData.stats(id)
	var pellets := maxi(int(st.get("pellets", 1)), 1)
	var damage := int(st.get("damage", 0)) * pellets
	var rate := 1.0 / maxf(0.05, float(st.get("interval", 0.3)))
	var reach := float(st.get("range", 0))
	return [
		["Damage", str(damage), float(damage) / 120.0],
		["Fire rate", "%.1f/s" % rate, rate / 12.0],
		["Range", "%d m" % int(reach), reach / 250.0],
	]


func _build_details() -> void:
	for child in _details.get_children():
		child.queue_free()
	if not ItemData.exists(_selected):
		return
	var info := ItemData.get_item(_selected)
	var need := int(info["min_rank"])
	var usable := GameManager.rank_index >= need
	var owned := _owned(_selected)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	_details.add_child(top)
	var name_label := MenuKit.heading(str(info["name"]), 26, Color(1, 1, 1))
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_label)
	if GameManager.is_equipped(_selected):
		top.add_child(MenuKit.heading("EQUIPPED", 14, GOLD))
	_details.add_child(MenuKit.heading(str(info["type"]).capitalize(), 14, DIM))
	_details.add_child(MenuKit.heading("RANK REQUIRED", 13, DIM))
	_details.add_child(MenuKit.heading(GameManager.RANK_NAMES[need], 18, Color(1, 1, 1) if usable else Color(1.0, 0.5, 0.4)))
	var big: Array = _stats(_selected)[0]
	_details.add_child(MenuKit.heading(str(big[1]), 44, Color(1, 1, 1)))
	_details.add_child(MenuKit.heading("Damage", 14, DIM))
	for entry in _stats(_selected):
		var line := HBoxContainer.new()
		var label := MenuKit.heading(str(entry[0]), 15, Color(1, 1, 1, 0.8))
		label.custom_minimum_size = Vector2(90, 0)
		line.add_child(label)
		line.add_child(MenuKit.bar(float(entry[2]), GOLD, 130.0))
		line.add_child(MenuKit.heading("  " + str(entry[1]), 15, Color(1, 1, 1, 0.8)))
		_details.add_child(line)
	var blurb := ""
	if WeaponData.MELEE.has(_selected):
		blurb = String(WeaponData.MELEE[_selected].get("blurb", ""))
	else:
		blurb = String(WeaponData.BLURBS.get(_selected, ""))
	var text := MenuKit.heading(blurb, 15, Color(1, 1, 1, 0.6))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.add_child(text)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_details.add_child(spacer)
	var toggle := Button.new()
	toggle.text = "Unequip" if GameManager.is_equipped(_selected) else ("Equip" if owned and usable else ("Locked" if owned else "Not owned"))
	toggle.disabled = not (owned and usable)
	toggle.custom_minimum_size = Vector2(0, 48)
	toggle.add_theme_font_size_override("font_size", 20)
	toggle.pressed.connect(func():
		GameManager.toggle_equipped(_selected)
		GameManager.save_game()
		_refresh())
	_details.add_child(toggle)


func _build_profile() -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(330, 0)
	box.add_theme_constant_override("separation", 6)
	var name_label := MenuKit.heading(GameManager.display_name(), 34, GOLD)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_label)
	var rule := ColorRect.new()
	rule.color = Color(GOLD, 0.5)
	rule.custom_minimum_size = Vector2(0, 1)
	box.add_child(rule)
	box.add_child(MenuKit.heading(GameManager.RANK_NAMES[GameManager.rank_index], 15, DIM))
	box.add_child(MenuKit.heading("LEVEL %d" % (GameManager.rank_index + 1), 24, Color(1, 1, 1)))
	var next := GameManager.points_to_next_rank()
	box.add_child(MenuKit.heading("%d points%s" % [GameManager.points, ("   (%d to next rank)" % next) if next > 0 else "   (top rank)"], 14, DIM))
	box.add_child(MenuKit.bar(GameManager.rank_progress(), GOLD, 300.0))
	box.add_child(_gap())
	var base_pct := float(GameManager.base_health) / float(GameManager.MAX_BASE_HEALTH)
	var core_pct := float(GameManager.core_integrity) / float(GameManager.MAX_CORE_INTEGRITY)
	box.add_child(_stat_line("Lighthouse", "%d%%" % int(base_pct * 100.0), base_pct, Color(1.0, 0.45, 0.35)))
	box.add_child(_stat_line("Core", "%d%%" % int(core_pct * 100.0), core_pct, Color(0.4, 0.75, 1.0)))
	box.add_child(_gap())
	var standing := _colony_count() - GameManager.fallen_colonies.size()
	box.add_child(_stat_line("Missions won", str(GameManager.missions_completed), minf(float(GameManager.missions_completed) / 20.0, 1.0), Color(0.55, 1.0, 0.65)))
	box.add_child(_stat_line("Colonies", "%d standing" % standing, clampf(float(standing) / maxf(1.0, float(_colony_count())), 0.0, 1.0), Color(0.3, 0.88, 1.0)))
	box.add_child(_gap())
	box.add_child(_stat_line("Turret slots", "%d of %d" % [GameManager.usable_turrets(), GameManager.max_turrets()], clampf(float(GameManager.usable_turrets()) / maxf(1.0, float(GameManager.max_turrets())), 0.0, 1.0), Color(1, 1, 1, 0.8)))
	box.add_child(_stat_line("Comrade slots", "%d of %d" % [GameManager.usable_comrades(), GameManager.max_comrades()], clampf(float(GameManager.usable_comrades()) / maxf(1.0, float(GameManager.max_comrades())), 0.0, 1.0), Color(1, 1, 1, 0.8)))
	return box


func _colony_count() -> int:
	return (load("res://data/colony_data.gd") as GDScript).ids().size()


func _gap() -> Control:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	return gap


func _stat_line(label_text: String, value: String, fraction: float, colour: Color) -> Control:
	var line := HBoxContainer.new()
	var label := MenuKit.heading(label_text, 15, Color(1, 1, 1, 0.8))
	label.custom_minimum_size = Vector2(110, 0)
	line.add_child(label)
	line.add_child(MenuKit.bar(fraction, colour, 120.0))
	var number := MenuKit.heading("  " + value, 15, Color(1, 1, 1, 0.8))
	number.custom_minimum_size = Vector2(90, 0)
	line.add_child(number)
	return line


func _input(event: InputEvent) -> void:
	if MenuKit.is_back(event):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	closed.emit()
	queue_free()
