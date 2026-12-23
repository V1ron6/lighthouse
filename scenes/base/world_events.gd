extends Node
## Procedural world events (Stage 80). While the base is quiet, a director picks something to
## happen out on the plains every five to nine minutes, one at a time:
##   supply drop     a pod falls from the sky; grab it (with a few scouts that come to guard it)
##   meteor shower   at night, streaks across the sky and a rare crystal at the impact site
##   distress beacon a stranded survivor guarded by aliens; reach them to be credited a rescue
## Each event is announced on the radio with a bearing and distance, shown as a light column
## and as a marker on the map, and times out if ignored.

const AlienNest := preload("res://scenes/base/alien_nest.gd")
const FarColonies := preload("res://scenes/base/far_colonies.gd")
const TradeSim := preload("res://scripts/trade_sim.gd")
const Kit := preload("res://scripts/character_kit.gd")
const ScoutScript := preload("res://scenes/enemies/scout.gd")
const SoldierScript := preload("res://scenes/enemies/soldier.gd")

const FIRST_DELAY := 150.0
const GAP_MIN := 300.0
const GAP_MAX := 540.0
const PICKUP_RANGE := 4.5
const AMBUSH_RANGE := 140.0
const SUPPLY_TIMEOUT := 360.0
const DISTRESS_TIMEOUT := 420.0
const SURVIVORS := ["Haruto", "Camila", "Anders", "Leilani", "Pavel", "Noor", "Joon", "Isabella", "Kwabena", "Adjoa", "Mateo", "Ingrid"]

var markers: Array = []  # shared with the minimaps: {"pos", "colour", "label"}

var _colonies: Array = []
var _world: Node = null
var _chatter: Node = null
var _t := 0.0
var _next_at := FIRST_DELAY
var _event: Dictionary = {}  # empty when nothing is going on
var _streaks: Array = []  # {"node", "vel", "life"}
var _meteor_left := 0.0
var _meteor_pulse := 0.0
var _guards: Array = []
var _ambushed := false


func setup(colonies: Array, world: Node, chatter: Node) -> void:
	_colonies = colonies
	_world = world
	_chatter = chatter


func _darkness() -> float:
	if _world != null and _world.has_method("night_amount"):
		return float(_world.call("night_amount"))
	return 0.0


func _call(who: String, text: String) -> void:
	if _chatter != null and _chatter.has_method("assault_call"):
		_chatter.call("assault_call", who, text)


# --- Director ---

func _process(delta: float) -> void:
	_t += delta
	_step_streaks(delta)
	if AlienNest.defeated():
		if not _event.is_empty():
			_end(false, "")
		return
	if _event.is_empty():
		if _t >= _next_at and GameManager.current_mission_id == "" and GameManager.raid.is_empty():
			_start()
		return
	_step_event(delta)


func _start() -> void:
	var options: Array = ["supply", "supply", "distress"]
	if _darkness() > 0.5:
		options.append("meteor")
		options.append("meteor")
	if _free_names().is_empty():
		options.erase("distress")
	var kind: String = options.pick_random()
	var pos := _pick_site()
	var seconds := SUPPLY_TIMEOUT if kind != "distress" else DISTRESS_TIMEOUT
	_event = {"kind": kind, "pos": pos, "left": seconds, "state": "pending", "nodes": [], "marker": {}}
	_ambushed = false
	_guards.clear()
	match kind:
		"supply":
			_call("radar", "Supply pod falling %s of the lighthouse, about %.1f kilometres out. Get to it before the aliens do." % [FarColonies.compass(Vector3.ZERO, pos), pos.length() / 1000.0])
			_drop_pod(pos, false)
		"meteor":
			_meteor_left = 20.0
			_call("weather", "Meteor shower overhead! Something may have hit the ground %s of the lighthouse." % FarColonies.compass(Vector3.ZERO, pos))
			_event["state"] = "falling"
		"distress":
			_call("comms", "Distress beacon %s of the lighthouse, about %.1f kilometres. A survivor is stranded and aliens are closing in. Get there fast!" % [FarColonies.compass(Vector3.ZERO, pos), pos.length() / 1000.0])
			_place_survivor(pos)


## Survivor names not yet living in the compound.
func _free_names() -> Array:
	var free: Array = []
	for n in SURVIVORS:
		if n not in GameManager.rescued:
			free.append(n)
	return free


