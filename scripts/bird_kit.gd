extends Node3D
## Flocks of birds wheeling over the plains, the forests and the colony mounds, so the outside
## world has something alive in it. Each flock is one MultiMesh; every bird flies a lazy circle of
## its own round the flock's centre and beats its wings. Flocks switch off by distance.

const FLOCKS := 12
const SPREAD := 1700.0
const VIEW_RANGE := 520.0

var _flocks: Array = []
var _t := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2468
	var mesh := _bird_mesh()
	var per_flock := maxi(4, int(8.0 * Quality.detail()))
	for f in FLOCKS:
		var centre := Vector3(rng.randf_range(-SPREAD, SPREAD), rng.randf_range(45.0, 110.0), rng.randf_range(-SPREAD, SPREAD))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = per_flock
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.visibility_range_end = VIEW_RANGE
		inst.custom_aabb = AABB(centre - Vector3(200, 200, 200), Vector3(400, 400, 400))
		add_child(inst)
		var birds: Array = []
		for b in per_flock:
			birds.append({
				"radius": rng.randf_range(35.0, 90.0),
				"speed": rng.randf_range(0.18, 0.3) * (1.0 if rng.randf() < 0.5 else -1.0),
				"phase": rng.randf() * TAU,
				"height": rng.randf_range(-12.0, 12.0),
				"flap": rng.randf_range(7.0, 10.0),
			})
		_flocks.append({"mm": mm, "centre": centre, "birds": birds, "drift": rng.randf_range(0.02, 0.05)})


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	for flock in _flocks:
		var centre: Vector3 = flock["centre"]
		# Skip flocks that are out of sight.
		if Vector2(centre.x - eye.x, centre.z - eye.z).length() > VIEW_RANGE + 120.0:
			continue
		var mm: MultiMesh = flock["mm"]
		var birds: Array = flock["birds"]
		var wander := Vector3(sin(_t * float(flock["drift"])) * 60.0, 0.0, cos(_t * float(flock["drift"])) * 60.0)
		for i in birds.size():
			var bird: Dictionary = birds[i]
			var a := float(bird["phase"]) + _t * float(bird["speed"])
			var r := float(bird["radius"])
			var pos := centre + wander + Vector3(cos(a) * r, float(bird["height"]) + sin(a * 2.0) * 3.0, sin(a) * r)
			var heading := Vector3(-sin(a), 0.0, cos(a)) * signf(float(bird["speed"]))
			var yaw := atan2(-heading.x, -heading.z)
			var flap := 0.55 + 0.45 * sin(_t * float(bird["flap"]) + float(bird["phase"]))
			var orient := Basis(Vector3.UP, yaw).scaled(Vector3(1.0, flap, 1.0))
			mm.set_instance_transform(i, Transform3D(orient, pos))


## A bird seen from afar: a body and two swept wings in a shallow V.
func _bird_mesh() -> ArrayMesh:
	var verts := PackedVector3Array([
		Vector3(0, 0, -0.9), Vector3(-0.25, 0, 0.3), Vector3(0.25, 0, 0.3),
		Vector3(-0.2, 0, -0.1), Vector3(-1.6, 0.45, 0.35), Vector3(-0.2, 0, 0.35),
		Vector3(0.2, 0, -0.1), Vector3(0.2, 0, 0.35), Vector3(1.6, 0.45, 0.35),
	])
	var normals := PackedVector3Array()
	for i in verts.size():
		normals.append(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.1, 0.1, 0.12)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.surface_set_material(0, mat)
	return mesh
