extends Node3D
## The lighthouse interior: the game's home screen. A round control room with a console
## for each activity (missions, market, armoury, loans, ranks, radio, colonies, hangar,
## audio, menu), the glowing power core in the middle and crew members wandering about.
## Walk up to a console and press E (or the on-screen button on a phone).

const PlayerScript := preload("res://scenes/interior/interior_player.gd")
const NpcScript := preload("res://scenes/interior/interior_npc.gd")
const AudioPanel := preload("res://scenes/ui/audio_panel.gd")
const TouchScene := preload("res://scenes/ui/touch_controls.tscn")
const StoryData := preload("res://data/story_data.gd")
const ColonyData := preload("res://data/colony_data.gd")
const ItemData := preload("res://data/item_data.gd")
const LoanSystem := preload("res://scripts/loan_system.gd")
const Icons := preload("res://scripts/icons.gd")

const ROOM_RADIUS := 10.0
const ROOM_HEIGHT := 7.0
const CONSOLE_RADIUS := 8.6
const NPC_RING := 5.4
const USE_RANGE := 3.0
const TALK_RANGE := 2.4
const ACCENT := Color(0.3, 0.88, 1.0)
const AMBER := Color(1.0, 0.8, 0.4)
const CORE_LOW := Color(1.0, 0.15, 0.1)

## Where the player stands when coming back from a screen: in front of the last console used.
static var last_station := -1

var _player: CharacterBody3D
var _stations: Array = []  # {"id","label","icon","pos": Vector3, "action": Callable}
var _npcs: Array = []
var _core_material: StandardMaterial3D
var _core_light: OmniLight3D
var _ring: MeshInstance3D
var _beam: Node3D
var _t := 0.0

var _prompt: Label
var _use_button: Button
var _toast: Label
var _toast_time := 0.0
var _rank_label: Label
var _qubit_label: Label
var _overlay_layer: CanvasLayer
var _overlay: Control
var _target: Dictionary = {}  # {"kind": "station"/"npc", "index": int}
var _touch: Control
var _fire_was_held := false


func _ready() -> void:
	# First launch: the intro story, then back here.
	if not GameManager.has_seen_intro:
		GameManager.call_deferred("open_story", StoryData.INTRO_PAGES, "HOW IT CAME TO THIS", "intro")
		return

	Music.set_floor(0.1)
	_build_environment()
	_build_room()
	_define_stations()
	_build_stations()
	_build_core()
	_build_npcs()
	_build_player()
	_build_ui()
	EventBus.qubits_changed.connect(func(_q): _refresh_stats())
	EventBus.points_changed.connect(func(_p): _refresh_stats())
	EventBus.rank_changed.connect(func(_a, _b): _refresh_stats())
	_refresh_stats()
	_welcome()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# --- Room ---

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.02, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.6, 0.8)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)


func _mat(color: Color, glow: float = 0.0, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = 0.7
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


func _cyl(parent: Node, radius: float, height: float, pos: Vector3, material: Material, sides: int = 32) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)
	return instance


func _box(parent: Node, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)
	return instance


