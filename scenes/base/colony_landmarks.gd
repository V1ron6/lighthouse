extends Node3D
## Stage 84: every colony gets its own landmark, standing just outside its mound on the side
## away from the lighthouse, so each one is recognisable from the air: silos, a radar tower, a
## twisted spire, a windmill, a harbour crane, a smokestack, a hill fort, a light tower, a water
## tower and an observatory. Glowing parts shine at night and go dark while the colony is lost.
## One batched mesh per material per landmark; nothing is solid.

const FarColonies := preload("res://scenes/base/far_colonies.gd")
const ColonyData := preload("res://data/colony_data.gd")
const PropBatch := preload("res://scripts/prop_batch.gd")

const OUT_GAP := 140.0
const SEEN_FROM := 16000.0

var _glows: Dictionary = {}  # colony id -> Array of MeshInstance3D


func _ready() -> void:
	var ids := ColonyData.ids()
	for i in ids.size():
		var id := ids[i]
		var pos := FarColonies.position_of(i)
		var out := Vector3(pos.x, 0.0, pos.z).normalized()
		var spot := pos + out * (ColonyData.mound_radius(id) + OUT_GAP)
		spot.y = 0.0
		_build(i, id, spot, atan2(-out.x, -out.z))
	EventBus.colony_fell.connect(func(colony_id: String) -> void: _set_glow(colony_id, false))
	EventBus.colony_retaken.connect(func(colony_id: String) -> void: _set_glow(colony_id, true))


func _set_glow(colony_id: String, on: bool) -> void:
	for mi in _glows.get(colony_id, []):
		if is_instance_valid(mi):
			(mi as MeshInstance3D).visible = on


func _build(index: int, id: String, spot: Vector3, yaw: float) -> void:
	var holder := Node3D.new()
	holder.position = spot
	holder.rotation.y = yaw
	add_child(holder)
	var b := PropBatch.new()
	b.colour("steel", Color(0.45, 0.48, 0.54))
	b.colour("white", Color(0.88, 0.9, 0.92))
	b.colour("dark", Color(0.1, 0.11, 0.13))
	b.colour("red", Color(0.75, 0.2, 0.18))
	b.colour("stone", Color(0.5, 0.48, 0.44))
	b.colour("wood", Color(0.45, 0.32, 0.2))
	b.colour("blue", Color(0.2, 0.4, 0.7))
	b.colour("rust", Color(0.55, 0.3, 0.18))
	b.colour("glow_amber", Color(1.0, 0.75, 0.35))
	b.colour("glow_cyan", Color(0.3, 0.88, 1.0))
	b.colour("glow_red", Color(1.0, 0.2, 0.15))
	b.colour("glow_orange", Color(1.0, 0.5, 0.15))
	match index % 10:
		0: _silos(b)
		1: _radar(b)
		2: _spire(b)
		3: _windmill(b)
		4: _crane(b)
		5: _smokestack(b)
		6: _fort(b)
		7: _light_tower(b)
		8: _water_tower(b)
		_: _observatory(b)
	var made := b.flush(holder, SEEN_FROM)
	var glows: Array = []
	for key in made:
		if str(key).begins_with("glow"):
			glows.append(made[key])
	_glows[id] = glows


func _silos(b: PropBatch) -> void:
	for i in 5:
		var p := Vector3(-24.0 + float(i) * 12.0, 0.0, 0.0)
		b.cyl("white", p, 5.5, 26.0, 10)
		b.cyl("steel", p + Vector3(0.0, 26.0, 0.0), 5.6, 4.0, 10, 0.5)
		b.cyl("glow_amber", p + Vector3(0.0, 16.0, 0.0), 5.65, 0.7, 10)
	b.box("dark", Vector3(0.0, 12.0, 8.0), Vector3(60.0, 1.0, 3.0))
	b.box("rust", Vector3(0.0, 0.0, 14.0), Vector3(30.0, 8.0, 12.0))


