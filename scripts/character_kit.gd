extends RefCounted
## Low-poly characters built from primitives, with simple procedural animation.
## Every part is flat-shaded (faceted). A "rig" is a Node3D facing -Z whose limbs are
## pivots; `animate` swings them from the character's speed, `attack` adds a lunge.
## Each builder returns a rig; `body_material(rig)` is the material that flashes on hits.

const Fx := preload("res://scripts/fx.gd")

const ATTACK_TIME := 0.25
const COMRADE_SKINS := [
	Color(0.9, 0.72, 0.58), Color(0.62, 0.43, 0.3), Color(0.42, 0.27, 0.2), Color(0.8, 0.6, 0.45),
]


# --- Public builders ---

## A person in an agency suit with a rifle. `variant` picks the skin tone.
static func comrade(body_color: Color, glow: Color, variant: int = 0, armed: bool = true, look: Dictionary = {}) -> Node3D:
	return _biped({
		"kind": "comrade", "size": 1.0, "width": 1.0,
		"skin": COMRADE_SKINS[abs(variant) % COMRADE_SKINS.size()],
		"suit": body_color, "armour": body_color.lightened(0.25), "glow": glow,
		"arm_base": 1.2 if armed else 0.1, "armed": armed, "lunge": 0.0, "look": look,
	})


## Alien soldier: a hunched stalker. Reverse-jointed legs, a long wedge head with no face,
## two scythe arms, two small grasping arms and a whip tail.
static func soldier(flesh: Color, metal: Color, eye: Color) -> Node3D:
	var rig := _new_rig("soldier")
	rig.scale = Vector3.ONE * 0.95
	rig.set_meta("lunge", 0.4)
	var skin := _mat(flesh)
	var plate := _mat(metal, 0.3)
	var glow := Fx.glow_material(eye)
	rig.set_meta("body_material", skin)

	# Digitigrade legs: the thigh points forward, the shin folds back to the foot.
	for side in [-1.0, 1.0]:
		var hip := _node(rig, Vector3(side * 0.2, 0.75, 0.25))
		hip.rotation.x = 0.55
		_part(hip, _box(Vector3(0.15, 0.5, 0.17)), skin, Vector3(0.0, -0.25, 0.0))
		var knee := _node(hip, Vector3(0.0, -0.5, 0.0))
		knee.rotation.x = -1.15
		_part(knee, _box(Vector3(0.1, 0.4, 0.12)), skin, Vector3(0.0, -0.2, 0.0))
		_part(knee, _prism(Vector3(0.14, 0.24, 0.1)), plate, Vector3(0.0, -0.42, -0.08), Vector3(-PI * 0.5, 0.0, 0.0))
		_swing(rig, hip, 0, 0.6, 0.0 if side < 0.0 else PI, 0.55)

	# Torso tilted far forward, so the back faces up.
	var upper := _node(rig, Vector3(0.0, 0.8, 0.25))
	upper.rotation.x = -1.0
	rig.set_meta("bob", {"n": upper, "y": 0.8})
	_part(upper, _blob(0.3), skin, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.9, 1.0))
	_part(upper, _box(Vector3(0.38, 0.8, 0.34)), skin, Vector3(0.0, 0.45, 0.0))
	_part(upper, _box(Vector3(0.32, 0.55, 0.06)), plate, Vector3(0.0, 0.5, -0.2))
	for i in 4:
		_part(upper, _prism(Vector3(0.1, 0.22, 0.1)), plate, Vector3(0.0, 0.15 + 0.18 * i, 0.2), Vector3(PI * 0.5 + 0.3, 0.0, 0.0))

	# Head: long wedge, one glowing sensor slit, a crest and mandibles.
	var head := _node(upper, Vector3(0.0, 0.95, -0.05))
	head.rotation.x = 1.0
	_part(head, _blob(0.2), skin, Vector3.ZERO, Vector3.ZERO, Vector3(0.8, 0.8, 1.7))
	_part(head, _box(Vector3(0.06, 0.12, 0.55)), plate, Vector3(0.0, 0.17, 0.1))
	_part(head, _box(Vector3(0.2, 0.05, 0.04)), glow, Vector3(0.0, 0.03, -0.34))
	for side in [-1.0, 1.0]:
		_part(head, _blob(0.045), glow, Vector3(side * 0.14, 0.06, -0.22))
		_part(head, _prism(Vector3(0.06, 0.24, 0.06)), plate, Vector3(side * 0.09, -0.1, -0.36), Vector3(-PI * 0.5, 0.0, 0.0))

	# Scythe arms: the upper arm reaches forward and down, the forearm blade sweeps up.
	for side in [-1.0, 1.0]:
		var shoulder := _node(upper, Vector3(side * 0.27, 0.85, -0.05))
		shoulder.rotation = Vector3(1.9, 0.0, side * 0.3)
		_part(shoulder, _box(Vector3(0.11, 0.55, 0.11)), skin, Vector3(0.0, -0.27, 0.0))
		var elbow := _node(shoulder, Vector3(0.0, -0.55, 0.0))
		elbow.rotation.x = 1.4
		_part(elbow, _box(Vector3(0.09, 0.45, 0.09)), skin, Vector3(0.0, -0.22, 0.0))
		_part(elbow, _prism(Vector3(0.07, 0.6, 0.18)), plate, Vector3(0.0, -0.72, 0.0), Vector3(0.0, 0.0, PI))
		_swing(rig, shoulder, 0, 0.12, 0.0 if side < 0.0 else PI, 1.9, true)
		var small := _node(upper, Vector3(side * 0.13, 0.5, -0.17))
		small.rotation.x = 1.6
		_part(small, _box(Vector3(0.06, 0.32, 0.06)), skin, Vector3(0.0, -0.16, 0.0))
		_swing(rig, small, 0, 0.35, 0.0 if side < 0.0 else PI, 1.6, true)

	# Whip tail.
	var tail1 := _node(rig, Vector3(0.0, 0.75, 0.4))
	tail1.rotation.x = -0.25
	_part(tail1, _box(Vector3(0.16, 0.16, 0.6)), skin, Vector3(0.0, 0.0, 0.3))
	var tail2 := _node(tail1, Vector3(0.0, 0.0, 0.6))
	tail2.rotation.x = 0.4
	_part(tail2, _box(Vector3(0.1, 0.1, 0.55)), skin, Vector3(0.0, 0.0, 0.27))
	_part(tail2, _prism(Vector3(0.12, 0.35, 0.12)), glow, Vector3(0.0, 0.0, 0.7), Vector3(PI * 0.5, 0.0, 0.0))
	_swing(rig, tail1, 1, 0.3, 0.0, 0.0, true)
	_swing(rig, tail2, 1, 0.4, 0.8, 0.0, true)
	return rig


