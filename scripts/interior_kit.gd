extends RefCounted
## Lighthouse interior detailing (Stage 106). A leaf script (no dependencies): everything is
## plain boxes, cylinders and torus strips with no collision, laid over the bare shell so the
## walls, floors and ceilings read as built rooms: skirting, wainscot band, cornice, pilasters,
## ceiling beams, light fixtures, vents, pipe runs and floor tiles.

static var _mats: Dictionary = {}


## Stage 113: bloom and grading for the interior environments (follows the Glow setting).
static func polish_env(env: Environment) -> void:
	env.glow_enabled = Quality.glow
	env.glow_intensity = 0.8
	env.glow_strength = 1.0
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.08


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


# --- Furniture (Stage 107) ---
# Every piece is built around its own origin, facing +Z, standing on y = 0. The lighthouse
# interior's `_table_at`, `_chair_at`, ... wrappers place them; collision matches the old
# simple boxes, so nobody gets stuck on the extra detail.

static func solid(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var shape_box := BoxShape3D.new()
	shape_box.size = size
	shape.shape = shape_box
	body.add_child(shape)
	parent.add_child(body)


static func blob(parent: Node, radius: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 1.7
	mesh.radial_segments = 7
	mesh.rings = 3
	mesh.material = mat(color)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)
	return instance


## Table: top with an apron under it, four legs, a stretcher on long tables and small things on top.
static func table(parent: Node3D, size: Vector3, color: Color, clutter: bool = true) -> void:
	var top := mat(color, 0.0, 0.1, 0.55)
	var edge := mat(color.darkened(0.2), 0.0, 0.1, 0.5)
	var leg := mat(color.darkened(0.45), 0.0, 0.5)
	var h := size.y
	box(parent, Vector3(size.x, 0.07, size.z), Vector3(0, h, 0), top)
	solid(parent, Vector3(size.x, 0.08, size.z), Vector3(0, h, 0))
	box(parent, Vector3(size.x - 0.12, 0.07, size.z - 0.12), Vector3(0, h - 0.07, 0), edge)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box(parent, Vector3(0.07, h, 0.07), Vector3(sx * (size.x * 0.5 - 0.1), h * 0.5, sz * (size.z * 0.5 - 0.1)), leg)
	if size.x > 1.2 and h > 0.5:
		for sz in [-1.0, 1.0]:
			box(parent, Vector3(size.x - 0.3, 0.04, 0.05), Vector3(0, h * 0.3, sz * (size.z * 0.5 - 0.1)), leg)
	if clutter and h > 0.6 and size.x > 1.0:
		var sets := clampi(floori(size.x / 1.6), 1, 3)
		for i in sets:
			var x := (float(i) - float(sets - 1) * 0.5) * (size.x / float(sets)) * 0.8
			var kind := (i + int(size.x * 3.0)) % 3
			if kind == 0:
				pipe(parent, 0.045, 0.1, Vector3(x, h + 0.09, 0.12), mat(Color(0.9, 0.9, 0.92)), "y")
				box(parent, Vector3(0.3, 0.012, 0.22), Vector3(x - 0.25, h + 0.04, -0.1), mat(Color(0.92, 0.92, 0.88)), 0.3)
			elif kind == 1:
				box(parent, Vector3(0.26, 0.016, 0.18), Vector3(x, h + 0.044, 0.0), mat(Color(0.12, 0.14, 0.18), 0.0, 0.5))
				box(parent, Vector3(0.23, 0.004, 0.15), Vector3(x, h + 0.054, 0.0), mat(Color(0.3, 0.85, 1.0), 0.9))
			else:
				box(parent, Vector3(0.2, 0.05, 0.28), Vector3(x, h + 0.065, 0.0), mat(Color(0.5, 0.35, 0.25)), 0.2)
				box(parent, Vector3(0.18, 0.03, 0.26), Vector3(x, h + 0.095, 0.0), mat(Color(0.25, 0.4, 0.6)), -0.15)


## Chair: cushioned seat, four legs, backrest with a top rail. The back is at -Z.
static func chair(parent: Node3D, color: Color) -> void:
	var frame := mat(color.darkened(0.4), 0.0, 0.5)
	box(parent, Vector3(0.55, 0.05, 0.55), Vector3(0, 0.46, 0), frame)
	box(parent, Vector3(0.52, 0.08, 0.52), Vector3(0, 0.52, 0), mat(color, 0.0, 0.0, 0.8))
	solid(parent, Vector3(0.55, 0.08, 0.55), Vector3(0, 0.5, 0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box(parent, Vector3(0.05, 0.44, 0.05), Vector3(sx * 0.23, 0.22, sz * 0.23), frame)
		box(parent, Vector3(0.05, 0.6, 0.05), Vector3(sx * 0.23, 0.8, -0.25), frame)
	box(parent, Vector3(0.44, 0.34, 0.06), Vector3(0, 0.82, -0.25), mat(color.darkened(0.15), 0.0, 0.0, 0.8))
	box(parent, Vector3(0.52, 0.06, 0.07), Vector3(0, 1.1, -0.25), frame)


## Open shelving: uprights, boards, a back panel and rows of books and boxes. Front is +Z.
static func shelf(parent: Node3D, length: float, tiers: int, hue: float) -> void:
	var height := float(tiers) * 0.55 + 0.2
	var wood := mat(Color(0.22, 0.17, 0.14), 0.0, 0.1)
	var dark := mat(Color(0.14, 0.11, 0.1), 0.0, 0.1)
	solid(parent, Vector3(length, height, 0.5), Vector3(0, height * 0.5, 0))
	box(parent, Vector3(length, height, 0.04), Vector3(0, height * 0.5, -0.23), dark)
	for sx in [-1.0, 1.0]:
		box(parent, Vector3(0.05, height, 0.5), Vector3(sx * (length * 0.5 - 0.025), height * 0.5, 0), wood)
	for t in tiers + 1:
		box(parent, Vector3(length - 0.08, 0.04, 0.5), Vector3(0, 0.1 + 0.55 * float(t), 0), wood)
	for t in tiers:
		var base := 0.14 + 0.55 * float(t)
		var cursor := -length * 0.5 + 0.1
		var n := 0
		while cursor < length * 0.5 - 0.2:
			var w := 0.09 + 0.03 * float((n + t) % 3)
			var bh := 0.3 + 0.1 * float((n * 2 + t) % 3)
			if n % 7 == 6:
				# A box or jar instead of a book.
				box(parent, Vector3(0.22, 0.24, 0.26), Vector3(cursor + 0.11, base + 0.12, 0.02), mat(Color(0.5, 0.4, 0.3)))
				cursor += 0.26
			else:
				box(parent, Vector3(w, bh, 0.3), Vector3(cursor + w * 0.5, base + bh * 0.5, 0.04), mat(Color.from_hsv(fmod(hue + 0.07 * float((n * 3 + t) % 7), 1.0), 0.5, 0.72), 0.12))
				cursor += w + 0.012
			n += 1


## Bed: frame on legs, headboard and footboard, mattress, folded blanket and pillows. Head at -Z.
static func bed(parent: Node3D, sheet: Color) -> void:
	var wood := mat(Color(0.32, 0.24, 0.18), 0.0, 0.1)
	solid(parent, Vector3(1.0, 0.6, 2.0), Vector3(0, 0.3, 0))
	box(parent, Vector3(1.0, 0.16, 2.0), Vector3(0, 0.28, 0), wood)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box(parent, Vector3(0.08, 0.2, 0.08), Vector3(sx * 0.46, 0.1, sz * 0.96), wood)
	box(parent, Vector3(1.04, 0.7, 0.08), Vector3(0, 0.62, -1.0), wood)
	box(parent, Vector3(1.04, 0.32, 0.06), Vector3(0, 0.44, 1.0), wood)
	box(parent, Vector3(0.92, 0.16, 1.86), Vector3(0, 0.44, 0), mat(Color(0.88, 0.9, 0.92)))
	box(parent, Vector3(0.96, 0.08, 1.2), Vector3(0, 0.55, 0.3), mat(sheet))
	box(parent, Vector3(0.96, 0.1, 0.18), Vector3(0, 0.57, -0.28), mat(sheet.lightened(0.25)))
	box(parent, Vector3(0.55, 0.12, 0.3), Vector3(-0.17, 0.58, -0.76), mat(Color(0.95, 0.95, 1.0)))
	box(parent, Vector3(0.4, 0.1, 0.26), Vector3(0.2, 0.57, -0.72), mat(Color(0.9, 0.92, 1.0)), 0.2)


## Lockers: plinth, carcass, doors with vent slits, handles and name plates, a cap. Doors face +Z.
static func lockers(parent: Node3D, count: int, color: Color, glow: float = 0.0) -> void:
	var width := 0.6 * float(count)
	var steel := mat(Color(0.8, 0.8, 0.85), 0.0, 0.7)
	solid(parent, Vector3(width, 2.0, 0.5), Vector3(0, 1.0, 0))
	box(parent, Vector3(width, 0.1, 0.52), Vector3(0, 0.05, 0), mat(color.darkened(0.6)))
	box(parent, Vector3(width, 1.9, 0.48), Vector3(0, 1.05, 0), mat(color.darkened(0.3)))
	box(parent, Vector3(width + 0.04, 0.05, 0.54), Vector3(0, 2.02, 0), mat(color.darkened(0.5), 0.0, 0.4))
	for k in count:
		var x := -width * 0.5 + 0.3 + 0.6 * float(k)
		box(parent, Vector3(0.54, 1.8, 0.04), Vector3(x, 1.05, 0.26), mat(color.lightened(0.08 if k % 2 == 0 else 0.0), glow))
		for s in 3:
			box(parent, Vector3(0.3, 0.02, 0.01), Vector3(x, 1.78 + 0.05 * float(s), 0.285), mat(Color(0.03, 0.04, 0.05)))
		box(parent, Vector3(0.04, 0.22, 0.05), Vector3(x + 0.19, 1.0, 0.3), steel)
		box(parent, Vector3(0.18, 0.07, 0.01), Vector3(x, 1.55, 0.285), mat(Color(0.9, 0.95, 1.0), 0.3))


## Stacked crates with corner posts, slat bands and a lid on each.
static func crates(parent: Node3D, rows: int) -> void:
	for r in rows:
		var y := 0.4 + 0.8 * float(r)
		var wood := mat(Color(0.5, 0.38, 0.24).darkened(0.08 * float(r)))
		var post := mat(Color(0.34, 0.25, 0.16))
		if r == 0:
			solid(parent, Vector3(1.1, 0.8, 1.1), Vector3(0, y, 0))
		box(parent, Vector3(1.08, 0.78, 1.08), Vector3(0, y, 0), wood)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				box(parent, Vector3(0.1, 0.8, 0.1), Vector3(sx * 0.5, y, sz * 0.5), post)
		for band in [-0.2, 0.2]:
			for sz2 in [-1.0, 1.0]:
				box(parent, Vector3(1.1, 0.1, 0.03), Vector3(0, y + band, sz2 * 0.55), post)
				box(parent, Vector3(0.03, 0.1, 1.1), Vector3(sz2 * 0.55, y + band, 0), post)
		box(parent, Vector3(1.14, 0.06, 1.14), Vector3(0, y + 0.4, 0), mat(Color(0.3, 0.22, 0.14)))


## Sofa: legs, base, seat and back cushions, arms with caps and a throw pillow. Back at -Z.
static func sofa(parent: Node3D, length: float, color: Color) -> void:
	var w := 2.6 * length + 0.4
	var cloth := mat(color, 0.0, 0.0, 0.85)
	var deep := mat(color.darkened(0.2), 0.0, 0.0, 0.85)
	solid(parent, Vector3(w, 0.5, 0.9), Vector3(0, 0.25, 0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box(parent, Vector3(0.08, 0.12, 0.08), Vector3(sx * (w * 0.5 - 0.1), 0.06, sz * 0.38), mat(Color(0.12, 0.1, 0.1)))
	box(parent, Vector3(w, 0.26, 0.9), Vector3(0, 0.25, 0), deep)
	box(parent, Vector3(w, 0.7, 0.22), Vector3(0, 0.62, -0.34), deep)
	var n := maxi(2, roundi(w / 1.1))
	var cw := (w - 0.5) / float(n)
	for i in n:
		var x := -(w - 0.5) * 0.5 + cw * (float(i) + 0.5)
		box(parent, Vector3(cw - 0.03, 0.16, 0.66), Vector3(x, 0.46, 0.1), cloth)
		box(parent, Vector3(cw - 0.05, 0.46, 0.17), Vector3(x, 0.8, -0.22), cloth)
	for sx in [-1.0, 1.0]:
		box(parent, Vector3(0.25, 0.62, 0.9), Vector3(sx * (w * 0.5 - 0.125), 0.45, 0), deep)
		box(parent, Vector3(0.3, 0.07, 0.95), Vector3(sx * (w * 0.5 - 0.125), 0.78, 0), cloth)
	box(parent, Vector3(0.36, 0.34, 0.12), Vector3(-w * 0.5 + 0.6, 0.7, -0.05), mat(color.lightened(0.3)), 0.35)


## Potted plant: pot with rim and soil, six leaf clumps.
static func plant(parent: Node3D) -> void:
	var pot := mat(Color(0.4, 0.28, 0.24))
	solid(parent, Vector3(0.6, 0.5, 0.6), Vector3(0, 0.25, 0))
	pipe(parent, 0.28, 0.5, Vector3(0, 0.25, 0), pot, "y")
	pipe(parent, 0.33, 0.07, Vector3(0, 0.52, 0), mat(Color(0.3, 0.2, 0.17)), "y")
	pipe(parent, 0.27, 0.04, Vector3(0, 0.55, 0), mat(Color(0.14, 0.1, 0.07)), "y")
	box(parent, Vector3(0.04, 0.5, 0.04), Vector3(0, 0.8, 0), mat(Color(0.2, 0.4, 0.2)))
	blob(parent, 0.38, Vector3(0, 0.9, 0), Color(0.2, 0.6, 0.3))
	blob(parent, 0.28, Vector3(0.18, 1.25, 0.05), Color(0.25, 0.7, 0.35))
	blob(parent, 0.26, Vector3(-0.2, 1.1, -0.1), Color(0.18, 0.5, 0.28))
	blob(parent, 0.22, Vector3(0.05, 1.45, -0.05), Color(0.3, 0.75, 0.4))
	blob(parent, 0.2, Vector3(-0.1, 0.75, 0.22), Color(0.22, 0.62, 0.3))
	blob(parent, 0.2, Vector3(0.22, 0.8, -0.18), Color(0.18, 0.55, 0.26))


## Camp cot: tubular side rails, canvas, legs, blanket with a folded top and a pillow. Head at +Z.
static func cot(parent: Node3D, blanket: Color) -> void:
	var rail := mat(Color(0.5, 0.52, 0.56), 0.0, 0.7)
	for sx in [-1.0, 1.0]:
		box(parent, Vector3(0.05, 0.06, 1.9), Vector3(sx * 0.36, 0.17, 0), rail)
		for sz in [-1.0, 1.0]:
			box(parent, Vector3(0.05, 0.14, 0.05), Vector3(sx * 0.36, 0.07, sz * 0.85), rail)
	box(parent, Vector3(0.68, 0.05, 1.86), Vector3(0, 0.17, 0), mat(Color(0.3, 0.38, 0.55)))
	box(parent, Vector3(0.74, 0.07, 1.1), Vector3(0, 0.24, -0.4), mat(blanket))
	box(parent, Vector3(0.74, 0.09, 0.14), Vector3(0, 0.25, 0.17), mat(blanket.lightened(0.25)))
	box(parent, Vector3(0.5, 0.1, 0.34), Vector3(0, 0.26, 0.7), mat(Color(0.95, 0.95, 0.95)))


## Barrel: staves, two steel bands, lid with a bung.
static func barrel(parent: Node3D, color: Color) -> void:
	solid(parent, Vector3(0.7, 0.9, 0.7), Vector3(0, 0.45, 0))
	pipe(parent, 0.34, 0.9, Vector3(0, 0.45, 0), mat(color), "y")
	for y in [0.2, 0.7]:
		pipe(parent, 0.355, 0.06, Vector3(0, y, 0), mat(Color(0.3, 0.32, 0.36), 0.0, 0.7), "y")
	pipe(parent, 0.3, 0.03, Vector3(0, 0.91, 0), mat(color.darkened(0.25)), "y")
	pipe(parent, 0.05, 0.04, Vector3(0.12, 0.94, 0.05), mat(Color(0.25, 0.26, 0.3), 0.0, 0.6), "y")


## Storage tank: body, glowing bands, domed cap, gauge and feet.
static func tank(parent: Node3D, tint: Color) -> void:
	var body := mat(tint.darkened(0.55), 0.35)
	solid(parent, Vector3(1.4, 2.2, 1.4), Vector3(0, 1.1, 0))
	pipe(parent, 0.7, 2.0, Vector3(0, 1.2, 0), body, "y")
	for y in [0.5, 1.2, 1.9]:
		pipe(parent, 0.72, 0.07, Vector3(0, y, 0), mat(tint, 0.9), "y")
	pipe(parent, 0.5, 0.2, Vector3(0, 2.3, 0), mat(Color(0.3, 0.33, 0.38), 0.0, 0.7), "y")
	pipe(parent, 0.72, 0.1, Vector3(0, 0.08, 0), mat(Color(0.2, 0.22, 0.26), 0.0, 0.6), "y")
	box(parent, Vector3(0.16, 0.16, 0.05), Vector3(0, 1.5, 0.7), mat(Color(0.05, 0.1, 0.1), 0.0, 0.5))
	box(parent, Vector3(0.12, 0.12, 0.02), Vector3(0, 1.5, 0.73), mat(tint, 1.2))


## Desk terminal: monitor on a stand with a keyboard in front, facing +Z.
static func monitor(parent: Node3D, y: float, tint: Color) -> void:
	var dark := mat(Color(0.08, 0.1, 0.13), 0.0, 0.5)
	box(parent, Vector3(0.9, 0.55, 0.05), Vector3(0, y + 0.45, -0.2), dark)
	box(parent, Vector3(0.82, 0.47, 0.02), Vector3(0, y + 0.45, -0.17), mat(tint, 1.1))
	box(parent, Vector3(0.08, 0.2, 0.06), Vector3(0, y + 0.1, -0.2), dark)
	box(parent, Vector3(0.3, 0.02, 0.16), Vector3(0, y + 0.01, -0.2), dark)
	box(parent, Vector3(0.5, 0.025, 0.18), Vector3(0, y + 0.015, 0.1), mat(Color(0.14, 0.16, 0.2), 0.0, 0.4))
	for k in 3:
		box(parent, Vector3(0.36, 0.008, 0.025), Vector3(0, y + 0.03, 0.05 + 0.05 * float(k)), mat(tint.darkened(0.3), 0.4))


# --- Key room details (Stage 108) ---

## Extra detail for a ward bed built at the bed node's origin (head at -Z, IV stand at x +0.8).
static func ward_bed_extras(bed: Node3D) -> void:
	var steel := mat(Color(0.7, 0.72, 0.78), 0.0, 0.7)
	var dark := mat(Color(0.12, 0.13, 0.16), 0.0, 0.4)
	for sx in [-1.0, 1.0]:
		box(bed, Vector3(0.04, 0.3, 1.3), Vector3(sx * 0.53, 1.0, 0.45), steel)
		for sz in [-1.0, 1.0]:
			pipe(bed, 0.09, 0.05, Vector3(sx * 0.42, 0.1, sz * 0.85 + 0.2), dark, "x")
			box(bed, Vector3(0.05, 0.24, 0.05), Vector3(sx * 0.42, 0.22, sz * 0.85 + 0.2), steel)
	box(bed, Vector3(0.1, 0.2, 0.04), Vector3(0.8, 1.62, -0.3), mat(Color(0.7, 0.9, 1.0), 0.6))
	box(bed, Vector3(0.012, 0.5, 0.012), Vector3(0.8, 1.35, -0.3), mat(Color(0.8, 0.9, 1.0)))
	box(bed, Vector3(0.5, 0.7, 0.5), Vector3(0.9, 0.35, -0.9), mat(Color(0.85, 0.88, 0.9), 0.0, 0.3))
	box(bed, Vector3(0.46, 0.02, 0.01), Vector3(0.9, 0.5, -0.64), dark)
	pipe(bed, 0.07, 0.16, Vector3(0.9, 0.78, -0.9), mat(Color(0.6, 0.85, 1.0), 0.2), "y")
	box(bed, Vector3(0.36, 0.2, 0.02), Vector3(0, 0.62, 0.0), mat(Color(0.95, 0.96, 1.0)), 0.0)


## A place at a table: plate, cup and cutlery, facing +Z.
static func place_setting(parent: Node3D, pos: Vector3, plate: Color) -> void:
	pipe(parent, 0.13, 0.02, pos + Vector3(0, 0.01, 0), mat(plate, 0.0, 0.2), "y")
	pipe(parent, 0.04, 0.08, pos + Vector3(0.2, 0.04, -0.1), mat(Color(0.9, 0.9, 0.95)), "y")
	box(parent, Vector3(0.015, 0.008, 0.16), pos + Vector3(-0.19, 0.005, 0.02), mat(Color(0.75, 0.77, 0.82), 0.0, 0.8))
	box(parent, Vector3(0.015, 0.008, 0.16), pos + Vector3(0.0, 0.005, 0.2), mat(Color(0.75, 0.77, 0.82), 0.0, 0.8))


## Serving counter dressing (counter built facing +Z, its top at y 1.06): sneeze guard, trays,
## a bread basket, and a fridge, an oven and an extractor hood on the wall behind.
static func serving_extras(counter: Node3D) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.9, 1.0, 0.18)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	box(counter, Vector3(4.6, 0.5, 0.03), Vector3(0, 1.75, 0.42), glass)
	for sx in [-2.3, 2.3]:
		box(counter, Vector3(0.04, 0.7, 0.04), Vector3(sx, 1.4, 0.42), mat(Color(0.6, 0.62, 0.68), 0.0, 0.7))
	for k in 5:
		box(counter, Vector3(0.5, 0.03, 0.38), Vector3(2.1, 1.1 + 0.035 * float(k), 0.1), mat(Color(0.7, 0.72, 0.76), 0.0, 0.6))
	box(counter, Vector3(0.42, 0.12, 0.3), Vector3(-2.25, 1.12, 0.1), mat(Color(0.65, 0.45, 0.25)))
	for k in 3:
		blob(counter, 0.07, Vector3(-2.35 + 0.1 * float(k), 1.2, 0.1), Color(0.85, 0.65, 0.35))
	# Behind the counter.
	solid(counter, Vector3(1.0, 2.0, 0.7), Vector3(-3.3, 1.0, -0.55))
	box(counter, Vector3(1.0, 2.0, 0.7), Vector3(-3.3, 1.0, -0.55), mat(Color(0.85, 0.88, 0.9), 0.0, 0.5))
	box(counter, Vector3(0.04, 0.6, 0.05), Vector3(-2.88, 1.3, -0.17), mat(Color(0.3, 0.32, 0.36), 0.0, 0.7))
	box(counter, Vector3(0.9, 0.02, 0.02), Vector3(-3.3, 1.55, -0.2), mat(Color(0.5, 0.52, 0.58)))
	solid(counter, Vector3(1.2, 1.0, 0.7), Vector3(3.3, 0.5, -0.55))
	box(counter, Vector3(1.2, 1.0, 0.7), Vector3(3.3, 0.5, -0.55), mat(Color(0.25, 0.27, 0.32), 0.0, 0.5))
	box(counter, Vector3(0.9, 0.5, 0.03), Vector3(3.3, 0.55, -0.19), mat(Color(1.0, 0.55, 0.2), 0.9))
	for k in 4:
		pipe(counter, 0.05, 0.05, Vector3(2.85 + 0.3 * float(k), 0.92, -0.2), mat(Color(0.6, 0.62, 0.68), 0.0, 0.7), "z")
	box(counter, Vector3(1.4, 0.5, 0.7), Vector3(3.3, 2.7, -0.55), mat(Color(0.5, 0.52, 0.58), 0.0, 0.7))
	box(counter, Vector3(0.4, 1.5, 0.4), Vector3(3.3, 3.7, -0.55), mat(Color(0.4, 0.42, 0.48), 0.0, 0.6))


## A long gun lying along local X, muzzle toward +X: stock, receiver, barrel, scope, magazine, power cell.
static func rifle(parent: Node3D, pos: Vector3, tint: Color) -> void:
	var holder := Node3D.new()
	holder.position = pos
	parent.add_child(holder)
	var steel := mat(Color(0.14, 0.15, 0.18), 0.0, 0.6)
	box(holder, Vector3(0.3, 0.09, 0.05), Vector3(-0.38, -0.01, 0), mat(Color(0.34, 0.25, 0.18)))
	box(holder, Vector3(0.36, 0.08, 0.06), Vector3(-0.05, 0.0, 0), steel)
	box(holder, Vector3(0.5, 0.032, 0.032), Vector3(0.38, 0.01, 0), steel)
	box(holder, Vector3(0.16, 0.045, 0.045), Vector3(0.0, 0.07, 0), mat(Color(0.2, 0.22, 0.26), 0.0, 0.5))
	box(holder, Vector3(0.07, 0.15, 0.05), Vector3(-0.1, -0.11, 0), steel)
	box(holder, Vector3(0.06, 0.1, 0.045), Vector3(-0.22, -0.09, 0), steel)
	box(holder, Vector3(0.07, 0.045, 0.07), Vector3(0.12, 0.01, 0), mat(tint, 1.4))


static func helmet(parent: Node3D, pos: Vector3, color: Color) -> void:
	blob(parent, 0.17, pos, color)
	box(parent, Vector3(0.22, 0.06, 0.1), pos + Vector3(0, -0.01, 0.12), mat(Color(0.3, 0.9, 1.0), 1.2))


## A pew's extras: end panels, a kneeler for the row behind and a hymn rack with books on its back.
static func pew_extras(parent: Node3D, cx: float, z: float) -> void:
	var wood := mat(Color(0.34, 0.22, 0.15))
	for sx in [-1.0, 1.0]:
		box(parent, Vector3(0.1, 1.05, 0.74), Vector3(cx + sx * 1.55, 0.52, z), wood)
		box(parent, Vector3(0.14, 0.06, 0.78), Vector3(cx + sx * 1.55, 1.06, z), mat(Color(0.28, 0.18, 0.12)))
	box(parent, Vector3(2.8, 0.1, 0.26), Vector3(cx, 0.1, z - 0.6), mat(Color(0.42, 0.1, 0.14)))
	box(parent, Vector3(2.6, 0.06, 0.1), Vector3(cx, 0.98, z - 0.22), wood)
	for k in 6:
		box(parent, Vector3(0.18, 0.1, 0.08), Vector3(cx - 1.0 + 0.4 * float(k), 1.04, z - 0.22), mat(Color.from_hsv(0.02 * float(k), 0.6, 0.55)))


static func altar_dress(parent: Node3D, pos: Vector3) -> void:
	box(parent, Vector3(2.7, 0.04, 1.0), pos + Vector3(0, 0.52, 0), mat(Color(0.95, 0.92, 0.85)))
	box(parent, Vector3(2.74, 0.04, 0.06), pos + Vector3(0, 0.5, 0.5), mat(Color(0.9, 0.7, 0.2), 0.5))
	for sx in [-1.0, 1.0]:
		pipe(parent, 0.04, 0.5, pos + Vector3(sx * 0.9, 0.8, 0), mat(Color(0.9, 0.75, 0.3), 0.0, 0.8), "y")
		pipe(parent, 0.035, 0.12, pos + Vector3(sx * 0.9, 1.1, 0), mat(Color(1.0, 0.85, 0.5), 2.0), "y")
	box(parent, Vector3(0.5, 0.05, 0.35), pos + Vector3(0, 0.57, 0), mat(Color(0.5, 0.12, 0.14)), 0.2)
	box(parent, Vector3(0.44, 0.02, 0.3), pos + Vector3(0, 0.6, 0), mat(Color(0.96, 0.95, 0.9)), 0.2)


static func glass_frame(parent: Node3D, pos: Vector3) -> void:
	var dark := mat(Color(0.16, 0.13, 0.12), 0.0, 0.4)
	box(parent, Vector3(0.1, 3.8, 1.5), pos + Vector3(0, 0, 0), dark)
	box(parent, Vector3(0.06, 0.05, 1.2), pos + Vector3(-0.0, 1.1, 0), dark)
	box(parent, Vector3(0.06, 0.05, 1.2), pos + Vector3(-0.0, 0.0, 0), dark)
	box(parent, Vector3(0.06, 3.4, 0.05), pos + Vector3(-0.0, 0.0, 0), dark)


static func chandelier(parent: Node3D, pos: Vector3, radius: float) -> void:
	var gold := mat(Color(0.8, 0.65, 0.3), 0.0, 0.8)
	pipe(parent, 0.02, 1.4, pos + Vector3(0, 0.7, 0), gold, "y")
	ring(parent, radius, 0.04, pos, gold, 1.0)
	for k in 8:
		var a := TAU * float(k) / 8.0
		var p := pos + Vector3(cos(a) * radius, 0.09, sin(a) * radius)
		pipe(parent, 0.025, 0.12, p, mat(Color(0.95, 0.92, 0.85)), "y")
		blob(parent, 0.035, p + Vector3(0, 0.1, 0), Color(1.0, 0.8, 0.4)).material_override = mat(Color(1.0, 0.8, 0.4), 2.4)


static func microscope(parent: Node3D, pos: Vector3) -> void:
	var body := mat(Color(0.12, 0.14, 0.2), 0.0, 0.5)
	box(parent, Vector3(0.2, 0.03, 0.26), pos + Vector3(0, 0.015, 0), body)
	box(parent, Vector3(0.04, 0.3, 0.05), pos + Vector3(0, 0.18, -0.08), body)
	pipe(parent, 0.03, 0.16, pos + Vector3(0, 0.3, 0.0), mat(Color(0.7, 0.72, 0.78), 0.0, 0.8), "y")
	box(parent, Vector3(0.12, 0.012, 0.1), pos + Vector3(0, 0.1, 0.02), mat(Color(0.5, 0.55, 0.6)))


static func beaker(parent: Node3D, pos: Vector3, liquid: Color, height: float = 0.16) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.8, 0.95, 1.0, 0.25)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pipe(parent, 0.05, height, pos + Vector3(0, height * 0.5, 0), glass, "y")
	pipe(parent, 0.045, height * 0.6, pos + Vector3(0, height * 0.3, 0), mat(liquid, 0.9), "y")


static func valve_wheel(parent: Node3D, pos: Vector3, yaw: float, color: Color) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.22
	mesh.outer_radius = 0.29
	mesh.rings = 14
	mesh.ring_segments = 5
	mesh.material = mat(color, 0.0, 0.5)
	var wheel := MeshInstance3D.new()
	wheel.mesh = mesh
	wheel.position = pos
	wheel.rotation = Vector3(PI * 0.5, yaw, 0)
	parent.add_child(wheel)
	box(parent, Vector3(0.5, 0.06, 0.06), pos, mat(color, 0.0, 0.5), yaw + PI * 0.5)
