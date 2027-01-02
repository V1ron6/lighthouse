extends Node
## Stage 120: expeditions and caves. Twelve hidden sites are scattered over the island (six caves,
## three ore veins, three ruins, fixed for every game by a seed). Every game day a party of two
## soldiers and a scientist drives out from the lighthouse to the nearest site nobody has found,
## digs in for a few seconds and reports what they found (radio, points, qubits). You can find a
## site yourself by walking within 150 m of it. Found sites get a marker beam:
##  - Ore veins pay 25 qubits every game day.
##  - Ruins pay points and a scrap of history.
##  - Caves can be entered (E at the mouth): a tunnel and a crystal chamber built out of sight above
##    the map, with hive guards and a chest (once per cave).
## Found and looted sites are saved in GameManager.expedition.

const AlienNest := preload("res://scenes/base/alien_nest.gd")
const CoastRing := preload("res://scripts/coast_ring.gd")
const WaterKit := preload("res://scripts/water_kit.gd")
const ReliefKit := preload("res://scripts/relief_kit.gd")

const SITE_COUNT := 12
const PARTY_SPEED := 28.0
const DISCOVER_RANGE := 150.0
const ENTER_RANGE := 7.0
const ORE_INCOME := 25
const CAVE_BASE := Vector3(0.0, 3000.0, 0.0)

const NAMES := {
	"cave": ["Dr. Kwame Boateng, speleologist", "Dr. Ingrid Solberg, speleologist", "Dr. Mateo Vargas, speleologist"],
	"ore": ["Dr. Lars Eriksen, geologist", "Dr. Abena Osei, geologist", "Dr. Haruto Mori, geologist"],
	"ruin": ["Dr. Akosua Mensah, anthropologist", "Dr. Priya Nair, archaeologist", "Dr. Yaw Darko, anthropologist"],
}
const SOLDIERS := ["Sgt. Mateo Ruiz", "Cpl. Efua Quaye", "Pte. Jonas Weber", "Cpl. Kofi Adjei", "Sgt. Lena Petrova", "Pte. Nii Armah"]

## Set before adding to the tree.
var colonies: Array = []
var enemy_parent: Node
var chatter: Node

var _sites: Array = []
var _views := {}
var _party := {}
var _day := -1
var _first := 45.0
var _scan := 1.0
var _inside := -1
var _return := Vector3.ZERO
var _interior: Node3D
var _guards: Array = []
var _chest: Node3D


func _ready() -> void:
	_make_sites()
	_day = GameManager.day_count
	for site in _sites:
		if _has(_found(), int(site["id"])):
			_show(site)


# --- Saved state ---

func _data() -> Dictionary:
	var d: Dictionary = GameManager.expedition
	if d.is_empty():
		d["found"] = []
		d["looted"] = []
	return d


func _found() -> Array:
	return _data()["found"]


func _looted() -> Array:
	return _data()["looted"]


func _has(list: Array, id: int) -> bool:
	for v in list:
		if int(v) == id:
			return true
	return false


# --- Sites ---

func _make_sites() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2027
	var kinds := ["cave", "cave", "cave", "cave", "cave", "cave", "ore", "ore", "ore", "ruin", "ruin", "ruin"]
	var guard := 0
	while _sites.size() < SITE_COUNT and guard < 4000:
		guard += 1
		var angle := rng.randf_range(0.0, 360.0)
		var dist := rng.randf_range(2500.0, 15000.0)
		if not _ok(angle, dist):
			continue
		var a := deg_to_rad(angle)
		var pos := Vector3(cos(a), 0.0, sin(a)) * dist
		var fine := true
		for other in _sites:
			var op: Vector3 = other["pos"]
			if Vector2(pos.x - op.x, pos.z - op.z).length() < 2500.0:
				fine = false
		if not fine:
			continue
		var id := _sites.size()
		_sites.append({"id": id, "kind": kinds[id], "pos": pos, "angle": angle, "dist": dist})


