extends Node
## Stage 119: the hive behaves like a hive of bees.
##  - Foragers: raiders are the foragers. Those that fly home alive carry food (raid_director.gd).
##  - Examiners: the intelligent ones look at every load before the queen eats it. About one in
##    four is rejected. What passes becomes hive food.
##  - Chimera brood: with enough food the queen produces a young queen. She leaves the home hive
##    with an escort and founds a daughter hive 3 to 16 km away. It is built by the next dawn, grows
##    for a few days and then sends raids of its own. Humans taken when colonies fall come back as
##    replicas (skin-toned soldiers) guarding the daughter hives.
##  - Kill the young queen at her hive and it dies (points). Nothing runs once the home hive is down.
## Real bodies (the young queen and her replicas) exist only while the camera is within 700 m.

const AlienNest := preload("res://scenes/base/alien_nest.gd")
const HiveState := preload("res://scripts/hive_state.gd")
const QueenScript := preload("res://scenes/enemies/queen.gd")
const SoldierScript := preload("res://scenes/enemies/soldier.gd")
const CoastRing := preload("res://scripts/coast_ring.gd")

const POLL := 2.0
const EXAM_TIME := 45.0
const REJECT_CHANCE := 0.25
const SPAWN_RANGE := 700.0
const FREE_RANGE := 1400.0
const MAX_REPLICAS := 6
const SKIN := Color(0.72, 0.52, 0.38)

## Set before adding to the tree.
var colonies: Array = []
var enemy_parent: Node
var chatter: Node

var _poll := 3.0
var _exam := EXAM_TIME
var _views := {}
var _queens := {}
var _guards := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _process(delta: float) -> void:
	if AlienNest.defeated():
		_clear_all()
		set_process(false)
		return
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = POLL
	_examine()
	_found()
	_sync_views()
	_sync_bodies()


# --- Examiners ---

func _examine() -> void:
	var pending := HiveState.geti("pending")
	if pending <= 0:
		_exam = EXAM_TIME
		return
	_exam -= POLL
	if _exam > 0.0:
		return
	_exam = EXAM_TIME
	var rejected := 0
	for _i in pending:
		if _rng.randf() < REJECT_CHANCE:
			rejected += 1
	var passed := pending - rejected
	HiveState.data()["pending"] = 0
	HiveState.bump("food", passed)
	HiveState.bump("delivered", passed)
	HiveState.bump("rejected", rejected)
	_say("Intercepted hive chatter: the examiners sorted %d loads at the northern hive and threw out %d. The queen feeds on the rest." % [pending, rejected])


# --- Young queens ---

func _found() -> void:
	if HiveState.geti("food") < HiveState.FOOD_PER_DAUGHTER:
		return
	if HiveState.alive().size() >= HiveState.MAX_DAUGHTERS:
		return
	for d in HiveState.alive():
		if HiveState.state_of(d) == "building":
			return
	for _try in 40:
		var angle := _rng.randf_range(0.0, 360.0)
		var dist := _rng.randf_range(3000.0, 16000.0)
		if _site_ok(angle, dist):
			HiveState.bump("food", -HiveState.FOOD_PER_DAUGHTER)
			var id := HiveState.geti("next_id")
			HiveState.data()["next_id"] = id + 1
			HiveState.daughters().append({"id": id, "angle": angle, "dist": dist, "born": GameManager.day_count, "destroyed": false})
			var text := "A young queen left the northern hive with an escort, heading %s. Expect a new hive there by dawn." % HiveState.compass(angle)
			_say(text)
			GameManager.add_radio_entry("Hive activity", text)
			return


func _site_ok(angle: float, dist: float) -> bool:
	if dist > CoastRing.shore_radius(angle) - 1500.0:
		return false
	# Not inside the south bay.
	var along := cos(deg_to_rad(angle - CoastRing.BAY_C))
	var lateral := absf(dist * sin(deg_to_rad(angle - CoastRing.BAY_C)))
	if along > 0.0 and lateral < CoastRing.bay_width(dist) + 800.0:
		return false
	var pos := Vector3(cos(deg_to_rad(angle)), 0.0, sin(deg_to_rad(angle))) * dist
	for entry in colonies:
		var cp: Vector3 = entry["pos"]
		if Vector2(pos.x - cp.x, pos.z - cp.z).length() < 1500.0:
			return false
	for d in HiveState.alive():
		var dp := HiveState.position_of(d)
		if Vector2(pos.x - dp.x, pos.z - dp.z).length() < 3000.0:
			return false
	return true


# --- Daughter hive scenery ---

func _sync_views() -> void:
	for d in HiveState.daughters():
		var id := int(d["id"])
		var state := HiveState.state_of(d)
		if state == "destroyed" or state == "building":
			if _views.has(id):
				(_views[id] as Node3D).queue_free()
				_views.erase(id)
			continue
		if not _views.has(id):
			var view := _build_hive(HiveState.position_of(d), id)
			add_child(view)
			_views[id] = view
		(_views[id] as Node3D).scale = Vector3.ONE * (1.0 if state == "mature" else 0.55)