func _pick_site() -> Vector3:
	for _try in 40:
		var a := randf() * TAU
		var d := randf_range(800.0, 2600.0)
		var p := Vector3(cos(a), 0.0, sin(a)) * d
		var ok := true
		for entry in _colonies:
			var cp: Vector3 = entry["pos"]
			if Vector2(p.x - cp.x, p.z - cp.z).length() < 700.0:
				ok = false
		if ok:
			p.y = TradeSim.terrain_height(p.x, p.z)
			return p
	return Vector3(900.0, 0.0, 900.0)


func _end(_success: bool, message: String) -> void:
	for n in _event.get("nodes", []):
		if is_instance_valid(n):
			(n as Node).queue_free()
	var marker: Dictionary = _event.get("marker", {})
	if not marker.is_empty():
		markers.erase(marker)
	for g in _guards:
		if is_instance_valid(g):
			(g as Node).queue_free()
	_guards.clear()
	_event = {}
	_meteor_left = 0.0
	_next_at = _t + randf_range(GAP_MIN, GAP_MAX)
	if message != "":
		_call("comms", message)


func _add_marker(pos: Vector3, colour: Color, label: String) -> void:
	var marker := {"pos": pos, "colour": colour, "label": label}
	markers.append(marker)
	_event["marker"] = marker


