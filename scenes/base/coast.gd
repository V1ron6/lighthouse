extends Node3D
## Stage 84: a sea to the south of the lighthouse. Between bearings 72 and 94 degrees (south is
## 90) the plains end in a sandy shore 2.4 km from the lighthouse, with rocks, a foam line, a
## shallow sea out to 10 km, a pier with three moored boats, a breakwater, and the Harbour Light
## standing on a pile of rocks at its end (red and green lamps on the breakwater). The sea is a
## visual sheet 0.3 m above the plains (the same water shader as the lakes): nothing drives
## there and it is not solid, so it is only walked into as shallows.

const FarColonies := preload("res://scenes/base/far_colonies.gd")
const PropBatch := preload("res://scripts/prop_batch.gd")
const CoastRing := preload("res://scripts/coast_ring.gd")

const A0 := 72.0
const A1 := 94.0
const SHORE := 2400.0
const FAR := 10000.0
const SEA_Y := 0.3
const PIER_ANGLE := 83.0


static func at(angle_deg: float, radius: float, y: float = 0.0) -> Vector3:
	var a := deg_to_rad(angle_deg)
	return Vector3(cos(a) * radius, y, sin(a) * radius)


func _ready() -> void:
	_sea()
	_beach()
	_harbour()
	_start_sounds()


## Quiet surf and the odd gull. Only the base scene has a coast, so these stop with it.
func _start_sounds() -> void:
	var surf := Timer.new()
	surf.wait_time = 5.5
	surf.autostart = true
	surf.timeout.connect(func(): Sfx.play("wave", -22.0))
	add_child(surf)
	var gulls := Timer.new()
	gulls.wait_time = 11.0
	gulls.autostart = true
	gulls.timeout.connect(func():
		gulls.wait_time = randf_range(8.0, 22.0)
		Sfx.play("gull", -24.0))
	add_child(gulls)


## Stage 119: a bay, not a wedge. The water starts at the harbour beach and widens, with wandering
## banks, until it runs out into the ocean at the shoreline (ocean.gd).
func _bay_point(r: float, u: float, extra: float = 0.0, y: float = SEA_Y) -> Vector3:
	var w := CoastRing.bay_width(r) + extra * signf(u)
	var half := rad_to_deg(asin(clampf(w / r, 0.0, 0.95)))
	var a := CoastRing.BAY_C + u * half
	var rr := minf(r, CoastRing.shore_radius(a))
	return at(a, rr, y)


func _sea() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 130
	var cols := 24
	for k in rings:
		var r0 := lerpf(SHORE, CoastRing.BAY_END, float(k) / float(rings))
		var r1 := lerpf(SHORE, CoastRing.BAY_END, float(k + 1) / float(rings))
		for c in cols:
			var u0 := -1.0 + 2.0 * float(c) / float(cols)
			var u1 := -1.0 + 2.0 * float(c + 1) / float(cols)
			var p00 := _bay_point(r0, u0)
			var p01 := _bay_point(r0, u1)
			var p10 := _bay_point(r1, u0)
			var p11 := _bay_point(r1, u1)
			for v in [p00, p10, p11, p00, p11, p01]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	var shader := Shader.new()
	shader.code = FarColonies.WATER_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 40000.0
	add_child(mi)
	_bay_banks()


## Sand and foam along both banks of the bay, and rocks scattered on them.
func _bay_banks() -> void:
	var sand := SurfaceTool.new()
	sand.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foam := SurfaceTool.new()
	foam.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 260
	for side in [-1.0, 1.0]:
		for k in rings:
			var r0 := lerpf(SHORE, CoastRing.BAY_END, float(k) / float(rings))
			var r1 := lerpf(SHORE, CoastRing.BAY_END, float(k + 1) / float(rings))
			if r1 > CoastRing.shore_radius(CoastRing.BAY_C + side * CoastRing.bay_half_angle(r1)) - 30.0:
				break
			_quad(sand, _bay_point(r0, side, 26.0, 0.06), _bay_point(r0, side, -2.0, 0.06), _bay_point(r1, side, 26.0, 0.06), _bay_point(r1, side, -2.0, 0.06))
			_quad(foam, _bay_point(r0, side, 2.0, SEA_Y + 0.03), _bay_point(r0, side, -6.0, SEA_Y + 0.03), _bay_point(r1, side, 2.0, SEA_Y + 0.03), _bay_point(r1, side, -6.0, SEA_Y + 0.03))
	_flat(sand, Color(0.72, 0.64, 0.45), "sand", 30000.0)
	_flat(foam, Color(0.9, 0.97, 1.0), "foam", 30000.0)
	var b := PropBatch.new()
	b.colour("rock", Color(0.38, 0.38, 0.42))
	var rng := RandomNumberGenerator.new()
	rng.seed = 8383
	for i in 160:
		var r := rng.randf_range(SHORE + 300.0, 17500.0)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var p := _bay_point(r, side, rng.randf_range(-20.0, 60.0), 0.0)
		var size := rng.randf_range(2.0, 8.0)
		b.sphere("rock", p + Vector3(0.0, size * 0.15, 0.0), size, Vector3(1.0, rng.randf_range(0.4, 0.8), rng.randf_range(0.7, 1.2)), 6)
	b.flush(self, 20000.0)