func _ok(angle: float, dist: float) -> bool:
	var pos := Vector3(cos(deg_to_rad(angle)), 0.0, sin(deg_to_rad(angle))) * dist
	if CoastRing.is_sea(pos.x, pos.z, 1500.0) or _wet(pos.x, pos.z, 60.0) or ReliefKit.blocked(pos.x, pos.z, 200.0):
		return false
	if Vector2(pos.x - AlienNest.POS.x, pos.z - AlienNest.POS.z).length() < 3000.0:
		return false
	for entry in colonies:
		var cp: Vector3 = entry["pos"]
		if Vector2(pos.x - cp.x, pos.z - cp.z).length() < 1200.0:
			return false
	return true


## Water a jeep cannot cross: the sea, the bay, a lake or a river (checked in a small ring).
func _wet(x: float, z: float, pad: float = 0.0) -> bool:
	if CoastRing.is_sea(x, z, 100.0) or WaterKit.in_water(x, z):
		return true
	if pad > 0.0:
		for k in 6:
			var a := TAU * float(k) / 6.0
			if WaterKit.in_water(x + cos(a) * pad, z + sin(a) * pad):
				return true
	return false


func _site(id: int) -> Dictionary:
	for s in _sites:
		if int(s["id"]) == id:
			return s
	return {}


# --- Main loop ---

func _process(delta: float) -> void:
	if _inside >= 0:
		return
	_first -= delta
	var today := GameManager.day_count
	if _party.is_empty() and (today != _day or (_first <= 0.0 and _first > -1.0)):
		if today != _day:
			_pay_ore()
		_day = today
		_dispatch()
	if _first <= 0.0:
		_first = -5.0
	_move_party(delta)
	_scan -= delta
	if _scan <= 0.0:
		_scan = 1.0
		_scan_player()


func _pay_ore() -> void:
	var veins := 0
	for s in _sites:
		if str(s["kind"]) == "ore" and _has(_found(), int(s["id"])):
			veins += 1
	if veins > 0:
		GameManager.add_qubits(ORE_INCOME * veins)
		_say("Mining report: %d vein%s paid %d qubits today." % [veins, "" if veins == 1 else "s", ORE_INCOME * veins])


func _dispatch() -> void:
	var best := {}
	var best_d := INF
	for s in _sites:
		if _has(_found(), int(s["id"])):
			continue
		var d := float(s["dist"])
		if d < best_d:
			best_d = d
			best = s
	if best.is_empty():
		return
	var kind := str(best["kind"])
	var scientist: String = (NAMES[kind] as Array).pick_random()
	var soldier_a: String = SOLDIERS.pick_random()
	var soldier_b: String = SOLDIERS.pick_random()
	var jeep := _build_jeep()
	enemy_parent.add_child(jeep)
	jeep.global_position = Vector3(30.0, 1.0, -20.0)
	_party = {"node": jeep, "site": int(best["id"]), "state": "out", "timer": 0.0, "who": scientist}
	var text := "Expedition away: %s, %s and %s left the lighthouse heading %s, about %.1f km out." % [scientist, soldier_a, soldier_b, _compass(float(best["angle"])), best_d / 1000.0]
	_say(text)


func _move_party(delta: float) -> void:
	if _party.is_empty():
		return
	var jeep: Node3D = _party["node"]
	if not is_instance_valid(jeep):
		_party = {}
		return
	var site := _site(int(_party["site"]))
	var target: Vector3 = site["pos"]
	if str(_party["state"]) == "out":
		var to := Vector3(target.x - jeep.global_position.x, 0.0, target.z - jeep.global_position.z)
		if to.length() < 12.0:
			_party["state"] = "dig"
			_party["timer"] = 20.0
			return
		# A jeep that cannot find a dry way after ten minutes is taken to the site by its crew on foot.
		_party["age"] = float(_party.get("age", 0.0)) + delta
		if float(_party["age"]) > 600.0:
			jeep.global_position = Vector3(target.x, _ground(target) + 0.6, target.z)
			return
		var heading := _steer(jeep.global_position, to.normalized())
		var step := minf(PARTY_SPEED * delta, to.length())
		var p := jeep.global_position + heading * step
		p.y = _ground(p) + 0.6
		jeep.look_at_from_position(p, p + heading, Vector3.UP)
	else:
		_party["timer"] = float(_party["timer"]) - delta
		if float(_party["timer"]) <= 0.0:
			_discover(site, str(_party["who"]), false)
			jeep.queue_free()
			_party = {}


