extends RefCounted
## Stage 111: detailed geometry for the outdoors. A leaf script (no dependencies).
## Everything a building or structure is dressed with (frames, mullions, sills, roofs, railings,
## ribs, bands) is collected in a `Batch`, which merges all the boxes and cylinders of one material
## into a single mesh, so a fully detailed house or tower costs only a handful of draw calls.
## None of it has collision; the plain solid body underneath stays the physical shape.

static var _mats: Dictionary = {}
## Stage 113: glowing materials that follow the time of day (windows, lamps) and the soft light
## pools lamps throw on the ground. `set_night` is called by the world environment.
static var _lit: Array = []
static var _pools: Array = []


## Stage 121: every emissive surface is this much dimmer than its nominal energy.
const GLOW_SCALE := 0.6


static func mat(color: Color, glow: float = 0.0, metallic: float = 0.0, rough: float = 0.75) -> StandardMaterial3D:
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
		m.emission_energy_multiplier = glow * GLOW_SCALE
	_mats[key] = m
	return m


## A glowing material that is dim by day and bright at night.
static func lit(color: Color, day_energy: float = 0.1, night_energy: float = 1.6) -> StandardMaterial3D:
	var key := "lit_%s_%s_%s" % [color.to_html(true), day_energy, night_energy]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color.darkened(0.55)
	m.roughness = 0.5
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = day_energy
	_mats[key] = m
	_lit.append({"m": m, "day": day_energy, "night": night_energy})
	return m


## A soft additive pool of light for the ground under a lamp. Invisible by day.
static func pool(color: Color, max_alpha: float = 0.2) -> StandardMaterial3D:
	var key := "pool_%s_%s" % [color.to_html(true), max_alpha]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, 0.0)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mats[key] = m
	_pools.append({"m": m, "color": color, "alpha": max_alpha})
	return m


## 0 in daylight to 1 at night: brightens windows and lamps and fades the light pools in.
static func set_night(amount: float) -> void:
	var n := clampf(amount, 0.0, 1.0)
	for entry in _lit:
		var m: StandardMaterial3D = entry["m"]
		m.emission_energy_multiplier = lerpf(float(entry["day"]), float(entry["night"]), n) * GLOW_SCALE
	for entry2 in _pools:
		var pm: StandardMaterial3D = entry2["m"]
		var c: Color = entry2["color"]
		pm.albedo_color = Color(c.r, c.g, c.b, float(entry2["alpha"]) * n * 0.7)


## Bloom and colour grading for an environment (the same look indoors and out).
static func polish(env: Environment, glow_on: bool, night: float = 0.0) -> void:
	env.glow_enabled = glow_on
	# Stage 121: softer bloom (was 0.9 / 1.0 / 0.04 / 1.0): the compound was washing out.
	env.glow_intensity = 0.45
	env.glow_strength = 0.7
	env.glow_bloom = 0.015
	env.glow_hdr_threshold = 1.6
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true
	env.adjustment_contrast = lerpf(1.08, 1.14, night)
	env.adjustment_saturation = lerpf(1.12, 0.92, night)