func _beam(pos: Vector3, colour: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.0
	mesh.bottom_radius = 1.6
	mesh.height = 360.0
	mesh.radial_segments = 6
	mesh.rings = 1
	var beam := MeshInstance3D.new()
	beam.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(colour.r, colour.g, colour.b, 0.3)
	beam.material_override = mat
	beam.position = pos + Vector3(0.0, 180.0, 0.0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	return beam


# --- Supply pod / meteor crystal ---

func _drop_pod(pos: Vector3, crystal: bool) -> void:
	var root := Node3D.new()
	root.position = pos + Vector3(0.0, 220.0, 0.0)
	add_child(root)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.55, 0.15) if not crystal else Color(0.8, 0.3, 1.0)
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = 1.4
	var body := MeshInstance3D.new()
	if crystal:
		var gem := SphereMesh.new()
		gem.radius = 1.0
		gem.height = 3.0
		gem.radial_segments = 4
		gem.rings = 2
		body.mesh = gem
		body.position.y = 1.4
	else:
		var box := BoxMesh.new()
		box.size = Vector3(1.8, 1.4, 1.8)
		body.mesh = box
		body.position.y = 0.7
	body.material_override = mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(body)
	var chute: MeshInstance3D = null
	if not crystal:
		chute = MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.1
		cone.bottom_radius = 3.5
		cone.height = 2.0
		cone.radial_segments = 8
		chute.mesh = cone
		var cloth := StandardMaterial3D.new()
		cloth.albedo_color = Color(0.95, 0.95, 0.9)
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		chute.material_override = cloth
		chute.position.y = 5.0
		root.add_child(chute)
	var nodes: Array = _event["nodes"]
	nodes.append(root)
	_event["state"] = "falling"
	_event["root"] = root
	_event["chute"] = chute
	_event["crystal"] = crystal
	var tween := create_tween()
	tween.tween_property(root, "position:y", pos.y, 8.0 if not crystal else 1.2)
	tween.tween_callback(_landed)


func _landed() -> void:
	if _event.is_empty():
		return
	var pos: Vector3 = _event["pos"]
	var crystal := bool(_event.get("crystal", false))
	var chute = _event.get("chute")
	if chute != null and is_instance_valid(chute):
		(chute as Node3D).scale = Vector3(1.0, 0.1, 1.0)
		(chute as Node3D).position.y = 0.2
	var colour := Color(1.0, 0.7, 0.25) if not crystal else Color(0.8, 0.3, 1.0)
	var nodes: Array = _event["nodes"]
	nodes.append(_beam(pos, colour))
	_event["state"] = "ready"
	_add_marker(pos, colour, "CRYSTAL" if crystal else "SUPPLY")


# --- Distress beacon ---

func _place_survivor(pos: Vector3) -> void:
	var survivor_name: String = _free_names().pick_random()
	var rig := Kit.comrade(Color(0.85, 0.5, 0.15), Color(1.0, 0.8, 0.4), randi() % 8, false)
	var holder := Node3D.new()
	holder.position = pos
	add_child(holder)
	holder.add_child(rig)
	var tag := Label3D.new()
	tag.text = survivor_name
	tag.font_size = 36
	tag.pixel_size = 0.006
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = 2.3
	holder.add_child(tag)
	var nodes: Array = _event["nodes"]
	nodes.append(holder)
	nodes.append(_beam(pos, Color(1.0, 0.3, 0.25)))
	_event["name"] = survivor_name
	_event["state"] = "ready"
	_add_marker(pos, Color(1.0, 0.35, 0.3), "SOS")


# --- Running event ---

func _step_event(delta: float) -> void:
	if _meteor_left > 0.0:
		_meteor_left -= delta
		_meteor_pulse -= delta
		if _meteor_pulse <= 0.0:
			_meteor_pulse = 0.35
			_streak()
		if _meteor_left <= 0.0 and str(_event["kind"]) == "meteor":
			var pos: Vector3 = _event["pos"]
			_event["state"] = "pending"
			_drop_pod(pos, true)
		return
	if str(_event["state"]) != "ready":
		return
	_event["left"] = float(_event["left"]) - delta
	var pos2: Vector3 = _event["pos"]
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if float(_event["left"]) <= 0.0:
		_end(false, "We lost the %s. It is gone." % ("survivor's beacon" if str(_event["kind"]) == "distress" else "signal"))
		return
	if player == null:
		return
	var gap := Vector2(pos2.x - player.global_position.x, pos2.z - player.global_position.z).length()
	if gap < AMBUSH_RANGE and not _ambushed:
		_ambushed = true
		_ambush(pos2, player)
	if gap < PICKUP_RANGE:
		_collect()


func _ambush(pos: Vector3, player: Node3D) -> void:
	var count := 3 if str(_event["kind"]) != "distress" else 5
	for i in count:
		var enemy: CharacterBody3D = SoldierScript.new() if (str(_event["kind"]) == "distress" and i == 0) else ScoutScript.new()
		enemy.set("hunt_only", true)
		enemy.add_to_group("hive_guard")
		var a := randf() * TAU
		get_parent().add_child(enemy)
		enemy.global_position = Vector3(pos.x + cos(a) * randf_range(25.0, 45.0), player.global_position.y + 4.0, pos.z + sin(a) * randf_range(25.0, 45.0))
		_guards.append(enemy)
	_call("radar", "Aliens at the site! They were waiting.")


func _collect() -> void:
	var kind := str(_event["kind"])
	if kind == "distress":
		var survivor_name := str(_event.get("name", "A survivor"))
		GameManager.add_points(120)
		GameManager.add_qubits(300)
		EventBus.survivor_rescued.emit(survivor_name)
		_end(true, "%s is safe. Rescue crew will bring them to the lighthouse. +120 points, +300 qubits." % survivor_name)
		return
	var crystal := bool(_event.get("crystal", false))
	var gold := randi_range(250, 700) * (2 if crystal else 1)
	GameManager.add_qubits(gold)
	GameManager.add_points(40)
	_end(true, "%s secured. +%d qubits, +40 points." % ["Meteor crystal" if crystal else "Supply pod", gold])


# --- Meteor streaks ---

func _streak() -> void:
	var cam := get_viewport().get_camera_3d()
	var centre := cam.global_position if cam != null else Vector3.ZERO
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.5, 0.5, 40.0)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.8, 0.5)
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var start := centre + Vector3(randf_range(-700.0, 700.0), randf_range(450.0, 700.0), randf_range(-700.0, 700.0))
	var vel := Vector3(randf_range(-220.0, 220.0), -380.0, randf_range(-220.0, 220.0))
	node.global_position = start
	node.look_at(start + vel, Vector3.UP)
	_streaks.append({"node": node, "vel": vel, "life": 1.3})


func _step_streaks(delta: float) -> void:
	var kept: Array = []
	for s in _streaks:
		s["life"] = float(s["life"]) - delta
		var node := s["node"] as Node3D
		if float(s["life"]) <= 0.0:
			node.queue_free()
		else:
			node.global_position += (s["vel"] as Vector3) * delta
			kept.append(s)
	_streaks = kept