func _radar(b: PropBatch) -> void:
	b.box("steel", Vector3.ZERO, Vector3(5.0, 44.0, 5.0))
	for h in [10.0, 22.0, 34.0]:
		b.box("steel", Vector3(0.0, h, 0.0), Vector3(9.0, 0.5, 0.5))
		b.box("steel", Vector3(0.0, h, 0.0), Vector3(0.5, 0.5, 9.0))
	b.sphere("white", Vector3(0.0, 48.0, 0.0), 11.0, Vector3(1.0, 0.18, 1.0), 12)
	b.box("steel", Vector3(0.0, 48.0, -6.0), Vector3(0.6, 0.6, 12.0), 0.0, true)
	b.sphere("glow_red", Vector3(0.0, 53.0, 0.0), 1.2)
	b.box("dark", Vector3(10.0, 0.0, 6.0), Vector3(8.0, 4.0, 6.0))


func _spire(b: PropBatch) -> void:
	for i in 30:
		var y := float(i) * 2.2
		var shrink := 1.0 - float(i) / 40.0
		b.box("white", Vector3(0.0, y, 0.0), Vector3(9.0 * shrink, 1.6, 1.6), float(i) * 0.28)
		b.box("glow_cyan", Vector3(0.0, y + 0.2, 0.0), Vector3(1.4, 1.2, 9.0 * shrink), float(i) * 0.28 + 1.0)
	b.cyl("steel", Vector3.ZERO, 1.0, 68.0, 6)
	b.sphere("glow_cyan", Vector3(0.0, 70.0, 0.0), 2.0)
	b.cyl("dark", Vector3.ZERO, 8.0, 1.0, 10)


func _windmill(b: PropBatch) -> void:
	b.cyl("stone", Vector3.ZERO, 6.0, 30.0, 10, 3.2)
	b.box("wood", Vector3(0.0, 30.0, 0.0), Vector3(7.0, 5.0, 8.0))
	b.box("wood", Vector3(0.0, 33.0, 0.0), Vector3(9.0, 1.0, 9.0), 0.0, true)
	for k in 4:
		var a := float(k) * PI * 0.5 + 0.35
		var dir := Vector3(-sin(a), cos(a), 0.0)
		var xf := Transform3D(Basis(Vector3(0.0, 0.0, 1.0), a), Vector3(0.0, 32.0, -5.0) + dir * 11.0)
		b.box_xf("wood", Vector3(2.4, 22.0, 0.4), xf)
		b.box_xf("white", Vector3(1.8, 17.0, 0.5), Transform3D(Basis(Vector3(0.0, 0.0, 1.0), a), Vector3(0.0, 32.0, -5.1) + dir * 12.0))
	b.sphere("glow_amber", Vector3(0.0, 36.0, 0.0), 1.0)
	b.cyl("rust", Vector3(14.0, 0.0, 6.0), 3.0, 6.0, 8)


func _crane(b: PropBatch) -> void:
	b.box("dark", Vector3(0.0, 0.0, 0.0), Vector3(60.0, 1.0, 26.0))
	for x in [-6.0, 6.0]:
		for z in [-6.0, 6.0]:
			b.box("rust", Vector3(x, 1.0, z), Vector3(1.4, 38.0, 1.4))
	b.box("red", Vector3(0.0, 38.0, 0.0), Vector3(16.0, 3.0, 16.0))
	b.box("red", Vector3(10.0, 39.0, 0.0), Vector3(52.0, 2.0, 3.0))
	b.box("steel", Vector3(30.0, 30.0, 0.0), Vector3(0.3, 9.0, 0.3))
	b.box("glow_orange", Vector3(34.0, 28.0, 0.0), Vector3(2.4, 1.2, 2.4))
	b.sphere("glow_red", Vector3(0.0, 43.0, 0.0), 1.1)
	for i in 4:
		b.box(["rust", "blue", "red", "steel"][i], Vector3(-20.0 + float(i) * 7.0, 1.0, 9.0), Vector3(6.4, 2.6, 2.6))


