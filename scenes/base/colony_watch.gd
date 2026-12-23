extends Node
## Colony and convoy visibility (Stage 76).
##  - Every colony shows a tall light column you can steer by from far away: cyan when standing,
##    flashing red while it is under raid, a dark smoking column when it has fallen.
##  - At night, convoys that are too far to draw show as a small travelling lamp.
##  - The tower radio calls convoy departures, arrivals and halts.

const TradeSim := preload("res://scripts/trade_sim.gd")
const ColonyData := preload("res://data/colony_data.gd")

const BEAM_HEIGHT := 520.0

var _colonies: Array = []
var _trucks: Array = []
var _world: Node = null
var _chatter: Node = null
var _beams: Array = []  # {"entry", "beam", "smoke", "mat", "smoke_mat"}
var _lamps: Array = []  # MeshInstance3D per truck
var _status: Dictionary = {}
var _t := 0.0
var _tick := 0.0
var _radio := 2.0


func setup(colonies: Array, trucks: Array, world: Node, chatter: Node) -> void:
	_colonies = colonies
	_trucks = trucks
	_world = world
	_chatter = chatter
	for entry in _colonies:
		_make_beam(entry)
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp_mat.albedo_color = Color(1.0, 0.75, 0.25)
	for _truck in _trucks:
		var lamp := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 6.0
		sphere.height = 12.0
		sphere.radial_segments = 6
		sphere.rings = 3
		lamp.mesh = sphere
		lamp.material_override = lamp_mat
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.visible = false
		add_child(lamp)
		_lamps.append(lamp)


func _glow_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _column(radius_top: float, radius_bottom: float, height: float, base: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius_top
	mesh.bottom_radius = radius_bottom
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 1
	var column := MeshInstance3D.new()
	column.mesh = mesh
	column.material_override = mat
	column.position = base + Vector3(0.0, height * 0.5, 0.0)
	column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(column)
	return column


func _make_beam(entry: Dictionary) -> void:
	var pos: Vector3 = entry["pos"]
	var base := pos + Vector3(0.0, ColonyData.platform_top(str(entry["id"])), 0.0)
	var mat := _glow_mat()
	var smoke_mat := StandardMaterial3D.new()
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	smoke_mat.albedo_color = Color(0.08, 0.07, 0.07, 0.5)
	var beam := _column(2.0, 4.0, BEAM_HEIGHT, base, mat)
	var smoke := _column(40.0, 16.0, 420.0, base, smoke_mat)
	_beams.append({"entry": entry, "beam": beam, "smoke": smoke, "mat": mat, "smoke_mat": smoke_mat})


func _darkness() -> float:
	if _world != null and _world.has_method("night_amount"):
		return float(_world.call("night_amount"))
	return 0.0


func _process(delta: float) -> void:
	_t += delta
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.15
		_update_beams()
	_radio -= delta
	if _radio <= 0.0:
		_radio = 2.0
		_update_lamps()
		_watch_convoys()


func _update_beams() -> void:
	var night := _darkness()
	var raided := str(GameManager.raid.get("id", ""))
	for b in _beams:
		var entry: Dictionary = b["entry"]
		var mat := b["mat"] as StandardMaterial3D
		var smoke := b["smoke"] as MeshInstance3D
		var fallen := bool(entry["fallen"])
		smoke.visible = fallen
		var strength := 0.55 + 0.8 * night
		if fallen:
			var flicker := 0.5 + 0.5 * sin(_t * 2.1 + float(str(entry["id"]).hash() % 7))
			mat.albedo_color = Color(1.0, 0.2, 0.1, 0.16 * strength * (0.4 + flicker))
		elif str(entry["id"]) == raided:
			var flash := 0.5 + 0.5 * sin(_t * 8.0)
			mat.albedo_color = Color(1.0, 0.25 + 0.4 * flash, 0.1, 0.4 * strength)
		else:
			mat.albedo_color = Color(0.3, 0.88, 1.0, 0.2 * strength)


## Far trucks are hidden by the traffic code; at night they show as a small lamp instead.
func _update_lamps() -> void:
	var night := _darkness()
	for i in _lamps.size():
		var lamp := _lamps[i] as MeshInstance3D
		var truck := _trucks[i] as Node3D
		if not is_instance_valid(truck):
			lamp.visible = false
			continue
		lamp.visible = night > 0.35 and not truck.visible
		if lamp.visible:
			lamp.position = truck.position + Vector3(0.0, 6.0, 0.0)


func _watch_convoys() -> void:
	if _chatter == null or not _chatter.has_method("convoy_call"):
		return
	var t := TradeSim.clock()
	var fallen := GameManager.fallen_colonies
	for i in TradeSim.CONVOYS.size():
		var s := TradeSim.state(i, t, fallen)
		var convoy := str(s["name"])
		var status := str(s["status"])
		var before := str(_status.get(convoy, ""))
		_status[convoy] = status
		if before == "" or before == status:
			continue
		var c: Dictionary = TradeSim.CONVOYS[i]
		var ours := str(c["a"]) == "lighthouse" or str(c["b"]) == "lighthouse"
		if status.begins_with("HALTED"):
			_chatter.call("convoy_call", "%s is halted. A colony on its route has fallen." % convoy, true)
		elif not ours and randf() > 0.25:
			continue
		elif status == "EN ROUTE" and before == "LOADING":
			_chatter.call("convoy_call", "%s is loaded and rolling from %s to %s." % [convoy, s["from"], s["to"]], false)
		elif status == "UNLOADING":
			_chatter.call("convoy_call", "%s has arrived at %s and is unloading." % [convoy, s["to"]], false)