## A strip between two polylines' worth of points: (a0, b0) at the near ring, (a1, b1) at the far one.
func _quad(st: SurfaceTool, a0: Vector3, b0: Vector3, a1: Vector3, b1: Vector3) -> void:
	for v in [a0, a1, b1, a0, b1, b0]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)


func _beach() -> void:
	var b := PropBatch.new()
	b.colour("sand", Color(0.72, 0.64, 0.45))
	b.colour("wet", Color(0.5, 0.45, 0.33))
	b.colour("glow_foam", Color(0.9, 0.97, 1.0))
	b.colour("rock", Color(0.38, 0.38, 0.42))
	var st_sand := SurfaceTool.new()
	st_sand.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_foam := SurfaceTool.new()
	st_foam.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := int(A1 - A0)
	for i in steps:
		var a0 := A0 + float(i)
		var a1 := a0 + 1.0
		_strip(st_sand, a0, a1, SHORE - 90.0, SHORE + 4.0, 0.06)
		_strip(st_sand, a0, a1, SHORE - 14.0, SHORE + 4.0, 0.09)
		_strip(st_foam, a0, a1, SHORE + 1.0, SHORE + 5.0, SEA_Y + 0.03)
	_flat(st_sand, Color(0.72, 0.64, 0.45), "sand")
	_flat(st_foam, Color(0.9, 0.97, 1.0), "foam")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in 70:
		var a := rng.randf_range(A0 + 1.0, A1 - 1.0)
		var r := SHORE + rng.randf_range(-40.0, 70.0)
		if absf(a - PIER_ANGLE) < 1.2:
			continue
		var size := rng.randf_range(2.0, 8.0)
		b.sphere("rock", at(a, r, size * 0.15), size, Vector3(1.0, rng.randf_range(0.4, 0.8), rng.randf_range(0.7, 1.2)), 6)
	b.flush(self, 12000.0)


## One flat ring segment between two bearings and two radii.
func _strip(st: SurfaceTool, a0: float, a1: float, r0: float, r1: float, y: float) -> void:
	var p00 := at(a0, r0, y)
	var p01 := at(a1, r0, y)
	var p10 := at(a0, r1, y)
	var p11 := at(a1, r1, y)
	for v in [p00, p10, p11, p00, p11, p01]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)


func _flat(st: SurfaceTool, color: Color, kind: String, far: float = 12000.0) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if kind == "foam":
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 0.5
		m.albedo_color.a = 0.7
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = far
	add_child(mi)


