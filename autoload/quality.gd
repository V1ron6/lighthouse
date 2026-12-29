extends Node
## Graphics quality and the FPS counter. Presets trade looks for speed on weak devices.
## Saved to user://graphics.cfg and applied at start-up and whenever changed.
##   Minimal  render at 50% size, far fewer trees, shorter draw distance for actors
##   Low     render at 60% size, no anti-aliasing (old laptops, cheap phones)
##   Medium  render at 80% size, no anti-aliasing
##   High    full size, 2x anti-aliasing
## Open the Settings panel (title screen or Audio console) to change it.

const PATH := "user://graphics.cfg"
const Keybinds := preload("res://scripts/keybinds.gd")
const ErrorLogPanel := preload("res://scenes/ui/error_log_panel.gd")
const PRESETS := {
	"Minimal": {"scale": 0.5, "msaa": Viewport.MSAA_DISABLED},
	"Low": {"scale": 0.6, "msaa": Viewport.MSAA_DISABLED},
	"Medium": {"scale": 0.8, "msaa": Viewport.MSAA_DISABLED},
	"High": {"scale": 1.0, "msaa": Viewport.MSAA_2X},
}
const ORDER: Array[String] = ["Minimal", "Low", "Medium", "High"]

## PC display options (saved with the graphics settings).
const WINDOW_MODES: Array[String] = ["Windowed", "Fullscreen", "Borderless"]
const RESOLUTIONS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]

var preset := "Medium"
var show_fps := false
var window_mode := "Windowed"
var resolution := Vector2i(1280, 720)
var vsync := true
var fog := true  ## distance fog
var glow := true  ## bloom around lights and glowing panels (Stage 113)
var shadows := false  ## sun shadows (slow on weak GPUs)
var mouse_sens := 1.0  ## multiplier on the mouse look speed
var _label: Label
var _scan_t := 0.0
var _breakdown := ""
var _has_saved := false
## Stage 85
var auto_quality := true  ## drops the preset a step when the frame rate stays very low
var ground_cover := true  ## grass tufts and pebbles around the camera
var ui_scale := 1.0  ## size of the whole interface (0.8 to 1.5)
var _scene: Node = null
var _scene_age := 0.0
var _low_for := 0.0
var _toast: Label = null
var _toast_left := 0.0
## Photo mode (Stage 105, F10): the game pauses, the interface hides and a free camera takes over.
var _photo: Camera3D = null
var _photo_prev: Camera3D = null
var _photo_hidden: Array = []
var _photo_hint: Label = null
var _photo_mouse := Input.MOUSE_MODE_VISIBLE
var _photo_yaw := 0.0
var _photo_pitch := 0.0


## 1.0 on Medium/High, less on weak presets: scales tree counts and actor draw distance.
func detail() -> float:
	match preset:
		"Minimal":
			return 0.4
		"Low":
			return 0.75
	return 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_photo_hint = Label.new()
	_photo_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_photo_hint.position = Vector2(14.0, -64.0)
	_photo_hint.add_theme_font_size_override("font_size", 16)
	_photo_hint.modulate = Color(0.8, 0.95, 1.0)
	_photo_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_photo_hint.visible = false
	layer.add_child(_photo_hint)
	_label = Label.new()
	_label.position = Vector2(8, 4)
	_label.add_theme_font_size_override("font_size", 16)
	_label.modulate = Color(0.6, 1.0, 0.7)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_label)
	_toast = Label.new()
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.position.y = 40.0
	_toast.add_theme_font_size_override("font_size", 20)
	_toast.modulate = Color(1.0, 0.85, 0.4)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.visible = false
	layer.add_child(_toast)
	apply_ui_scale()
	apply()
	if _has_saved:
		apply_display()
	else:
		apply_vsync()


