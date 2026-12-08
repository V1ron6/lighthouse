extends "res://scenes/vehicles/fighter_jet.gd"
## A starship from the starport. Takes off vertically (lift-off on belly thrusters), then
## pitches over and flies like the fighter jet. The ships are built from code out of boxes and
## low-sided cylinders; parts are merged into one mesh per material so each ship costs a
## few draw calls. The base scene sets `model_file` (a design name) and `model_width` (length
## in metres) before adding it. Nose points to -Z.

var model_file := "shuttle"
var model_width := 10.0

const LIFT_SPIN_UP := 1.3
const LIFT_TIME := 3.0
const LIFT_HEIGHT := 16.0
const CRUISE_SPEED := 34.0

var _parts: Dictionary = {}  # material -> SurfaceTool
var _lift_from := Vector3.ZERO


func _is_plane() -> bool:
	return true


func _touchdown_limits() -> Dictionary:
	return {"rough_sink": 4.0, "crash_sink": 9.0, "rough_speed": 56.0, "crash_speed": 85.0}


## Vertical lift-off: engines spin up, the ship rises level, then noses over into forward flight.
func _begin_launch() -> void:
	var toward := launch_dir if launch_dir != Vector3.ZERO else Vector3(-home_pad.x, 0.0, -home_pad.z).normalized()
	rotation = Vector3(0.0, atan2(-toward.x, -toward.z), 0.0)
	global_position = home_pad + Vector3(0.0, GROUND_Y, 0.0)
	_lift_from = global_position
	vel = Vector3.ZERO
	throttle = 0.0
	_launch_time = 0.0
	phase = "launching"


func _launch_step(delta: float) -> void:
	_launch_time += delta
	throttle = clampf(_launch_time / LIFT_SPIN_UP, 0.0, 1.0)
	if _launch_time > LIFT_SPIN_UP:
		var t := clampf((_launch_time - LIFT_SPIN_UP) / LIFT_TIME, 0.0, 1.0)
		var old_y := global_position.y
		global_position.y = _lift_from.y + LIFT_HEIGHT * smoothstep(0.0, 1.0, t)
		vel = Vector3(0.0, (global_position.y - old_y) / maxf(delta, 0.0001), 0.0)
		# Nose tips up slightly as the ship hangs on its engines.
		rotation.x = lerpf(rotation.x, 0.12 * sin(t * PI), minf(1.0, 3.0 * delta))
		if global_position.y > GROUND_Y + 2.0:
			_airborne = true
			_has_flown = true
		if t >= 1.0:
			var forward := -global_transform.basis.z
			vel = forward * CRUISE_SPEED
			throttle = 0.8
			phase = "flying"


func _build_model() -> void:
	var holder := Node3D.new()
	holder.position = Vector3(0.0, -GROUND_Y, 0.0)
	holder.scale = Vector3.ONE * (model_width / 10.0)
	_model.add_child(holder)
	var palette := _palette()
	var hull := _m(palette[0], 0.0, 0.55)
	var dark := _m(Color(0.1, 0.11, 0.15), 0.0, 0.5)
	var accent := _m(palette[1], 0.0, 0.35)
	var glow := _m(palette[2], 2.2, 0.0)
	var glass := _m(Color(0.1, 0.22, 0.34), 0.5, 0.85)
	var trim := _m(palette[0].darkened(0.35), 0.0, 0.6)
	_afterburner = glow  # the jet code pulses this while the throttle is up
	var mats := {"hull": hull, "dark": dark, "accent": accent, "glow": glow, "glass": glass, "trim": trim}
	match model_file:
		"fighter":
			_fighter(mats)
		"freighter":
			_freighter(mats)
		"scout":
			_scout(mats)
		"skiff":
			_skiff(mats)
		_:
			_shuttle(mats)
	_flush(holder)


## [hull, accent, glow] colours per design.
func _palette() -> Array:
	match model_file:
		"fighter":
			return [Color(0.3, 0.33, 0.4), Color(0.9, 0.2, 0.18), Color(1.0, 0.55, 0.25)]
		"freighter":
			return [Color(0.55, 0.5, 0.42), Color(0.9, 0.62, 0.12), Color(0.4, 0.85, 1.0)]
		"scout":
			return [Color(0.72, 0.78, 0.82), Color(0.15, 0.7, 0.65), Color(0.4, 1.0, 0.85)]
		"skiff":
			return [Color(0.82, 0.8, 0.72), Color(0.95, 0.75, 0.15), Color(0.3, 0.9, 1.0)]
	return [Color(0.8, 0.84, 0.88), Color(0.2, 0.5, 0.9), Color(0.4, 0.9, 1.0)]


