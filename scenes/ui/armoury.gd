extends Control
## Armoury, laid out like an inventory: the chosen item's details and stat bars on the left, a
## big picture of it in the middle, and a grid of everything on the right (weapons on top,
## defences, crew and vehicles below as smaller tiles). Click a tile to inspect it; weapons can
## be equipped (up to the loadout size, keys 1-4 in the field).

const ItemData := preload("res://data/item_data.gd")
const WeaponData := preload("res://data/weapon_data.gd")
const MenuKit := preload("res://scenes/ui/menu_kit.gd")
const Icons := preload("res://scripts/icons.gd")

var _selected := ""
var _left: VBoxContainer
var _art: Control
var _weapon_grid: GridContainer
var _tool_grid: GridContainer
var _slots: Label


func _ready() -> void:
	var content := MenuKit.chrome(self, "Armoury", _back)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	content.add_child(row)

	_left = VBoxContainer.new()
	_left.custom_minimum_size = Vector2(400, 0)
	_left.add_theme_constant_override("separation", 10)
	row.add_child(_left)

	_art = Control.new()
	_art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(_art)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(372, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(350, 0)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	scroll.add_child(right)
	right.add_child(MenuKit.heading("WEAPONS", 18))
	_weapon_grid = GridContainer.new()
	_weapon_grid.columns = 3
	_weapon_grid.add_theme_constant_override("h_separation", 8)
	_weapon_grid.add_theme_constant_override("v_separation", 8)
	right.add_child(_weapon_grid)
	right.add_child(MenuKit.heading("DEFENCES, CREW AND VEHICLES", 16))
	_tool_grid = GridContainer.new()
	_tool_grid.columns = 4
	_tool_grid.add_theme_constant_override("h_separation", 8)
	_tool_grid.add_theme_constant_override("v_separation", 8)
	right.add_child(_tool_grid)
	_slots = MenuKit.heading("", 15, Color(1, 1, 1, 0.6))
	_slots.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_slots)

	var equipped := GameManager.equipped_weapons()
	_selected = str(equipped[0]) if not equipped.is_empty() else "energy_rifle"
	_rebuild()


func _unhandled_input(event: InputEvent) -> void:
	if MenuKit.is_back(event):
		_back()


func _back() -> void:
	SceneLoader.go("res://scenes/interior/lighthouse_interior.tscn")


func _rebuild() -> void:
	MenuKit.refresh_chip(self)
	_slots.text = "Turret slots %d   Comrade slots %d\nLoadout %d / %d" % [GameManager.max_turrets(), GameManager.max_comrades(), GameManager.loadout.size(), GameManager.LOADOUT_SLOTS]
	for child in _weapon_grid.get_children():
		child.queue_free()
	for child in _tool_grid.get_children():
		child.queue_free()
	for id in ItemData.ids_of_type("weapon"):
		_weapon_grid.add_child(_tile(str(id), 84.0))
	for type in ["defence", "crew", "vehicle"]:
		for id in ItemData.ids_of_type(type):
			_tool_grid.add_child(_tile(str(id), 68.0))
	_build_details()
	_build_art()


func _tile(id: String, side: float) -> Button:
	var info := ItemData.get_item(id)
	var usable := GameManager.rank_index >= int(info["min_rank"])
	var owned := GameManager.has_item(id) or id == "energy_rifle"
	var button := Button.new()
	button.custom_minimum_size = Vector2(side, side)
	button.tooltip_text = str(info["name"])
	button.expand_icon = true
	var texture := Icons.get_icon(id)
	if texture != null:
		button.icon = texture
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	else:
		button.text = str(info["name"]).left(3).to_upper()
		button.add_theme_font_size_override("font_size", 15)
	var chosen := id == _selected
	var equipped := GameManager.is_equipped(id)
	var edge := Color(1, 1, 1, 0.95) if chosen else (MenuKit.CYAN if equipped else Color(1, 1, 1, 0.25))
	button.add_theme_stylebox_override("normal", MenuKit.style(Color(1, 1, 1, 0.1) if chosen else Color(0, 0, 0, 0.45), edge, 2 if (chosen or equipped) else 1))
	button.add_theme_stylebox_override("hover", MenuKit.style(Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.8)))
	button.add_theme_stylebox_override("pressed", MenuKit.style(Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.95), 2))
	if not usable or not owned:
		button.modulate = Color(1, 1, 1, 0.45)
	button.pressed.connect(func():
		_selected = id
		_rebuild())
	return button


const NOTES := {
	"turret": "Auto-firing gun post for the lighthouse grounds. Needs ammo; cheap and reliable.",
	"heavy_turret": "Twin-barrel mount with heavy rounds. Slow to turn, brutal on armour.",
	"shield_barrier": "Projects a shield over the walls and soaks up incoming fire.",
	"beam_amplifier": "Boosts the lamp beam so it burns raiders out of the sky.",
	"comrade": "A soldier who patrols with you and defends the grounds.",
	"fighter_jet": "Fast single-seat fighter. Missiles and cannon, thin armour.",
	"interceptor": "Light, very fast jet built to hunt other aircraft.",
	"helicopter": "Hovering gunship, good for ground support and landing at colonies.",
	"gunship": "Heavy armed helicopter with a wide gun arc and lots of armour.",
	"buggy": "Light, quick ground car for patrols and supply runs.",
	"armoured_car": "Plated six-wheeler. Carries more, takes more.",
	"battle_tank": "Tracked heavy cannon. Slow, tough, and loud.",
}


func _blurb(id: String) -> String:
	if NOTES.has(id):
		return String(NOTES[id])
	if WeaponData.MELEE.has(id):
		return String(WeaponData.MELEE[id].get("blurb", ""))
	return String(WeaponData.BLURBS.get(id, ""))


