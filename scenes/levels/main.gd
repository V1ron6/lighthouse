extends Control
## Hub (main menu). Status card on the left, big icon buttons on the right.
## Test buttons live in a Dev tools panel that is closed by default and goes before release.

const StoryData := preload("res://data/story_data.gd")
const ColonyData := preload("res://data/colony_data.gd")
const AudioPanel := preload("res://scenes/ui/audio_panel.gd")
const MenuBackdrop := preload("res://scenes/ui/menu_backdrop.gd")
const Icons := preload("res://scripts/icons.gd")

const ACCENT := Color(0.3, 0.88, 1.0)

var _rank_label: Label
var _rank_bar: ProgressBar
var _qubit_label: Label
var _base_bar: ProgressBar
var _base_label: Label
var _core_bar: ProgressBar
var _core_label: Label
var _colony_label: Label
var _ending_label: Label
var _dev_panel: PanelContainer


func _ready() -> void:
	# First launch: show the intro story first.
	if not GameManager.has_seen_intro:
		GameManager.call_deferred("open_story", StoryData.INTRO_PAGES, "HOW IT CAME TO THIS", "intro")
		return

	MenuBackdrop.add_to(self)
	Music.set_floor(0.1)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	add_child(margin)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 36)
	margin.add_child(columns)
	columns.add_child(_build_left())
	columns.add_child(_build_right())

	_build_dev_panel()

	EventBus.qubits_changed.connect(_refresh)
	EventBus.points_changed.connect(_refresh)
	EventBus.rank_changed.connect(_refresh)
	EventBus.base_health_changed.connect(_refresh)
	EventBus.core_integrity_changed.connect(_refresh)
	_refresh()


# --- Layout ---

func _build_left() -> Control:
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(430, 0)
	column.add_theme_constant_override("separation", 14)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	column.add_child(head)
	if ResourceLoader.exists("res://assets/logo/logo.png"):
		var logo := TextureRect.new()
		logo.texture = load("res://assets/logo/logo.png")
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.custom_minimum_size = Vector2(96, 96)
		head.add_child(logo)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", -6)
	head.add_child(titles)
	var title := Label.new()
	title.text = "LIGHTHOUSE"
	title.add_theme_font_size_override("font_size", 52)
	titles.add_child(title)
	var tag := Label.new()
	tag.text = "Keep the light on."
	tag.add_theme_font_size_override("font_size", 22)
	tag.modulate = Color(ACCENT, 0.9)
	titles.add_child(tag)

	var card := PanelContainer.new()
	column.add_child(card)
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 10)
	card.add_child(stats)

	var rank_row := _row("rank")
	_rank_label = rank_row[1]
	stats.add_child(rank_row[0])
	_rank_bar = _bar(ACCENT)
	stats.add_child(_rank_bar)

	var qubit_row := _row("qubit")
	_qubit_label = qubit_row[1]
	stats.add_child(qubit_row[0])

	var base_row := _row("base")
	_base_label = base_row[1]
	stats.add_child(base_row[0])
	_base_bar = _bar(Color(0.45, 0.9, 0.55))
	stats.add_child(_base_bar)

	var core_row := _row("core")
	_core_label = core_row[1]
	stats.add_child(core_row[0])
	_core_bar = _bar(Color(1.0, 0.8, 0.4))
	stats.add_child(_core_bar)

	_colony_label = Label.new()
	_colony_label.add_theme_font_size_override("font_size", 20)
	stats.add_child(_colony_label)
	_ending_label = Label.new()
	_ending_label.add_theme_font_size_override("font_size", 18)
	_ending_label.modulate = Color(1.0, 0.8, 0.4)
	stats.add_child(_ending_label)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	var dev := Button.new()
	dev.text = "Dev tools"
	dev.icon = Icons.get_icon("dev")
	dev.custom_minimum_size = Vector2(160, 44)
	dev.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	dev.pressed.connect(func(): _dev_panel.visible = not _dev_panel.visible)
	column.add_child(dev)
	return column


func _build_right() -> Control:
	var wrap := VBoxContainer.new()
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	wrap.add_child(grid)

	_menu_button(grid, "Back to the lighthouse", "base", func(): get_tree().change_scene_to_file("res://scenes/interior/lighthouse_interior.tscn"), true)
	_menu_button(grid, "Missions", "missions", func(): get_tree().change_scene_to_file("res://scenes/missions/mission_select.tscn"), true)
	_menu_button(grid, "Defend the lighthouse", "jet", func(): get_tree().change_scene_to_file("res://scenes/base/base_defence.tscn"))
	_menu_button(grid, "Market", "market", func(): get_tree().change_scene_to_file("res://scenes/ui/market.tscn"))
	_menu_button(grid, "Armoury", "armoury", func(): get_tree().change_scene_to_file("res://scenes/ui/armoury.tscn"))
	_menu_button(grid, "Radio log", "radio", _open_radio_log)
	_menu_button(grid, "Colonies", "colonies", _open_colonies)
	_menu_button(grid, "Audio", "audio", func(): add_child(AudioPanel.new()))
	if GameManager.can_make_final_choice():
		_menu_button(grid, "FINAL TRANSMISSION", "core", _open_final, true)
	return wrap