func _harbour() -> void:
	var b := PropBatch.new()
	b.colour("wood", Color(0.42, 0.3, 0.2))
	b.colour("steel", Color(0.3, 0.34, 0.4))
	b.colour("white", Color(0.9, 0.92, 0.94))
	b.colour("red", Color(0.75, 0.2, 0.18))
	b.colour("blue", Color(0.2, 0.4, 0.7))
	b.colour("yellow", Color(0.9, 0.7, 0.2))
	b.colour("rock", Color(0.34, 0.34, 0.38))
	b.colour("dark", Color(0.1, 0.11, 0.13))
	b.colour("glow_red", Color(1.0, 0.2, 0.15))
	b.colour("glow_green", Color(0.2, 1.0, 0.35))
	b.colour("glow_amber", Color(1.0, 0.8, 0.4))
	var base := at(PIER_ANGLE, SHORE)
	var inland := -base.normalized()  # toward the lighthouse
	var out := base.normalized()
	var side := Vector3(-out.z, 0.0, out.x)
	var yaw := atan2(-out.x, -out.z)
	# Pier: deck and posts running from the shore out to sea.
	var length := 140.0
	var mid := base + out * (length * 0.5 - 20.0)
	b.box("wood", Vector3(mid.x, 0.9, mid.z), Vector3(7.0, 0.4, length), yaw, true)
	for i in 15:
		var along := base + out * (-20.0 + float(i) * 10.0)
		for sgn in [-1.0, 1.0]:
			b.cyl("wood", along + side * 3.4 * sgn, 0.3, 1.6, 6)
		if i % 3 == 0:
			var lamp := along + side * 3.4
			b.cyl("steel", lamp, 0.1, 4.0, 6)
			b.box("glow_amber", lamp + Vector3(0.0, 4.0, 0.0), Vector3(0.6, 0.2, 0.6))
	# Three boats moored along the pier.
	for k in 3:
		var bp := base + out * (30.0 + float(k) * 36.0) + side * (7.5 if k % 2 == 0 else -7.5)
		var hull_col: String = ["red", "blue", "yellow"][k]
		b.box(hull_col, Vector3(bp.x, 0.1, bp.z), Vector3(3.2, 1.2, 10.0 + float(k) * 1.5), yaw)
		b.box("white", Vector3(bp.x, 1.3, bp.z) + out * -1.0, Vector3(2.4, 1.6, 3.6), yaw)
		b.cyl("steel", Vector3(bp.x, 1.3, bp.z) + out * 1.5, 0.08, 6.0, 6)
	# Breakwater: a long rock wall bending out from the pier's end, with red and green lamps.
	var wall_start := base + out * 120.0 + side * 10.0
	for i in 14:
		var w := wall_start + side * float(i) * 9.0 + out * float(i) * 1.5
		b.sphere("rock", Vector3(w.x, 0.6, w.z), 6.0, Vector3(1.0, 0.7, 1.0), 6)
	var tip := wall_start + side * 13.0 * 9.0 + out * 20.0
	b.cyl("steel", tip, 0.2, 6.0, 6)
	b.sphere("glow_red", tip + Vector3(0.0, 6.2, 0.0), 0.6)
	var other := base + out * 120.0 - side * 12.0
	b.cyl("steel", other, 0.2, 6.0, 6)
	b.sphere("glow_green", other + Vector3(0.0, 6.2, 0.0), 0.6)
	# The Harbour Light on a pile of rocks at the end of the pier.
	var light := base + out * 150.0
	for i in 12:
		var ang := TAU * float(i) / 12.0
		b.sphere("rock", light + Vector3(cos(ang) * 11.0, 1.2, sin(ang) * 11.0), 5.0, Vector3(1.0, 0.7, 1.0), 6)
	b.sphere("rock", light + Vector3(0.0, 2.0, 0.0), 9.0, Vector3(1.0, 0.6, 1.0), 8)
	b.cyl("white", light + Vector3(0.0, 4.0, 0.0), 4.2, 34.0, 10, 2.6)
	b.cyl("red", light + Vector3(0.0, 16.0, 0.0), 3.5, 5.0, 10, 3.2)
	b.cyl("dark", light + Vector3(0.0, 38.0, 0.0), 3.4, 1.0, 10)
	b.cyl("glow_amber", light + Vector3(0.0, 39.0, 0.0), 2.4, 4.0, 10)
	b.cyl("red", light + Vector3(0.0, 43.0, 0.0), 3.0, 1.2, 10, 0.2)
	b.flush(self, 14000.0)
	# A real light for the lamp so the water and rocks glow at night.
	var glow := OmniLight3D.new()
	glow.position = light + Vector3(0.0, 41.0, 0.0)
	glow.light_color = Color(1.0, 0.85, 0.5)
	glow.light_energy = 1.4
	glow.omni_range = 90.0
	glow.shadow_enabled = false
	add_child(glow)
	var shore_note := Label3D.new()
	shore_note.text = "HARBOUR"
	shore_note.font_size = 64
	shore_note.pixel_size = 0.08
	shore_note.modulate = Color(0.3, 0.88, 1.0)
	shore_note.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shore_note.position = base + inland * 10.0 + Vector3(0.0, 14.0, 0.0)
	shore_note.visibility_range_end = 1200.0
	add_child(shore_note)