func _build_room() -> void:
	var body := StaticBody3D.new()
	add_child(body)
	# Floor with a lit inner ring, and a ceiling.
	_cyl(self, ROOM_RADIUS, 0.2, Vector3(0, -0.1, 0), _mat(Color(0.09, 0.13, 0.19), 0.0, 0.3))
	_cyl(self, 3.7, 0.02, Vector3(0, 0.011, 0), _mat(ACCENT.darkened(0.2), 1.0))
	_cyl(self, 3.55, 0.02, Vector3(0, 0.02, 0), _mat(Color(0.07, 0.1, 0.15)))
	_cyl(self, ROOM_RADIUS, 0.2, Vector3(0, ROOM_HEIGHT + 0.1, 0), _mat(Color(0.06, 0.09, 0.14)))
	var floor_shape := CollisionShape3D.new()
	var floor_box := CylinderShape3D.new()
	floor_box.radius = ROOM_RADIUS
	floor_box.height = 0.4
	floor_shape.shape = floor_box
	floor_shape.position = Vector3(0, -0.2, 0)
	body.add_child(floor_shape)

	# Curved wall, faces pointing inward.
	var wall := SurfaceTool.new()
	wall.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 40
	for i in segments:
		var a0 := TAU * float(i) / segments
		var a1 := TAU * float(i + 1) / segments
		var p0b := Vector3(cos(a0), 0.0, sin(a0)) * ROOM_RADIUS
		var p1b := Vector3(cos(a1), 0.0, sin(a1)) * ROOM_RADIUS
		var p0t := p0b + Vector3(0, ROOM_HEIGHT, 0)
		var p1t := p1b + Vector3(0, ROOM_HEIGHT, 0)
		var n0 := -Vector3(cos(a0), 0.0, sin(a0))
		var n1 := -Vector3(cos(a1), 0.0, sin(a1))
		for v in [[p0b, n0], [p0t, n0], [p1t, n1], [p0b, n0], [p1t, n1], [p1b, n1]]:
			wall.set_normal(v[1])
			wall.add_vertex(v[0])
	var wall_mesh := wall.commit()
	wall_mesh.surface_set_material(0, _mat(Color(0.12, 0.2, 0.3), 0.0, 0.2))
	var wall_instance := MeshInstance3D.new()
	wall_instance.mesh = wall_mesh
	add_child(wall_instance)

	# Wall collision: a ring of boxes.
	var chord := TAU * (ROOM_RADIUS + 0.5) / 24.0 + 0.2
	for i in 24:
		var a := TAU * float(i) / 24.0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(chord, ROOM_HEIGHT, 1.0)
		shape.shape = box
		shape.position = Vector3(cos(a), 0.0, sin(a)) * (ROOM_RADIUS + 0.5) + Vector3(0, ROOM_HEIGHT * 0.5, 0)
		shape.rotation.y = -a + PI * 0.5
		body.add_child(shape)

	# Ceiling light ring and a slowly turning lamp beam.
	_ring = _cyl(self, 6.5, 0.12, Vector3(0, ROOM_HEIGHT - 0.1, 0), _mat(ACCENT, 1.4))
	_cyl(self, 6.2, 0.14, Vector3(0, ROOM_HEIGHT - 0.1, 0), _mat(Color(0.06, 0.09, 0.14)))
	_beam = Node3D.new()
	_beam.position = Vector3(0, ROOM_HEIGHT - 0.6, 0)
	add_child(_beam)
	var spot := SpotLight3D.new()
	spot.light_color = AMBER
	spot.light_energy = 2.2
	spot.spot_range = 16.0
	spot.spot_angle = 28.0
	spot.rotation_degrees = Vector3(-62.0, 0.0, 0.0)
	_beam.add_child(spot)


