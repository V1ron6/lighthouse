extends Node
## The compound lives on a clock and remembers raids (Stage 75).
##  - Lamps: every light in the grounds fades up at dusk (and in storms) and goes off by day.
##  - Shifts: the day crew head off at dusk, leaving only the night shift (guard, electrician).
##  - Damage: a raid on the lighthouse leaves scorch marks, wreckage and fires around it. They
##    burn down and are repaired over a few minutes, and are remembered if you leave and return.

const WeatherKit := preload("res://scripts/weather_kit.gd")

const REPAIR_TIME := 300.0
const NIGHT_ROLES := ["gr_guard", "gr_electrician"]
const MAX_MARKS := 14

var _world: Node = null
var _chatter: Node = null
var _lights: Array = []  # [OmniLight3D, base energy]
var _crew: Array = []  # {"holder", "npc", "night", "flip_at"}
var _night_shift := false
var _t := 0.0
var _poll := 0.0
var _marks: Array = []  # {"node", "pos", "total", "left", "flames"}
var _siege := 0.0
var _siege_pulse := 0.0
var _announced_clear := true


func setup(grounds: Node3D, world: Node, chatter: Node) -> void:
	_world = world
	_chatter = chatter
	_scan(grounds)
	_night_shift = _darkness() > 0.5
	for entry in _crew:
		_set_crew(entry, bool(entry["night"]) or not _night_shift)
	for saved in GameManager.compound_damage:
		var pos: Vector3 = saved["pos"]
		_make_mark(pos, float(saved["total"]), float(saved["left"]))
	_announced_clear = _marks.is_empty()
	_update_lights()
	EventBus.raid_arrived.connect(_on_arrived)


func _exit_tree() -> void:
	if EventBus.raid_arrived.is_connected(_on_arrived):
		EventBus.raid_arrived.disconnect(_on_arrived)
	GameManager.compound_damage = []
	for mark in _marks:
		GameManager.compound_damage.append({"pos": mark["pos"], "total": mark["total"], "left": mark["left"]})


func _scan(node: Node) -> void:
	for child in node.get_children():
		if child is OmniLight3D:
			_lights.append([child, (child as OmniLight3D).light_energy])
		elif "person_id" in child and str(child.get("person_id")).begins_with("gr_"):
			var holder := child.get_parent() as Node3D
			if holder != null:
				_crew.append({"holder": holder, "npc": child, "night": str(child.get("person_id")) in NIGHT_ROLES, "flip_at": 0.0})
		_scan(child)


func _darkness() -> float:
	var dark := 0.0
	if _world != null and _world.has_method("night_amount"):
		dark = float(_world.call("night_amount"))
	return maxf(dark, clampf(WeatherKit.storm, 0.0, 1.0) * 0.7)


func _process(delta: float) -> void:
	_t += delta
	_animate_marks()
	_poll -= delta
	if _poll <= 0.0:
		_poll = 1.0
		_update_lights()
		_update_shift()
		_repair(1.0)
	_flip_crew()
	if _siege > 0.0:
		_siege -= delta
		_siege_pulse -= delta
		if _siege_pulse <= 0.0:
			_siege_pulse = 10.0
			_strike(2)


# --- Lamps ---

func _update_lights() -> void:
	var k := smoothstep(0.2, 0.6, _darkness())
	for entry in _lights:
		var light := entry[0] as OmniLight3D
		if not is_instance_valid(light):
			continue
		light.visible = k > 0.02
		light.light_energy = float(entry[1]) * k


# --- Shifts ---

func _update_shift() -> void:
	var dark := _darkness()
	var want := _night_shift
	if dark > 0.6:
		want = true
	elif dark < 0.35:
		want = false
	if want == _night_shift:
		return
	_night_shift = want
	for entry in _crew:
		entry["flip_at"] = _t + randf_range(1.0, 30.0)
	if _chatter != null and _chatter.has_method("shift_change"):
		_chatter.call("shift_change", _night_shift)


func _flip_crew() -> void:
	for entry in _crew:
		var at := float(entry["flip_at"])
		if at > 0.0 and _t >= at:
			entry["flip_at"] = 0.0
			_set_crew(entry, bool(entry["night"]) or not _night_shift)


