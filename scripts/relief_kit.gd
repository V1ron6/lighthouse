extends Node3D
## Stage 122: rolling ground. The plains were a flat slab with cone hills stuck on top. This adds
## wide, gentle swells of ground (40 to 70 smooth bells, up to 42 m high and 350 to 1300 m wide,
## slopes of 2 to 5 degrees) so the land rolls. The height of the land is the SUM of the bells
## (`height_at`), so overlapping swells blend, and every block of mesh is cut from that same
## function, so nothing floats or sinks.
##
## The swells are solid (stop on them, aircraft crash into them). They keep clear of: the compound
## (nothing within 2.3 km of the lighthouse plus the swell's own radius), every colony, mission site
## and the hive (1.3 km plus radius), every road and the straight lines from the lighthouse to the
## colonies (350 m plus radius), the sea and the south bay. Lakes, rivers, satellite nests, daughter
## hives and expedition sites in turn keep clear of the swells (`blocked`).

const TradeSim := preload("res://scripts/trade_sim.gd")
const FarColonies := preload("res://scenes/base/far_colonies.gd")
const ColonyData := preload("res://data/colony_data.gd")
const AlienNest := preload("res://scenes/base/alien_nest.gd")
const MissionSite := preload("res://scripts/mission_site.gd")
const CoastRing := preload("res://scripts/coast_ring.gd")

const COUNT := 70
const CELL := 80.0
const BLOCK := 20  ## cells per block side (1600 m)
const VIEW := 16000.0

## Each bell: Vector4(x, z, radius, height).
static var _bells: Array = []
static var _made := false


static func bells() -> Array:
	if not _made:
		_made = true
		_generate()
	return _bells


## Ground height at a flat position, 0 on the plains.
static func height_at(x: float, z: float) -> float:
	var total := 0.0
	for b in bells():
		var bx: float = b.x
		var bz: float = b.y
		var r: float = b.z
		var dx := x - bx
		if absf(dx) >= r:
			continue
		var dz := z - bz
		if absf(dz) >= r:
			continue
		var d := sqrt(dx * dx + dz * dz)
		if d < r:
			total += b.w * 0.5 * (1.0 + cos(PI * d / r))
	return total


## Is this spot on a swell, or within `margin` metres of one?
static func blocked(x: float, z: float, margin: float = 0.0) -> bool:
	for b in bells():
		var dx := x - float(b.x)
		var dz := z - float(b.y)
		var reach := float(b.z) + margin
		if dx * dx + dz * dz < reach * reach:
			return true
	return false


static func _generate() -> void:
	var points: Array[Vector2] = []
	for i in ColonyData.ids().size():
		var p := FarColonies.position_of(i)
		points.append(Vector2(p.x, p.z))
	points.append(Vector2(AlienNest.POS.x, AlienNest.POS.z))
	var segments: Array = []
	var seen := {}
	for convoy in TradeSim.CONVOYS:
		var key := str(convoy["a"]) + ">" + str(convoy["b"])
		if seen.has(key):
			continue
		seen[key] = true
		var a := TradeSim.place_pos(str(convoy["a"]))
		var b := TradeSim.place_pos(str(convoy["b"]))
		segments.append([Vector2(a.x, a.z), Vector2(b.x, b.z)])
	for p in points:
		segments.append([Vector2.ZERO, p])
	for site in MissionSite.all_positions():
		points.append(Vector2(site.x, site.z))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var tries := 0
	while _bells.size() < COUNT and tries < 1500:
		tries += 1
		var angle := rng.randf() * TAU
		var dist := rng.randf_range(2600.0, 16500.0)
		var radius := rng.randf_range(350.0, 1300.0)
		var height := minf(radius * rng.randf_range(0.025, 0.05), 42.0)
		var flat := Vector2(cos(angle), sin(angle)) * dist
		if flat.length() < 2300.0 + radius:
			continue
		if CoastRing.is_sea(flat.x, flat.y, radius + 500.0):
			continue
		var ok := true
		for c in points:
			if flat.distance_to(c) < radius + 1300.0:
				ok = false
				break
		if not ok:
			continue
		for seg in segments:
			var near := Geometry2D.get_closest_point_to_segment(flat, seg[0], seg[1])
			if flat.distance_to(near) < radius + 350.0:
				ok = false
				break
		if not ok:
			continue
		_bells.append(Vector4(flat.x, flat.y, radius, height))


# --- The mesh ---

var _heights := {}


func _ready() -> void:
	var blocks := {}
	for b in bells():
		var r: float = b.z
		var ix0 := floori((float(b.x) - r) / CELL)
		var ix1 := floori((float(b.x) + r) / CELL)
		var iz0 := floori((float(b.y) - r) / CELL)
		var iz1 := floori((float(b.y) + r) / CELL)
		for ix in range(ix0, ix1 + 1):
			for iz in range(iz0, iz1 + 1):
				var key := Vector2i(floori(float(ix) / float(BLOCK)), floori(float(iz) / float(BLOCK)))
				if not blocks.has(key):
					blocks[key] = {}
				(blocks[key] as Dictionary)[Vector2i(ix, iz)] = true
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for key in blocks:
		_build_block(blocks[key] as Dictionary, material)
	_heights.clear()


func _h(ix: int, iz: int) -> float:
	var key := Vector2i(ix, iz)
	if not _heights.has(key):
		_heights[key] = height_at(float(ix) * CELL, float(iz) * CELL)
	return _heights[key]


func _build_block(cells: Dictionary, material: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for cell in cells:
		var ix: int = cell.x
		var iz: int = cell.y
		var h00 := _h(ix, iz)
		var h10 := _h(ix + 1, iz)
		var h11 := _h(ix + 1, iz + 1)
		var h01 := _h(ix, iz + 1)
		if maxf(maxf(h00, h10), maxf(h11, h01)) < 0.05:
			continue
		var x0 := float(ix) * CELL
		var z0 := float(iz) * CELL
		var p00 := Vector3(x0, h00 + 0.02, z0)
		var p10 := Vector3(x0 + CELL, h10 + 0.02, z0)
		var p11 := Vector3(x0 + CELL, h11 + 0.02, z0 + CELL)
		var p01 := Vector3(x0, h01 + 0.02, z0 + CELL)
		_tri(st, p00, p10, p11)
		_tri(st, p00, p11, p01)
		count += 1
	if count == 0:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = VIEW
	add_child(mi)
	mi.create_trimesh_collision()
	for child in mi.get_children():
		var body := child as StaticBody3D
		if body != null:
			body.collision_layer = 1 | 128


## One flat-shaded triangle, coloured by height and steepness: green low down, dry ochre on the
## crests, grey where it is steep.
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.y < 0.0:
		n = -n
	n = n.normalized()
	var mid := (a.y + b.y + c.y) / 3.0
	var grass := Color(0.32, 0.5, 0.27).lerp(Color(0.5, 0.48, 0.3), clampf(mid / 30.0, 0.0, 1.0))
	var steep := clampf((1.0 - n.y - 0.004) / 0.012, 0.0, 1.0)
	var color := grass.lerp(Color(0.42, 0.41, 0.4), steep * 0.7)
	for v in [a, b, c]:
		st.set_normal(n)
		st.set_color(color)
		st.add_vertex(v)