func _build_core() -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.5, 0.85, 1.0, 0.18)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cyl(self, 1.1, 4.4, Vector3(0, 2.4, 0), glass, 20)
	_cyl(self, 1.5, 0.5, Vector3(0, 0.25, 0), _mat(Color(0.08, 0.12, 0.18), 0.0, 0.6), 20)
	_cyl(self, 1.5, 0.3, Vector3(0, 4.75, 0), _mat(Color(0.08, 0.12, 0.18), 0.0, 0.6), 20)
	_core_material = _mat(AMBER, 2.0)
	var sphere := MeshInstance3D.new()
	var sphere_mesh := SphereMesh.new()
	sphere_mesh.radius = 0.65
	sphere_mesh.height = 1.3
	sphere_mesh.radial_segments = 20
	sphere_mesh.rings = 10
	sphere_mesh.material = _core_material
	sphere.mesh = sphere_mesh
	sphere.position = Vector3(0, 2.5, 0)
	add_child(sphere)
	_core_light = OmniLight3D.new()
	_core_light.position = Vector3(0, 2.5, 0)
	_core_light.light_color = AMBER
	_core_light.light_energy = 1.8
	_core_light.omni_range = 16.0
	add_child(_core_light)
	var column := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 1.6
	cylinder.height = ROOM_HEIGHT
	shape.shape = cylinder
	shape.position = Vector3(0, ROOM_HEIGHT * 0.5, 0)
	column.add_child(shape)
	add_child(column)
	var label := Label3D.new()
	label.text = "POWER CORE"
	label.font_size = 48
	label.pixel_size = 0.01
	label.position = Vector3(0, 5.3, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = AMBER
	_apply_font(label)
	add_child(label)


func _apply_font(label: Label3D) -> void:
	var path := "res://assets/fonts/Baloo2-SemiBold.ttf"
	if ResourceLoader.exists(path):
		label.font = load(path) as Font


# --- Stations ---

func _define_stations() -> void:
	_stations = [
		{"id": "missions", "label": "Missions", "icon": "missions", "action": func(): _go("res://scenes/missions/mission_select.tscn")},
		{"id": "market", "label": "Market (trade with colonies)", "icon": "market", "action": func(): _go("res://scenes/ui/market.tscn")},
		{"id": "loans", "label": "Loans", "icon": "qubit", "action": func(): _go("res://scenes/ui/loans.tscn")},
		{"id": "armoury", "label": "Armoury", "icon": "armoury", "action": func(): _go("res://scenes/ui/armoury.tscn")},
		{"id": "ranks", "label": "Ranks", "icon": "rank", "action": _show_ranks},
		{"id": "radio", "label": "Radio log", "icon": "radio", "action": _open_radio_log},
		{"id": "colonies", "label": "Colonies", "icon": "colonies", "action": _open_colonies},
		{"id": "hangar", "label": "Hangar and defence", "icon": "jet", "action": func(): _go("res://scenes/base/base_defence.tscn")},
		{"id": "audio", "label": "Audio", "icon": "audio", "action": func(): _open_overlay(AudioPanel.new())},
		{"id": "menu", "label": "Command desk (save, menu)", "icon": "base", "action": func(): _go("res://scenes/levels/main.tscn")},
	]
	if GameManager.can_make_final_choice():
		_stations.insert(0, {"id": "final", "label": "FINAL TRANSMISSION", "icon": "core", "action": _open_final})


func _station_angle(index: int) -> float:
	return TAU * float(index) / float(_stations.size()) + PI * 0.5 * 0.0


func _build_stations() -> void:
	var count := _stations.size()
	for i in count:
		var a := _station_angle(i)
		var pos := Vector3(cos(a), 0.0, sin(a)) * CONSOLE_RADIUS
		_stations[i]["pos"] = pos
		var root := Node3D.new()
		root.position = pos
		var to_centre := -pos.normalized()
		root.rotation.y = atan2(to_centre.x, to_centre.z)  # local +Z faces the room
		add_child(root)
		_box(root, Vector3(2.0, 1.0, 0.8), Vector3(0, 0.5, 0), _mat(Color(0.1, 0.16, 0.24), 0.0, 0.4))
		_box(root, Vector3(1.9, 0.08, 0.9), Vector3(0, 1.02, 0), _mat(ACCENT, 1.2))
		_box(root, Vector3(1.7, 0.95, 0.07), Vector3(0, 1.65, -0.25), _mat(Color(0.05, 0.25, 0.35), 1.1))
		var sprite := Sprite3D.new()
		sprite.texture = Icons.get_icon(_stations[i]["icon"])
		sprite.pixel_size = 0.012
		sprite.position = Vector3(0, 1.68, -0.2)
		sprite.modulate = Color(0.85, 1.0, 1.0)
		sprite.shaded = false
		root.add_child(sprite)
		var label := Label3D.new()
		label.text = _stations[i]["label"]
		label.font_size = 40
		label.pixel_size = 0.0065
		label.position = Vector3(0, 2.45, -0.2)
		label.outline_size = 10
		label.modulate = Color(0.9, 1.0, 1.0)
		_apply_font(label)
		root.add_child(label)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.0, 1.2, 0.8)
		shape.shape = box
		shape.position = Vector3(0, 0.6, 0)
		body.add_child(shape)
		root.add_child(body)

		# A window between this console and the next.
		var wa := a + TAU / float(count) * 0.5
		var window := _box(self, Vector3(1.8, 2.6, 0.12), Vector3(cos(wa), 0.0, sin(wa)) * (ROOM_RADIUS - 0.08) + Vector3(0, 3.0, 0), _mat(Color(0.12, 0.28, 0.5), 0.9))
		window.rotation.y = -wa + PI * 0.5


# --- People ---

func _build_npcs() -> void:
	var people := [
		["Tamsin", Color(0.25, 0.55, 0.8)], ["Oduya", Color(0.3, 0.65, 0.5)], ["Rook", Color(0.7, 0.45, 0.25)],
		["Imani", Color(0.6, 0.4, 0.75)], ["Kell", Color(0.7, 0.7, 0.75)],
	]
	for i in people.size():
		var npc := NpcScript.new()
		add_child(npc)
		npc.setup(people[i][0], TAU * float(i) / people.size() + 0.4, NPC_RING + (i % 2) * 0.9, people[i][1], i * 7 + 3)
		_npcs.append(npc)


