extends Node3D
## Starter energy rifle. Child of the player's camera.
## Hitscan, hold to fire. Each shot builds heat. At 100 the rifle overheats and
## locks until it has cooled to 40. No reloading, so it suits touch controls.

signal fired
signal heat_changed(heat: float, overheated: bool)

const WeaponData := preload("res://data/weapon_data.gd")
const FxScript := preload("res://scripts/fx.gd")
const WeaponModels := preload("res://scenes/weapons/weapon_models.gd")
const PhysKit := preload("res://scripts/phys_kit.gd")

const COOL_RATE := 28.0
const COOL_DELAY := 0.35
const OVERHEAT_AT := 100.0
const RECOVER_AT := 40.0

var weapon_id := "energy_rifle"
var weapon_name := "Energy rifle"
var damage := 25
var fire_interval := 0.15
var pellets := 1
var spread := 0.0
var heat_per_shot := 8.0
var shot_range := 100.0
var splash := 0.0
var chain := 0
var bolt_color := Color(0.3, 0.88, 1.0)
var sound := "rifle"

var trigger_held := false
var exclude_rid: RID
var heat := 0.0
var overheated := false

var _cooldown := 0.0
var _since_shot := 0.0
var _camera: Camera3D
var _muzzle: Node3D
var _flash: MeshInstance3D
var _rig: Node3D
var _rig_home := Vector3.ZERO
var _recoil := 0.0
var _last_heat := -1.0
var _last_overheated := false
var _gauge: Node3D
var _gauge_mat: StandardMaterial3D


## Call before adding to the tree.
func configure(id: String) -> void:
	var stats := WeaponData.stats(id)
	weapon_id = id
	weapon_name = String(stats["name"])
	damage = int(float(stats["damage"]) * (1.0 + 0.15 * float(GameManager.weapon_level(id))))
	fire_interval = float(stats["interval"])
	pellets = int(stats["pellets"])
	spread = float(stats["spread"])
	heat_per_shot = float(stats["heat"])
	shot_range = float(stats["range"])
	splash = float(stats["splash"])
	chain = int(stats["chain"])
	bolt_color = stats["color"]
	sound = String(stats["sound"])


func _ready() -> void:
	_camera = get_parent() as Camera3D
	_build_model()


func _physics_process(delta: float) -> void:
	_cooldown -= delta
	_since_shot += delta
	# Recoil: the model kicks back and eases home.
	_recoil = move_toward(_recoil, 0.0, delta * 7.0)
	if _rig != null:
		_rig.position = _rig_home + Vector3(0.0, 0.012 * _recoil, 0.07 * _recoil)
		_rig.rotation.x = 0.06 * _recoil

	if trigger_held and not overheated and _cooldown <= 0.0:
		_shoot()
	elif _since_shot >= COOL_DELAY and heat > 0.0:
		heat = maxf(0.0, heat - COOL_RATE * delta)

	if overheated and heat <= RECOVER_AT:
		overheated = false

	if heat != _last_heat or overheated != _last_overheated:
		_last_heat = heat
		_last_overheated = overheated
		heat_changed.emit(heat, overheated)
	_update_gauge()


func _shoot() -> void:
	_cooldown = fire_interval
	_since_shot = 0.0
	heat += heat_per_shot
	if heat >= OVERHEAT_AT:
		heat = OVERHEAT_AT
		overheated = true
	fired.emit()
	_recoil = 1.0 if damage < 100 else 1.6
	_show_flash()

	var from := _camera.global_position
	var forward := -_camera.global_transform.basis.z
	for i in pellets:
		var dir := forward
		if spread > 0.0:
			dir = (forward + _camera.global_transform.basis.x * randf_range(-spread, spread) \
				+ _camera.global_transform.basis.y * randf_range(-spread, spread)).normalized()
		_fire_ray(from, dir)
	Sfx.play(sound, -4.0)


func _fire_ray(from: Vector3, dir: Vector3) -> void:
	var to := from + dir * shot_range
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [exclude_rid]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)

	var end := to
	if not hit.is_empty():
		end = hit["position"]
		var collider: Object = hit["collider"]
		if collider != null and collider.has_method("take_hit"):
			collider.take_hit(damage)
			EventBus.hit_landed.emit()
			FxScript.damage_number(self, end, damage, bolt_color.lerp(Color.WHITE, 0.5))
		PhysKit.nudge(collider, end, dir, float(damage) * 0.2)
		if splash > 0.0:
			PhysKit.blast(get_tree(), end, maxf(splash, 3.0), 5.0)
			_apply_splash(end, collider)
		if chain > 0 and collider != null:
			_apply_chain(end, collider)
		_spawn_impact(end)
	_spawn_tracer(_muzzle.global_position, end)