## Alien heavy: a four-legged armoured crawler with a shell, horns and an exposed core
## under its chin.
static func heavy(flesh: Color, metal: Color, eye: Color, core_color: Color) -> Node3D:
	var rig := _new_rig("heavy")
	rig.scale = Vector3.ONE * 1.15
	rig.set_meta("lunge", 0.3)
	var skin := _mat(flesh)
	var plate := _mat(metal, 0.3)
	var glow := Fx.glow_material(eye)
	var core := Fx.glow_material(core_color)
	rig.set_meta("body_material", skin)
	rig.set_meta("core_material", core)

	var upper := _node(rig, Vector3(0.0, 0.95, 0.0))
	rig.set_meta("bob", {"n": upper, "y": 0.95})
	_part(upper, _blob(0.6), skin, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.7, 1.45))
	for i in 3:
		var z := -0.4 + 0.4 * i
		_part(upper, _box(Vector3(1.0 - 0.1 * i, 0.12, 0.42)), plate, Vector3(0.0, 0.42 - 0.03 * i, z))
		for side in [-1.0, 1.0]:
			_part(upper, _prism(Vector3(0.14, 0.4, 0.14)), plate, Vector3(side * 0.66, 0.2, z), Vector3(0.0, 0.0, -side * PI * 0.5))
	_part(upper, _blob(0.2), core, Vector3(0.0, -0.3, -0.7))

	var head := _node(upper, Vector3(0.0, -0.1, -0.95))
	_part(head, _blob(0.32), skin, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.7, 1.2))
	_part(head, _box(Vector3(0.34, 0.06, 0.04)), glow, Vector3(0.0, 0.03, -0.36))
	for side in [-1.0, 1.0]:
		_part(head, _prism(Vector3(0.1, 0.45, 0.1)), plate, Vector3(side * 0.18, 0.25, -0.1), Vector3(-0.6, 0.0, 0.0))
		_part(head, _prism(Vector3(0.12, 0.5, 0.12)), plate, Vector3(side * 0.2, -0.2, -0.4), Vector3(-PI * 0.5, 0.0, 0.0))

	# Four legs, diagonal pairs move together.
	for side in [-1.0, 1.0]:
		for z in [-0.5, 0.5]:
			var leg := _node(rig, Vector3(side * 0.62, 0.9, z))
			leg.rotation.z = side * 0.5
			_part(leg, _box(Vector3(0.22, 0.55, 0.22)), skin, Vector3(0.0, -0.27, 0.0))
			var shin := _node(leg, Vector3(0.0, -0.55, 0.0))
			shin.rotation.z = -side * 0.5
			_part(shin, _box(Vector3(0.17, 0.45, 0.17)), skin, Vector3(0.0, -0.22, 0.0))
			_part(shin, _box(Vector3(0.26, 0.08, 0.34)), plate, Vector3(0.0, -0.45, -0.04))
			var off := 0.0 if (side < 0.0) == (z < 0.0) else PI
			_swing(rig, leg, 0, 0.5, off)

	# Club tail.
	var tail := _node(rig, Vector3(0.0, 0.9, 0.85))
	_part(tail, _box(Vector3(0.3, 0.3, 0.6)), skin, Vector3(0.0, 0.0, 0.3))
	_part(tail, _blob(0.3), plate, Vector3(0.0, 0.0, 0.8))
	_swing(rig, tail, 1, 0.25, 0.0, 0.0, true)
	return rig


