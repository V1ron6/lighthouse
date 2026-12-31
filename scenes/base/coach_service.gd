extends Node
## Stage 83: the civilian coach. A white-and-amber coach runs a loop from the lighthouse gate to
## every standing colony's bus stop and back, so ordinary people can travel between colonies.
## It halts 20 s at each stop: waiting passengers walk to the door and board, others step off and
## walk to the shelter. Fallen colonies are skipped (the route is rebuilt every lap), and the
## tower radio calls departures and arrivals.
## Stage 117: the station has a beacon, a sign and a live departures board; the player can call the
## coach, board it as a passenger (window seat), ride the loop and get off at any stop.

const TradeSim := preload("res://scripts/trade_sim.gd")
const ColonyData := preload("res://data/colony_data.gd")
const RoadBus := preload("res://scenes/vehicles/road_bus.gd")
const DispatchService := preload("res://scenes/base/dispatch_service.gd")
const Layout := preload("res://scripts/station_layout.gd")
const Keybinds := preload("res://scripts/keybinds.gd")

signal rider_exit(colony_id: String, forced: bool)

const COACH_SPEED := 30.0
const HALT_TIME := 20.0
const FIRST_DEPARTURE := 25.0
const PASSENGER_SPEED := 2.2
const SHELTER_OFFSET := 9.0
const SEAT := Vector3(-0.85, 2.6, -1.2)  ## window seat, bus-local (the bus faces -Z)
const LOOK_SPEED := 0.003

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
var _rider: Node3D = null
var _cam: Camera3D = null
var _ride_layer: CanvasLayer = null
var _ride_label: Label = null
var _guide_layer: CanvasLayer = null
var _guide: Label = null
var _board: Label3D = null
var _here := {}  ## the stop the coach is halted at ("" id = the station), empty while moving
var _look := Vector2.ZERO
var _tick := 0.0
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
	_build_landmark()
	_build_guide()
	EventBus.base_attacked.connect(_on_base_attacked)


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
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.5
		_refresh_board()
		_refresh_guide()
	if _rider != null:
		_refresh_ride()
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
	_here = {}
	var stop: Dictionary = _route[_leg]
	_say("Coach leaving for %s with %d passenger%s." % [str(stop["name"]), _riders, "" if _riders == 1 else "s"])
	_bus.goto(stop["pos"])


func _on_arrived() -> void:
	var stop: Dictionary = _route[_leg]
	_here = stop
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


## The player is at the kiosk and the coach is away: it can be called back.
func call_offer(p: Vector3) -> bool:
	if _bus == null or _rider != null or _route.is_empty():
		return false
	if Vector2(p.x - kiosk_position().x, p.z - kiosk_position().z).length() > 5.0:
		return false
	var at_station := Vector2(_bus.global_position.x - Layout.COACH_BAY.x, _bus.global_position.z - Layout.COACH_BAY.z).length() < 6.0
	return _bus.moving or not at_station


func call_coach() -> void:
	if _bus == null:
		return
	_here = {}
	_halting = false
	_wait = 9999.0
	_leg = _route.size() - 1
	_bus.goto(_gate())
	_say("Coach recalled to Central Station.")


func kiosk_position() -> Vector3:
	return Layout.STATION + Vector3(7.0, 0.0, 0.0)


func riding() -> bool:
	return _rider != null


## Gets the player aboard at the station. The caller hides and parks the player's body.
func board(player: Node3D) -> void:
	if _rider != null or _bus == null:
		return
	_rider = player
	_riders += 1
	_look = Vector2.ZERO
	_cam = Camera3D.new()
	_cam.position = SEAT
	_cam.fov = 80.0
	_cam.far = 3000.0
	_bus.add_child(_cam)
	_cam.make_current()
	_ride_layer = CanvasLayer.new()
	_ride_layer.layer = 40
	add_child(_ride_layer)
	_ride_label = Label.new()
	_ride_label.position = Vector2(40.0, 40.0)
	_ride_label.add_theme_font_size_override("font_size", 22)
	_ride_label.add_theme_constant_override("outline_size", 8)
	_ride_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_ride_layer.add_child(_ride_label)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_wait = minf(_wait, 3.0)
	_say("Passenger boarded the coach at Central Station.")
	_refresh_ride()