## F11 (or Alt+Enter) flips between fullscreen and a window, anywhere in the game.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode == KEY_F12:
			_screenshot()
			get_viewport().set_input_as_handled()
		if key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed):
			set_window_mode("Windowed" if window_mode != "Windowed" else "Fullscreen")
			get_viewport().set_input_as_handled()
		if key.keycode == KEY_F10:
			_toggle_photo()
			get_viewport().set_input_as_handled()
		if key.keycode == KEY_F9:
			_toggle_error_log()
			get_viewport().set_input_as_handled()
		if _photo != null and key.keycode == KEY_H:
			_photo_hint.visible = not _photo_hint.visible
		if _photo != null and key.keycode == KEY_ESCAPE:
			_end_photo()
			get_viewport().set_input_as_handled()
	if _photo != null and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		_photo_yaw -= motion.relative.x * 0.003 * mouse_sens
		_photo_pitch = clampf(_photo_pitch - motion.relative.y * 0.003 * mouse_sens, -1.5, 1.5)
		_photo.rotation = Vector3(_photo_pitch, _photo_yaw, 0.0)
	if _photo != null and event is InputEventMouseButton and event.pressed:
		var wheel := event as InputEventMouseButton
		if wheel.button_index == MOUSE_BUTTON_WHEEL_UP:
			_photo.fov = clampf(_photo.fov - 4.0, 15.0, 110.0)
		elif wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_photo.fov = clampf(_photo.fov + 4.0, 15.0, 110.0)


## F12: saves the screen as a PNG in user://screenshots/ (Settings shows where user:// is).
func _screenshot() -> void:
	# Photo mode: the hint text stays out of the picture.
	var hint_was := _photo_hint != null and _photo_hint.visible
	if hint_was:
		_photo_hint.visible = false
		await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var image := get_viewport().get_texture().get_image()
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var path := "user://screenshots/lighthouse_%s.png" % stamp
	if image.save_png(path) == OK:
		Sfx.play("click", -6.0)
		print("Screenshot saved: ", ProjectSettings.globalize_path(path))
	if hint_was and _photo_hint != null:
		_photo_hint.visible = true


## F9: the in-game error log; press again to close it.
func _toggle_error_log() -> void:
	var existing := get_tree().root.get_node_or_null("ErrorLogPanel")
	if existing != null:
		existing.queue_free()
		return
	var panel := ErrorLogPanel.new()
	panel.name = "ErrorLogPanel"
	get_tree().root.add_child(panel)


func _toggle_photo() -> void:
	if _photo != null:
		_end_photo()
		return
	var cam := get_viewport().get_camera_3d()
	var scene := get_tree().current_scene
	if cam == null or scene == null or get_tree().paused:
		return
	_photo_prev = cam
	_photo = Camera3D.new()
	_photo.process_mode = Node.PROCESS_MODE_ALWAYS
	_photo.far = cam.far
	_photo.fov = cam.fov
	scene.add_child(_photo)
	_photo.global_transform = cam.global_transform
	_photo_yaw = _photo.rotation.y
	_photo_pitch = _photo.rotation.x
	_photo.make_current()
	_photo_hidden.clear()
	_hide_layers(scene)
	_photo_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().paused = true
	_photo_hint.text = "PHOTO MODE   mouse look   %s/%s/%s/%s move   %s up   %s down   Sprint fast   wheel zoom\nF12 take picture   H hide this text   F10 or Esc exit" % [
		Keybinds.label("forward"), Keybinds.label("left"), Keybinds.label("back"), Keybinds.label("right"), Keybinds.label("jump"), Keybinds.label("crouch")]
	_photo_hint.visible = true


func _hide_layers(node: Node) -> void:
	for child in node.get_children():
		if child is CanvasLayer and (child as CanvasLayer).visible:
			(child as CanvasLayer).visible = false
			_photo_hidden.append(child)
		else:
			_hide_layers(child)


func _end_photo() -> void:
	for layer in _photo_hidden:
		if is_instance_valid(layer):
			(layer as CanvasLayer).visible = true
	_photo_hidden.clear()
	if _photo != null and is_instance_valid(_photo):
		_photo.queue_free()
	_photo = null
	if _photo_prev != null and is_instance_valid(_photo_prev):
		_photo_prev.make_current()
	_photo_prev = null
	_photo_hint.visible = false
	Input.mouse_mode = _photo_mouse
	get_tree().paused = false