# --- Helpers ---

func _m(color: Color, glow_energy: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.6
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow_energy > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow_energy
	return material


func _add(mesh: Mesh, transform: Transform3D, material: Material) -> void:
	if not _parts.has(material):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parts[material] = st
	var surface_tool: SurfaceTool = _parts[material]
	surface_tool.append_from(mesh, 0, transform)


func _flush(holder: Node3D) -> void:
	for material in _parts:
		var surface_tool: SurfaceTool = _parts[material]
		var merged := surface_tool.commit()
		merged.surface_set_material(0, material)
		var instance := MeshInstance3D.new()
		instance.mesh = merged
		holder.add_child(instance)
	_parts = {}


func _bx(size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add(mesh, Transform3D(Basis.from_euler(rot), pos), material)


## A cylinder lying along Z (engines, fuselages). `r_back` is the radius at +Z.
func _tube(radius: float, length: float, pos: Vector3, material: Material, r_back: float = -1.0, sides: int = 8) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius if r_back < 0.0 else r_back
	mesh.height = length
	mesh.radial_segments = sides
	mesh.rings = 1
	# Top of the cylinder (+Y) turned to -Z: the narrow end is the nose when r_back is bigger.
	_add(mesh, Transform3D(Basis.from_euler(Vector3(-PI * 0.5, 0.0, 0.0)), pos), material)


func _cone_nose(radius: float, length: float, pos: Vector3, material: Material) -> void:
	_tube(0.0, length, pos, material, radius, 8)


func _disc(radius: float, height: float, pos: Vector3, material: Material, sides: int = 14) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	_add(mesh, Transform3D(Basis.IDENTITY, pos), material)


## A tapered box along Z: nose end (-Z) is w0 x h0, back end (+Z) is w1 x h1.
func _taper(w0: float, h0: float, w1: float, h1: float, length: float, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var half := length * 0.5
	var pts: Array = []
	for end in 2:
		var w := (w0 if end == 0 else w1) * 0.5
		var h := (h0 if end == 0 else h1) * 0.5
		var z := -half if end == 0 else half
		pts.append(Vector3(-w, -h, z))
		pts.append(Vector3(w, -h, z))
		pts.append(Vector3(w, h, z))
		pts.append(Vector3(-w, h, z))
	var faces := [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [3, 2, 6, 7], [0, 3, 7, 4], [1, 2, 6, 5]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in faces:
		var a: Vector3 = pts[face[0]]
		var b: Vector3 = pts[face[1]]
		var c: Vector3 = pts[face[2]]
		var d: Vector3 = pts[face[3]]
		var normal := (b - a).cross(d - a).normalized()
		if normal.dot((a + b + c + d) * 0.25) < 0.0:
			normal = -normal
		for v in [a, b, c, a, c, d]:
			st.set_normal(normal)
			st.add_vertex(v)
	_add(st.commit(), Transform3D(Basis.from_euler(rot), pos), material)


## A swept wing. `root` is where it meets the hull; `sweep` in radians swings the tip backwards.
func _wing(side: float, root: Vector3, span: float, root_chord: float, tip_chord: float, thick: float, sweep: float, material: Material) -> void:
	var phi := PI * 0.5 + sweep
	var dir := Vector3(side * sin(phi), 0.0, -cos(phi))
	_taper(tip_chord, thick * 0.5, root_chord, thick, span, root + dir * span * 0.5, material, Vector3(0.0, -side * phi, 0.0))


func _leg(x: float, z: float, height: float, dark: Material) -> void:
	_bx(Vector3(0.14, height, 0.14), Vector3(x, height * 0.5, z), dark)
	_bx(Vector3(0.5, 0.08, 0.5), Vector3(x, 0.04, z), dark)


# --- Designs (length about 10 along Z, nose at -5, belly at y = 0.3) ---

func _shuttle(m: Dictionary) -> void:
	var hull: Material = m["hull"]
	var dark: Material = m["dark"]
	var accent: Material = m["accent"]
	var glow: Material = m["glow"]
	var glass: Material = m["glass"]
	var trim: Material = m["trim"]
	_taper(0.6, 0.5, 2.6, 1.9, 4.0, Vector3(0, 1.4, -3.0), hull)
	_taper(2.6, 1.9, 2.3, 1.7, 5.0, Vector3(0, 1.4, 1.5), hull)
	_taper(0.5, 0.1, 1.7, 0.5, 2.2, Vector3(0, 2.15, -2.3), glass)
	_bx(Vector3(0.5, 0.06, 4.4), Vector3(0, 2.27, 1.6), accent)
	_bx(Vector3(2.65, 0.14, 0.5), Vector3(0, 1.15, -1.0), accent)
	_bx(Vector3(2.4, 0.5, 0.3), Vector3(0, 0.75, 3.6), trim)
	for side in [-1.0, 1.0]:
		_wing(side, Vector3(side * 1.1, 1.0, 1.9), 4.2, 3.0, 1.0, 0.28, 0.5, hull)
		_bx(Vector3(0.14, 0.5, 0.9), Vector3(side * 5.0, 1.15, 3.7), accent, Vector3(0, 0, side * 0.3))
		_tube(0.5, 1.8, Vector3(side * 1.0, 0.95, 4.4), dark, 0.62, 8)
		_tube(0.36, 0.15, Vector3(side * 1.0, 0.95, 5.35), glow, 0.36, 8)
		_bx(Vector3(0.12, 0.12, 0.5), Vector3(side * 1.3, 1.9, -3.5), glow)
		_leg(side * 1.1, -1.0, 0.8, dark)
		_leg(side * 1.1, 2.6, 0.8, dark)
	_taper(0.2, 0.2, 0.3, 1.9, 1.8, Vector3(0, 2.8, 3.7), accent)
	_leg(0.0, -3.0, 0.8, dark)
	_bands(0.0, 3.6, 6, Vector2(2.55, 1.82), 1.4, trim)
	_lift_pods([Vector2(-1.0, -1.2), Vector2(1.0, -1.2), Vector2(-1.0, 2.2), Vector2(1.0, 2.2)], 0.38, 0.42, dark, glow)
	_bx(Vector3(0.05, 1.0, 0.05), Vector3(0.7, 2.9, 0.6), dark)
	_bx(Vector3(0.1, 0.1, 0.1), Vector3(0.7, 3.45, 0.6), glow)
	for side in [-1.0, 1.0]:
		_bx(Vector3(0.5, 0.55, 1.0), Vector3(side * 1.35, 1.6, 1.8), dark)
		_bx(Vector3(0.3, 0.06, 2.2), Vector3(side * 1.0, 2.1, -0.4), accent)


## Belly lift thrusters: glowing rings set into the underside.
func _lift_pods(points: Array, radius: float, y: float, dark: Material, glow: Material) -> void:
	for pt in points:
		var pos: Vector2 = pt
		_disc(radius * 1.25, 0.12, Vector3(pos.x, y + 0.04, pos.y), dark, 10)
		_disc(radius, 0.1, Vector3(pos.x, y, pos.y), glow, 10)


## Thin dark plating bands across a constant-section hull.
func _bands(z0: float, z1: float, count: int, size: Vector2, y: float, material: Material) -> void:
	for k in count:
		var z := lerpf(z0, z1, (float(k) + 0.5) / float(count))
		_bx(Vector3(size.x, size.y, 0.07), Vector3(0, y, z), material)


func _fighter(m: Dictionary) -> void:
	var hull: Material = m["hull"]
	var dark: Material = m["dark"]
	var accent: Material = m["accent"]
	var glow: Material = m["glow"]
	var glass: Material = m["glass"]
	var trim: Material = m["trim"]
	_taper(0.12, 0.14, 1.2, 0.9, 5.0, Vector3(0, 1.0, -2.6), hull)
	_taper(1.2, 0.9, 1.5, 0.8, 4.5, Vector3(0, 1.0, 2.1), hull)
	_taper(0.3, 0.05, 0.8, 0.55, 2.4, Vector3(0, 1.45, -1.2), glass)
	_bx(Vector3(0.18, 0.05, 6.0), Vector3(0, 1.48, 2.2), accent)
	for side in [-1.0, 1.0]:
		_wing(side, Vector3(side * 0.6, 0.9, 0.8), 4.4, 3.6, 0.9, 0.16, 0.9, hull)
		_bx(Vector3(0.14, 0.14, 1.6), Vector3(side * 4.6, 0.9, 3.6), glow)
		_bx(Vector3(0.1, 0.1, 1.2), Vector3(side * 3.0, 0.7, -0.4), dark)
		_bx(Vector3(0.12, 1.3, 1.6), Vector3(side * 0.85, 1.7, 4.2), accent, Vector3(-0.3, 0, side * 0.45))
		_tube(0.45, 1.4, Vector3(side * 0.55, 0.95, 4.9), dark, 0.55, 8)
		_tube(0.33, 0.15, Vector3(side * 0.55, 0.95, 5.65), glow, 0.33, 8)
		_leg(side * 0.9, 1.6, 0.65, dark)
	_leg(0.0, -2.2, 0.65, dark)
	_bx(Vector3(2.0, 0.08, 1.0), Vector3(0, 0.9, 4.0), trim)
	_bands(-0.4, 4.4, 5, Vector2(1.45, 0.86), 1.0, trim)
	_lift_pods([Vector2(0, -0.6), Vector2(-0.7, 2.6), Vector2(0.7, 2.6)], 0.3, 0.52, dark, glow)
	for side in [-1.0, 1.0]:
		_taper(0.3, 0.3, 0.5, 0.5, 1.6, Vector3(side * 0.85, 0.95, 0.0), dark)
		_tube(0.1, 1.8, Vector3(side * 2.5, 0.68, 0.6), dark, 0.12, 6)
		_bx(Vector3(0.25, 0.2, 0.7), Vector3(side * 2.5, 0.62, -0.5), accent)
	_bx(Vector3(0.04, 0.9, 0.04), Vector3(0, 1.9, 1.0), dark)


func _freighter(m: Dictionary) -> void:
	var hull: Material = m["hull"]
	var dark: Material = m["dark"]
	var accent: Material = m["accent"]
	var glow: Material = m["glow"]
	var glass: Material = m["glass"]
	var trim: Material = m["trim"]
	_taper(2.2, 1.4, 3.4, 1.8, 2.6, Vector3(0, 1.5, -3.7), hull)
	_bx(Vector3(3.4, 1.8, 7.6), Vector3(0, 1.5, 1.3), hull)
	_taper(2.2, 0.9, 2.8, 1.5, 1.8, Vector3(0, 2.75, -3.4), dark)
	_taper(2.0, 0.1, 2.6, 0.4, 1.0, Vector3(0, 3.1, -4.1), glass)
	for k in 4:
		var z := -0.9 + 1.75 * float(k)
		_bx(Vector3(3.0, 1.3, 1.5), Vector3(0, 3.05, z), accent if k % 2 == 0 else trim)
		_bx(Vector3(3.05, 0.1, 1.55), Vector3(0, 3.7, z), dark)
	_bx(Vector3(3.5, 0.1, 7.6), Vector3(0, 1.0, 1.3), trim)
	for side in [-1.0, 1.0]:
		_bx(Vector3(0.1, 0.1, 7.0), Vector3(side * 1.75, 2.0, 1.4), glow)
		_bx(Vector3(0.6, 0.8, 5.0), Vector3(side * 2.1, 1.6, 2.0), dark)
		for z in [3.4, 5.1]:
			_tube(0.62, 1.5, Vector3(side * 1.0, 1.1, float(z)), dark, 0.72, 8)
			_tube(0.44, 0.15, Vector3(side * 1.0, 1.1, float(z) + 0.8), glow, 0.44, 8)
		_leg(side * 1.5, -2.6, 0.9, dark)
		_leg(side * 1.5, 3.0, 0.9, dark)
	_bx(Vector3(2.4, 0.5, 0.2), Vector3(0, 1.2, -5.0), glow)
	_bands(-2.3, 5.0, 7, Vector2(3.46, 1.86), 1.5, trim)
	_lift_pods([Vector2(-1.1, -2.2), Vector2(1.1, -2.2), Vector2(-1.1, 2.0), Vector2(1.1, 2.0)], 0.42, 0.58, dark, glow)
	_bx(Vector3(0.1, 0.9, 0.1), Vector3(0.7, 3.95, -3.4), dark)
	_bx(Vector3(1.1, 0.08, 0.5), Vector3(0.7, 4.4, -3.4), trim)
	_bx(Vector3(0.12, 0.12, 0.12), Vector3(-0.7, 4.0, -3.4), glow)
	for side in [-1.0, 1.0]:
		_bx(Vector3(0.12, 0.12, 8.2), Vector3(side * 1.55, 0.7, 1.2), accent)


func _scout(m: Dictionary) -> void:
	var hull: Material = m["hull"]
	var dark: Material = m["dark"]
	var accent: Material = m["accent"]
	var glow: Material = m["glow"]
	var glass: Material = m["glass"]
	var trim: Material = m["trim"]
	_disc(4.6, 0.35, Vector3(0, 1.4, 0), hull, 18)
	_disc(3.8, 0.55, Vector3(0, 1.1, 0), trim, 18)
	_disc(4.7, 0.12, Vector3(0, 1.55, 0), accent, 18)
	_disc(2.6, 0.5, Vector3(0, 1.8, 0), hull, 14)
	_disc(1.6, 0.9, Vector3(0, 2.4, 0), glass, 12)
	_disc(0.9, 0.5, Vector3(0, 3.0, 0), glass, 10)
	_disc(2.8, 0.2, Vector3(0, 0.75, 0), dark, 14)
	_disc(1.4, 0.15, Vector3(0, 0.62, 0), glow, 12)
	for k in 12:
		var a := TAU * float(k) / 12.0
		_bx(Vector3(0.4, 0.14, 0.4), Vector3(cos(a) * 4.45, 1.4, sin(a) * 4.45), glow, Vector3(0, -a, 0))
	for k in 3:
		var a := TAU * float(k) / 3.0 + 0.5
		_leg(cos(a) * 2.9, sin(a) * 2.9, 0.9, dark)
	_bx(Vector3(0.12, 1.2, 0.12), Vector3(0, 3.7, 0), dark)
	_bx(Vector3(0.3, 0.12, 0.3), Vector3(0, 4.3, 0), glow)
	_lift_pods([Vector2(2.2, 0), Vector2(-2.2, 0), Vector2(0, 2.2), Vector2(0, -2.2)], 0.45, 0.6, dark, glow)
	for k in 6:
		var a := TAU * float(k) / 6.0
		_bx(Vector3(0.14, 0.1, 1.9), Vector3(cos(a) * 3.3, 1.62, sin(a) * 3.3), accent, Vector3(0, -a + PI * 0.5, 0))


func _skiff(m: Dictionary) -> void:
	var hull: Material = m["hull"]
	var dark: Material = m["dark"]
	var accent: Material = m["accent"]
	var glow: Material = m["glow"]
	var glass: Material = m["glass"]
	var trim: Material = m["trim"]
	_taper(0.3, 0.3, 1.6, 0.9, 4.0, Vector3(0, 1.1, -2.6), hull)
	_taper(1.6, 0.9, 1.4, 0.8, 3.4, Vector3(0, 1.1, 1.1), hull)
	_taper(0.4, 0.05, 1.1, 0.5, 2.0, Vector3(0, 1.55, -1.6), glass)
	_bx(Vector3(0.3, 0.06, 3.0), Vector3(0, 1.55, 1.4), accent)
	for side in [-1.0, 1.0]:
		_taper(0.25, 0.25, 1.0, 0.9, 7.0, Vector3(side * 2.5, 1.0, 0.5), accent)
		_bx(Vector3(1.9, 0.14, 1.4), Vector3(side * 1.4, 1.0, 0.2), hull)
		_bx(Vector3(0.12, 1.0, 1.3), Vector3(side * 2.5, 1.8, 3.4), trim, Vector3(-0.3, 0, 0))
		_tube(0.42, 0.2, Vector3(side * 2.5, 1.0, 4.1), glow, 0.42, 8)
		_leg(side * 2.5, -1.2, 0.7, dark)
		_leg(side * 2.5, 3.0, 0.7, dark)
	_bx(Vector3(1.0, 0.3, 0.2), Vector3(0, 0.9, 2.8), glow)
	_bands(-0.5, 2.6, 4, Vector2(1.45, 0.84), 1.1, trim)
	_lift_pods([Vector2(-2.5, -0.5), Vector2(2.5, -0.5), Vector2(-2.5, 2.4), Vector2(2.5, 2.4), Vector2(0, 0.8)], 0.34, 0.5, dark, glow)
	_bx(Vector3(0.05, 0.8, 0.05), Vector3(0, 2.0, 2.4), dark)
	for side in [-1.0, 1.0]:
		_bx(Vector3(0.2, 0.2, 1.4), Vector3(side * 2.5, 1.5, -1.8), glow)