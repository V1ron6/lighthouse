extends Node3D
## The fenced perimeter around the lighthouse grounds (hangar, runway apron, starport, tower).
## A ring of segments; ground aliens must break through it before they reach the lighthouse.
## Segments have health. A destroyed segment leaves a gap and aliens walk through it.
## `PerimeterFence.target_for(from_pos, tree)` is what the alien scripts call to pick a segment.

const Fx := preload("res://scripts/fx.gd")
const SegmentScript := preload("res://scenes/base/fence_segment.gd")

const SEGMENT_HEALTH := 150
const HEIGHT := 4.5
const CYAN := Color(0.3, 0.88, 1.0)

signal segment_destroyed(alive: int, total: int)

var centre := Vector3.ZERO
var radius := 88.0
var count := 48
var _segments: Array = []  # {"node","angle","alive","index"}
var _panels: MultiMesh
var _posts: MultiMesh
var _rails: MultiMesh
var _transforms: Array[Transform3D] = []
var _length := 1.0
## Automatic gates: the fence segments near each gate position slide open when a person
## (on foot, or driving) comes close, and close again behind them.
const GATE_SPAN := 22.5
const GATE_TRIGGER := 24.0
const GATE_HEALTH := 300
var _gate_points: Array = []
var _gate_segments: Array = []  # segment indices that belong to a gate
var _gate_open := 0.0
var gate_is_open := false
## Trade trucks (anything with a position): they open the gate from further away, since they are fast.
var extra_openers: Array = []
const TRUCK_TRIGGER := 105.0


## Builds the ring. `gates` are world positions where the fence is left open (the runway).
func build(fence_centre: Vector3, fence_radius: float, gates: Array = []) -> void:
	centre = fence_centre
	radius = fence_radius
	_length = TAU * radius / float(count)
	_gate_points = gates
	var panel_len := _length - 0.5
	_panels = _multi(_box(Vector3(panel_len, HEIGHT - 0.8, 0.06), _glass(Color(CYAN.r, CYAN.g, CYAN.b, 0.16))), count)
	_posts = _multi(_box(Vector3(0.3, HEIGHT + 0.4, 0.3), Fx.glow_material(Color(0.16, 0.24, 0.34))), count)
	_rails = _multi(_box(Vector3(panel_len, 0.12, 0.12), Fx.glow_material(CYAN)), count)
	for i in count:
		var angle := TAU * (float(i) + 0.5) / float(count)
		var pos := centre + Vector3(cos(angle), 0.0, sin(angle)) * radius
		var yaw := -angle + PI * 0.5
		var seg_basis := Basis(Vector3.UP, yaw)
		var gated := false
		for gate in gates:
			if Vector2(pos.x - gate.x, pos.z - gate.z).length() < GATE_SPAN:
				gated = true
		_transforms.append(Transform3D(seg_basis, pos))
		# A post at the start of each segment, even where there is a gate.
		var post_angle := TAU * float(i) / float(count)
		_posts.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -post_angle + PI * 0.5),
			centre + Vector3(cos(post_angle), HEIGHT * 0.5 + 0.0, sin(post_angle)) * Vector3(radius, 1.0, radius)))
		var seg := {"node": null, "angle": angle, "alive": true, "index": i, "gate": gated, "shape": null}
		if true:
			var body = SegmentScript.new()
			body.fence = self
			body.index = i
			body.health = GATE_HEALTH if gated else int(float(SEGMENT_HEALTH) * (1.5 if GameManager.has_research("fence") else 1.0))
			body.position = pos + Vector3(0, HEIGHT * 0.5, 0)
			body.rotation.y = yaw
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(_length, HEIGHT, 0.7)
			shape.shape = box
			body.add_child(shape)
			add_child(body)
			seg["node"] = body
			seg["shape"] = shape
			if gated:
				_gate_segments.append(i)
				# Amber bar along the top so the gate reads as a gate.
				var bar := MeshInstance3D.new()
				bar.mesh = _box(Vector3(_length - 0.4, 0.2, 0.2), Fx.glow_material(Color(1.0, 0.7, 0.3)))
				bar.position = Vector3(0, HEIGHT * 0.5 - 0.35, 0)
				body.add_child(bar)
			_show(i)
		_segments.append(seg)
	add_to_group("fence")
	for m in [_panels, _posts, _rails]:
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = m
		add_child(inst)
	# Gate pylons so the open runway gap reads as a gate.
	for gate in gates:
		for side in [-1.0, 1.0]:
			var pylon := MeshInstance3D.new()
			pylon.mesh = _box(Vector3(0.8, 6.0, 0.8), Fx.glow_material(Color(0.16, 0.24, 0.34)))
			pylon.position = Vector3(gate.x + side * 12.0, 3.0, gate.z)
			add_child(pylon)
			var lamp := MeshInstance3D.new()
			lamp.mesh = _box(Vector3(0.5, 0.5, 0.5), Fx.glow_material(Color(1.0, 0.7, 0.3)))
			lamp.position = Vector3(gate.x + side * 12.0, 6.3, gate.z)
			add_child(lamp)