## Stage 120b: the jeep keeps its heading unless water is 30 m ahead, then swings away in steps
## of 30 degrees (always to the same side, so it does not dither) until the way is dry.
func _steer(from: Vector3, want: Vector3) -> Vector3:
	var side := float(_party.get("side", 0.0))
	if side == 0.0:
		side = 1.0 if randf() < 0.5 else -1.0
		_party["side"] = side
	for k in 7:
		var dir := want.rotated(Vector3.UP, side * deg_to_rad(30.0) * float(k))
		var ahead := from + dir * 30.0
		if not _wet(ahead.x, ahead.z):
			return dir
	return want.rotated(Vector3.UP, side * PI)


func _ground(p: Vector3) -> float:
	var world := get_viewport().get_world_3d()
	if world == null:
		return 0.0
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	var query := PhysicsRayQueryParameters3D.create(Vector3(p.x, 400.0, p.z), Vector3(p.x, -50.0, p.z))
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return 0.0
	var pos: Vector3 = hit["position"]
	return pos.y


func _scan_player() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	for s in _sites:
		if _has(_found(), int(s["id"])):
			continue
		var sp: Vector3 = s["pos"]
		if Vector2(eye.x - sp.x, eye.z - sp.z).length() < DISCOVER_RANGE:
			_discover(s, "You", true)


func _discover(site: Dictionary, who: String, by_player: bool) -> void:
	var id := int(site["id"])
	if _has(_found(), id):
		return
	_found().append(id)
	var kind := str(site["kind"])
	var where := "%.1f km %s of the lighthouse" % [float(site["dist"]) / 1000.0, _compass(float(site["angle"]))]
	var title := ""
	var text := ""
	var points := 60
	var qubits := 0
	match kind:
		"cave":
			title = "Cave found"
			text = "%s found a cave mouth %s. The air coming out is warm and there are lights deep inside. Walk up to it and enter at your own risk." % [who, where]
			points = 80
		"ore":
			title = "Ore vein found"
			text = "%s found a rich ore vein %s. A mining crew will work it: it pays %d qubits every day." % [who, where, ORE_INCOME]
			qubits = 100
		_:
			title = "Ruins found"
			text = "%s found the ruins of a settlement %s, older than the colonies and older than the war. Whoever lived here left in a hurry." % [who, where]
			points = 120
	if by_player:
		points += 40
	GameManager.add_points(points)
	if qubits > 0:
		GameManager.add_qubits(qubits)
	GameManager.add_radio_entry(title, text)
	_say(text)
	_show(site)


func _compass(angle_deg: float) -> String:
	var heading := fposmod(angle_deg + 90.0, 360.0)
	var names := ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]
	return names[int(roundf(heading / 45.0)) % 8]


func _say(text: String) -> void:
	if chatter != null and chatter.has_method("ecology_call"):
		chatter.call("ecology_call", text)


# --- Site scenery ---

