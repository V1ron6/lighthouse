extends RefCounted
## Lighthouse interior detailing (Stage 106). A leaf script (no dependencies): everything is
## plain boxes, cylinders and torus strips with no collision, laid over the bare shell so the
## walls, floors and ceilings read as built rooms: skirting, wainscot band, cornice, pilasters,
## ceiling beams, light fixtures, vents, pipe runs and floor tiles.

static var _mats: Dictionary = {}


static func mat(color: Color, glow: float = 0.0, metallic: float = 0.0, rough: float = 0.7) -> StandardMaterial3D:
	var key := "%s_%s_%s_%s" % [color.to_html(true), glow, metallic, rough]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	_mats[key] = m
	return m


static func box(parent: Node, size: Vector3, pos: Vector3, material: Material, yaw: float = 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.rotation.y = yaw
	parent.add_child(instance)
	return instance


## A cylinder lying along X (axis "x"), Z ("z") or standing (any other).
static func pipe(parent: Node, radius: float, length: float, pos: Vector3, material: Material, axis: String = "x") -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 8
	mesh.rings = 1
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	if axis == "x":
		instance.rotation.z = PI * 0.5
	elif axis == "z":
		instance.rotation.x = PI * 0.5
	parent.add_child(instance)
	return instance


## A flat circular strip lying on the floor (or hanging as a pipe ring) at radius `r`.
static func ring(parent: Node, r: float, width: float, pos: Vector3, material: Material, flat: float = 0.05) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = maxf(0.01, r - width)
	mesh.outer_radius = r + width
	mesh.rings = 40
	mesh.ring_segments = 6
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.scale = Vector3(1.0, flat, 1.0)
	parent.add_child(instance)
	return instance


## A ceiling light: housing, glowing diffuser and two small end caps.
static func fixture(parent: Node, pos: Vector3, length: float, tint: Color, yaw: float = 0.0) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = yaw
	parent.add_child(holder)
	box(holder, Vector3(length + 0.1, 0.1, 0.42), Vector3(0, 0.0, 0), mat(Color(0.12, 0.14, 0.18), 0.0, 0.5))
	box(holder, Vector3(length, 0.04, 0.3), Vector3(0, -0.06, 0), mat(tint.lightened(0.35), 1.6))
	for s in [-1.0, 1.0]:
		box(holder, Vector3(0.06, 0.12, 0.44), Vector3(s * (length * 0.5 + 0.06), 0.0, 0), mat(Color(0.3, 0.33, 0.38), 0.0, 0.7))


## A wall vent: frame, dark opening and slats. `yaw` faces it into the room.
static func vent(parent: Node, pos: Vector3, yaw: float) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = yaw
	parent.add_child(holder)
	box(holder, Vector3(1.3, 0.62, 0.06), Vector3.ZERO, mat(Color(0.34, 0.37, 0.42), 0.0, 0.6))
	box(holder, Vector3(1.14, 0.46, 0.07), Vector3(0, 0, 0.005), mat(Color(0.03, 0.04, 0.05)))
	for k in 4:
		box(holder, Vector3(1.1, 0.03, 0.09), Vector3(0, -0.17 + 0.115 * float(k), 0.01), mat(Color(0.3, 0.33, 0.38), 0.0, 0.6))


# --- Round floors ---

## Round room of radius `radius` and height `height`; `skip` lists angles (degrees) where nothing
## should stand against the wall (lift, big screen).
static func detail_round(root: Node3D, radius: float, height: float, wall: Color, floor_c: Color, tint: Color, skip: Array = []) -> void:
	var d := Node3D.new()
	d.name = "ShellDetail"
	root.add_child(d)
	var trim := mat(wall.lightened(0.22), 0.0, 0.3)
	var dark := mat(wall.darkened(0.4), 0.0, 0.4)
	var metal := mat(Color(0.32, 0.35, 0.4), 0.0, 0.7)
	var seam := mat(floor_c.darkened(0.35))
	var segments := 40
	var chord := TAU * radius / float(segments) + 0.06
	for i in segments:
		var a := TAU * (float(i) + 0.5) / float(segments)
		var yaw := -a + PI * 0.5
		var dir := Vector3(cos(a), 0.0, sin(a))
		box(d, Vector3(chord, 0.28, 0.14), dir * (radius - 0.09) + Vector3(0, 0.14, 0), dark, yaw)
		box(d, Vector3(chord, 0.1, 0.07), dir * (radius - 0.06) + Vector3(0, 1.15, 0), trim, yaw)
		box(d, Vector3(chord, 0.3, 0.2), dir * (radius - 0.11) + Vector3(0, height - 0.15, 0), trim, yaw)
	# Pilasters between the windows.
	for k in 12:
		var deg := 30.0 * float(k)
		var blocked := false
		for s in skip:
			if absf(wrapf(deg - float(s), -180.0, 180.0)) < 14.0:
				blocked = true
		if blocked:
			continue
		var pa := deg_to_rad(deg)
		box(d, Vector3(0.42, height - 0.4, 0.26), Vector3(cos(pa), 0.0, sin(pa)) * (radius - 0.14) + Vector3(0, height * 0.5, 0), dark, -pa + PI * 0.5)
	# Ceiling: four crossing beams, a pipe ring and eight light fixtures.
	for k in 4:
		box(d, Vector3(radius * 2.0 - 0.6, 0.3, 0.36), Vector3(0, height - 0.3, 0), dark, PI * float(k) * 0.25)
	ring(d, radius - 0.7, 0.1, Vector3(0, height - 0.5, 0), metal, 1.0)
	for k in 8:
		var fa := TAU * float(k) / 8.0 + PI / 8.0
		fixture(d, Vector3(cos(fa), 0.0, sin(fa)) * (radius - 2.6) + Vector3(0, height - 0.5, 0), 1.1, tint, -fa + PI * 0.5)
	# Floor: tile seam rings.
	for r in [4.6, 6.0, 7.4, 8.8]:
		ring(d, float(r), 0.025, Vector3(0, 0.012, 0), seam, 0.4)
	# Vents between the windows near the floor.
	for deg in [45.0, 135.0, 225.0, 315.0]:
		var va := deg_to_rad(float(deg))
		var blocked2 := false
		for s in skip:
			if absf(wrapf(float(deg) - float(s), -180.0, 180.0)) < 14.0:
				blocked2 = true
		if not blocked2:
			vent(d, Vector3(cos(va), 0.0, sin(va)) * (radius - 0.1) + Vector3(0, 0.9, 0), -va - PI * 0.5)


# --- Square underground rooms ---

## `door_e` / `door_w`: a doorway in the east / west wall (the skirting and cornice stop short of it).
static func detail_rect(root: Node3D, hx: float, hz: float, height: float, door_half: float, wall: Color, floor_c: Color, tint: Color, door_e: bool, door_w: bool) -> void:
	var d := Node3D.new()
	d.name = "ShellDetail"
	root.add_child(d)
	var trim := mat(wall.lightened(0.22), 0.0, 0.3)
	var dark := mat(wall.darkened(0.4), 0.0, 0.4)
	var metal := mat(Color(0.32, 0.35, 0.4), 0.0, 0.7)
	var seam := mat(floor_c.darkened(0.35))
	# Runs along the four walls: [height, y, depth, material].
	var runs := [[0.28, 0.14, 0.14, dark], [0.1, 1.15, 0.07, trim], [0.3, height - 0.15, 0.2, trim]]
	for run in runs:
		var h: float = run[0]
		var y: float = run[1]
		var depth: float = run[2]
		var m: Material = run[3]
		box(d, Vector3(hx * 2.0, h, depth), Vector3(0, y, -hz + depth * 0.5), m)
		box(d, Vector3(hx * 2.0, h, depth), Vector3(0, y, hz - depth * 0.5), m)
		for side in [-1.0, 1.0]:
			var has_door := door_e if side > 0.0 else door_w
			var x: float = side * (hx - depth * 0.5)
			if has_door and y < 3.6:
				var seg := hz - door_half
				box(d, Vector3(depth, h, seg), Vector3(x, y, -(door_half + seg * 0.5)), m)
				box(d, Vector3(depth, h, seg), Vector3(x, y, door_half + seg * 0.5), m)
			else:
				box(d, Vector3(depth, h, hz * 2.0), Vector3(x, y, 0), m)
	# Pilasters along the north and south walls and beside the side doors.
	for px in [-10.0, -5.0, 0.0, 5.0, 10.0]:
		box(d, Vector3(0.4, height - 0.4, 0.26), Vector3(px, height * 0.5, -hz + 0.13), dark)
		box(d, Vector3(0.4, height - 0.4, 0.26), Vector3(px, height * 0.5, hz - 0.13), dark)
	for pz in [-9.0, -5.5, 5.5, 9.0]:
		if absf(pz) > door_half + 0.8 or not (door_e or door_w):
			box(d, Vector3(0.26, height - 0.4, 0.4), Vector3(-hx + 0.13, height * 0.5, pz), dark)
			box(d, Vector3(0.26, height - 0.4, 0.4), Vector3(hx - 0.13, height * 0.5, pz), dark)
	# Ceiling beams (a coffer grid), light fixtures, pipe runs.
	for bz in [-6.0, 0.0, 6.0]:
		box(d, Vector3(hx * 2.0 - 0.4, 0.3, 0.36), Vector3(0, height - 0.3, bz), dark)
	for bx in [-8.0, 0.0, 8.0]:
		box(d, Vector3(0.36, 0.28, hz * 2.0 - 0.4), Vector3(bx, height - 0.32, 0), dark)
	for fx in [-8.0, 0.0, 8.0]:
		for fz in [-3.0, 3.0]:
			fixture(d, Vector3(fx, height - 0.5, fz), 1.2, tint)
	for pzs in [-1.0, 1.0]:
		pipe(d, 0.11, hx * 2.0 - 0.4, Vector3(0, height - 0.62, pzs * (hz - 1.1)), metal, "x")
		pipe(d, 0.07, hx * 2.0 - 0.4, Vector3(0, height - 0.42, pzs * (hz - 1.4)), mat(tint.darkened(0.45), 0.0, 0.5), "x")
		for bx2 in [-10.0, -5.0, 0.0, 5.0, 10.0]:
			box(d, Vector3(0.1, 0.35, 0.18), Vector3(bx2, height - 0.5, pzs * (hz - 1.1)), dark)
	# Floor tiles: seam lines every 2.5 m.
	for sx in range(-4, 5):
		box(d, Vector3(0.03, 0.012, hz * 2.0), Vector3(float(sx) * 2.5, 0.006, 0), seam)
	for sz in range(-4, 5):
		box(d, Vector3(hx * 2.0, 0.012, 0.03), Vector3(0, 0.007, float(sz) * 2.5), seam)
	# Vents on the north and south walls.
	for vx in [-8.0, 8.0]:
		vent(d, Vector3(vx, 3.6, -hz + 0.04), 0.0)
		vent(d, Vector3(vx, 3.6, hz - 0.04), PI)


# --- Wings (the joint rooms behind a doorway; local +x is the far wall, the door is at -x) ---

static func detail_wing(w: Node3D, depth: float, whz: float, height: float, wall: Color, floor_c: Color, tint: Color, far_door: bool) -> void:
	var d := Node3D.new()
	d.name = "WingDetail"
	w.add_child(d)
	var trim := mat(wall.lightened(0.26), 0.0, 0.3)
	var dark := mat(wall.darkened(0.4), 0.0, 0.4)
	var seam := mat(floor_c.darkened(0.3))
	var metal := mat(Color(0.32, 0.35, 0.4), 0.0, 0.7)
	for sz in [-1.0, 1.0]:
		box(d, Vector3(depth, 0.26, 0.12), Vector3(0, 0.13, sz * (whz - 0.06)), dark)
		box(d, Vector3(depth, 0.1, 0.06), Vector3(0, 1.15, sz * (whz - 0.03)), trim)
		box(d, Vector3(depth, 0.28, 0.18), Vector3(0, height - 0.14, sz * (whz - 0.09)), trim)
		for px in [-depth * 0.35, 0.0, depth * 0.35]:
			box(d, Vector3(0.36, height - 0.4, 0.22), Vector3(px, height * 0.5, sz * (whz - 0.11)), dark)
		vent(d, Vector3(depth * 0.2, 3.4, sz * (whz - 0.04)), 0.0 if sz < 0.0 else PI)
	if not far_door:
		box(d, Vector3(0.12, 0.26, whz * 2.0), Vector3(depth * 0.5 - 0.06, 0.13, 0), dark)
		box(d, Vector3(0.06, 0.1, whz * 2.0), Vector3(depth * 0.5 - 0.03, 1.15, 0), trim)
		box(d, Vector3(0.18, 0.28, whz * 2.0), Vector3(depth * 0.5 - 0.09, height - 0.14, 0), trim)
	for bx in [-depth * 0.3, depth * 0.1, depth * 0.4]:
		box(d, Vector3(0.34, 0.28, whz * 2.0 - 0.3), Vector3(bx, height - 0.3, 0), dark)
	pipe(d, 0.09, depth - 0.4, Vector3(0, height - 0.6, whz - 0.8), metal, "x")
	for fx in [-depth * 0.2, depth * 0.25]:
		fixture(d, Vector3(fx, height - 0.5, 0), 1.0, tint)
	for sx in range(-3, 4):
		box(d, Vector3(0.03, 0.012, whz * 2.0), Vector3(float(sx) * 2.5, 0.006, 0), seam)
	for sz2 in range(-2, 3):
		box(d, Vector3(depth, 0.012, 0.03), Vector3(0, 0.007, float(sz2) * 2.5), seam)