## Collects primitives per material and turns them into one mesh per material.
class Batch extends RefCounted:
	var _parts: Dictionary = {}

	func _put(material: Material, mesh: Mesh, xf: Transform3D) -> void:
		if not _parts.has(material):
			var fresh := SurfaceTool.new()
			fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
			_parts[material] = fresh
		var surf: SurfaceTool = _parts[material]
		surf.append_from(mesh, 0, xf)

	## A box centred on `pos`.
	func box(material: Material, pos: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void:
		var mesh := BoxMesh.new()
		mesh.size = size
		_put(material, mesh, Transform3D(basis, pos))

	## A cylinder (or frustum when `top_radius` is given) centred on `pos`.
	func cyl(material: Material, pos: Vector3, radius: float, height: float, sides: int = 8, top_radius: float = -1.0) -> void:
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = radius
		mesh.top_radius = radius if top_radius < 0.0 else top_radius
		mesh.height = height
		mesh.radial_segments = sides
		mesh.rings = 1
		_put(material, mesh, Transform3D(Basis.IDENTITY, pos))

	## A cylinder lying along Z (a barrel, an axle) or along X (a wheel's tyre), centred on `pos`.
	func tube_z(material: Material, pos: Vector3, radius: float, length: float, sides: int = 8) -> void:
		var mesh := CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = radius
		mesh.height = length
		mesh.radial_segments = sides
		mesh.rings = 1
		_put(material, mesh, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), pos))

	func tube_x(material: Material, pos: Vector3, radius: float, length: float, sides: int = 8) -> void:
		var mesh := CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = radius
		mesh.height = length
		mesh.radial_segments = sides
		mesh.rings = 1
		_put(material, mesh, Transform3D(Basis(Vector3.BACK, PI * 0.5), pos))

	## A cone along Z with its point toward -Z (a missile nose), base centred on `pos`.
	func cone_z(material: Material, pos: Vector3, radius: float, length: float, sides: int = 8) -> void:
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.0
		mesh.bottom_radius = radius
		mesh.height = length
		mesh.radial_segments = sides
		mesh.rings = 1
		_put(material, mesh, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), pos + Vector3(0.0, 0.0, -length * 0.5)))

	## A gable prism: ridge along Z, cross-section `size.x` wide and `size.y` tall.
	func prism(material: Material, pos: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void:
		var mesh := PrismMesh.new()
		mesh.size = size
		_put(material, mesh, Transform3D(basis, pos))

	## A thin ring lying flat (a rail, a band, a rim) of centre radius `radius`.
	func ring(material: Material, pos: Vector3, radius: float, thickness: float, segments: int = 24) -> void:
		var mesh := TorusMesh.new()
		mesh.inner_radius = radius - thickness
		mesh.outer_radius = radius + thickness
		mesh.rings = segments
		mesh.ring_segments = 4
		_put(material, mesh, Transform3D(Basis.IDENTITY, pos))

	func ball(material: Material, pos: Vector3, radius: float) -> void:
		var mesh := SphereMesh.new()
		mesh.radius = radius
		mesh.height = radius * 2.0
		mesh.radial_segments = 8
		mesh.rings = 4
		_put(material, mesh, Transform3D(Basis.IDENTITY, pos))

	## Stage 116: a lofted body along Z (a fuselage, a canopy, a pod). Each section is
	## Vector4(z, half_width, half_height, centre_y); neighbouring sections are joined by
	## flat-shaded quads around an n-sided ring. `x` shifts the whole body sideways.
	func loft(material: Material, sections: Array, sides: int = 10, x: float = 0.0) -> void:
		if sections.size() < 2:
			return
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in sections.size() - 1:
			var s0: Vector4 = sections[i]
			var s1: Vector4 = sections[i + 1]
			for k in sides:
				var a0 := TAU * float(k) / float(sides)
				var a1 := TAU * float(k + 1) / float(sides)
				var p00 := Vector3(x + cos(a0) * s0.y, s0.w + sin(a0) * s0.z, s0.x)
				var p01 := Vector3(x + cos(a1) * s0.y, s0.w + sin(a1) * s0.z, s0.x)
				var p10 := Vector3(x + cos(a0) * s1.y, s1.w + sin(a0) * s1.z, s1.x)
				var p11 := Vector3(x + cos(a1) * s1.y, s1.w + sin(a1) * s1.z, s1.x)
				var centre := Vector3(x, (s0.w + s1.w) * 0.5, (s0.x + s1.x) * 0.5)
				_tri(st, p00, p10, p11, centre)
				_tri(st, p00, p11, p01, centre)
		st.generate_normals()
		_put(material, st.commit(), Transform3D.IDENTITY)

	## One triangle wound so that its front face points away from `centre`.
	func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, centre: Vector3) -> void:
		var n := (b - a).cross(c - a)
		if n.length_squared() < 0.0000001:
			return
		var out := ((a + b + c) / 3.0 - centre)
		if n.dot(out) > 0.0:
			var t := b
			b = c
			c = t
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)

	## Builds one mesh per material under `parent`.
	func flush(parent: Node) -> void:
		for material in _parts:
			var instance := MeshInstance3D.new()
			instance.mesh = (_parts[material] as SurfaceTool).commit()
			instance.material_override = material
			parent.add_child(instance)
		_parts = {}