func _mat(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


func _mesh(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _show(site: Dictionary) -> void:
	var id := int(site["id"])
	if _views.has(id):
		return
	var root := Node3D.new()
	var p: Vector3 = site["pos"]
	root.position = Vector3(p.x, _ground(p), p.z)
	add_child(root)
	_views[id] = root
	var rng := RandomNumberGenerator.new()
	rng.seed = 500 + id
	var stone := _mat(Color(0.34, 0.33, 0.36))
	var beam_color := Color(0.4, 0.9, 1.0)
	match str(site["kind"]):
		"cave":
			for i in 5:
				var ball := SphereMesh.new()
				ball.radius = rng.randf_range(5.0, 9.0)
				ball.height = ball.radius * 1.5
				ball.radial_segments = 7
				ball.rings = 4
				var a := TAU * float(i) / 5.0
				_mesh(root, ball, stone, Vector3(cos(a) * 7.0, 1.5, sin(a) * 7.0 + 4.0))
			var hole := BoxMesh.new()
			hole.size = Vector3(4.5, 3.6, 1.0)
			_mesh(root, hole, _mat(Color(0.02, 0.02, 0.03)), Vector3(0.0, 1.8, 0.2))
		"ore":
			beam_color = Color(1.0, 0.65, 0.2)
			for i in 9:
				var cone := CylinderMesh.new()
				cone.top_radius = 0.0
				cone.bottom_radius = rng.randf_range(0.5, 1.1)
				cone.height = rng.randf_range(2.0, 5.0)
				cone.radial_segments = 5
				var a2 := rng.randf() * TAU
				var r2 := rng.randf_range(0.5, 5.0)
				_mesh(root, cone, _mat(Color(1.0, 0.6, 0.2), 1.6), Vector3(cos(a2) * r2, cone.height * 0.5, sin(a2) * r2), Vector3(rng.randf_range(-0.3, 0.3), 0.0, rng.randf_range(-0.3, 0.3)))
		_:
			beam_color = Color(0.95, 0.9, 0.7)
			for i in 6:
				var pillar := CylinderMesh.new()
				pillar.top_radius = 0.7
				pillar.bottom_radius = 0.8
				pillar.height = rng.randf_range(2.0, 6.0)
				pillar.radial_segments = 8
				var a3 := TAU * float(i) / 6.0
				_mesh(root, pillar, _mat(Color(0.72, 0.68, 0.58)), Vector3(cos(a3) * 6.0, pillar.height * 0.5, sin(a3) * 6.0), Vector3(rng.randf_range(-0.12, 0.12), 0.0, rng.randf_range(-0.12, 0.12)))
			var slab := BoxMesh.new()
			slab.size = Vector3(5.0, 0.5, 3.0)
			_mesh(root, slab, _mat(Color(0.6, 0.57, 0.5)), Vector3(0.0, 0.25, 0.0), Vector3(0.0, 0.5, 0.05))
	var beam := CylinderMesh.new()
	beam.top_radius = 0.4
	beam.bottom_radius = 0.7
	beam.height = 90.0
	beam.radial_segments = 6
	var bm := _mat(beam_color, 2.0)
	var bi := _mesh(root, beam, bm, Vector3(0.0, 45.0, 0.0))
	bi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_jeep() -> Node3D:
	var root := Node3D.new()
	var body := BoxMesh.new()
	body.size = Vector3(2.0, 0.8, 4.2)
	_mesh(root, body, _mat(Color(0.35, 0.4, 0.3)), Vector3(0.0, 0.7, 0.0))
	var cab := BoxMesh.new()
	cab.size = Vector3(1.8, 0.8, 1.6)
	_mesh(root, cab, _mat(Color(0.3, 0.34, 0.26)), Vector3(0.0, 1.4, 0.3))
	var glass := BoxMesh.new()
	glass.size = Vector3(1.6, 0.4, 0.05)
	_mesh(root, glass, _mat(Color(0.2, 0.3, 0.4)), Vector3(0.0, 1.5, -0.52))
	var wheel := CylinderMesh.new()
	wheel.top_radius = 0.45
	wheel.bottom_radius = 0.45
	wheel.height = 0.4
	wheel.radial_segments = 10
	var dark := _mat(Color(0.08, 0.08, 0.09))
	for sx in [-1.0, 1.0]:
		for sz in [-1.4, 1.4]:
			_mesh(root, wheel, dark, Vector3(sx * 1.05, 0.45, sz), Vector3(0.0, 0.0, PI * 0.5))
	var mast := CylinderMesh.new()
	mast.top_radius = 0.03
	mast.bottom_radius = 0.05
	mast.height = 2.5
	mast.radial_segments = 4
	_mesh(root, mast, dark, Vector3(0.8, 2.2, 1.6))
	var beacon := SphereMesh.new()
	beacon.radius = 0.2
	beacon.height = 0.4
	beacon.radial_segments = 6
	beacon.rings = 3
	_mesh(root, beacon, _mat(Color(1.0, 0.7, 0.2), 3.0), Vector3(0.0, 1.95, 0.3))
	return root


# --- Cave interior ---

## What the prompt should say at this spot, or "" when there is nothing to do here.
func prompt(p: Vector3) -> String:
	if _inside >= 0:
		var base := _origin(_inside)
		if Vector2(p.x - base.x, p.z - base.z).length() < 5.0:
			return "Leave the cave"
		if _chest != null and is_instance_valid(_chest) and p.distance_to(_chest.global_position) < 3.5 and not _has(_looted(), _inside):
			return "Open the chest"
		return ""
	for s in _sites:
		if str(s["kind"]) == "cave" and _has(_found(), int(s["id"])):
			var sp: Vector3 = s["pos"]
			if Vector2(p.x - sp.x, p.z - sp.z).length() < ENTER_RANGE:
				return "Enter the cave"
	return ""


## Does the action for prompt(); true if something happened.
func act(player: Node3D) -> bool:
	var text := prompt(player.global_position)
	if text == "":
		return false
	if text == "Enter the cave":
		for s in _sites:
			var sp: Vector3 = s["pos"]
			if str(s["kind"]) == "cave" and _has(_found(), int(s["id"])) and Vector2(player.global_position.x - sp.x, player.global_position.z - sp.z).length() < ENTER_RANGE:
				_enter(player, s)
				return true
	elif text == "Leave the cave":
		_leave(player)
		return true
	else:
		_open_chest()
		return true
	return false


func inside() -> bool:
	return _inside >= 0


func _origin(id: int) -> Vector3:
	return CAVE_BASE + Vector3(float(id) * 400.0, 0.0, 0.0)


func _teleport(player: Node3D, pos: Vector3) -> void:
	player.global_position = pos
	if player is CharacterBody3D:
		(player as CharacterBody3D).velocity = Vector3.ZERO


func _enter(player: Node3D, site: Dictionary) -> void:
	_inside = int(site["id"])
	var sp: Vector3 = site["pos"]
	_return = Vector3(sp.x, _ground(sp) + 1.2, sp.z + 8.0)
	_build_interior(_inside)
	_teleport(player, _origin(_inside) + Vector3(0.0, 1.3, -3.0))
	_say("You go into the cave. It is colder than it looks and something is moving at the far end.")


func _leave(player: Node3D) -> void:
	_teleport(player, _return)
	_clear_interior()
	_inside = -1


func _clear_interior() -> void:
	for g in _guards:
		if is_instance_valid(g):
			(g as Node).queue_free()
	_guards.clear()
	if _interior != null and is_instance_valid(_interior):
		_interior.queue_free()
	_interior = null
	_chest = null


func _open_chest() -> void:
	if _has(_looted(), _inside):
		return
	_looted().append(_inside)
	var gold := randi_range(150, 400)
	GameManager.add_qubits(gold)
	GameManager.add_points(100)
	GameManager.add_radio_entry("Cave cache", "You opened a sealed chest deep in a cave: %d qubits of old-world coin and salvage." % gold)
	_say("You found %d qubits in the chest." % gold)


func _slab(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	body.add_child(mi)
	parent.add_child(body)


func _build_interior(id: int) -> void:
	_clear_interior()
	var root := Node3D.new()
	root.position = _origin(id)
	add_child(root)
	_interior = root
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + id
	var rock := _mat(Color(0.2, 0.19, 0.23))
	var floor_mat := _mat(Color(0.14, 0.14, 0.17))
	# Tunnel: x -3..3, z 0..-40, 5 m high.
	_slab(root, Vector3(6.0, 0.5, 40.0), Vector3(0.0, -0.25, -20.0), floor_mat)
	_slab(root, Vector3(6.0, 0.5, 40.0), Vector3(0.0, 5.25, -20.0), rock)
	_slab(root, Vector3(0.5, 5.0, 40.0), Vector3(-3.25, 2.5, -20.0), rock)
	_slab(root, Vector3(0.5, 5.0, 40.0), Vector3(3.25, 2.5, -20.0), rock)
	_slab(root, Vector3(6.0, 5.0, 0.5), Vector3(0.0, 2.5, 0.25), rock)
	# Chamber: x -14..14, z -40..-70, 9 m high.
	_slab(root, Vector3(28.0, 0.5, 30.0), Vector3(0.0, -0.25, -55.0), floor_mat)
	_slab(root, Vector3(28.0, 0.5, 30.0), Vector3(0.0, 9.25, -55.0), rock)
	_slab(root, Vector3(0.5, 9.0, 30.0), Vector3(-14.25, 4.5, -55.0), rock)
	_slab(root, Vector3(0.5, 9.0, 30.0), Vector3(14.25, 4.5, -55.0), rock)
	_slab(root, Vector3(28.0, 9.0, 0.5), Vector3(0.0, 4.5, -70.25), rock)
	_slab(root, Vector3(11.0, 9.0, 0.5), Vector3(-8.5, 4.5, -40.25), rock)
	_slab(root, Vector3(11.0, 9.0, 0.5), Vector3(8.5, 4.5, -40.25), rock)
	_slab(root, Vector3(6.0, 4.0, 0.5), Vector3(0.0, 7.0, -40.25), rock)
	# Pillars and crystals.
	for i in 5:
		var pillar := CylinderMesh.new()
		pillar.top_radius = 1.0
		pillar.bottom_radius = 1.4
		pillar.height = 9.0
		pillar.radial_segments = 7
		_mesh(root, pillar, rock, Vector3(rng.randf_range(-11.0, 11.0), 4.5, rng.randf_range(-64.0, -46.0)))
	var glows := [Color(0.3, 0.9, 1.0), Color(0.6, 0.4, 1.0), Color(0.3, 1.0, 0.6)]
	for i in 22:
		var crystal := BoxMesh.new()
		crystal.size = Vector3(0.4, rng.randf_range(0.8, 2.6), 0.4)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var pos := Vector3(side * rng.randf_range(11.0, 13.8), crystal.size.y * 0.5, rng.randf_range(-68.0, -42.0))
		_mesh(root, crystal, _mat(glows[i % 3], 2.2), pos, Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4)))
	# The chest.
	var chest := Node3D.new()
	chest.position = Vector3(0.0, 0.0, -66.0)
	root.add_child(chest)
	var crate := BoxMesh.new()
	crate.size = Vector3(1.6, 0.9, 1.0)
	_mesh(chest, crate, _mat(Color(0.35, 0.25, 0.15)), Vector3(0.0, 0.45, 0.0))
	var lid := BoxMesh.new()
	lid.size = Vector3(1.7, 0.2, 1.1)
	_mesh(chest, lid, _mat(Color(1.0, 0.8, 0.3), 1.5 if not _has(_looted(), id) else 0.0), Vector3(0.0, 1.0, 0.0))
	_chest = chest
	# Exit marker.
	var ring := CylinderMesh.new()
	ring.top_radius = 1.6
	ring.bottom_radius = 1.6
	ring.height = 0.06
	ring.radial_segments = 16
	_mesh(root, ring, _mat(Color(0.3, 0.9, 1.0), 2.0), Vector3(0.0, 0.05, -1.2))
	# Light.
	var l1 := OmniLight3D.new()
	l1.position = Vector3(0.0, 3.5, -18.0)
	l1.omni_range = 26.0
	l1.light_energy = 1.4
	l1.light_color = Color(0.6, 0.85, 1.0)
	root.add_child(l1)
	var l2 := OmniLight3D.new()
	l2.position = Vector3(0.0, 7.0, -55.0)
	l2.omni_range = 36.0
	l2.light_energy = 2.0
	l2.light_color = Color(0.7, 0.6, 1.0)
	root.add_child(l2)
	# Hive guards in the chamber.
	for i in 3:
		var guard: CharacterBody3D = (load("res://scenes/enemies/soldier.gd") as GDScript).new()
		guard.set("hunt_only", true)
		guard.add_to_group("hive_guard")
		enemy_parent.add_child(guard)
		guard.global_position = _origin(id) + Vector3(-6.0 + 6.0 * float(i), 0.6, -54.0)
		_guards.append(guard)