## Alien scout: low, insect-like, six-eyed face, four legs and a tail spike.
static func scout(flesh: Color, metal: Color, eye: Color) -> Node3D:
	var rig := _new_rig("scout")
	rig.set_meta("lunge", 0.5)
	var skin := _mat(flesh)
	var plate := _mat(metal, 0.3)
	var glow := Fx.glow_material(eye)
	rig.set_meta("body_material", skin)

	var body := _node(rig, Vector3(0.0, 0.5, 0.0))
	_part(body, _blob(0.38), skin, Vector3.ZERO, Vector3.ZERO, Vector3(0.9, 0.55, 1.2))
	_part(body, _box(Vector3(0.5, 0.12, 0.55)), plate, Vector3(0.0, 0.25, 0.05))
	_part(body, _blob(0.2), skin, Vector3(0.0, 0.0, -0.42), Vector3.ZERO, Vector3(1.0, 0.8, 1.1))
	for side in [-1.0, 1.0]:
		_part(body, _blob(0.06), glow, Vector3(side * 0.09, 0.06, -0.58))
		_part(body, _prism(Vector3(0.07, 0.28, 0.07)), plate, Vector3(side * 0.08, -0.1, -0.6), Vector3(-PI * 0.5 - 0.3, 0.0, 0.0))
	var tail := _node(body, Vector3(0.0, 0.05, 0.4))
	_part(tail, _prism(Vector3(0.14, 0.55, 0.14)), plate, Vector3(0.0, 0.1, 0.3), Vector3(PI * 0.5 - 0.5, 0.0, 0.0))
	_swing(rig, tail, 1, 0.45, 0.0, 0.0, true)
	rig.set_meta("bob", {"n": body, "y": 0.5})

	var legs := [[-1.0, -0.15, 0.0], [1.0, -0.15, PI], [-1.0, 0.2, PI], [1.0, 0.2, 0.0]]
	for leg in legs:
		var pivot := _node(rig, Vector3(float(leg[0]) * 0.3, 0.45, float(leg[1])))
		pivot.rotation.z = float(leg[0]) * 0.7
		_part(pivot, _box(Vector3(0.07, 0.5, 0.07)), skin, Vector3(0.0, -0.25, 0.0))
		_part(pivot, _box(Vector3(0.09, 0.07, 0.14)), plate, Vector3(0.0, -0.5, -0.03))
		_swing(rig, pivot, 0, 0.6, float(leg[2]))
	return rig