## A box placed in a wall's own space: `yaw` is the direction the wall faces (outward),
## `local` is x along the wall, y up, z out from the wall surface.
static func wall_box(b: Batch, material: Material, origin: Vector3, yaw: float, local: Vector3, size: Vector3) -> void:
	var basis := Basis(Vector3.UP, yaw)
	b.box(material, origin + basis * local, size, basis)


## A framed window on a wall surface. `origin` is its centre on the wall. With `with_glass`
## false only the frame, mullions and sill are drawn (for a lit strip that is already there).
static func window(b: Batch, trim: Material, glass: Material, origin: Vector3, yaw: float, w: float, h: float, with_glass: bool = true) -> void:
	if with_glass:
		wall_box(b, glass, origin, yaw, Vector3(0.0, 0.0, 0.02), Vector3(w, h, 0.06))
	wall_box(b, trim, origin, yaw, Vector3(0.0, h * 0.5 + 0.05, 0.07), Vector3(w + 0.2, 0.1, 0.14))
	wall_box(b, trim, origin, yaw, Vector3(0.0, -h * 0.5 - 0.05, 0.07), Vector3(w + 0.2, 0.1, 0.14))
	wall_box(b, trim, origin, yaw, Vector3(w * 0.5 + 0.05, 0.0, 0.07), Vector3(0.1, h, 0.14))
	wall_box(b, trim, origin, yaw, Vector3(-w * 0.5 - 0.05, 0.0, 0.07), Vector3(0.1, h, 0.14))
	wall_box(b, trim, origin, yaw, Vector3(0.0, 0.0, 0.08), Vector3(0.05, h, 0.06))
	wall_box(b, trim, origin, yaw, Vector3(0.0, 0.0, 0.08), Vector3(w, 0.05, 0.06))
	wall_box(b, trim, origin, yaw, Vector3(0.0, -h * 0.5 - 0.12, 0.14), Vector3(w + 0.4, 0.07, 0.3))


## A door frame with a lintel, a step and a lamp. `origin` is the centre of the doorway on the wall.
static func door_frame(b: Batch, trim: Material, lamp: Material, origin: Vector3, yaw: float, w: float, h: float) -> void:
	wall_box(b, trim, origin, yaw, Vector3(0.0, h * 0.5 + 0.1, 0.1), Vector3(w + 0.5, 0.2, 0.22))
	wall_box(b, trim, origin, yaw, Vector3(w * 0.5 + 0.1, 0.0, 0.1), Vector3(0.2, h, 0.22))
	wall_box(b, trim, origin, yaw, Vector3(-w * 0.5 - 0.1, 0.0, 0.1), Vector3(0.2, h, 0.22))
	wall_box(b, trim, origin, yaw, Vector3(0.0, -h * 0.5 + 0.07, 0.4), Vector3(w + 0.7, 0.14, 0.7))
	wall_box(b, lamp, origin, yaw, Vector3(0.0, h * 0.5 + 0.35, 0.12), Vector3(0.32, 0.14, 0.1))