func _photo_move(delta: float) -> void:
	var dir := Vector3.ZERO
	if Keybinds.held("forward"):
		dir.z -= 1.0
	if Keybinds.held("back"):
		dir.z += 1.0
	if Keybinds.held("left"):
		dir.x -= 1.0
	if Keybinds.held("right"):
		dir.x += 1.0
	var lift := 0.0
	if Keybinds.held("jump"):
		lift += 1.0
	if Keybinds.held("crouch"):
		lift -= 1.0
	var speed := 30.0 if Keybinds.held("sprint") else 8.0
	_photo.global_position += _photo.global_transform.basis * dir * speed * delta + Vector3(0.0, lift * speed * delta, 0.0)


func _process(delta: float) -> void:
	if _photo != null and is_instance_valid(_photo):
		_photo_move(delta)
	elif _photo != null:
		_end_photo()
	_auto_quality(delta)
	_label.visible = show_fps
	if show_fps:
		_label.text = "%d fps  |  %d draws  |  %d objects  |  %dk tris  |  scale %d%%" % [
			Engine.get_frames_per_second(),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)) / 1000,
			int(get_tree().root.scaling_3d_scale * 100.0)]
		_scan_t += delta
		if _scan_t >= 1.5:
			_scan_t = 0.0
			_breakdown = _scan_meshes()
		_label.text += "\n" + _breakdown


## Watches the frame rate. After 15 s in the same scene, 12 s in a row below 20 fps (but above 1,
## so loading hitches do not count) lowers the preset one step and says so. Off in Settings.
func _auto_quality(delta: float) -> void:
	if _toast_left > 0.0:
		_toast_left -= delta
		_toast.visible = _toast_left > 0.0
	var scene := get_tree().current_scene
	if scene != _scene:
		_scene = scene
		_scene_age = 0.0
		_low_for = 0.0
	_scene_age += delta
	if not auto_quality or _scene_age < 15.0 or get_tree().paused:
		_low_for = 0.0
		return
	var fps := Engine.get_frames_per_second()
	if fps > 1 and fps < 20:
		_low_for += delta
	else:
		_low_for = maxf(0.0, _low_for - delta * 2.0)
	if _low_for < 12.0:
		return
	_low_for = 0.0
	var index := ORDER.find(preset)
	if index > 0:
		set_preset(ORDER[index - 1])
		_toast.text = "Frame rate was low: graphics lowered to %s (Settings > Graphics > Auto quality)" % preset
		_toast.visible = true
		_toast_left = 6.0


func set_auto_quality(on: bool) -> void:
	auto_quality = on
	save()


func set_ground_cover(on: bool) -> void:
	ground_cover = on
	save()


func set_ui_scale(value: float) -> void:
	ui_scale = clampf(value, 0.8, 1.5)
	apply_ui_scale()
	save()


func apply_ui_scale() -> void:
	get_tree().root.content_scale_factor = ui_scale


func set_preset(preset_name: String) -> void:
	if PRESETS.has(preset_name):
		preset = preset_name
		apply()
		save()


func set_window_mode(mode: String) -> void:
	if WINDOW_MODES.has(mode):
		window_mode = mode
		apply_display()
		save()


func set_resolution(size: Vector2i) -> void:
	resolution = size
	apply_display()
	save()


func set_fog(on: bool) -> void:
	fog = on
	save()


func set_glow(on: bool) -> void:
	glow = on
	save()


func set_shadows(on: bool) -> void:
	shadows = on
	save()


func set_vsync(on: bool) -> void:
	vsync = on
	apply_vsync()
	save()


func set_mouse_sens(value: float) -> void:
	mouse_sens = clampf(value, 0.3, 3.0)
	save()


func apply_vsync() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)