## Alien flyer: a manta-like glider. Flat faceted body, two-part wings that ripple,
## a segmented whip tail with a stinger, three eyes and a glowing core underneath.
## The wings ripple even when it hovers.
static func flyer(flesh: Color, metal: Color, eye: Color) -> Node3D:
	var rig := _new_rig("flyer")
	var skin := _mat(flesh)
	var plate := _mat(metal, 0.3)
	var glow := Fx.glow_material(eye)
	rig.set_meta("body_material", skin)

	_part(rig, _blob(0.55), skin, Vector3.ZERO, Vector3.ZERO, Vector3(0.6, 0.22, 1.0))
	_part(rig, _box(Vector3(0.5, 0.08, 0.7)), plate, Vector3(0.0, 0.14, 0.05))
	_part(rig, _blob(0.16), glow, Vector3(0.0, -0.17, -0.05))
	for x in [-0.16, 0.0, 0.16]:
		_part(rig, _blob(0.05), glow, Vector3(x, 0.05, -0.55 - 0.05 * (1.0 - absf(x) * 4.0)))
	for side in [-1.0, 1.0]:
		_part(rig, _prism(Vector3(0.07, 0.4, 0.07)), plate, Vector3(side * 0.13, -0.2, -0.5), Vector3(PI, 0.0, 0.0))

	for side in [-1.0, 1.0]:
		var inner := _node(rig, Vector3(side * 0.3, 0.05, 0.0))
		_part(inner, _box(Vector3(0.9, 0.04, 0.9)), skin, Vector3(side * 0.45, 0.0, 0.1))
		_part(inner, _box(Vector3(0.9, 0.06, 0.07)), plate, Vector3(side * 0.45, 0.03, -0.3))
		var outer := _node(inner, Vector3(side * 0.9, 0.0, 0.0))
		outer.rotation.y = -side * 0.35
		_part(outer, _box(Vector3(0.9, 0.04, 0.55)), skin, Vector3(side * 0.42, 0.0, 0.2))
		_part(outer, _box(Vector3(0.9, 0.06, 0.06)), plate, Vector3(side * 0.42, 0.03, -0.05))
		_swing(rig, inner, 2, side * 0.45, 0.0, side * 0.05, true)
		_swing(rig, outer, 2, side * 0.5, 0.9, 0.0, true)

	var tail1 := _node(rig, Vector3(0.0, 0.0, 0.7))
	_part(tail1, _box(Vector3(0.14, 0.1, 0.5)), skin, Vector3(0.0, 0.0, 0.25))
	var tail2 := _node(tail1, Vector3(0.0, 0.0, 0.5))
	_part(tail2, _box(Vector3(0.1, 0.08, 0.5)), skin, Vector3(0.0, 0.0, 0.25))
	var tail3 := _node(tail2, Vector3(0.0, 0.0, 0.5))
	_part(tail3, _box(Vector3(0.07, 0.07, 0.4)), skin, Vector3(0.0, 0.0, 0.2))
	_part(tail3, _prism(Vector3(0.1, 0.3, 0.1)), glow, Vector3(0.0, 0.0, 0.5), Vector3(PI * 0.5, 0.0, 0.0))
	_swing(rig, tail1, 1, 0.3, 0.0, 0.0, true)
	_swing(rig, tail2, 1, 0.35, 0.6, 0.0, true)
	_swing(rig, tail3, 1, 0.4, 1.2, 0.0, true)
	return rig


# --- Animation ---

static func animate(rig: Node3D, delta: float, speed: float) -> void:
	if rig == null or not is_instance_valid(rig):
		return
	var move := clampf(speed / 4.0, 0.0, 1.5)
	var phase: float = float(rig.get_meta("phase")) + delta * (4.0 + speed * 1.6)
	var clock: float = float(rig.get_meta("clock")) + delta
	rig.set_meta("phase", phase)
	rig.set_meta("clock", clock)

	for entry in rig.get_meta("swing"):
		var node: Node3D = entry["n"]
		var always: bool = entry["always"]
		var amount := 1.0 if always else minf(move, 1.0)
		var t := (clock * 9.0 if always else phase) + float(entry["off"])
		var r := node.rotation
		r[int(entry["axis"])] = float(entry["base"]) + sin(t) * float(entry["amp"]) * amount
		node.rotation = r

	var bob: Dictionary = rig.get_meta("bob", {})
	if not bob.is_empty():
		var bob_node: Node3D = bob["n"]
		bob_node.position.y = float(bob["y"]) + absf(sin(phase)) * 0.05 * minf(move, 1.0) + sin(clock * 2.0) * 0.012

	var attack_left: float = float(rig.get_meta("attack"))
	if attack_left > 0.0:
		attack_left = maxf(0.0, attack_left - delta)
		rig.set_meta("attack", attack_left)
	rig.position.z = -sin(clampf(attack_left / ATTACK_TIME, 0.0, 1.0) * PI) * float(rig.get_meta("lunge"))