func _set_crew(entry: Dictionary, on_duty: bool) -> void:
	var holder := entry["holder"] as Node3D
	var npc := entry["npc"] as Node
	if not is_instance_valid(holder) or not is_instance_valid(npc):
		return
	holder.visible = on_duty
	npc.process_mode = Node.PROCESS_MODE_INHERIT if on_duty else Node.PROCESS_MODE_DISABLED


# --- Raid damage ---

func _on_arrived(_target: String, at_colony: bool) -> void:
	if at_colony:
		return
	_strike(4)
	_siege = 40.0
	_siege_pulse = 10.0


func _strike(count: int) -> void:
	for i in count:
		if _marks.size() >= MAX_MARKS:
			return
		var a := randf() * TAU
		var r := randf_range(7.0, 22.0)
		_make_mark(Vector3(cos(a) * r, 0.0, sin(a) * r), REPAIR_TIME * randf_range(0.8, 1.2), -1.0)
	_announced_clear = false


func _make_mark(pos: Vector3, total: float, left: float) -> void:
	var root := Node3D.new()
	root.position = pos
	var scorch := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	var size := randf_range(1.8, 3.4)
	disc.top_radius = size
	disc.bottom_radius = size
	disc.height = 0.04
	disc.radial_segments = 10
	scorch.mesh = disc
	scorch.position.y = 0.05
	var burnt := StandardMaterial3D.new()
	burnt.albedo_color = Color(0.03, 0.03, 0.035)
	burnt.roughness = 1.0
	scorch.material_override = burnt
	scorch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(scorch)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.16, 0.16, 0.18)
	metal.roughness = 0.7
	for i in 3:
		var chunk := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(randf_range(0.4, 1.3), randf_range(0.2, 0.7), randf_range(0.4, 1.0))
		chunk.mesh = box
		chunk.material_override = metal
		chunk.position = Vector3(randf_range(-size, size) * 0.6, box.size.y * 0.4, randf_range(-size, size) * 0.6)
		chunk.rotation = Vector3(randf_range(-0.4, 0.4), randf() * TAU, randf_range(-0.4, 0.4))
		root.add_child(chunk)
	var flame_mat := StandardMaterial3D.new()
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.albedo_color = Color(1.0, 0.45, 0.1)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1.0, 0.4, 0.08)
	var flames: Array = []
	for i in 3:
		var flame := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = randf_range(0.25, 0.5)
		cone.height = randf_range(1.0, 1.8)
		cone.radial_segments = 6
		flame.mesh = cone
		flame.material_override = flame_mat
		flame.position = Vector3(randf_range(-size, size) * 0.5, cone.height * 0.5, randf_range(-size, size) * 0.5)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(flame)
		flames.append([flame, randf() * 10.0, cone.height])
	add_child(root)
	_marks.append({"node": root, "pos": pos, "total": total, "left": total if left < 0.0 else left, "flames": flames})


func _animate_marks() -> void:
	for mark in _marks:
		var frac := clampf(float(mark["left"]) / float(mark["total"]), 0.0, 1.0)
		for f in mark["flames"]:
			var flame := f[0] as MeshInstance3D
			var wobble := 0.75 + 0.25 * sin(_t * 9.0 + float(f[1])) + 0.12 * sin(_t * 23.0 + float(f[1]))
			var burn := clampf((frac - 0.45) / 0.5, 0.0, 1.0)  # fires die in the first half of the repair
			flame.visible = burn > 0.02
			flame.scale = Vector3(wobble, wobble * burn, wobble)
			flame.position.y = float(f[2]) * 0.5 * wobble * burn
		var node := mark["node"] as Node3D
		node.position.y = -maxf(0.0, (0.12 - frac) * 8.0)  # wreckage sinks away as it is cleared


func _repair(delta: float) -> void:
	var kept: Array = []
	for mark in _marks:
		mark["left"] = float(mark["left"]) - delta
		if float(mark["left"]) <= 0.0:
			(mark["node"] as Node).queue_free()
		else:
			kept.append(mark)
	_marks = kept
	if _marks.is_empty() and not _announced_clear and _siege <= 0.0:
		_announced_clear = true
		if _chatter != null and _chatter.has_method("repairs_done"):
			_chatter.call("repairs_done")
