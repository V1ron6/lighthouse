extends ColorRect
## Pause menu shared by the HUD and the lighthouse interior. Pauses the tree while open.
## Emits `closed` when resumed, `leave` for the "Leave" button (only when `show_leave`).
## "Main menu" saves, unpauses and returns to the title screen.

signal closed
signal leave

const Keybinds := preload("res://scripts/keybinds.gd")
const TITLE := "res://scenes/title/title_screen.tscn"
const ACCENT := Color(0.3, 0.88, 1.0)
const SlotsPanel := preload("res://scenes/ui/save_slots_panel.gd")
const StatsPanel := preload("res://scenes/ui/stats_panel.gd")
const INTERIOR := "res://scenes/interior/lighthouse_interior.tscn"

var show_leave := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	color = Color(0.0, 0.02, 0.05, 0.72)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge := ColorRect.new()
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec2 p = UV - vec2(0.5);\n\tfloat a = smoothstep(0.25, 0.75, length(p * vec2(1.0, 1.25)));\n\tCOLOR = vec4(0.0, 0.0, 0.0, a * 0.85);\n}\n"
	var edge_mat := ShaderMaterial.new()
	edge_mat.shader = shader
	edge.material = edge_mat
	add_child(edge)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	centre.add_child(box)
	var title := Label.new()
	title.text = "PAUSE MENU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	title.add_theme_constant_override("outline_size", 10)
	box.add_child(title)
	var sub := Label.new()
	sub.text = "Paused"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 30)
	box.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	box.add_child(gap)
	var entries: Array = [["Resume", resume], ["Save / Load", _saves], ["Service record", _record], ["Settings", _settings], ["Controls", _controls]]
	if show_leave:
		entries.append(["Leave", _leave])
	entries.append(["Main menu", _main_menu])
	for entry in entries:
		var button := Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(250, 46)
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.add_theme_font_size_override("font_size", 22)
		button.add_theme_stylebox_override("normal", _pill(Color(0.03, 0.09, 0.15, 0.9), Color(ACCENT, 0.35)))
		button.add_theme_stylebox_override("hover", _pill(Color(0.06, 0.18, 0.28, 0.95), Color(ACCENT, 0.9)))
		button.add_theme_stylebox_override("pressed", _pill(Color(0.1, 0.28, 0.4, 1.0), ACCENT))
		button.add_theme_stylebox_override("focus", _pill(Color(0.06, 0.18, 0.28, 0.95), Color(ACCENT, 0.9)))
		button.pressed.connect(entry[1])
		box.add_child(button)


func _pill(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	return style


func resume() -> void:
	get_tree().paused = false
	closed.emit()
	queue_free()


func _saves() -> void:
	var panel := SlotsPanel.new()
	panel.can_save = true
	panel.loaded.connect(func():
		get_tree().paused = false
		SceneLoader.go(INTERIOR)
		queue_free())
	get_tree().root.add_child(panel)


func _record() -> void:
	get_tree().root.add_child(StatsPanel.new())


func _settings() -> void:
	add_child((load("res://scenes/ui/audio_panel.gd") as GDScript).new())


func _controls() -> void:
	add_child((load("res://scenes/ui/controls_panel.gd") as GDScript).new())


func _leave() -> void:
	get_tree().paused = false
	leave.emit()
	queue_free()


func _main_menu() -> void:
	GameManager.save_game()
	get_tree().paused = false
	SceneLoader.go(TITLE)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	# Esc or the pause key resumes, unless Settings/Controls is open on top.
	if key != null and key.pressed and not key.echo and get_child_count() <= 2:
		if key.keycode == KEY_ESCAPE or Keybinds.matches(int(key.keycode), "pause"):
			get_viewport().set_input_as_handled()
			resume()