## Dresses a house (a solid box `w` wide, `d` deep and `h` tall standing on the ground, front wall
## on -Z with a lit window strip at x = -0.22w and a door at x = +0.22w). `variant` 0 to 2 picks the roof.
static func house(parent: Node3D, w: float, d: float, h: float, trim_col: Color, roof_col: Color, lit_col: Color, variant: int) -> void:
	var b := Batch.new()
	var trim := mat(trim_col, 0.0, 0.2, 0.6)
	var roof := mat(roof_col, 0.0, 0.1, 0.8)
	var glass := lit(lit_col, 0.1, 1.3)
	var dim := mat(Color(0.1, 0.18, 0.25), 0.25)
	var lamp := lit(Color(1.0, 0.8, 0.4), 0.15, 2.0)
	var spill := pool(Color(1.0, 0.8, 0.4), 0.22)
	b.cyl(spill, Vector3(w * 0.22, 0.06, -d * 0.5 - 1.3), 1.5, 0.02, 14)
	b.box(trim, Vector3(0.0, 0.25, 0.0), Vector3(w + 0.2, 0.5, d + 0.2))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			b.box(trim, Vector3(sx * w * 0.5, h * 0.5, sz * d * 0.5), Vector3(0.3, h, 0.3))
	# Front: frame the lit strip and the door, then the upper storeys.
	window(b, trim, glass, Vector3(-w * 0.22, 1.7, -d * 0.5), PI, w * 0.3, 0.8, false)
	door_frame(b, trim, lamp, Vector3(w * 0.22, 1.2, -d * 0.5), PI, 1.0, 2.2)
	b.box(roof, Vector3(w * 0.22, 2.75, -d * 0.5 - 0.5), Vector3(2.0, 0.1, 1.0))
	for post in [-0.85, 0.85]:
		b.box(trim, Vector3(w * 0.22 + post, 1.4, -d * 0.5 - 0.95), Vector3(0.1, 2.8, 0.1))
	var storey := 1
	while 1.7 + 3.3 * float(storey) + 0.6 < h - 0.2:
		var y := 1.7 + 3.3 * float(storey)
		for fx in [-0.22, 0.22]:
			window(b, trim, glass if (storey + int(fx * 10.0)) % 2 == 0 else dim, Vector3(w * float(fx), y, -d * 0.5), PI, 1.1, 1.0)
		storey += 1
	# Sides and back.
	for side in [-1.0, 1.0]:
		var yaw := PI * 0.5 * float(side)
		for fz in [-0.22, 0.22]:
			window(b, trim, dim, Vector3(w * 0.5 * float(side), 1.9, d * float(fz)), yaw, 0.9, 0.9)
			if h > 6.0:
				window(b, trim, glass, Vector3(w * 0.5 * float(side), 5.0, d * float(fz)), yaw, 0.9, 0.9)
	window(b, trim, dim, Vector3(0.0, 1.9, d * 0.5), 0.0, 1.2, 0.9)
	# Roof: the plain slab at h .. h + 0.3 is already there.
	var top := h + 0.3
	match variant % 3:
		0:
			var rise := w * 0.28
			b.prism(roof, Vector3(0.0, top + rise * 0.5, 0.0), Vector3(w + 0.7, rise, d + 0.7))
			b.box(trim, Vector3(0.0, top + rise + 0.05, 0.0), Vector3(0.18, 0.12, d + 0.8))
		1:
			for edge in [-1.0, 1.0]:
				b.box(trim, Vector3(0.0, top + 0.25, edge * (d * 0.5 + 0.15)), Vector3(w + 0.6, 0.5, 0.2))
				b.box(trim, Vector3(edge * (w * 0.5 + 0.15), top + 0.25, 0.0), Vector3(0.2, 0.5, d + 0.6))
			b.box(roof, Vector3(-w * 0.2, top + 0.45, d * 0.1), Vector3(1.6, 0.9, 1.2))
			b.box(roof, Vector3(w * 0.05, top + 0.35, -d * 0.15), Vector3(1.2, 0.7, 1.0))
			b.cyl(trim, Vector3(w * 0.3, top + 0.55, -d * 0.2), 0.22, 1.1, 8)
			b.cyl(trim, Vector3(-w * 0.3, top + 1.1, d * 0.25), 0.03, 2.2, 4)
		_:
			var rise2 := w * 0.16
			b.prism(roof, Vector3(0.0, top + rise2 * 0.5, 0.0), Vector3(w + 0.7, rise2, d + 0.7))
			b.cyl(trim, Vector3(-w * 0.2, top + rise2 + 0.15, -d * 0.1), 0.2, 0.5, 8)
	b.flush(parent)


