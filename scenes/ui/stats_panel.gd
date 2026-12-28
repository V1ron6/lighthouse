extends CanvasLayer
## Service record (Stage 105): rank, counted stats and every service ribbon with its progress.
## Opens from the pause menu. Works while the tree is paused.

const RibbonData := preload("res://data/ribbon_data.gd")
const ACCENT := Color(0.3, 0.88, 1.0)
const GOLD := Color(1.0, 0.8, 0.3)
const KILL_KINDS := ["scout", "soldier", "heavy", "flyer", "mothership"]


func _ready() -> void:
	layer = 62
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.02, 0.06, 0.88)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(centre)
	var panel := PanelContainer.new()
	centre.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(820.0, minf(640.0, get_viewport().get_visible_rect().size.y * 0.9))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	scroll.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "SERVICE RECORD"
	title.add_theme_font_size_override("font_size", 28)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "Close  [Esc]"
	close.custom_minimum_size = Vector2(150, 44)
	close.pressed.connect(queue_free)
	head.add_child(close)

	var who := Label.new()
	who.text = "%s   |   %d points   |   %d qubits   |   day %d" % [GameManager.get_rank_name(), GameManager.points, GameManager.qubits, GameManager.day_count]
	who.modulate = ACCENT
	box.add_child(who)

	box.add_child(_heading("COMBAT"))
	var kills := int(GameManager.stats.get("kills", 0))
	box.add_child(_line("Aliens down", str(kills)))
	for kind in KILL_KINDS:
		var n := int(GameManager.stats.get("kills_" + str(kind), 0))
		if n > 0:
			box.add_child(_line("   " + str(kind).capitalize() + "s", str(n)))

	box.add_child(_heading("OPERATIONS"))
	box.add_child(_line("Missions won", str(int(GameManager.stats.get("missions", 0)))))
	box.add_child(_line("Colonies retaken", str(int(GameManager.stats.get("retaken", 0)))))
	box.add_child(_line("Survivors brought home", str(int(GameManager.stats.get("rescues", 0)))))
	box.add_child(_line("Soldiers healed in the ward", str(int(GameManager.stats.get("recovered", 0)))))
	box.add_child(_line("Colonies currently fallen", str(GameManager.fallen_colonies.size())))

	box.add_child(_heading("SERVICE RIBBONS  %d / %d" % [GameManager.ribbons.size(), RibbonData.count()]))
	for ribbon in RibbonData.RIBBONS:
		box.add_child(_ribbon_row(ribbon))


func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", GOLD)
	return label


func _line(name_text: String, value: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var left := Label.new()
	left.text = name_text
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var right := Label.new()
	right.text = value
	row.add_child(right)
	return row


func _ribbon_row(ribbon: Dictionary) -> HBoxContainer:
	var earned: bool = str(ribbon["id"]) in GameManager.ribbons
	var have := mini(int(GameManager.stats.get(str(ribbon["stat"]), 0)), int(ribbon["need"]))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var swatch := ColorRect.new()
	swatch.custom_minimum_size = Vector2(46, 14)
	swatch.color = GOLD if earned else Color(0.2, 0.22, 0.26)
	row.add_child(swatch)
	var text := Label.new()
	text.text = "%s  -  %s" % [ribbon["name"], ribbon["blurb"]]
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.modulate = Color.WHITE if earned else Color(0.62, 0.66, 0.72)
	row.add_child(text)
	var progress := Label.new()
	progress.text = "EARNED" if earned else "%d / %d" % [have, int(ribbon["need"])]
	progress.modulate = GOLD if earned else Color(0.62, 0.66, 0.72)
	row.add_child(progress)
	return row


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()