## A short lunge forward (aliens) for a bite, slash or shot.
static func attack(rig: Node3D) -> void:
	if rig != null and is_instance_valid(rig):
		rig.set_meta("attack", ATTACK_TIME)


static func body_material(rig: Node3D) -> StandardMaterial3D:
	return rig.get_meta("body_material") as StandardMaterial3D


## The heavy's chest core material (null for other rigs).
static func core_material(rig: Node3D) -> StandardMaterial3D:
	return rig.get_meta("core_material", null) as StandardMaterial3D


## Triangles in a rig, for the preview.
static func triangles(root: Node) -> int:
	var total := 0
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(i)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices = arrays[Mesh.ARRAY_INDEX]
			if indices != null and indices.size() > 0:
				total += indices.size() / 3
			else:
				total += verts.size() / 3
	return total


# --- The comrade builder ---

static func _biped(cfg: Dictionary) -> Node3D:
	var rig := _new_rig(String(cfg["kind"]))
	rig.scale = Vector3.ONE * float(cfg["size"])
	rig.set_meta("lunge", float(cfg["lunge"]))
	var skin := _mat(cfg["skin"])
	var suit := _mat(cfg["suit"])
	var armour := _mat(cfg["armour"], 0.3)
	var glow := Fx.glow_material(cfg["glow"])
	rig.set_meta("body_material", suit)
	var look: Dictionary = cfg.get("look", {})
	var female: bool = bool(look.get("female", false))
	var sw := 0.8 if female else 1.0  ## shoulder and torso width factor

	for side in [-1.0, 1.0]:
		var hip := _node(rig, Vector3(side * (0.15 if female else 0.16), 0.92, 0.0))
		_part(hip, _box(Vector3(0.2, 0.88, 0.22)), suit, Vector3(0.0, -0.46, 0.0))
		_part(hip, _box(Vector3(0.22, 0.1, 0.36)), armour, Vector3(0.0, -0.89, -0.06))
		_swing(rig, hip, 0, 0.8, 0.0 if side < 0.0 else PI)

	var upper := _node(rig, Vector3(0.0, 0.92, 0.0))
	rig.set_meta("bob", {"n": upper, "y": 0.92})
	_part(upper, _box(Vector3(0.46, 0.14, 0.28)), armour, Vector3.ZERO)
	_part(upper, _box(Vector3(0.56 * sw, 0.62, 0.32)), suit, Vector3(0.0, 0.32, 0.0))
	_part(upper, _box(Vector3(0.5 * sw, 0.32, 0.08)), armour, Vector3(0.0, 0.4, -0.19))
	for side in [-1.0, 1.0]:
		_part(upper, _box(Vector3(0.2 * sw, 0.12, 0.26)), armour, Vector3(side * 0.36 * sw, 0.64, 0.0))
	if female:
		# A flared skirt over the hips and a slim belt.
		_part(rig, _box(Vector3(0.56, 0.34, 0.34)), suit, Vector3(0.0, 0.84, 0.0))
		_part(upper, _box(Vector3(0.44, 0.05, 0.3)), glow, Vector3(0.0, 0.02, 0.0))

	var head := _node(upper, Vector3(0.0, 0.78, 0.0))
	_part(head, _box(Vector3(0.08, 0.08, 0.1)), skin, Vector3(0.0, -0.12, -0.02))
	_part(head, _blob(0.2), armour, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 1.05))
	_part(head, _box(Vector3(0.28, 0.07, 0.06)), glow, Vector3(0.0, 0.0, -0.19))
	if look.has("hair"):
		_hair(head, look)

	var arm_base: float = float(cfg["arm_base"])
	rig.set_meta("head_node", head)
	rig.set_meta("upper_node", upper)
	var left := _node(upper, Vector3(-0.36 * sw, 0.58, 0.0))
	_part(left, _box(Vector3(0.14, 0.62, 0.14)), suit, Vector3(0.0, -0.31, 0.0))
	_swing(rig, left, 0, 0.7, PI, 0.1)
	var right := _node(upper, Vector3(0.36 * sw, 0.58, 0.0))
	_part(right, _box(Vector3(0.14, 0.62, 0.14)), suit, Vector3(0.0, -0.31, 0.0))
	right.rotation.x = arm_base
	if bool(cfg.get("armed", true)):
		_swing(rig, right, 0, 0.1, 0.0, arm_base)
		_part(right, _box(Vector3(0.09, 0.55, 0.1)), armour, Vector3(0.0, -0.6, 0.0))
		_part(right, _box(Vector3(0.095, 0.4, 0.03)), glow, Vector3(0.0, -0.62, -0.05))
	else:
		# Unarmed: the arm hangs and swings like the other one.
		_swing(rig, right, 0, 0.7, 0.0, arm_base)

	rig.set_meta("arm_l", left)
	rig.set_meta("arm_r", right)
	_part(upper, _box(Vector3(0.34, 0.4, 0.16)), armour, Vector3(0.0, 0.4, 0.24))
	_part(upper, _box(Vector3(0.06, 0.06, 0.04)), glow, Vector3(0.0, 0.52, 0.33))
	return rig