func _npc_line(npc_name: String) -> String:
	var lines: Array[String] = [
		"The core hums louder at night. Don't tell the others I said so.",
		"Keep the light on. That's the whole job.",
		"The scouts are cheap. It's what comes after them that worries me.",
		"I counted the jets in the hangar twice. Still not enough.",
		"Command says the swarm is learning. So are we.",
	]
	var rank := GameManager.get_rank_name()
	lines.append("%s on the floor. Good. The recruits stand straighter when you walk past." % rank)
	if GameManager.fallen_colonies.size() > 0:
		lines.append("%s has gone quiet on the relay. We're all listening for it." % ColonyData.colony_name(GameManager.fallen_colonies[0]))
	if GameManager.core_integrity * 2 < GameManager.MAX_CORE_INTEGRITY:
		lines.append("Look at the core. It's flickering. Please don't let anything else near it.")
	if LoanSystem.total_debt() > 0:
		lines.append("The colonies talk. They know you owe %d qubits. Pay on time and they'll lend again." % LoanSystem.total_debt())
	if LoanSystem.total_lent() > 0:
		lines.append("Lending to the colonies earns interest, but a fallen colony pays nothing back.")
	if GameManager.loan_requests.size() > 0:
		lines.append("There's a loan request on the desk. Someone out there is counting on you.")
	if GameManager.base_health * 2 < GameManager.MAX_BASE_HEALTH:
		lines.append("The walls took a beating. Repair before you fly out again.")
	return "%s: \"%s\"" % [npc_name, lines.pick_random()]


# --- Player and UI ---

func _build_player() -> void:
	_player = PlayerScript.new()
	var angle := PI * 0.5
	if last_station >= 0 and last_station < _stations.size():
		angle = _station_angle(last_station)
	_player.position = Vector3(cos(angle), 0.0, sin(angle)) * 5.8
	_player.rotation.y = atan2(cos(angle), sin(angle))  # start by looking at the core
	add_child(_player)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var stats := PanelContainer.new()
	stats.position = Vector2(20, 20)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(stats)
	var box := VBoxContainer.new()
	stats.add_child(box)
	_rank_label = Label.new()
	_rank_label.add_theme_font_size_override("font_size", 22)
	box.add_child(_rank_label)
	_qubit_label = Label.new()
	_qubit_label.add_theme_font_size_override("font_size", 22)
	box.add_child(_qubit_label)

	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.55)
	dot.size = Vector2(5, 5)
	dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dot.offset_left = -2.5
	dot.offset_top = -2.5
	dot.offset_right = 2.5
	dot.offset_bottom = 2.5
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dot)

	_prompt = Label.new()
	_prompt.add_theme_font_size_override("font_size", 28)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.offset_top = -150
	_prompt.offset_bottom = -100
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_prompt)

	_use_button = Button.new()
	_use_button.text = "Use"
	_use_button.custom_minimum_size = Vector2(180, 70)
	_use_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_use_button.offset_top = -100
	_use_button.offset_bottom = -30
	_use_button.offset_left = -90
	_use_button.offset_right = 90
	_use_button.visible = false
	_use_button.pressed.connect(_interact)
	layer.add_child(_use_button)

	_toast = Label.new()
	_toast.add_theme_font_size_override("font_size", 24)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.custom_minimum_size = Vector2(800, 0)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.offset_top = 24
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	layer.add_child(_toast)

	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 5
	add_child(_overlay_layer)

	if DisplayServer.is_touchscreen_available():
		_touch = TouchScene.instantiate()
		layer.add_child(_touch)
		_player.touch = _touch
		_use_button.visible = false


func _refresh_stats() -> void:
	var to_next := GameManager.points_to_next_rank()
	_rank_label.text = "%s   %s" % [GameManager.get_rank_name(), "(max rank)" if to_next == 0 else "(%d to next)" % to_next]
	_qubit_label.text = "%d qubits" % GameManager.qubits


func _welcome() -> void:
	var text := "Welcome back, %s." % GameManager.get_rank_name()
	for loan in GameManager.loans:
		if loan["borrower"] == LoanSystem.PLAYER and int(loan["due"]) <= 1:
			text += "\nDebt due after the next mission: %d qubits." % LoanSystem.owed(loan)
			break
	if GameManager.loan_requests.size() > 0:
		text += "\nA colony is asking for a loan at the Loans desk."
	_say(text, 5.0)


