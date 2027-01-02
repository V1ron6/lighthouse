extends Node
## Alien ecology (Stage 77): the wilderness is not empty.
##  - Eight satellite nests dot the plains between the base and the hive.
##  - Three migrating swarms walk from nest to nest. Walk into one and scouts come for you.
##  - Two wardens (huge heavies) patrol between the nests. They only exist as real bodies near
##    you; far away they keep walking in the background. Kill one for points; it returns later.
## Everything stops once the hive is destroyed.

const AlienNest := preload("res://scenes/base/alien_nest.gd")
const CoastRing := preload("res://scripts/coast_ring.gd")
const WaterKit := preload("res://scripts/water_kit.gd")
const ReliefKit := preload("res://scripts/relief_kit.gd")
const TradeSim := preload("res://scripts/trade_sim.gd")
const FarColonies := preload("res://scenes/base/far_colonies.gd")
const ScoutScript := preload("res://scenes/enemies/scout.gd")
const HeavyScript := preload("res://scenes/enemies/heavy.gd")

const NESTS := 8
const HERDS := 3
const HERD_SIZE := 14
const HERD_SPEED := 7.0
const HERD_DWELL := 25.0
const HERD_VIEW := 6000.0
const HERD_ENGAGE := 220.0
const HERD_FREE := 600.0
const HERD_SCOUTS := 5
const WARDENS := 2
const WARDEN_SPEED := 4.0
const WARDEN_NEAR := 700.0
const WARDEN_FAR := 1400.0
const WARDEN_RESPAWN := 600.0
const SPOT_RANGE := 1500.0

var _chatter: Node = null
var _nests: Array = []  # {"pos": Vector3, "seen": bool}
var _herds: Array = []  # {"view", "pos", "target", "wait", "seeds", "scouts", "seen"}
var _wardens: Array = []  # {"pos", "target", "real", "alive_at", "freed"}
var _t := 0.0
var _tick := 0.0
var _dormant := false


func setup(colonies: Array, chatter: Node) -> void:
	_chatter = chatter
	var rng := RandomNumberGenerator.new()
	rng.seed = 7731
	var tries := 0
	while _nests.size() < NESTS and tries < 200:
		tries += 1
		var angle := deg_to_rad(rng.randf_range(215.0, 325.0)) if _nests.size() < 6 else rng.randf() * TAU
		var dist := rng.randf_range(3000.0, 17000.0)
		var pos := Vector3(cos(angle), 0.0, sin(angle)) * dist
		if _too_close(pos, colonies):
			continue
		_nests.append({"pos": pos, "seen": false})
		_build_nest(pos, rng)
	for i in HERDS:
		_make_herd(i, rng)
	for i in WARDENS:
		var start: Vector3 = _nests[(i * 3) % _nests.size()]["pos"]
		_wardens.append({"pos": start, "target": (i * 3 + 1) % _nests.size(), "real": null, "alive_at": 0.0, "freed": false})


func _too_close(pos: Vector3, colonies: Array) -> bool:
	# Stage 120b: never in the sea, the south bay, a lake or a river.
	if CoastRing.is_sea(pos.x, pos.z, 400.0) or WaterKit.in_water(pos.x, pos.z) or ReliefKit.blocked(pos.x, pos.z, 150.0):
		return true
	if Vector2(pos.x, pos.z - AlienNest.POS.z).length() < 2500.0:
		return true
	for entry in colonies:
		var cp: Vector3 = entry["pos"]
		if Vector2(pos.x - cp.x, pos.z - cp.z).length() < 900.0:
			return true
	for nest in _nests:
		var np: Vector3 = nest["pos"]
		if Vector2(pos.x - np.x, pos.z - np.z).length() < 1500.0:
			return true
	return false


# --- Nests ---