## Dresses the town hall (a `w` by `d` by `h` hall whose door, `door` wide, is in the -Z wall).
static func hall(parent: Node3D, w: float, d: float, h: float, door: float, trim_col: Color, roof_col: Color, lit_col: Color) -> void:
	var b := Batch.new()
	var trim := mat(trim_col, 0.0, 0.2, 0.6)
	var roof := mat(roof_col, 0.0, 0.1, 0.8)
	var glass := lit(lit_col, 0.1, 1.3)
	var lamp := lit(Color(1.0, 0.8, 0.4), 0.15, 2.0)
	var spill := pool(Color(1.0, 0.8, 0.4), 0.22)
	b.cyl(spill, Vector3(0.0, 0.06, -d * 0.5 - 2.2), 2.6, 0.02, 16)
	b.box(trim, Vector3(0.0, 0.2, 0.0), Vector3(w + 0.3, 0.4, d + 0.3))
	b.box(trim, Vector3(0.0, h - 0.15, 0.0), Vector3(w + 0.45, 0.3, d + 0.45))
	for edge in [-1.0, 1.0]:
		b.box(trim, Vector3(0.0, h + 0.65, edge * (d * 0.5 + 0.4)), Vector3(w + 0.8, 0.5, 0.18))
		b.box(trim, Vector3(edge * (w * 0.5 + 0.4), h + 0.65, 0.0), Vector3(0.18, 0.5, d + 0.8))
	door_frame(b, trim, lamp, Vector3(0.0, (h - 1.0) * 0.5, -d * 0.5), PI, door, h - 1.0)
	for sx in [-1.0, 1.0]:
		b.cyl(trim, Vector3(sx * (door * 0.5 + 0.9), h * 0.5, -d * 0.5 - 1.6), 0.22, h - 0.2, 10)
		b.box(trim, Vector3(sx * (door * 0.5 + 1.5), h * 0.5, -d * 0.5 - 0.05), Vector3(0.45, h, 0.15))
	b.box(roof, Vector3(0.0, h - 0.5, -d * 0.5 - 1.6), Vector3(door + 2.8, 0.2, 3.4))
	for k in 4:
		var z := -d * 0.5 + d * (float(k) + 0.5) / 4.0
		for side in [-1.0, 1.0]:
			window(b, trim, glass, Vector3(w * 0.5 * float(side), 1.9, z), PI * 0.5 * float(side), 1.2, 1.4)
	for fx in [-0.3, 0.0, 0.3]:
		window(b, trim, glass, Vector3(w * float(fx), 1.9, d * 0.5), 0.0, 1.4, 1.4)
	for fx2 in [-0.3, 0.3]:
		window(b, trim, glass, Vector3(w * float(fx2), 1.9, -d * 0.5), PI, 1.4, 1.4)
	# A stepped roof lantern over the lit cube already on the roof.
	b.prism(roof, Vector3(0.0, h + 1.65, 0.0), Vector3(2.2, 0.9, 2.2))
	b.flush(parent)


