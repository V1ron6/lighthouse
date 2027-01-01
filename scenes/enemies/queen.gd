extends "res://scenes/enemies/heavy.gd"
## Stage 119: the Queen. No floating island any more: she is a huge, intelligent heavy that rules a
## hive. The old queen (the boss mission) is 2.4 times a man's size; a young queen, born when the
## hive has eaten enough, is 1.5 times and founds a daughter hive elsewhere (see hive_mind.gd).
## She fights like a heavy (flanks, judges the fight, exposed core after each swing) and calls
## her guards: a pair of soldiers every few seconds, faster when she is hurt.

const SoldierScript := preload("res://scenes/enemies/soldier.gd")
const MAX_GUARDS := 8

## Set before add_child.
var young := false
## Kept so the mission HUD that used to read the Mothership still works.
var shielded := false

var _summon := 8.0


func _ready() -> void:
	super()
	enemy_type = "young_queen" if young else "queen"
	intelligence = 3
	max_health = 500 if young else 1200
	health = max_health
	scale = Vector3.ONE * (1.5 if young else 2.4)
	shot_damage = 28 if young else 40
	move_speed = 3.2
	strike_range = 6.0
	preferred_range = 9.0
	_crown()


func phase_number() -> int:
	var fraction := float(health) / float(maxi(max_health, 1))
	return 1 + (1 if fraction < 0.66 else 0) + (1 if fraction < 0.33 else 0)


func _physics_process(delta: float) -> void:
	super(delta)
	if _dead:
		return
	_summon -= delta
	if _summon <= 0.0:
		_summon = 16.0 if float(health) > float(max_health) * 0.5 else 12.0
		_call_guards()


func _call_guards() -> void:
	if get_tree().get_nodes_in_group("hive_guard").size() >= MAX_GUARDS + 4 or get_parent() == null:
		return
	for i in 2:
		var guard: CharacterBody3D = SoldierScript.new()
		guard.set("hunt_only", true)
		guard.add_to_group("hive_guard")
		get_parent().add_child(guard)
		var a := randf() * TAU
		guard.global_position = global_position + Vector3(cos(a) * 5.0, 0.5, sin(a) * 5.0)


## A crown of bone spikes and a glowing brood sac on her back.
func _crown() -> void:
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color(0.85, 0.8, 0.7)
	bone.roughness = 0.8
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.45, 0.75)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.45, 0.75)
	glow.emission_energy_multiplier = 1.6
	for i in 7:
		var a := TAU * float(i) / 7.0
		var spike := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.07
		cone.height = 0.55 if i % 2 == 0 else 0.4
		cone.radial_segments = 5
		spike.mesh = cone
		spike.material_override = bone
		spike.position = Vector3(cos(a) * 0.27, 3.1, sin(a) * 0.27)
		spike.rotation = Vector3(sin(a) * 0.3, 0.0, -cos(a) * 0.3)
		_rig.add_child(spike)
	var sac := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.4
	ball.height = 0.8
	ball.radial_segments = 8
	ball.rings = 5
	sac.mesh = ball
	sac.material_override = glow
	sac.position = Vector3(0.0, 1.9, 0.45)
	sac.scale = Vector3(1.0, 1.2, 1.0)
	sac.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rig.add_child(sac)