func _build_hive(pos: Vector3, seed_id: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1900 + seed_id
	var root := Node3D.new()
	root.position = pos
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.16, 0.08, 0.14)
	dark.roughness = 0.9
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.45, 0.75)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.45, 0.75)
	glow.emission_energy_multiplier = 2.0
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 55.0
	cyl.bottom_radius = 62.0
	cyl.height = 0.4
	cyl.radial_segments = 16
	disc.mesh = cyl
	disc.position.y = 0.2
	disc.material_override = dark
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(disc)
	for i in 9:
		var a := TAU * float(i) / 9.0 + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(16.0, 42.0)
		var spire := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = rng.randf_range(3.0, 6.0)
		cone.height = rng.randf_range(14.0, 34.0)
		cone.radial_segments = 6
		spire.mesh = cone
		spire.material_override = dark
		spire.position = Vector3(cos(a) * r, cone.height * 0.5, sin(a) * r)
		spire.rotation = Vector3(sin(a) * 0.18, 0.0, -cos(a) * 0.18)
		root.add_child(spire)
	var heart := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 7.0
	ball.height = 14.0
	ball.radial_segments = 10
	ball.rings = 6
	heart.mesh = ball
	heart.material_override = glow
	heart.position.y = 9.0
	heart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(heart)
	var beam := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.8
	tube.bottom_radius = 1.6
	tube.height = 220.0
	tube.radial_segments = 6
	beam.mesh = tube
	beam.material_override = glow
	beam.position.y = 120.0
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(beam)
	return root


# --- Real bodies near the camera ---

func _sync_bodies() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or enemy_parent == null:
		return
	var eye := camera.global_position
	var fallen := GameManager.fallen_colonies.size()
	for d in HiveState.daughters():
		var id := int(d["id"])
		var state := HiveState.state_of(d)
		if state == "destroyed" or state == "building":
			continue
		var pos := HiveState.position_of(d)
		var gap := Vector2(eye.x - pos.x, eye.z - pos.z).length()
		if gap > FREE_RANGE:
			_free_bodies(id)
			continue
		if gap > SPAWN_RANGE:
			continue
		if not _queens.has(id) or not is_instance_valid(_queens[id]):
			var queen: CharacterBody3D = QueenScript.new()
			queen.set("young", true)
			queen.set("hunt_only", true)
			queen.add_to_group("hive_guard")
			enemy_parent.add_child(queen)
			queen.global_position = pos + Vector3(0.0, 1.0, 0.0)
			queen.connect("died", _queen_died.bind(id))
			_queens[id] = queen
			_say("Radar: a young queen is guarding a new hive %s of the lighthouse." % HiveState.compass(float(d["angle"])))
		_keep_replicas(id, pos, mini(MAX_REPLICAS, fallen * 2 if state == "mature" else fallen))


## Soldiers wearing the faces and skin of people the hive has taken.
func _keep_replicas(id: int, pos: Vector3, want: int) -> void:
	var list: Array = _guards.get(id, [])
	var kept: Array = []
	for s in list:
		if is_instance_valid(s) and (s as Node).is_in_group("enemies"):
			kept.append(s)
	while kept.size() < want and kept.size() < MAX_REPLICAS:
		var soldier: CharacterBody3D = SoldierScript.new()
		soldier.set("hunt_only", true)
		soldier.add_to_group("hive_guard")
		enemy_parent.add_child(soldier)
		var a := _rng.randf() * TAU
		soldier.global_position = pos + Vector3(cos(a) * 20.0, 0.5, sin(a) * 20.0)
		var material = soldier.get("_body_material")
		if material != null:
			material.albedo_color = SKIN
		kept.append(soldier)
	_guards[id] = kept


func _free_bodies(id: int) -> void:
	if _queens.has(id) and is_instance_valid(_queens[id]):
		(_queens[id] as Node).queue_free()
	_queens.erase(id)
	for s in _guards.get(id, []):
		if is_instance_valid(s):
			(s as Node).queue_free()
	_guards.erase(id)


func _queen_died(id: int) -> void:
	for d in HiveState.daughters():
		if int(d["id"]) == id:
			d["destroyed"] = true
	_queens.erase(id)
	for s in _guards.get(id, []):
		if is_instance_valid(s):
			(s as Node).queue_free()
	_guards.erase(id)
	if _views.has(id):
		(_views[id] as Node3D).queue_free()
		_views.erase(id)
	GameManager.add_points(400)
	var text := "A daughter hive has fallen with its young queen. +400 points."
	_say(text)
	GameManager.add_radio_entry("Daughter hive destroyed", "You killed a young queen and her hive is dying. The brood she would have raised is gone.")


func _clear_all() -> void:
	for id in _queens.keys().duplicate():
		_free_bodies(int(id))
	for id in _views.keys():
		(_views[id] as Node3D).queue_free()
	_views.clear()


func _say(text: String) -> void:
	if chatter != null and chatter.has_method("ecology_call"):
		chatter.call("ecology_call", text)
