extends Node
## The hive assault (Stage 79): the approach to the hive is a set piece.
##  - Eight flak towers ring the hive. They throw bursts of flak at aircraft and spore mortars at
##    anyone on foot, from a long way out.
##  - When you fly toward the hive, a wing of three allied jets forms up on you and strafes the
##    towers. Call-outs on the radio keep count.
##  - Take every tower down and the hive is exposed: a bonus and a radio call. The towers stay
##    down for the rest of the session.
## Everything stops once the hive is destroyed.

const AlienNest := preload("res://scenes/base/alien_nest.gd")
const AircraftKit := preload("res://scripts/aircraft_kit.gd")
const Fx := preload("res://scripts/fx.gd")
const FlakBody := preload("res://scenes/base/flak_tower_body.gd")

const TOWERS := 8
const TOWER_HEALTH := 220
const FIRE_RANGE := 1500.0
const WING_RANGE := 3800.0
const WING_DROP := 6500.0
const FLAK_DAMAGE := 7
const MORTAR_DAMAGE := 12
const WING_NAMES := ["Wingman Kato", "Wingman Ortiz", "Wingman Singh"]
const WING_SLOTS := [Vector3(-28.0, 3.0, 22.0), Vector3(28.0, 3.0, 22.0), Vector3(0.0, 9.0, 46.0)]

static var _dead: Array = []  # indices of towers destroyed this session
static var _exposed_paid := false

var _chatter: Node = null
var _towers: Array = []  # {"body", "index", "health", "cool", "alive"}
var _wing: Array = []  # {"node", "slot", "cool"}
var _t := 0.0
var _announced := false
var _dormant := false


func setup(chatter: Node) -> void:
	_chatter = chatter
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in TOWERS:
		var angle := TAU * (float(i) + rng.randf_range(-0.2, 0.2)) / float(TOWERS)
		var radius := rng.randf_range(650.0, 1150.0)
		var pos := AlienNest.POS + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		var tower := _build_tower(pos)
		_towers.append({"body": tower, "index": i, "health": TOWER_HEALTH, "cool": randf_range(0.5, 3.0), "alive": not (i in _dead)})
		if i in _dead:
			tower.queue_free()
	_hook_towers()


# --- Towers ---

func _build_tower(pos: Vector3) -> StaticBody3D:
	var body: StaticBody3D = FlakBody.new()
	body.position = pos
	add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(14.0, 40.0, 14.0)
	shape.shape = box
	shape.position.y = 20.0
	body.add_child(shape)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.14, 0.07, 0.12)
	dark.roughness = 0.9
	var glow := StandardMaterial3D.new()
	glow.albedo_color = AlienNest.HEART
	glow.emission_enabled = true
	glow.emission = AlienNest.HEART
	glow.emission_energy_multiplier = 2.5
	var stem := MeshInstance3D.new()
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 3.5
	stem_mesh.bottom_radius = 7.0
	stem_mesh.height = 34.0
	stem_mesh.radial_segments = 7
	stem.mesh = stem_mesh
	stem.material_override = dark
	stem.position.y = 17.0
	body.add_child(stem)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 5.0
	crown_mesh.height = 10.0
	crown_mesh.radial_segments = 8
	crown_mesh.rings = 4
	crown.mesh = crown_mesh
	crown.material_override = glow
	crown.position.y = 38.0
	crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(crown)
	return body


## Each tower body reports hits through its `hit` signal (see flak_tower_body.gd).
func _hook_towers() -> void:
	for t in _towers:
		var body := t["body"] as Node
		if is_instance_valid(body) and bool(t["alive"]):
			body.connect("hit", _on_tower_hit.bind(t))


func _on_tower_hit(amount: int, t: Dictionary) -> void:
	if not bool(t["alive"]):
		return
	t["health"] = int(t["health"]) - amount
	if int(t["health"]) <= 0:
		_destroy(t)


func _destroy(t: Dictionary) -> void:
	t["alive"] = false
	_dead.append(int(t["index"]))
	var body := t["body"] as Node3D
	if is_instance_valid(body):
		_burst(body.global_position + Vector3(0.0, 30.0, 0.0), 40.0, Color(1.0, 0.6, 0.2), 1.2)
		body.queue_free()
	var left := _alive_count()
	if left > 0:
		_call("radar", "Flak tower down! %d left." % left)
	elif not _exposed_paid:
		_exposed_paid = true
		GameManager.add_points(300)
		_call("chief", "All flak towers are down! The hive is exposed. Command awards you 300 points. Finish it!")


func _alive_count() -> int:
	var n := 0
	for t in _towers:
		if bool(t["alive"]):
			n += 1
	return n


# --- Effects ---

func _burst(at: Vector3, size: float, colour: Color, seconds: float) -> void:
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	ball.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(colour.r, colour.g, colour.b, 0.9)
	ball.material_override = mat
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ball.position = at
	ball.scale = Vector3.ONE * 2.0
	add_child(ball)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(ball, "scale", Vector3.ONE * size, seconds)
	tween.tween_property(mat, "albedo_color:a", 0.0, seconds)
	tween.chain().tween_callback(ball.queue_free)


func _call(who: String, text: String) -> void:
	if _chatter != null and _chatter.has_method("assault_call"):
		_chatter.call("assault_call", who, text)


# --- Main loop ---