## Window mode and size. Windowed uses the chosen resolution, centred on the screen.
func apply_display() -> void:
	apply_vsync()
	match window_mode:
		"Fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		"Borderless":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			DisplayServer.window_set_size(DisplayServer.screen_get_size())
			DisplayServer.window_set_position(DisplayServer.screen_get_position())
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_size(resolution)
			var screen := DisplayServer.screen_get_size()
			DisplayServer.window_set_position(DisplayServer.screen_get_position() + (screen - resolution) / 2)


func set_show_fps(on: bool) -> void:
	show_fps = on
	save()


## Pushes the preset onto the root viewport.
func apply() -> void:
	var data: Dictionary = PRESETS[preset]
	var root := get_tree().root
	root.scaling_3d_scale = float(data["scale"])
	root.msaa_3d = int(data["msaa"])


func save() -> void:
	var config := ConfigFile.new()
	config.set_value("graphics", "preset", preset)
	config.set_value("graphics", "show_fps", show_fps)
	config.set_value("display", "window_mode", window_mode)
	config.set_value("display", "resolution", resolution)
	config.set_value("display", "vsync", vsync)
	config.set_value("display", "fog", fog)
	config.set_value("display", "glow", glow)
	config.set_value("display", "shadows", shadows)
	config.set_value("input", "mouse_sens", mouse_sens)
	config.set_value("graphics", "auto_quality", auto_quality)
	config.set_value("graphics", "ground_cover", ground_cover)
	config.set_value("display", "ui_scale", ui_scale)
	config.save(PATH)


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	_has_saved = true
	var mode := str(config.get_value("display", "window_mode", "Windowed"))
	if WINDOW_MODES.has(mode):
		window_mode = mode
	var res: Variant = config.get_value("display", "resolution", Vector2i(1280, 720))
	if res is Vector2i:
		resolution = res
	vsync = bool(config.get_value("display", "vsync", true))
	fog = bool(config.get_value("display", "fog", true))
	glow = bool(config.get_value("display", "glow", true))
	shadows = bool(config.get_value("display", "shadows", false))
	mouse_sens = clampf(float(config.get_value("input", "mouse_sens", 1.0)), 0.3, 3.0)
	auto_quality = bool(config.get_value("graphics", "auto_quality", true))
	ground_cover = bool(config.get_value("graphics", "ground_cover", true))
	ui_scale = clampf(float(config.get_value("display", "ui_scale", 1.0)), 0.8, 1.5)
	var saved := str(config.get_value("graphics", "preset", "Medium"))
	if PRESETS.has(saved):
		preset = saved
	show_fps = bool(config.get_value("graphics", "show_fps", false))


## Debug: how many visible meshes each top-level node of the scene holds (largest first).
func _scan_meshes() -> String:
	var scene := get_tree().current_scene
	if scene == null:
		return ""
	var rows: Array = []
	var meshes := 0
	var labels := 0
	var multis := 0
	var lights := 0
	for child in scene.get_children():
		var n := 0
		var stack: Array = [child]
		while not stack.is_empty():
			var node: Node = stack.pop_back()
			if node is Node3D and not (node as Node3D).visible:
				continue
			if node is MeshInstance3D:
				n += 1
				meshes += 1
			elif node is Label3D:
				n += 1
				labels += 1
			elif node is MultiMeshInstance3D:
				n += 1
				multis += 1
			elif node is Light3D:
				lights += 1
			stack.append_array(node.get_children())
		if n > 0:
			var label := child.name
			var script: Variant = child.get_script()
			if script is Script:
				label = (script as Script).resource_path.get_file().get_basename()
			rows.append([n, label])
	rows.sort_custom(func(x: Array, y: Array) -> bool: return int(x[0]) > int(y[0]))
	var text := "meshes %d  labels %d  multi %d  lights %d  nodes %d\n" % [meshes, labels, multis, lights, rows.size()]
	for i in mini(rows.size(), 10):
		text += "%s %d   " % [rows[i][1], rows[i][0]]
	return text