func _smokestack(b: PropBatch) -> void:
	for i in 6:
		b.cyl("white" if i % 2 == 0 else "red", Vector3(0.0, float(i) * 10.0, 0.0), 5.0 - float(i) * 0.35, 10.0, 12, 5.0 - float(i + 1) * 0.35)
	b.cyl("glow_orange", Vector3(0.0, 60.0, 0.0), 3.0, 1.0, 12)
	b.box("steel", Vector3(16.0, 0.0, 0.0), Vector3(26.0, 14.0, 18.0))
	b.box("dark", Vector3(16.0, 14.0, 0.0), Vector3(27.0, 1.0, 19.0))
	for i in 3:
		b.cyl("steel", Vector3(8.0 + float(i) * 8.0, 14.0, 6.0), 1.2, 7.0, 8)
	b.box("glow_amber", Vector3(16.0, 6.0, 9.2), Vector3(18.0, 1.2, 0.2))


func _fort(b: PropBatch) -> void:
	var s := 22.0
	for side in [-1.0, 1.0]:
		b.box("stone", Vector3(side * s, 0.0, 0.0), Vector3(2.4, 7.0, s * 2.0))
		b.box("stone", Vector3(0.0, 0.0, side * s), Vector3(s * 2.0 - 10.0 if side > 0.0 else s * 2.0, 7.0, 2.4))
	for cx in [-s, s]:
		for cz in [-s, s]:
			b.cyl("stone", Vector3(cx, 0.0, cz), 4.0, 16.0, 8)
			b.cyl("dark", Vector3(cx, 16.0, cz), 4.6, 1.2, 8)
			b.sphere("glow_orange", Vector3(cx, 18.2, cz), 0.9)
	b.box("stone", Vector3(0.0, 0.0, 0.0), Vector3(14.0, 14.0, 14.0))
	b.cyl("steel", Vector3(0.0, 14.0, 0.0), 0.3, 14.0, 6)
	b.box("red", Vector3(2.0, 24.0, 0.0), Vector3(4.0, 2.4, 0.2))


func _light_tower(b: PropBatch) -> void:
	b.cyl("white", Vector3.ZERO, 3.0, 76.0, 8, 1.2)
	for i in 3:
		b.cyl("glow_cyan", Vector3(0.0, 22.0 + float(i) * 18.0, 0.0), 3.2 - float(i) * 0.6, 0.8, 8)
	b.sphere("glow_cyan", Vector3(0.0, 80.0, 0.0), 4.0)
	b.cyl("dark", Vector3.ZERO, 9.0, 2.0, 10)
	b.box("steel", Vector3(0.0, 0.0, 0.0), Vector3(1.0, 1.0, 1.0))


func _water_tower(b: PropBatch) -> void:
	for k in 6:
		var a := TAU * float(k) / 6.0
		b.cyl("steel", Vector3(cos(a) * 7.0, 0.0, sin(a) * 7.0), 0.7, 34.0, 6)
	b.cyl("blue", Vector3(0.0, 34.0, 0.0), 10.0, 14.0, 14)
	b.cyl("blue", Vector3(0.0, 48.0, 0.0), 10.0, 5.0, 14, 0.6)
	b.cyl("glow_red", Vector3(0.0, 53.0, 0.0), 0.5, 1.2, 6)
	b.box("white", Vector3(0.0, 0.0, 0.0), Vector3(60.0, 6.0, 5.0), 0.0, false)
	b.box("glow_cyan", Vector3(0.0, 5.6, 2.6), Vector3(58.0, 0.4, 0.2))


func _observatory(b: PropBatch) -> void:
	b.cyl("white", Vector3.ZERO, 13.0, 12.0, 14)
	b.sphere("white", Vector3(0.0, 12.0, 0.0), 12.5, Vector3(1.0, 0.8, 1.0), 14)
	b.box("glow_cyan", Vector3(0.0, 14.0, -8.0), Vector3(3.0, 12.0, 6.0))
	b.box("dark", Vector3(18.0, 0.0, 4.0), Vector3(10.0, 5.0, 8.0))
	for k in 2:
		b.cyl("steel", Vector3(-20.0 + float(k) * 6.0, 0.0, 10.0), 0.4, 18.0, 6)
		b.sphere("glow_red", Vector3(-20.0 + float(k) * 6.0, 18.5, 10.0), 0.6)
