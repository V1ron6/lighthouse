extends Node
## Stage 83: the civilian coach. A white-and-amber coach runs a loop from the lighthouse gate to
## every standing colony's bus stop and back, so ordinary people can travel between colonies.
## It halts 20 s at each stop: waiting passengers walk to the door and board, others step off and
## walk to the shelter. Fallen colonies are skipped (the route is rebuilt every lap), and the
## tower radio calls departures and arrivals. Pure scenery; nothing to board.

const TradeSim := preload("res://scripts/trade_sim.gd")
const ColonyData := preload("res://data/colony_data.gd")
const RoadBus := preload("res://scenes/vehicles/road_bus.gd")
const DispatchService := preload("res://scenes/base/dispatch_service.gd")
const Layout := preload("res://scripts/station_layout.gd")

const COACH_SPEED := 30.0
const HALT_TIME := 20.0
const FIRST_DEPARTURE := 25.0
const PASSENGER_SPEED := 2.2
const SHELTER_OFFSET := 9.0

const COATS := [Color(0.8, 0.3, 0.25), Color(0.25, 0.5, 0.8), Color(0.9, 0.75, 0.2), Color(0.3, 0.65, 0.4), Color(0.6, 0.4, 0.7), Color(0.9, 0.9, 0.85)]

var _colonies: Array = []
var _chatter: Node = null
var _bus: RoadBus = null
var _route: Array = []  # {"name", "pos", "id"}
var _leg := 0
var _riders := 2
var _wait := FIRST_DEPARTURE
var _halting := false
var _walkers: Array = []  # {"node", "goal", "free"}
var _waiting: Dictionary = {}  # stop name -> Array[Node3D]
var _shelter_mat: StandardMaterial3D = null
var _body_mat: Array = []
var _skin: StandardMaterial3D = null
var _from := "Central Station"
const NAMES := ["Ama", "Kwame", "Elena", "Marcus", "Priya", "Tomas", "Akosua", "Yuki", "Sofia", "Dmitri", "Nadia", "Kofi", "Lars", "Mei", "Ingrid", "Mateo"]


func setup(colonies: Array, chatter: Node) -> void:
	_colonies = colonies
	_chatter = chatter
	_shelter_mat = _mat(Color(0.25, 0.28, 0.32))
	_skin = _mat(Color(0.75, 0.55, 0.4))
	for c in COATS:
		_body_mat.append(_mat(c))
	# Shelters and waiting passengers at every stop.
	for entry in _colonies:
		var stop := DispatchService.stop_position(entry)
		_build_shelter(stop, entry)
		_waiting[str(entry["name"])] = _spawn_waiting(stop, entry, 2)
	var gate := _gate()
	_build_shelter(gate, {"pos": Vector3.ZERO})
	_waiting["Central Station"] = _spawn_waiting(gate, {"pos": Vector3.ZERO}, 4)
	_bus = RoadBus.new()
	_bus.setup("coach", COACH_SPEED)
	add_child(_bus)
	_bus.global_position = gate
	_bus.rotation.y = PI * 0.5
	_bus.arrived.connect(_on_arrived)
	_plan_route()


func _gate() -> Vector3:
	return Layout.COACH_BAY


## The stops for this lap: the lighthouse, then every standing colony nearest-first, then home.
func _plan_route() -> void:
	_route.clear()
	var left: Array = []
	for entry in _colonies:
		if not bool(entry["fallen"]):
			left.append(entry)
	var here := _gate()
	while not left.is_empty():
		var best := 0
		var best_d := INF
		for i in left.size():
			var p: Vector3 = (left[i] as Dictionary)["pos"]
			var d := here.distance_squared_to(p)
			if d < best_d:
				best_d = d
				best = i
		var chosen: Dictionary = left[best]
		left.remove_at(best)
		var stop := DispatchService.stop_position(chosen)
		_route.append({"name": str(chosen["name"]), "pos": stop, "id": str(chosen["id"])})
		here = stop
	_route.append({"name": "Central Station", "pos": _gate(), "id": ""})
	_leg = 0


func _process(delta: float) -> void:
	_move_walkers(delta)
	if _bus == null or _bus.moving:
		return
	if _halting:
		_wait -= delta
		if _wait <= 0.0:
			_halting = false
			_depart()
	else:
		_wait -= delta
		if _wait <= 0.0:
			_depart()