## The lighthouse tower: plinth, ribs, bands, slit windows, a door, the gallery with its railing,
## the lantern room frame and the roof finial. Built at the tower's own unit size.
static func lighthouse(parent: Node3D) -> void:
	var b := Batch.new()
	var dark := mat(Color(0.07, 0.11, 0.2), 0.0, 0.3, 0.6)
	var trim := mat(Color(0.14, 0.24, 0.4), 0.0, 0.4, 0.5)
	var slit := lit(Color(0.3, 0.88, 1.0), 0.8, 1.6)
	var warm := lit(Color(1.0, 0.8, 0.4), 0.3, 2.0)
	var spill := pool(Color(1.0, 0.8, 0.4), 0.2)
	b.cyl(trim, Vector3(0.0, 0.25, 0.0), 3.4, 0.3, 24)
	b.cyl(dark, Vector3(0.0, 0.5, 0.0), 2.9, 0.2, 24)
	var tilt := atan(0.8 / 10.0)
	for k1 in 8:
		var a := TAU * (float(k1) + 0.5) / 8.0
		var basis := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -tilt)
		b.box(trim, Vector3(sin(a) * 2.1, 5.0, cos(a) * 2.1), Vector3(0.14, 10.0, 0.22), basis)
	for y in [0.7, 3.0, 5.8, 8.6, 9.8]:
		var r := lerpf(2.4, 1.6, float(y) / 10.0) + 0.1
		b.cyl(trim, Vector3(0.0, float(y), 0.0), r, 0.2, 24)
	for k2 in 6:
		var a2 := deg_to_rad(40.0 + 62.0 * float(k2))
		var y2 := 1.1 + 1.55 * float(k2)
		var r2 := lerpf(2.4, 1.6, y2 / 10.0)
		var basis2 := Basis(Vector3.UP, a2)
		b.box(trim, Vector3(sin(a2) * r2, y2, cos(a2) * r2), Vector3(0.44, 0.94, 0.1), basis2)
		b.box(slit, Vector3(sin(a2) * (r2 + 0.03), y2, cos(a2) * (r2 + 0.03)), Vector3(0.3, 0.8, 0.1), basis2)
	# Door on the +X side, above the plinth.
	var dr := lerpf(2.4, 1.6, 0.15)
	var dbasis := Basis(Vector3.UP, PI * 0.5)
	b.box(dark, Vector3(dr, 1.55, 0.0), Vector3(0.2, 1.9, 1.1), dbasis)
	b.box(trim, Vector3(dr, 2.6, 0.0), Vector3(0.3, 0.2, 1.5), dbasis)
	b.box(trim, Vector3(dr, 1.55, 0.65), Vector3(0.3, 1.9, 0.2), dbasis)
	b.box(trim, Vector3(dr, 1.55, -0.65), Vector3(0.3, 1.9, 0.2), dbasis)
	b.box(warm, Vector3(dr, 2.85, 0.0), Vector3(0.12, 0.14, 0.34), dbasis)
	# Gallery: a flared corbel under the deck, then posts and two rails.
	b.cyl(dark, Vector3(0.0, 9.85, 0.0), 1.7, 0.5, 24, 2.25)
	for k3 in 20:
		var a3 := TAU * float(k3) / 20.0
		b.box(trim, Vector3(sin(a3) * 2.22, 10.65, cos(a3) * 2.22), Vector3(0.06, 0.6, 0.06))
	b.ring(trim, Vector3(0.0, 10.97, 0.0), 2.22, 0.03, 32)
	b.ring(trim, Vector3(0.0, 10.66, 0.0), 2.22, 0.02, 32)
	# Lantern room: mullions, a base ring and a roof rim, a finial and a lightning rod.
	for k4 in 8:
		var a4 := TAU * float(k4) / 8.0
		b.box(trim, Vector3(sin(a4) * 0.93, 11.1, cos(a4) * 0.93), Vector3(0.06, 1.5, 0.06))
	b.ring(trim, Vector3(0.0, 10.4, 0.0), 0.93, 0.04, 24)
	b.ring(trim, Vector3(0.0, 11.8, 0.0), 0.93, 0.04, 24)
	b.ring(dark, Vector3(0.0, 11.85, 0.0), 1.3, 0.06, 24)
	b.ball(trim, Vector3(0.0, 13.1, 0.0), 0.14)
	b.cyl(trim, Vector3(0.0, 13.6, 0.0), 0.025, 1.0, 4)
	# Floodlights around the foot.
	for k5 in 4:
		var a5 := PI * 0.25 + PI * 0.5 * float(k5)
		b.cyl(trim, Vector3(sin(a5) * 4.2, 1.0, cos(a5) * 4.2), 0.06, 2.0, 6)
		b.box(warm, Vector3(sin(a5) * 4.2, 2.05, cos(a5) * 4.2), Vector3(0.3, 0.12, 0.3), Basis(Vector3.UP, a5))
		b.cyl(spill, Vector3(sin(a5) * 4.2, 0.11, cos(a5) * 4.2), 2.4, 0.02, 14)
	b.flush(parent)