func _process(delta: float) -> void:
	if _gate_segments.is_empty():
		return
	var want := _person_near_gate()
	_gate_open = move_toward(_gate_open, 1.0 if want else 0.0, delta / 1.2)
	var open_now := _gate_open > 0.6
	if open_now != gate_is_open:
		gate_is_open = open_now
		Sfx.play("click", -4.0)
	for i in _gate_segments:
		var seg: Dictionary = _segments[i]
		if not bool(seg["alive"]):
			continue
		var shape = seg["shape"]
		if shape != null and is_instance_valid(shape):
			shape.set_deferred("disabled", _gate_open > 0.3)
		_show(i)
		if _gate_open > 0.0:
			# Slide the panel along the fence, away from the middle of the gate.
			var t := _transforms[i]
			var gate: Vector3 = _gate_points[0]
			var side := signf((t.origin - gate).dot(t.basis.x))
			var shift := t.basis.x * side * _gate_open * (_length - 0.4)
			_panels.set_instance_transform(i, Transform3D(t.basis, t.origin + shift + Vector3(0, HEIGHT * 0.5 - 0.1, 0)))
			_rails.set_instance_transform(i, Transform3D(t.basis, t.origin + shift + Vector3(0, HEIGHT - 0.1, 0)))


## True when a person, on foot or driving a vehicle, is near any gate.
func _person_near_gate() -> bool:
	var people: Array = get_tree().get_nodes_in_group("player")
	for craft in get_tree().get_nodes_in_group("jet"):
		var kind: String = String(craft.spec["kind"]) if "spec" in craft else ""
		if kind == "car":
			people.append(craft)
	for gate in _gate_points:
		for person in people:
			var node := person as Node3D
			if node != null and Vector2(node.global_position.x - gate.x, node.global_position.z - gate.z).length() < GATE_TRIGGER:
				return true
		for truck in extra_openers:
			var tn := truck as Node3D
			if tn != null and tn.visible and Vector2(tn.global_position.x - gate.x, tn.global_position.z - gate.z).length() < TRUCK_TRIGGER:
				return true
	return false


## True when something solid stands at this world position (fence segment alive, and not an open gate).
func solid_at(world_pos: Vector3) -> bool:
	var out := Vector2(world_pos.x - centre.x, world_pos.z - centre.z)
	var angle := fposmod(atan2(out.y, out.x), TAU)
	var index := int(angle / TAU * float(count)) % count
	var seg: Dictionary = _segments[index]
	if not bool(seg["alive"]):
		return false
	if bool(seg["gate"]) and _gate_open > 0.3:
		return false
	return true


func _box(size: Vector3, material: Material) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	return mesh


func _glass(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _multi(mesh: Mesh, instances: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = instances
	return mm


func _show(i: int) -> void:
	var t := _transforms[i]
	_panels.set_instance_transform(i, Transform3D(t.basis, t.origin + Vector3(0, HEIGHT * 0.5 - 0.1, 0)))
	_rails.set_instance_transform(i, Transform3D(t.basis, t.origin + Vector3(0, HEIGHT - 0.1, 0)))


func _hide(i: int) -> void:
	var gone := Transform3D(Basis().scaled(Vector3.ZERO), _transforms[i].origin if i < _transforms.size() else Vector3.ZERO)
	_panels.set_instance_transform(i, gone)
	_rails.set_instance_transform(i, gone)


func segment_broken(index: int) -> void:
	var seg: Dictionary = _segments[index]
	if not bool(seg["alive"]):
		return
	seg["alive"] = false
	_hide(index)
	var node: Node = seg["node"]
	if node != null and is_instance_valid(node):
		node.queue_free()
	Sfx.play("die", -6.0)
	segment_destroyed.emit(alive_count(), count)


func alive_count() -> int:
	var n := 0
	for seg in _segments:
		if bool(seg["alive"]):
			n += 1
	return n


## Percentage of the ring still standing (runway gates not counted).
func integrity() -> int:
	var total := 0
	var up := 0
	for seg in _segments:
		total += 1
		if bool(seg["alive"]):
			up += 1
	return int(100.0 * up / maxf(1.0, float(total)))


## The segment a ground alien at `from_pos` should attack, or null when it may walk on
## (already inside the fence, or the part of the fence in its way is already broken).
static func target_for(from_pos: Vector3, tree: SceneTree) -> Node3D:
	var fence = tree.get_first_node_in_group("fence")
	if fence == null:
		return null
	var out := Vector2(from_pos.x - fence.centre.x, from_pos.z - fence.centre.z)
	if out.length() < fence.radius - 1.0:
		return null
	var angle := fposmod(atan2(out.y, out.x), TAU)
	var index: int = int(angle / TAU * float(fence.count)) % int(fence.count)
	var seg: Dictionary = fence._segments[index]
	if not bool(seg["alive"]):
		return null
	# An open gate: aliens walk in with the people.
	if bool(seg["gate"]) and fence._gate_open > 0.3:
		return null
	return seg["node"] as Node3D