func _build_nest(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.16, 0.08, 0.14)
	dark.roughness = 0.9
	var creep := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 38.0
	disc.bottom_radius = 42.0
	disc.height = 0.3
	disc.radial_segments = 14
	creep.mesh = disc
	creep.position.y = 0.15
	var creep_mat := StandardMaterial3D.new()
	creep_mat.albedo_color = Color(0.1, 0.04, 0.08)
	creep_mat.roughness = 1.0
	creep.material_override = creep_mat
	creep.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(creep)
	for i in 6:
		var spire := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = rng.randf_range(3.0, 6.0)
		cone.height = rng.randf_range(18.0, 46.0)
		cone.radial_segments = 6
		spire.mesh = cone
		spire.material_override = dark
		var a := rng.randf() * TAU
		var r := rng.randf_range(3.0, 22.0)
		spire.position = Vector3(cos(a) * r, cone.height * 0.5, sin(a) * r)
		spire.rotation = Vector3(rng.randf_range(-0.25, 0.25), 0.0, rng.randf_range(-0.25, 0.25))
		root.add_child(spire)
	var gem := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 4.0
	ball.height = 8.0
	ball.radial_segments = 8
	ball.rings = 4
	gem.mesh = ball
	var glow := StandardMaterial3D.new()
	glow.albedo_color = AlienNest.HEART
	glow.emission_enabled = true
	glow.emission = AlienNest.HEART
	glow.emission_energy_multiplier = 2.5
	gem.material_override = glow
	gem.position.y = 5.0
	gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(gem)


# --- Herds ---

func _make_herd(index: int, rng: RandomNumberGenerator) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.9, 0.7, 1.6)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.08, 0.2)
	mat.emission_enabled = true
	mat.emission = Color(0.6, 0.15, 0.4)
	mat.emission_energy_multiplier = 0.6
	mesh.material = mat
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = HERD_SIZE
	var view := MultiMeshInstance3D.new()
	view.multimesh = multi
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.visible = false
	add_child(view)
	var seeds := PackedVector3Array()
	for i in HERD_SIZE:
		seeds.append(Vector3(rng.randf_range(-9.0, 9.0), rng.randf() * 10.0, rng.randf_range(-9.0, 9.0)))
	var from: Vector3 = _nests[(index * 2) % _nests.size()]["pos"]
	_herds.append({"view": view, "pos": from, "target": (index * 2 + 1) % _nests.size(), "wait": 0.0, "seeds": seeds, "scouts": [], "seen": false})


func _step_herd(h: Dictionary, delta: float, eye: Vector3) -> void:
	var pos: Vector3 = h["pos"]
	if float(h["wait"]) > 0.0:
		h["wait"] = float(h["wait"]) - delta
	else:
		var goal: Vector3 = _nests[int(h["target"])]["pos"]
		var to := Vector3(goal.x - pos.x, 0.0, goal.z - pos.z)
		if to.length() < 12.0:
			h["wait"] = HERD_DWELL
			var next := randi() % _nests.size()
			if next == int(h["target"]):
				next = (next + 1) % _nests.size()
			h["target"] = next
		else:
			pos += to.normalized() * HERD_SPEED * delta
			h["pos"] = pos
	var view := h["view"] as MultiMeshInstance3D
	var near := Vector2(pos.x - eye.x, pos.z - eye.z).length() < HERD_VIEW
	view.visible = near
	if not near:
		return
	var goal2: Vector3 = _nests[int(h["target"])]["pos"]
	var heading := atan2(-(goal2.x - pos.x), -(goal2.z - pos.z))
	var seeds: PackedVector3Array = h["seeds"]
	var multi := view.multimesh
	for i in HERD_SIZE:
		var s := seeds[i]
		var p := Vector3(pos.x + s.x + sin(_t * 1.3 + s.y) * 1.4, 0.0, pos.z + s.z + cos(_t * 1.1 + s.y) * 1.4)
		p.y = TradeSim.terrain_height(p.x, p.z) + 0.45 + absf(sin(_t * 6.0 + s.y)) * 0.25
		multi.set_instance_transform(i, Transform3D(Basis(Vector3.UP, heading), p))


func _herd_guards(h: Dictionary, player: Node3D) -> void:
	var pos: Vector3 = h["pos"]
	var d := Vector2(pos.x - player.global_position.x, pos.z - player.global_position.z).length()
	var live: Array = []
	for s in h["scouts"]:
		if is_instance_valid(s) and not (s as Node).is_queued_for_deletion():
			live.append(s)
	h["scouts"] = live
	if d > HERD_FREE:
		for s in live:
			(s as Node).queue_free()
		h["scouts"] = []
		return
	if d < HERD_ENGAGE and live.size() < HERD_SCOUTS:
		var scout: CharacterBody3D = ScoutScript.new()
		scout.set("hunt_only", true)
		scout.add_to_group("hive_guard")
		var a := randf() * TAU
		var spot := pos + Vector3(cos(a), 0.0, sin(a)) * randf_range(10.0, 25.0)
		get_parent().add_child(scout)
		scout.global_position = Vector3(spot.x, player.global_position.y + 6.0, spot.z)
		live.append(scout)
		h["scouts"] = live
		if not bool(h["seen"]):
			h["seen"] = true
			_call("The migrating swarm has noticed you! Scouts are breaking off.")