func _unhandled_input(event: InputEvent) -> void:
	if _rider == null:
		return
	var motion := event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look.x = clampf(_look.x - motion.relative.x * LOOK_SPEED, -2.2, 2.2)
		_look.y = clampf(_look.y - motion.relative.y * LOOK_SPEED, -0.9, 0.9)
		_cam.rotation = Vector3(_look.y, _look.x, 0.0)
		return
	if Keybinds.hit(event, "use"):
		_try_exit()


func _try_exit() -> void:
	if _bus.moving or _here.is_empty():
		_ride_label.text = "The coach is moving. Wait for the next stop.\n" + _ride_text()
		return
	_leave(str(_here["id"]), false)


func _leave(colony_id: String, forced: bool) -> void:
	if _rider == null:
		return
	_rider = null
	_riders = maxi(0, _riders - 1)
	if _cam != null:
		_cam.queue_free()
		_cam = null
	if _ride_layer != null:
		_ride_layer.queue_free()
		_ride_layer = null
	rider_exit.emit(colony_id, forced)


func _on_base_attacked(_strength: int) -> void:
	if _rider != null:
		_say("Passenger recalled to the lighthouse: the base is under attack.")
		_leave("", true)


func _ride_text() -> String:
	var lines := PackedStringArray()
	if _bus.moving and not _route.is_empty() and _leg < _route.size():
		var next: Dictionary = _route[_leg]
		var d := Vector2(_bus.global_position.x - (next["pos"] as Vector3).x, _bus.global_position.z - (next["pos"] as Vector3).z).length()
		lines.append("ON THE COACH   next stop: %s   %d m" % [str(next["name"]), int(d)])
		var rest := PackedStringArray()
		for i in range(_leg + 1, _route.size()):
			rest.append(str((_route[i] as Dictionary)["name"]))
		if not rest.is_empty():
			lines.append("then: " + ", ".join(rest))
	elif not _here.is_empty():
		var id := str(_here["id"])
		if id == "":
			lines.append("CENTRAL STATION   [%s] get off" % Keybinds.label("use"))
		else:
			lines.append("%s   [%s] get off and visit the colony   (coach leaves in %d s)" % [str(_here["name"]), Keybinds.label("use"), maxi(0, int(_wait))])
	return "\n".join(lines)


func _refresh_ride() -> void:
	if _ride_label != null:
		_ride_label.text = _ride_text()


# --- Station landmark: sign, beacon, departures board, pointer ---

func _build_landmark() -> void:
	var root := Node3D.new()
	add_child(root)
	var st := Layout.STATION
	var ground := TradeSim.terrain_height(st.x, st.z)
	root.global_position = Vector3(st.x, ground, st.z)
	# A tall cyan column of light that can be seen across the whole compound.
	var beam := MeshInstance3D.new()
	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 0.35
	beam_mesh.bottom_radius = 0.6
	beam_mesh.height = 90.0
	beam_mesh.radial_segments = 8
	beam_mesh.rings = 1
	beam.mesh = beam_mesh
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(0.3, 0.88, 1.0, 0.3)
	beam_mat.emission_enabled = true
	beam_mat.emission = Color(0.3, 0.88, 1.0)
	beam_mat.emission_energy_multiplier = 1.8
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = beam_mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = Vector3(0.0, 45.0, -6.0)
	root.add_child(beam)
	var light := OmniLight3D.new()
	light.light_color = Color(0.3, 0.88, 1.0)
	light.light_energy = 1.4
	light.omni_range = 24.0
	light.position = Vector3(0.0, 5.0, -3.0)
	root.add_child(light)
	# A big lit sign on two posts behind the shelter.
	var post_mat := _mat(Color(0.2, 0.22, 0.26))
	for x in [-5.0, 5.0]:
		var post := MeshInstance3D.new()
		var post_mesh := BoxMesh.new()
		post_mesh.size = Vector3(0.3, 8.0, 0.3)
		post.mesh = post_mesh
		post.material_override = post_mat
		post.position = Vector3(x, 4.0, -6.5)
		root.add_child(post)
	var panel := MeshInstance3D.new()
	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(11.0, 2.6, 0.3)
	panel.mesh = panel_mesh
	var panel_mat := _mat(Color(0.04, 0.12, 0.18))
	panel_mat.emission_enabled = true
	panel_mat.emission = Color(0.05, 0.3, 0.4)
	panel_mat.emission_energy_multiplier = 0.8
	panel.material_override = panel_mat
	panel.position = Vector3(0.0, 7.4, -6.5)
	root.add_child(panel)
	for side in [-1.0, 1.0]:
		var title := Label3D.new()
		title.text = "BUS STATION"
		title.font_size = 150
		title.pixel_size = 0.012
		title.outline_size = 10
		title.modulate = Color(0.5, 1.0, 1.0)
		title.position = Vector3(0.0, 7.5, -6.5 + side * 0.2)
		title.rotation.y = 0.0 if side > 0.0 else PI
		root.add_child(title)
	# Departures board on a stand next to the kiosk, and the call button.
	var stand := MeshInstance3D.new()
	var stand_mesh := BoxMesh.new()
	stand_mesh.size = Vector3(4.2, 2.6, 0.2)
	stand.mesh = stand_mesh
	stand.material_override = _mat(Color(0.05, 0.08, 0.12))
	stand.position = Vector3(7.0, 2.2, 0.0)
	root.add_child(stand)
	var leg := MeshInstance3D.new()
	var leg_mesh := BoxMesh.new()
	leg_mesh.size = Vector3(0.25, 1.0, 0.25)
	leg.mesh = leg_mesh
	leg.material_override = post_mat
	leg.position = Vector3(7.0, 0.5, 0.0)
	root.add_child(leg)
	_board = Label3D.new()
	_board.font_size = 40
	_board.pixel_size = 0.0085
	_board.outline_size = 6
	_board.modulate = Color(0.7, 1.0, 1.0)
	_board.position = Vector3(7.0, 2.2, 0.13)
	root.add_child(_board)
	# Painted bay on the road where the coach halts.
	var bay := Label3D.new()
	bay.text = "BUS"
	bay.font_size = 200
	bay.pixel_size = 0.02
	bay.modulate = Color(0.95, 0.75, 0.2)
	bay.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	bay.global_position = Vector3(Layout.COACH_BAY.x + 2.5, TradeSim.terrain_height(Layout.COACH_BAY.x, Layout.COACH_BAY.z) + 0.35, Layout.COACH_BAY.z)
	add_child(bay)
	_refresh_board()