func _apply_splash(centre: Vector3, direct: Object) -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == direct or not enemy.has_method("take_hit"):
			continue
		if enemy.global_position.distance_to(centre) <= splash:
			enemy.take_hit(int(damage * 0.6))
			EventBus.hit_landed.emit()


func _apply_chain(start: Vector3, first: Object) -> void:
	var done: Array = [first]
	var at := start
	var dmg := damage
	for i in chain:
		var best: Node3D = null
		var best_distance := 8.0
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if done.has(enemy) or not enemy.has_method("take_hit"):
				continue
			var d: float = enemy.global_position.distance_to(at)
			if d < best_distance:
				best_distance = d
				best = enemy
		if best == null:
			return
		dmg = int(dmg * 0.7)
		best.take_hit(dmg)
		EventBus.hit_landed.emit()
		var to: Vector3 = best.global_position + Vector3(0.0, 1.0, 0.0)
		_spawn_tracer(at, to)
		done.append(best)
		at = to


func _build_model() -> void:
	var parts := {}
	_rig = WeaponModels.build(self, weapon_id, bolt_color, parts)
	_muzzle = parts["muzzle"]
	_flash = parts["flash"]
	_rig_home = _rig.position
	_build_gauge()


## A thin holographic strip floating above the weapon: it grows with heat, goes amber then red,
## and blinks while the weapon is overheated. This replaces the old heat bar on the screen.
func _build_gauge() -> void:
	var track := MeshInstance3D.new()
	var track_mesh := BoxMesh.new()
	track_mesh.size = Vector3(0.012, 0.004, 0.2)
	track.mesh = track_mesh
	track.position = Vector3(0.0, 0.135, -0.02)
	var track_mat := StandardMaterial3D.new()
	track_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	track_mat.albedo_color = Color(0.3, 0.88, 1.0, 0.18)
	track_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	track.material_override = track_mat
	track.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rig.add_child(track)
	_gauge = Node3D.new()
	_gauge.position = Vector3(0.0, 0.135, 0.08)
	_rig.add_child(_gauge)
	var bar := MeshInstance3D.new()
	var bar_mesh := BoxMesh.new()
	bar_mesh.size = Vector3(0.016, 0.01, 1.0)
	bar.mesh = bar_mesh
	bar.position.z = -0.5
	_gauge_mat = StandardMaterial3D.new()
	_gauge_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bar.material_override = _gauge_mat
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gauge.add_child(bar)
	_update_gauge()


func _update_gauge() -> void:
	if _gauge == null:
		return
	var fill := clampf(heat / OVERHEAT_AT, 0.0, 1.0)
	_gauge.scale.z = maxf(0.002, fill * 0.2)
	var colour := Color(0.3, 0.88, 1.0).lerp(Color(1.0, 0.75, 0.2), clampf(fill * 2.0, 0.0, 1.0))
	colour = colour.lerp(Color(1.0, 0.2, 0.15), clampf((fill - 0.5) * 2.0, 0.0, 1.0))
	if overheated:
		colour = Color(1.0, 0.15, 0.1)
		_gauge.visible = floori(Time.get_ticks_msec() / 120.0) % 2 == 0
	else:
		_gauge.visible = true
	_gauge_mat.albedo_color = colour


func _show_flash() -> void:
	_flash.visible = true
	get_tree().create_timer(0.04).timeout.connect(func(): _flash.visible = false)


func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 0.1:
		return
	var tracer := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.025, 0.025, length)
	mesh.material = _glow_material(bolt_color)
	tracer.mesh = mesh
	get_tree().current_scene.add_child(tracer)
	tracer.global_position = (from + to) / 2.0
	var dir := (to - from).normalized()
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	tracer.look_at(to, up)
	get_tree().create_timer(0.05).timeout.connect(tracer.queue_free)


func _spawn_impact(position_in_world: Vector3) -> void:
	var marker := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.08
	sphere.height = 0.16
	sphere.material = _glow_material(Color(1.0, 0.8, 0.4))
	marker.mesh = sphere
	get_tree().current_scene.add_child(marker)
	marker.global_position = position_in_world
	get_tree().create_timer(0.2).timeout.connect(marker.queue_free)


func _glow_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