## Hair and beard so people read as different individuals and genders.
static func _hair(head: Node3D, look: Dictionary) -> void:
	var hair := _mat(look["hair"])
	var style := String(look.get("style", "short"))
	_part(head, _blob(0.215), hair, Vector3(0.0, 0.06, 0.05), Vector3.ZERO, Vector3(1.0, 0.8, 1.05))
	match style:
		"long":
			_part(head, _box(Vector3(0.34, 0.5, 0.1)), hair, Vector3(0.0, -0.2, 0.17))
			for side in [-1.0, 1.0]:
				_part(head, _box(Vector3(0.06, 0.34, 0.14)), hair, Vector3(side * 0.18, -0.12, 0.05))
		"bun":
			_part(head, _blob(0.11), hair, Vector3(0.0, 0.24, 0.12))
			_part(head, _box(Vector3(0.3, 0.2, 0.08)), hair, Vector3(0.0, -0.02, 0.17))
		"pigtails":
			for side in [-1.0, 1.0]:
				_part(head, _box(Vector3(0.08, 0.3, 0.08)), hair, Vector3(side * 0.24, -0.1, 0.02))
				_part(head, _blob(0.07), hair, Vector3(side * 0.24, -0.27, 0.02))
		"beard":
			_part(head, _box(Vector3(0.24, 0.16, 0.08)), hair, Vector3(0.0, -0.17, -0.14))
		_:
			pass


# --- Helpers ---

static func _new_rig(kind: String) -> Node3D:
	var rig := Node3D.new()
	rig.set_meta("kind", kind)
	rig.set_meta("swing", [])
	rig.set_meta("phase", randf() * TAU)
	rig.set_meta("clock", randf() * 10.0)
	rig.set_meta("attack", 0.0)
	rig.set_meta("lunge", 0.0)
	return rig


static func _node(parent: Node3D, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	parent.add_child(node)
	return node


static func _swing(rig: Node3D, node: Node3D, axis: int, amp: float, off: float, base: float = 0.0, always: bool = false) -> void:
	var list: Array = rig.get_meta("swing")
	list.append({"n": node, "axis": axis, "amp": amp, "off": off, "base": base, "always": always})


static func _mat(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.8
	return material


static func _box(size: Vector3) -> Mesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


## Apex up, base on the XZ plane, `size` = (width, height, depth).
static func _prism(size: Vector3) -> Mesh:
	var mesh := PrismMesh.new()
	mesh.size = size
	return mesh


static func _blob(radius: float) -> Mesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 6
	mesh.rings = 3
	return mesh


## Faceted look: split every vertex so each triangle gets its own flat normal.
static func _flat(mesh: Mesh) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.create_from(mesh, 0)
	st.deindex()
	st.generate_normals()
	return st.commit()


static func _part(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = _flat(mesh)
	instance.material_override = material
	instance.position = pos
	instance.rotation = rot
	instance.scale = scl
	parent.add_child(instance)
	return instance
