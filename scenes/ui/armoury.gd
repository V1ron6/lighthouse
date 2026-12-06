extends Control
## Armoury: every item, grouped by type, with the rank it needs.
## Shows what the player owns and what is still locked. Buying comes in Stage 7.

const ItemData := preload("res://data/item_data.gd")
const TYPE_TITLES := {"weapon": "WEAPONS", "defence": "LIGHTHOUSE DEFENCES", "crew": "CREW", "vehicle": "VEHICLES"}
const WeaponData := preload("res://data/weapon_data.gd")
const MenuBackdrop := preload("res://scenes/ui/menu_backdrop.gd")

var _list: VBoxContainer
var _header: Label


func _ready() -> void:
	MenuBackdrop.add_to(self)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	_header = Label.new()
	_header.add_theme_font_size_override("font_size", 28)
	root.add_child(_header)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(0, 64)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/interior/lighthouse_interior.tscn"))
	root.add_child(back)

	_rebuild()


func _rebuild() -> void:
	_header.text = "ARMOURY  |  %s  |  turret slots: %d  |  comrade slots: %d" % [GameManager.get_rank_name(), GameManager.max_turrets(), GameManager.max_comrades()]
	for child in _list.get_children():
		child.queue_free()
	for type in ItemData.TYPE_ORDER:
		var title := Label.new()
		title.text = TYPE_TITLES[type]
		title.add_theme_font_size_override("font_size", 22)
		title.modulate = Color(0.3, 0.88, 1.0)
		_list.add_child(title)
		if type == "weapon":
			var slots := Label.new()
			slots.text = "  LOADOUT %d/%d (keys 1-4 in the field). Equip the weapons you want to carry." % [GameManager.loadout.size(), GameManager.LOADOUT_SLOTS]
			slots.add_theme_font_size_override("font_size", 18)
			_list.add_child(slots)
		for id in ItemData.ids_of_type(type):
			if type == "weapon":
				_list.add_child(_make_weapon_row(id))
			else:
				_list.add_child(_make_row(id))


func _make_row(id: String) -> Label:
	var info := ItemData.get_item(id)
	var need: int = info["min_rank"]
	var owned: int = GameManager.inventory.get(id, 0)
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 20)
	var status := ""
	if GameManager.rank_index < need:
		status = "LOCKED - needs %s" % GameManager.RANK_NAMES[need]
		label.modulate = Color(0.55, 0.55, 0.6)
	elif owned > 0:
		status = "owned x%d - ready" % owned
	else:
		status = "unlocked - not owned"
	if owned > 0 and GameManager.rank_index < need:
		status += " (owned x%d, rank too low)" % owned
	label.text = "  %s   |   %d qubits   |   %s" % [info["name"], info["price"], status]
	return label


func _weapon_stats_text(id: String) -> String:
	if WeaponData.MELEE.has(id):
		var m: Dictionary = WeaponData.MELEE[id]
		return "MELEE  dmg %d  |  %.1f swings/s  |  reach %.1f m\n%s" % [int(m["damage"]), 1.0 / float(m["interval"]), float(m["reach"]), String(m.get("blurb", ""))]
	var st: Dictionary = WeaponData.stats(id)
	var dmg: int = int(st.get("damage", 0))
	var pellets: int = int(st.get("pellets", 1))
	var dmg_text := str(dmg) if pellets <= 1 else "%d x%d" % [dmg, pellets]
	return "dmg %s  |  %.1f shots/s  |  range %d m\n%s" % [dmg_text, 1.0 / maxf(0.05, float(st.get("interval", 0.3))), int(st.get("range", 0)), String(WeaponData.BLURBS.get(id, ""))]


func _make_weapon_row(id: String) -> Control:
	var info := ItemData.get_item(id)
	var need: int = info["min_rank"]
	var usable := GameManager.rank_index >= need
	var owned := GameManager.has_item(id) or id == "energy_rifle"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var text := Label.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_font_size_override("font_size", 17)
	var status := ""
	if not usable:
		status = "LOCKED - needs %s" % GameManager.RANK_NAMES[need]
		text.modulate = Color(0.55, 0.55, 0.6)
	elif owned:
		status = "EQUIPPED" if GameManager.is_equipped(id) else "owned"
	else:
		status = "not owned - %d qubits" % int(info["price"])
	text.text = "  %s   [%s]\n  %s" % [info["name"], status, _weapon_stats_text(id).replace("\n", "\n  ")]
	row.add_child(text)
	var button := Button.new()
	button.custom_minimum_size = Vector2(150, 56)
	button.text = "Unequip" if GameManager.is_equipped(id) else "Equip"
	button.disabled = not (usable and owned)
	button.pressed.connect(_on_toggle.bind(id))
	row.add_child(button)
	return row


func _on_toggle(id: String) -> void:
	GameManager.toggle_equipped(id)
	GameManager.save_game()
	_rebuild()