## Stat bars: [label, shown value, fraction 0..1].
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
	var heat := float(st.get("heat", 0.0))
	var spread := float(st.get("spread", 0.0))
	var rows: Array = [
		["Damage", str(damage), float(damage) / 120.0],
		["Fire rate", "%.1f/s" % rate, rate / 12.0],
		["Range", "%d m" % int(reach), reach / 250.0],
		["Accuracy", "%d%%" % int(clampf(1.0 - spread * 14.0, 0.0, 1.0) * 100.0), clampf(1.0 - spread * 14.0, 0.0, 1.0)],
		["Heat/shot", "%d" % int(heat), heat / 60.0],
		["DPS", "%d" % int(damage * rate), damage * rate / 150.0],
	]
	if pellets > 1:
		rows.append(["Pellets", "x%d" % pellets, pellets / 10.0])
	if float(st.get("splash", 0.0)) > 0.0:
		rows.append(["Blast", "%.0f m" % float(st["splash"]), float(st["splash"]) / 8.0])
	if int(st.get("chain", 0)) > 0:
		rows.append(["Chains", "+%d targets" % int(st["chain"]), int(st["chain"]) / 5.0])
	return rows


func _build_details() -> void:
	for child in _left.get_children():
		child.queue_free()
	if not ItemData.exists(_selected):
		return
	var info := ItemData.get_item(_selected)
	var need := int(info["min_rank"])
	var usable := GameManager.rank_index >= need
	var is_weapon := str(info["type"]) == "weapon"
	var owned := GameManager.has_item(_selected) or _selected == "energy_rifle"
	_left.add_child(MenuKit.heading(str(info["name"]), 30, MenuKit.CYAN))
	var blurb := MenuKit.heading(_blurb(_selected), 17, Color(1, 1, 1, 0.8))
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_left.add_child(blurb)
	var status := "%s   |   %d qubits" % [str(info["type"]).capitalize(), int(info["price"])]
	if not usable:
		status += "   |   LOCKED: needs %s" % GameManager.RANK_NAMES[need]
	elif is_weapon and owned:
		status += "   |   %s" % ("EQUIPPED" if GameManager.is_equipped(_selected) else "owned")
	elif not is_weapon:
		status += "   |   owned x%d" % int(GameManager.inventory.get(_selected, 0))
	elif not owned:
		status += "   |   not owned (buy it in the Market)"
	_left.add_child(MenuKit.heading(status, 16, Color(1, 1, 1, 0.65)))
	if is_weapon:
		_left.add_child(MenuKit.heading("DETAILS", 16, Color(1, 1, 1, 0.6)))
		for entry in _stats(_selected):
			var line := HBoxContainer.new()
			var name_label := MenuKit.heading(str(entry[0]), 17)
			name_label.custom_minimum_size = Vector2(110, 0)
			line.add_child(name_label)
			line.add_child(MenuKit.bar(float(entry[2]), Color(1, 1, 1, 0.9), 170.0))
			var value := MenuKit.heading("  " + str(entry[1]), 17)
			line.add_child(value)
			_left.add_child(line)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left.add_child(spacer)
	if is_weapon and owned and WeaponData.STATS.has(_selected):
		var level := GameManager.weapon_level(_selected)
		var tune := Button.new()
		tune.custom_minimum_size = Vector2(0, 48)
		tune.add_theme_font_size_override("font_size", 19)
		if level >= GameManager.MAX_WEAPON_LEVEL:
			tune.text = "Fully tuned (level %d, +%d%% damage)" % [level, level * 15]
			tune.disabled = true
		else:
			tune.text = "Tune to level %d (+15%% damage): %d qubits" % [level + 1, GameManager.tune_cost(_selected)]
			tune.disabled = GameManager.qubits < GameManager.tune_cost(_selected)
			tune.pressed.connect(_on_tune.bind(_selected))
		_left.add_child(tune)
	if is_weapon:
		var toggle := Button.new()
		toggle.text = "Unequip" if GameManager.is_equipped(_selected) else "Equip"
		toggle.disabled = not (usable and owned)
		toggle.custom_minimum_size = Vector2(0, 56)
		toggle.add_theme_font_size_override("font_size", 22)
		toggle.pressed.connect(_on_toggle.bind(_selected))
		_left.add_child(toggle)


func _build_art() -> void:
	for child in _art.get_children():
		child.queue_free()
	var ring := Panel.new()
	ring.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ring.custom_minimum_size = Vector2(360, 360)
	ring.offset_left = -180.0
	ring.offset_right = 180.0
	ring.offset_top = -180.0
	ring.offset_bottom = 180.0
	var circle := MenuKit.style(Color(0.3, 0.88, 1.0, 0.05), Color(0.3, 0.88, 1.0, 0.35), 2, 180)
	ring.add_theme_stylebox_override("panel", circle)
	_art.add_child(ring)
	var texture := Icons.get_icon(_selected)
	if texture != null:
		var picture := TextureRect.new()
		picture.texture = texture
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		picture.offset_left = -130.0
		picture.offset_right = 130.0
		picture.offset_top = -130.0
		picture.offset_bottom = 130.0
		picture.modulate = Color(0.85, 0.95, 1.0)
		_art.add_child(picture)
	else:
		var initial := MenuKit.heading(ItemData.item_name(_selected).left(1), 150, Color(1, 1, 1, 0.8))
		initial.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		initial.offset_left = -60.0
		initial.offset_top = -100.0
		_art.add_child(initial)


func _on_tune(id: String) -> void:
	if GameManager.tune_weapon(id):
		GameManager.save_game()
	_rebuild()


func _on_toggle(id: String) -> void:
	GameManager.toggle_equipped(id)
	GameManager.save_game()
	_rebuild()
