extends RefCounted
## Stage 84: street furniture for the trade roads near the lighthouse: lamp posts every 90 m on
## alternating sides (they glow), and a distance board every kilometre. Skips bridges, water and
## the compound itself. Batched into a handful of meshes.

const WaterKit := preload("res://scripts/water_kit.gd")
const PropBatch := preload("res://scripts/prop_batch.gd")

const LAMP_GAP := 90.0
const REACH := 3600.0
const SIDE := 8.5
const FENCE_CENTRE := Vector3(21.0, 0.0, 0.0)
const KEEP_OUT := 200.0


static func build(parent: Node3D, routes: Array) -> void:
	var b := PropBatch.new()
	b.colour("steel", Color(0.3, 0.34, 0.4))
	b.colour("glow_amber", Color(1.0, 0.8, 0.4))
	b.colour("white", Color(0.9, 0.92, 0.94))
	var signs: Array = []
	for route in routes:
		var pts: Array = route
		var travelled := 0.0
		var next_lamp := LAMP_GAP
		var next_sign := 1000.0
		var side := 1.0
		for i in range(1, pts.size()):
			var a: Vector3 = pts[i - 1]
			var c: Vector3 = pts[i]
			var seg := Vector3(c.x - a.x, 0.0, c.z - a.z)
			var seg_len := seg.length()
			if seg_len < 0.01:
				continue
			var dir := seg / seg_len
			var left := Vector3(-dir.z, 0.0, dir.x)
			while travelled + seg_len >= next_lamp and next_lamp < REACH:
				var p := a + dir * (next_lamp - travelled)
				if _ok(p):
					_lamp(b, p + left * SIDE * side, -side)
					side = -side
				next_lamp += LAMP_GAP
			while travelled + seg_len >= next_sign and next_sign < REACH:
				var q := a + dir * (next_sign - travelled)
				if _ok(q):
					b.box("steel", q + left * (SIDE + 2.0), Vector3(0.15, 2.4, 0.15))
					b.box("white", q + left * (SIDE + 2.0) + Vector3(0.0, 2.4, 0.0), Vector3(2.2, 1.0, 0.12), atan2(-left.x, -left.z))
					signs.append({"pos": q + left * (SIDE + 2.0) + Vector3(0.0, 2.9, 0.0), "yaw": atan2(-left.x, -left.z), "km": int(next_sign / 1000.0)})
				next_sign += 1000.0
			travelled += seg_len
			if travelled > REACH:
				break
	b.flush(parent, 2500.0)
	for s in signs:
		var label := Label3D.new()
		label.text = "%d km" % int(s["km"])
		label.font_size = 48
		label.pixel_size = 0.012
		label.modulate = Color(0.1, 0.12, 0.15)
		label.position = (s["pos"] as Vector3) + Vector3(0.0, 0.0, 0.0)
		label.rotation.y = float(s["yaw"])
		label.double_sided = true
		label.visibility_range_end = 220.0
		parent.add_child(label)


static func _ok(p: Vector3) -> bool:
	if Vector2(p.x - FENCE_CENTRE.x, p.z - FENCE_CENTRE.z).length() < KEEP_OUT:
		return false
	if WaterKit.in_water(p.x, p.z) or WaterKit.deck_height(p.x, p.z) > -999.0:
		return false
	return true


static func _lamp(b: PropBatch, p: Vector3, arm_dir: float) -> void:
	b.cyl("steel", p, 0.14, 7.5, 6)
	b.box("steel", p + Vector3(0.0, 7.4, 0.0) + Vector3(arm_dir * 0.0, 0.0, 0.0), Vector3(0.12, 0.12, 0.12))
	b.box("glow_amber", p + Vector3(0.0, 7.3, 0.0), Vector3(0.9, 0.2, 0.9))