func _refresh_board() -> void:
	if _bus != null:
		_bus.set_passengers(_riders)
		if _bus.moving and _leg < _route.size():
			_bus.set_display("NEXT: %s" % str((_route[_leg] as Dictionary)["name"]).to_upper())
		elif not _here.is_empty():
			_bus.set_display("%s" % str(_here["name"]).to_upper())
	if _board == null:
		return
	var lines := PackedStringArray(["DEPARTURES"])
	if _bus != null and not _route.is_empty():
		var idx := 0 if _leg >= _route.size() else _leg
		var next: Dictionary = _route[idx]
		var at_station := Vector2(_bus.global_position.x - Layout.COACH_BAY.x, _bus.global_position.z - Layout.COACH_BAY.z).length() < 6.0
		if at_station and not _bus.moving:
			lines.append("Coach at the platform")
			lines.append("Next stop: %s" % str(next["name"]))
			lines.append("Leaves in %d s" % maxi(0, int(_wait)))
			lines.append("[%s] board" % Keybinds.label("use"))
		else:
			lines.append("Coach is out on its route")
			lines.append("Heading to: %s" % str(next["name"]))
			lines.append("[%s] here: call the coach" % Keybinds.label("use"))
	_board.text = "\n".join(lines)


## A small pointer for the player: where the bus station is, while they are outside.
func _build_guide() -> void:
	_guide_layer = CanvasLayer.new()
	_guide_layer.layer = 5
	add_child(_guide_layer)
	_guide = Label.new()
	_guide.anchor_left = 1.0
	_guide.anchor_right = 1.0
	_guide.offset_left = -300.0
	_guide.offset_right = -20.0
	_guide.offset_top = 150.0
	_guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_guide.add_theme_font_size_override("font_size", 16)
	_guide.add_theme_constant_override("outline_size", 6)
	_guide.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_guide.add_theme_color_override("font_color", Color(0.5, 1.0, 1.0, 0.85))
	_guide_layer.add_child(_guide)


func _refresh_guide() -> void:
	if _guide == null:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or not player.visible or _rider != null:
		_guide.text = ""
		return
	var to := Layout.STATION - player.global_position
	var dist := Vector2(to.x, to.z).length()
	if dist < 14.0:
		_guide.text = ""
		return
	# Compass direction (north is -Z).
	var names := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	var bearing := fposmod(rad_to_deg(atan2(to.x, -to.z)), 360.0)
	var dir_name: String = names[int(roundf(bearing / 45.0)) % 8]
	_guide.text = "Bus station  %d m  %s" % [int(dist), dir_name]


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