func _say(text: String, seconds: float = 4.0) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	_toast_time = seconds


# --- Loop ---

func _process(delta: float) -> void:
	if _player == null:
		return
	_t += delta
	_beam.rotation.y += delta * 0.6
	var ratio := float(GameManager.core_integrity) / float(GameManager.MAX_CORE_INTEGRITY)
	var color := CORE_LOW.lerp(AMBER, ratio)
	var pulse := 1.6 + 0.6 * sin(_t * 2.4)
	_core_material.albedo_color = color
	_core_material.emission = color
	_core_material.emission_energy_multiplier = pulse
	_core_light.light_color = color
	_core_light.light_energy = 1.4 + 0.4 * sin(_t * 2.4)

	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0:
			var tween := create_tween()
			tween.tween_property(_toast, "modulate:a", 0.0, 0.6)

	_update_target()
	if _touch != null:
		var held: bool = _touch.fire_held
		if held and not _fire_was_held and _overlay == null:
			_interact()
		_fire_was_held = held


func _update_target() -> void:
	_target = {}
	if _overlay != null:
		_prompt.text = ""
		return
	var best := INF
	var here := _player.global_position
	for i in _stations.size():
		var d := here.distance_to(_stations[i]["pos"])
		if d < USE_RANGE and d < best:
			best = d
			_target = {"kind": "station", "index": i}
	for i in _npcs.size():
		var d := here.distance_to(_npcs[i].global_position)
		if d < TALK_RANGE and d < best:
			best = d
			_target = {"kind": "npc", "index": i}
	if _target.is_empty():
		_prompt.text = ""
		_use_button.visible = false
		return
	var label := ""
	if _target["kind"] == "station":
		label = _stations[_target["index"]]["label"]
	else:
		label = "Talk to %s" % _npcs[_target["index"]].display_name
	var touch_only := _touch != null
	_prompt.text = ("Tap fire:  %s" % label) if touch_only else "E   %s" % label
	_use_button.visible = false  # touch players use the fire button


func _unhandled_input(event: InputEvent) -> void:
	if _overlay != null:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		_interact()


func _interact() -> void:
	if _target.is_empty() or _overlay != null:
		return
	Sfx.play("click")
	if _target["kind"] == "station":
		last_station = int(_target["index"])
		var action: Callable = _stations[last_station]["action"]
		action.call()
	else:
		var npc = _npcs[int(_target["index"])]
		npc.face(_player.global_position)
		_say(_npc_line(npc.display_name), 6.0)


# --- Actions ---

func _go(scene: String) -> void:
	get_tree().change_scene_to_file(scene)


func _open_overlay(control: Control) -> void:
	_overlay = control
	_player.enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_overlay_layer.add_child(control)
	if control.has_signal("closed"):
		control.connect("closed", _close_overlay)
	control.tree_exited.connect(_on_overlay_gone)


func _close_overlay() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()


func _on_overlay_gone() -> void:
	_overlay = null
	_player.enabled = true


func _show_ranks() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(760, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var title := Label.new()
	title.text = "RANKS   |   %d points" % GameManager.points
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)
	for i in GameManager.RANK_NAMES.size():
		var unlocks: Array[String] = []
		for id in ItemData.ITEMS:
			var item: Dictionary = ItemData.ITEMS[id]
			if item.get("type", "") != "raw" and int(item.get("min_rank", 0)) == i:
				unlocks.append(String(item["name"]))
		var row := Label.new()
		var marker := "  <  YOU ARE HERE" if i == GameManager.rank_index else ""
		var unlock_text := "" if unlocks.is_empty() else "\n      unlocks: " + ", ".join(unlocks)
		row.text = "%d. %s   (%d pts)%s%s" % [i + 1, GameManager.RANK_NAMES[i], GameManager.RANK_THRESHOLDS[i], marker, unlock_text]
		row.add_theme_font_size_override("font_size", 20)
		if i == GameManager.rank_index:
			row.modulate = ACCENT
		elif i > GameManager.rank_index:
			row.modulate = Color(0.7, 0.75, 0.8)
		box.add_child(row)
	var note := Label.new()
	note.text = "Win missions to earn points. Lose too many and you are demoted."
	note.add_theme_font_size_override("font_size", 18)
	box.add_child(note)
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(0, 56)
	close.pressed.connect(_close_overlay)
	box.add_child(close)
	_open_overlay(panel)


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