func _depart() -> void:
	if _leg >= _route.size():
		_plan_route()
	if _route.size() <= 1:
		_wait = 30.0
		_plan_route()
		return
	var stop: Dictionary = _route[_leg]
	_say("Coach leaving for %s with %d passenger%s." % [str(stop["name"]), _riders, "" if _riders == 1 else "s"])
	_bus.goto(stop["pos"])


func _on_arrived() -> void:
	var stop: Dictionary = _route[_leg]
	_leg += 1
	_halting = true
	_wait = HALT_TIME
	var key := str(stop["name"])
	var arrived_from := _from
	_from = key
	# Some get off, those waiting get on.
	var off := mini(_riders, randi_range(1, 3))
	_riders -= off
	for _i in off:
		_alight(stop["pos"], key)
	if off > 0:
		_say("%s stepped off the coach at %s, from %s." % [_pick_name(), key, arrived_from])
	var boarding: Array = _waiting.get(key, [])
	var boarded := 0
	for person in boarding:
		if is_instance_valid(person):
			_walkers.append({"node": person, "goal": _bus.door_position(), "free": true, "board": true})
			boarded += 1
	_waiting[key] = []
	_riders += boarded
	if key == "Central Station":
		_say("Coach halted at Central Station. %d aboard." % _riders)
	else:
		_say("Coach has reached %s." % key)
	# Fresh people turn up at the stop for the next coach.
	var count := randi_range(1, 3)
	_waiting[key] = (_waiting.get(key, []) as Array) + _spawn_waiting(stop["pos"], _entry_for(key), count)
	if _leg >= _route.size():
		_riders = maxi(_riders, 2)


## The coach is parked at the station and the player is next to it: where it would take them.
func ride_offer(p: Vector3) -> Dictionary:
	if _bus == null or _bus.moving or _route.is_empty():
		return {}
	if Vector2(_bus.global_position.x - Layout.COACH_BAY.x, _bus.global_position.z - Layout.COACH_BAY.z).length() > 6.0:
		return {}
	if Vector2(p.x - _bus.global_position.x, p.z - _bus.global_position.z).length() > 9.0:
		return {}
	var idx := 0 if _leg >= _route.size() else _leg
	var stop: Dictionary = _route[idx]
	if str(stop["id"]) == "":
		return {}
	return {"id": str(stop["id"]), "name": str(stop["name"])}


func _entry_for(stop_name: String) -> Dictionary:
	for entry in _colonies:
		if str(entry["name"]) == stop_name:
			return entry
	return {"pos": Vector3.ZERO}


func _say(text: String) -> void:
	if _chatter != null and _chatter.has_method("convoy_call"):
		_chatter.convoy_call(text, false)


# --- People ---

func _alight(stop: Vector3, key: String) -> void:
	var person := _person()
	add_child(person)
	person.global_position = _bus.door_position()
	var shelter := stop + _toward(stop, _entry_for(key)) * -SHELTER_OFFSET
	_walkers.append({"node": person, "goal": shelter + Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0)), "free": true, "board": false})


func _spawn_waiting(stop: Vector3, entry: Dictionary, count: int) -> Array:
	var made: Array = []
	var base := stop + _toward(stop, entry) * -SHELTER_OFFSET
	for i in count:
		var person := _person()
		add_child(person)
		var spot := base + Vector3(float(i) * 1.1 - 1.0, 0.0, randf_range(-1.5, 1.5))
		spot.y = TradeSim.terrain_height(spot.x, spot.z)
		person.global_position = spot
		made.append(person)
	return made


## Unit vector from the stop toward the colony (or the lighthouse origin for the gate stop).
func _toward(stop: Vector3, entry: Dictionary) -> Vector3:
	var pos: Vector3 = entry.get("pos", Vector3.ZERO)
	var d := Vector3(pos.x - stop.x, 0.0, pos.z - stop.z)
	if d.length() < 1.0:
		return Vector3(0.0, 0.0, 1.0)
	return d.normalized()


func _pick_name() -> String:
	if not GameManager.rescued.is_empty() and randf() < 0.3:
		return str(GameManager.rescued.pick_random())
	return str(NAMES.pick_random())