# --- Wardens ---

func _step_warden(w: Dictionary, delta: float, player: Node3D) -> void:
	var real = w["real"]
	var have_real: bool = real != null and is_instance_valid(real) and not (real as Node).is_queued_for_deletion()
	if have_real:
		var body := real as Node3D
		w["pos"] = Vector3(body.global_position.x, 0.0, body.global_position.z)
		if player == null or Vector2(body.global_position.x - player.global_position.x, body.global_position.z - player.global_position.z).length() > WARDEN_FAR:
			body.queue_free()
			w["real"] = null
			w["freed"] = true
		return
	if real != null and not bool(w["freed"]):
		# The body is gone and we did not remove it: it was killed.
		w["real"] = null
		w["alive_at"] = _t + WARDEN_RESPAWN
		GameManager.add_points(150)
		_call("A warden is down! Command credits you 150 points. It will not be the last.")
		return
	w["freed"] = false
	w["real"] = null
	if _t < float(w["alive_at"]):
		return
	var pos: Vector3 = w["pos"]
	var goal: Vector3 = _nests[int(w["target"])]["pos"]
	var to := Vector3(goal.x - pos.x, 0.0, goal.z - pos.z)
	if to.length() < 20.0:
		w["target"] = (int(w["target"]) + 1 + randi() % 2) % _nests.size()
	else:
		pos += to.normalized() * WARDEN_SPEED * delta
		w["pos"] = pos
	if player != null and Vector2(pos.x - player.global_position.x, pos.z - player.global_position.z).length() < WARDEN_NEAR:
		_spawn_warden(w, pos, player)


func _spawn_warden(w: Dictionary, pos: Vector3, player: Node3D) -> void:
	var boss: CharacterBody3D = HeavyScript.new()
	boss.set("hunt_only", true)
	boss.add_to_group("hive_guard")
	boss.add_to_group("ecology_warden")
	get_parent().add_child(boss)
	boss.set("max_health", 1000)
	boss.set("health", 1000)
	boss.set("shot_damage", 40)
	boss.scale = Vector3.ONE * 1.9
	boss.global_position = Vector3(pos.x, player.global_position.y + 4.0, pos.z)
	w["real"] = boss
	w["freed"] = false
	_call("Radar shows a warden on the plains, huge and walking. Do not take it on without good armour.")


# --- Main loop ---

func _process(delta: float) -> void:
	if _dormant:
		return
	if AlienNest.defeated():
		_dormant = true
		for h in _herds:
			(h["view"] as Node3D).visible = false
			for s in h["scouts"]:
				if is_instance_valid(s):
					(s as Node).queue_free()
		for w in _wardens:
			var real = w["real"]
			if real != null and is_instance_valid(real):
				(real as Node).queue_free()
		return
	_t += delta
	_tick += delta
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam != null else Vector3.ZERO
	# Herds walk every frame (cheap); the rest runs at 4 Hz.
	for h in _herds:
		_step_herd(h, delta, eye)
	if _tick < 0.25:
		return
	var step := _tick
	_tick = 0.0
	var player := get_tree().get_first_node_in_group("player") as Node3D
	for h in _herds:
		if player != null:
			_herd_guards(h, player)
	for w in _wardens:
		_step_warden(w, step, player)
	_spot(eye)


## Radio call the first time you come within sight of a nest.
func _spot(eye: Vector3) -> void:
	for n in _nests:
		if bool(n["seen"]):
			continue
		var p: Vector3 = n["pos"]
		if Vector2(p.x - eye.x, p.z - eye.z).length() < SPOT_RANGE:
			n["seen"] = true
			_call("Alien nest spotted %s of the lighthouse. Expect guards and wandering swarms around it." % FarColonies.compass(Vector3.ZERO, p))
			return


func _call(text: String) -> void:
	if _chatter != null and _chatter.has_method("ecology_call"):
		_chatter.call("ecology_call", text)