func _build_dev_panel() -> void:
	_dev_panel = PanelContainer.new()
	_dev_panel.visible = false
	_dev_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_dev_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_dev_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_dev_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_dev_panel.add_child(box)
	var title := Label.new()
	title.text = "DEV TOOLS (removed before release)"
	box.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	_dev_button(grid, "Characters (14b)", func(): get_tree().change_scene_to_file("res://scenes/levels/character_preview.tscn"))
	_dev_button(grid, "Art test (14a)", func(): get_tree().change_scene_to_file("res://scenes/levels/art_test.tscn"))
	_dev_button(grid, "Start test arena", func(): get_tree().change_scene_to_file("res://scenes/levels/test_arena.tscn"))
	_dev_button(grid, "+100 points", func(): GameManager.add_points(100))
	_dev_button(grid, "-100 points", func(): GameManager.remove_points(100))
	_dev_button(grid, "Spend 500 qubits", func(): GameManager.spend_qubits(500))
	_dev_button(grid, "Attack base (-150)", func(): _attack_base())
	_dev_button(grid, "Save game", func(): GameManager.save_game())
	_dev_button(grid, "New game", func(): _new_game())
	_dev_button(grid, "Close", func(): _dev_panel.visible = false)


# --- Builders ---

func _menu_button(parent: Node, text: String, icon_name: String, action: Callable, highlight: bool = false) -> void:
	var button := Button.new()
	button.text = text
	button.icon = Icons.get_icon(icon_name)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(330, 92)
	button.add_theme_font_size_override("font_size", 28)
	button.add_theme_constant_override("icon_max_width", 44)
	button.add_theme_constant_override("h_separation", 16)
	if highlight:
		button.modulate = Color(1.0, 1.0, 1.0)
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.06, 0.2, 0.3, 0.9)
		box.border_color = ACCENT
		box.set_border_width_all(3)
		box.set_corner_radius_all(14)
		box.content_margin_left = 20
		button.add_theme_stylebox_override("normal", box)
	button.pressed.connect(func():
		Sfx.play("click")
		action.call())
	parent.add_child(button)


func _dev_button(parent: Node, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(240, 44)
	button.pressed.connect(action)
	parent.add_child(button)


## An icon plus a label. Returns [row, label].
func _row(icon_name: String) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var icon := TextureRect.new()
	icon.texture = Icons.get_icon(icon_name)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(28, 28)
	icon.modulate = ACCENT
	row.add_child(icon)
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 22)
	row.add_child(label)
	return [row, label]


func _bar(color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	bar.modulate = color
	return bar


# --- Actions ---

func _new_game() -> void:
	GameManager.new_game()
	get_tree().reload_current_scene()


func _attack_base() -> void:
	GameManager.trigger_base_attack(150)
	GameManager.damage_base(150)


func _open_radio_log() -> void:
	var pages: Array = []
	for i in range(GameManager.radio_log.size() - 1, -1, -1):
		var entry: Dictionary = GameManager.radio_log[i]
		pages.append("%s\n\n%s" % [entry["title"], entry["text"]])
	if pages.is_empty():
		pages.append("No transmissions yet. Win a mission to hear from Command.")
	GameManager.open_story(pages, "RADIO LOG (newest first)")


func _open_colonies() -> void:
	var lines: Array[String] = []
	for id in ColonyData.ids():
		var colony := ColonyData.colony_name(id)
		if id in GameManager.fallen_colonies:
			var left: int = GameManager.RETAKE_AFTER - int(GameManager.colony_progress.get(id, 0))
			lines.append("%s: FALLEN (retaken after %d more won missions)" % [colony, left])
		else:
			lines.append("%s: standing" % colony)
	GameManager.open_story(["\n".join(lines)], "COLONIES  |  %d of %d standing" % [
		ColonyData.COLONIES.size() - GameManager.fallen_colonies.size(), ColonyData.COLONIES.size()])


func _open_final() -> void:
	GameManager.open_story(StoryData.FINAL_PAGES, "FINAL TRANSMISSION", "", [
		{"label": "Sever the Core", "key": "sever"},
		{"label": "Keep the light", "key": "keep"},
	])


func _refresh(_a: Variant = null, _b: Variant = null) -> void:
	var to_next := GameManager.points_to_next_rank()
	_rank_label.text = "%s   (%d pts%s)" % [GameManager.get_rank_name(), GameManager.points,
		", max rank" if to_next == 0 else ", %d to next" % to_next]
	_rank_bar.value = _rank_progress()
	_qubit_label.text = "%d qubits" % GameManager.qubits
	_base_label.text = "Base  %d / %d" % [GameManager.base_health, GameManager.MAX_BASE_HEALTH]
	_base_bar.max_value = GameManager.MAX_BASE_HEALTH
	_base_bar.value = GameManager.base_health
	_core_bar.visible = not GameManager.core_off()
	_core_label.text = "Core  OFFLINE" if GameManager.core_off() else "Core  %d / %d" % [GameManager.core_integrity, GameManager.MAX_CORE_INTEGRITY]
	_core_bar.max_value = GameManager.MAX_CORE_INTEGRITY
	_core_bar.value = GameManager.core_integrity
	_core_bar.modulate = Color(1.0, 0.3, 0.25) if GameManager.core_integrity * 3 < GameManager.MAX_CORE_INTEGRITY else Color(1.0, 0.8, 0.4)
	_colony_label.text = "Colonies standing: %d / %d" % [ColonyData.COLONIES.size() - GameManager.fallen_colonies.size(), ColonyData.COLONIES.size()]
	_ending_label.text = ""
	if GameManager.ending != "":
		_ending_label.text = "Ending reached: %s" % ("The Dark Dawn" if GameManager.ending == "sever" else "The Eternal Watch")


## Progress through the current rank, 0..100.
func _rank_progress() -> float:
	if GameManager.points_to_next_rank() == 0:
		return 100.0
	var index := GameManager.rank_index
	var low := float(GameManager.RANK_THRESHOLDS[index])
	var high := float(GameManager.RANK_THRESHOLDS[index + 1])
	return clampf((float(GameManager.points) - low) / maxf(1.0, high - low), 0.0, 1.0) * 100.0