func _process(delta: float) -> void:
	if _dormant:
		return
	if AlienNest.defeated():
		_dormant = true
		for t in _towers:
			if is_instance_valid(t["body"]):
				(t["body"] as Node).queue_free()
		_clear_wing()
		return
	_t += delta
	var jet := get_tree().get_first_node_in_group("jet") as Node3D
	var foot := get_tree().get_first_node_in_group("player") as Node3D
	var subject: Node3D = jet if jet != null else foot
	if subject != null:
		var d := Vector2(subject.global_position.x - AlienNest.POS.x, subject.global_position.z - AlienNest.POS.z).length()
		if d < FIRE_RANGE + 600.0 and not _announced and _alive_count() > 0:
			_announced = true
			_call("radar", "Flak towers are waking up around the hive! Stay low and fast, or take them out.")
		elif d > 6500.0:
			_announced = false
		_fire_towers(delta, subject, jet != null)
		_wing_step(delta, jet, d)
	else:
		_clear_wing()


func _fire_towers(delta: float, subject: Node3D, flying: bool) -> void:
	for t in _towers:
		if not bool(t["alive"]):
			continue
		var body := t["body"] as Node3D
		if not is_instance_valid(body):
			continue
		var gap := Vector2(body.global_position.x - subject.global_position.x, body.global_position.z - subject.global_position.z).length()
		if gap > FIRE_RANGE:
			continue
		t["cool"] = float(t["cool"]) - delta
		if float(t["cool"]) > 0.0:
			continue
		t["cool"] = randf_range(2.2, 3.4)
		if flying:
			_flak(subject)
		else:
			_mortar(subject)


func _flak(jet: Node3D) -> void:
	var vel: Vector3 = jet.get("vel") if jet.get("vel") != null else Vector3.ZERO
	var at := jet.global_position + vel * 0.5 + Vector3(randf_range(-20.0, 20.0), randf_range(-12.0, 12.0), randf_range(-20.0, 20.0))
	_burst(at, 14.0, Color(1.0, 0.55, 0.25), 0.6)
	Sfx.play("explosion", -14.0)
	if at.distance_to(jet.global_position) < 15.0 and jet.has_method("take_damage"):
		jet.call("take_damage", FLAK_DAMAGE)


func _mortar(player: Node3D) -> void:
	var a := randf() * TAU
	var at := player.global_position + Vector3(cos(a), 0.0, sin(a)) * randf_range(2.0, 12.0)
	at.y = player.global_position.y + 0.5
	_burst(at, 7.0, Color(1.0, 0.4, 0.7), 0.7)
	Sfx.play("explosion", -12.0)
	if at.distance_to(player.global_position) < 5.0 and player.has_method("take_damage"):
		player.call("take_damage", MORTAR_DAMAGE)


# --- Allied wing ---

func _wing_step(delta: float, jet: Node3D, hive_distance: float) -> void:
	if jet == null or hive_distance > WING_DROP:
		_clear_wing()
		return
	if _wing.is_empty():
		if hive_distance < WING_RANGE and _alive_count() > 0:
			_form_wing(jet)
		return
	var basis := jet.global_transform.basis.orthonormalized()
	for w in _wing:
		var node := w["node"] as Node3D
		var slot: Vector3 = w["slot"]
		var goal := jet.global_position + basis * slot
		goal += Vector3(sin(_t * 0.9 + float(w["phase"])) * 3.0, sin(_t * 1.3 + float(w["phase"])) * 2.0, 0.0)
		node.global_position = node.global_position.lerp(goal, 1.0 - exp(-2.5 * delta))
		node.global_transform.basis = node.global_transform.basis.slerp(basis, 1.0 - exp(-3.0 * delta))
		w["cool"] = float(w["cool"]) - delta
		if float(w["cool"]) <= 0.0:
			w["cool"] = randf_range(1.2, 2.2)
			_strafe(node)


func _form_wing(jet: Node3D) -> void:
	for i in 3:
		var rig := AircraftKit.jet(Color(0.4, 0.45, 0.62), Color(0.3, 1.0, 0.6))
		rig.scale = Vector3.ONE * 1.8
		add_child(rig)
		rig.global_position = jet.global_position + Vector3(0.0, 40.0, 300.0)
		_wing.append({"node": rig, "slot": WING_SLOTS[i], "cool": randf_range(0.5, 2.0), "phase": float(i) * 2.1})
	_call(WING_NAMES[0], "Assault wing on your wing, lead. Weapons free. Flak towers first.")
	_call(WING_NAMES[1], "Tally on the hive. Keep it tight.")


func _strafe(node: Node3D) -> void:
	var best: Dictionary = {}
	var best_d := 1700.0
	for t in _towers:
		if not bool(t["alive"]) or not is_instance_valid(t["body"]):
			continue
		var d := node.global_position.distance_to((t["body"] as Node3D).global_position + Vector3(0.0, 30.0, 0.0))
		if d < best_d:
			best_d = d
			best = t
	if best.is_empty():
		return
	var target := (best["body"] as Node3D).global_position + Vector3(0.0, 30.0, 0.0)
	Fx.tracer(self, node.global_position, target, Color(0.3, 1.0, 0.6), 0.1)
	if randf() < 0.55:
		_on_tower_hit(30, best)


func _clear_wing() -> void:
	for w in _wing:
		if is_instance_valid(w["node"]):
			(w["node"] as Node).queue_free()
	_wing.clear()
