extends Node3D
## Herds of grazing animals on the plains: low-poly beasts that wander slowly round a patch of
## grass, stopping now and then to graze. One MultiMesh per herd, off beyond 380 m, and herds keep
## clear of the fence, the runway, the roads and the colony mounds. Built by base_defence.gd.

const TradeSim := preload("res://scripts/trade_sim.gd")

const HERDS := 9
const SPREAD := 1600.0
const VIEW_RANGE := 380.0
const COATS := [Color(0.55, 0.4, 0.26), Color(0.7, 0.62, 0.46), Color(0.32, 0.26, 0.2), Color(0.8, 0.78, 0.72)]

## Set before the node is added: the fence ring and any other places to keep clear of.
var fence_centre := Vector3.ZERO
var fence_radius := 100.0
var keep_clear: Array = []

var _herds: Array = []
var _t := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1357
	var count_per := maxi(3, int(7.0 * Quality.detail()))
	var made := 0
	var tries := 0
	while made < HERDS and tries < 400:
		tries += 1
		var centre := Vector3(rng.randf_range(-SPREAD, SPREAD), 0.0, rng.randf_range(-SPREAD, SPREAD))
		if not _site_ok(centre):
			continue
		made += 1
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _animal_mesh(COATS[made % COATS.size()], rng.randf_range(0.85, 1.25))
		var herd_size := count_per + rng.randi_range(0, 3)
		mm.instance_count = herd_size
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.visibility_range_end = VIEW_RANGE
		inst.custom_aabb = AABB(centre - Vector3(60, 5, 60), Vector3(120, 10, 120))
		add_child(inst)
		var animals: Array = []
		for k in herd_size:
			animals.append({
				"radius": rng.randf_range(6.0, 28.0),
				"phase": rng.randf() * TAU,
				"speed": rng.randf_range(0.5, 1.1) * (1.0 if rng.randf() < 0.6 else -1.0),
				"offset": rng.randf() * TAU,
			})
		_herds.append({"mm": mm, "centre": centre, "animals": animals})


func _site_ok(p: Vector3) -> bool:
	if Vector2(p.x - fence_centre.x, p.z - fence_centre.z).length() < fence_radius + 80.0:
		return false
	for zone in keep_clear:
		var c: Vector3 = zone[0]
		if Vector2(p.x - c.x, p.z - c.z).length() < float(zone[1]) + 40.0:
			return false
	# The whole grazing patch must be flat open ground away from roads and mounds.
	for k in 8:
		var a := TAU * float(k) / 8.0
		var q := p + Vector3(cos(a), 0.0, sin(a)) * 40.0
		if TradeSim.terrain_height(q.x, q.z) > 0.4 or TradeSim.road_lateral(q.x, q.z) < 25.0:
			return false
	return TradeSim.terrain_height(p.x, p.z) <= 0.4 and TradeSim.road_lateral(p.x, p.z) >= 25.0


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	for herd in _herds:
		var centre: Vector3 = herd["centre"]
		if Vector2(centre.x - eye.x, centre.z - eye.z).length() > VIEW_RANGE + 60.0:
			continue
		var mm: MultiMesh = herd["mm"]
		var animals: Array = herd["animals"]
		for i in animals.size():
			var animal: Dictionary = animals[i]
			var r := float(animal["radius"])
			var w := float(animal["speed"]) / r
			var phase := float(animal["phase"])
			# Wander, with pauses to graze: time runs unevenly.
			var a := phase + w * (_t + 7.0 * sin(_t * 0.17 + float(animal["offset"])))
			var pos := centre + Vector3(cos(a) * r, absf(sin(_t * 2.6 + phase)) * 0.04, sin(a) * r)
			var heading := Vector3(-sin(a), 0.0, cos(a)) * signf(w)
			var yaw := atan2(-heading.x, -heading.z)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw), pos))


## A four-legged grazer about 2 m long: body, neck, head, tail and four legs.
func _animal_mesh(coat: Color, size: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	var parts := [
		[Vector3(0.7, 0.7, 1.6), Vector3(0.0, 1.1, 0.0)],
		[Vector3(0.28, 0.65, 0.3), Vector3(0.0, 1.5, -0.85)],
		[Vector3(0.3, 0.3, 0.55), Vector3(0.0, 1.8, -1.1)],
		[Vector3(0.12, 0.12, 0.5), Vector3(0.0, 1.25, 0.95)],
		[Vector3(0.18, 0.8, 0.18), Vector3(-0.25, 0.4, -0.6)],
		[Vector3(0.18, 0.8, 0.18), Vector3(0.25, 0.4, -0.6)],
		[Vector3(0.18, 0.8, 0.18), Vector3(-0.25, 0.4, 0.6)],
		[Vector3(0.18, 0.8, 0.18), Vector3(0.25, 0.4, 0.6)],
	]
	for part in parts:
		var scaled_size: Vector3 = part[0]
		var offset: Vector3 = part[1]
		st.append_from(unit, 0, Transform3D(Basis.from_scale(scaled_size * size), offset * size))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = coat
	mat.roughness = 1.0
	st.set_material(mat)
	return st.commit()