func _person() -> Node3D:
	var root := Node3D.new()
	var tag := Label3D.new()
	tag.text = _pick_name()
	tag.font_size = 32
	tag.pixel_size = 0.006
	tag.outline_size = 6
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position = Vector3(0.0, 2.2, 0.0)
	tag.modulate = Color(0.9, 1.0, 1.0)
	tag.visibility_range_end = 22.0
	root.add_child(tag)
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.28
	capsule.height = 1.4
	capsule.radial_segments = 6
	capsule.rings = 2
	body.mesh = capsule
	body.material_override = _body_mat[randi() % _body_mat.size()]
	body.position = Vector3(0.0, 0.8, 0.0)
	root.add_child(body)
	var head := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.2
	ball.height = 0.4
	ball.radial_segments = 6
	ball.rings = 3
	head.mesh = ball
	head.material_override = _skin
	head.position = Vector3(0.0, 1.7, 0.0)
	root.add_child(head)
	var bag := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.3, 0.4, 0.2)
	bag.mesh = box
	bag.material_override = _shelter_mat
	bag.position = Vector3(0.0, 0.8, 0.3)
	root.add_child(bag)
	return root


func _move_walkers(delta: float) -> void:
	var keep: Array = []
	for w in _walkers:
		var person: Node3D = w["node"]
		if not is_instance_valid(person):
			continue
		var goal: Vector3 = w["goal"]
		if bool(w.get("board", false)):
			goal = _bus.door_position() if _bus != null else goal
		var flat := Vector3(goal.x - person.global_position.x, 0.0, goal.z - person.global_position.z)
		if flat.length() < 0.6:
			if bool(w.get("board", false)):
				person.queue_free()
			else:
				_waiting_add(person)
			continue
		var dir := flat.normalized()
		person.rotation.y = atan2(-dir.x, -dir.z)
		var p := person.global_position + dir * PASSENGER_SPEED * delta
		p.y = TradeSim.terrain_height(p.x, p.z)
		# A little walking bob.
		p.y += absf(sin(float(Time.get_ticks_msec()) * 0.008 + float(person.get_instance_id() % 7))) * 0.08
		person.global_position = p
		keep.append(w)
	_walkers = keep


## A passenger who got off settles into the waiting crowd of the nearest stop.
func _waiting_add(person: Node3D) -> void:
	var best_name := "Central Station"
	var best_d := person.global_position.distance_to(_gate())
	for entry in _colonies:
		var d := person.global_position.distance_to(DispatchService.stop_position(entry))
		if d < best_d:
			best_d = d
			best_name = str(entry["name"])
	var crowd: Array = _waiting.get(best_name, [])
	crowd.append(person)
	_waiting[best_name] = crowd


# --- Bus stop shelter ---

func _build_shelter(stop: Vector3, entry: Dictionary) -> void:
	var root := Node3D.new()
	add_child(root)
	var toward := _toward(stop, entry)
	var spot := stop + toward * -SHELTER_OFFSET
	spot.y = TradeSim.terrain_height(spot.x, spot.z)
	root.global_position = spot
	root.rotation.y = atan2(-toward.x, -toward.z)
	var roof := MeshInstance3D.new()
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(5.0, 0.2, 2.2)
	roof.mesh = roof_mesh
	roof.material_override = _shelter_mat
	roof.position = Vector3(0.0, 2.8, 0.0)
	root.add_child(roof)
	for x in [-2.3, 2.3]:
		var post := MeshInstance3D.new()
		var post_mesh := BoxMesh.new()
		post_mesh.size = Vector3(0.15, 2.8, 0.15)
		post.mesh = post_mesh
		post.material_override = _shelter_mat
		post.position = Vector3(x, 1.4, 0.8)
		root.add_child(post)
	var back := MeshInstance3D.new()
	var back_mesh := BoxMesh.new()
	back_mesh.size = Vector3(5.0, 1.8, 0.08)
	back.mesh = back_mesh
	var glass := _mat(Color(0.2, 0.45, 0.55))
	back.material_override = glass
	back.position = Vector3(0.0, 1.5, 0.9)
	root.add_child(back)
	var sign_mesh := MeshInstance3D.new()
	var sign_box := BoxMesh.new()
	sign_box.size = Vector3(0.8, 0.8, 0.08)
	sign_mesh.mesh = sign_box
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color(0.95, 0.7, 0.15)
	lamp.emission_enabled = true
	lamp.emission = Color(0.95, 0.7, 0.15)
	lamp.emission_energy_multiplier = 1.5
	sign_mesh.material_override = lamp
	sign_mesh.position = Vector3(2.7, 3.3, 0.8)
	root.add_child(sign_mesh)
	var bench := MeshInstance3D.new()
	var bench_mesh := BoxMesh.new()
	bench_mesh.size = Vector3(3.0, 0.15, 0.5)
	bench.mesh = bench_mesh
	bench.material_override = _shelter_mat
	bench.position = Vector3(0.0, 0.6, 0.6)
	root.add_child(bench)


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	return m
