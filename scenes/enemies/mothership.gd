extends CharacterBody3D
## The Mothership: the boss. A floating island of rock carrying an alien hive, with its
## glowing core hanging underneath, circling over the field.
##
## The island breaks apart as it is hurt: three rim chunks fall away entering phase 2 and
## three more entering phase 3, and in phase 3 it sinks low so the core can be reached.
##
## Shield: while any escort it has launched is alive, damage is cut to 10%. Kill the
## escorts, then hit the core before it launches more.
## It thinks in three phases, chosen by its health:
##   1 (above 66%)   launches flyers, slow bolts
##   2 (33% to 66%)  drops soldiers as well, faster fire
##   3 (below 33%)   drops heavies, rapid three-bolt volleys, launches faster
## It always hunts the player first, otherwise the lighthouse.

signal died

const Fx := preload("res://scripts/fx.gd")
const Kit := preload("res://scripts/character_kit.gd")
const FlyerScript := preload("res://scenes/enemies/flyer.gd")
const SoldierScript := preload("res://scenes/enemies/soldier.gd")
const HeavyScript := preload("res://scenes/enemies/heavy.gd")

const MAX_HEALTH := 1200
## Altitude by phase: it comes down as it breaks up.
const ALTITUDES := [20.0, 15.0, 9.0]
## Rim chunks that fall away on entering each phase.
const CHUNK_PHASES := [[], [0, 2, 4], [1, 3, 5]]
const ORBIT_RADIUS := 12.0
const ORBIT_SPEED := 0.25
const SHIELD_FACTOR := 0.1
const FIRE_RANGE := 70.0
const BOLT_DAMAGE := 12
## Per phase: seconds between volleys, seconds between launches, escorts allowed at once.
const FIRE_INTERVALS := [1.6, 1.1, 0.9]
const LAUNCH_INTERVALS := [9.0, 7.0, 5.5]
const MAX_ESCORTS := [3, 4, 5]

const HULL_COLOR := Color(0.32, 0.2, 0.3)
const ROCK_COLOR := Color(0.34, 0.25, 0.32)
const TOP_COLOR := Color(0.38, 0.2, 0.36)
const RING_COLOR := Color(0.85, 0.3, 0.9)
const CORE_COLOR := Color(1.0, 0.7, 0.3)

var health := MAX_HEALTH
var max_health := MAX_HEALTH
var shielded := false

var _center := Vector3.ZERO
var _angle := 0.0
var _fire_cooldown := 3.0
var _launch_timer := 2.0
var _escorts: Array[Node] = []
var _target: Node3D = null
var _think_timer := 0.0
var _dead := false
var _shape: CollisionShape3D
var _hull_material: StandardMaterial3D
var _shield_mesh: MeshInstance3D
var _altitude: float = ALTITUDES[0]
var _island: Node3D
var _ring: Node3D
var _core_material: StandardMaterial3D
var _chunks: Array[Node3D] = []
var _debris: Array[Node3D] = []
var _last_phase := 0
var _clock := 0.0


func _ready() -> void:
	add_to_group("enemies")
	_center = global_position
	_center.y = 0.0
	global_position = _orbit_position()

	_shape = CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 7.5
	_shape.shape = sphere
	_shape.position = Vector3(0.0, -1.5, 0.0)
	add_child(_shape)

	_build_island()

	_shield_mesh = MeshInstance3D.new()
	var shield := SphereMesh.new()
	shield.radius = 11.5
	shield.height = 23.0
	var shield_material := StandardMaterial3D.new()
	shield_material.albedo_color = Color(0.3, 0.88, 1.0, 0.18)
	shield_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shield_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shield.material = shield_material
	_shield_mesh.mesh = shield
	_shield_mesh.position = Vector3(0.0, -1.5, 0.0)
	add_child(_shield_mesh)


## Rock island: a flat hex top, an inverted cone with spikes below, six rim chunks that can
## fall away, a hive tower with four spires, a glowing ring and the core underneath.
func _build_island() -> void:
	_hull_material = Kit._mat(ROCK_COLOR, 0.2)
	var top_material := Kit._mat(TOP_COLOR)
	var plate := Kit._mat(HULL_COLOR.lightened(0.18), 0.4)
	var glow := Fx.glow_material(RING_COLOR)
	_core_material = Fx.glow_material(CORE_COLOR)
	_island = Node3D.new()
	add_child(_island)

	Kit._part(_island, Kit._blob(1.0), top_material, Vector3(0.0, 0.3, 0.0), Vector3.ZERO, Vector3(7.0, 0.8, 7.0))
	var cone := CylinderMesh.new()
	cone.top_radius = 6.4
	cone.bottom_radius = 0.9
	cone.height = 6.0
	cone.radial_segments = 6
	cone.rings = 1
	Kit._part(_island, cone, _hull_material, Vector3(0.0, -2.9, 0.0))
	for i in 7:
		var angle := i * TAU / 7.0 + 0.3
		var radius := 2.0 + (i % 3) * 1.0
		var length := 2.0 + (i % 4) * 0.8
		Kit._part(_island, Kit._prism(Vector3(0.9, length, 0.9)), _hull_material,
			Vector3(cos(angle) * radius, -3.2 - length * 0.3, sin(angle) * radius), Vector3(PI, 0.0, 0.0))

	# Rim chunks.
	for i in 6:
		var angle := i * TAU / 6.0
		var chunk := Node3D.new()
		chunk.position = Vector3(cos(angle) * 6.2, -0.2, sin(angle) * 6.2)
		_island.add_child(chunk)
		Kit._part(chunk, Kit._blob(1.0), _hull_material, Vector3.ZERO, Vector3.ZERO, Vector3(1.9, 1.2, 1.9))
		Kit._part(chunk, Kit._prism(Vector3(1.4, 2.2, 1.4)), _hull_material, Vector3(0.0, -1.6, 0.0), Vector3(PI, 0.0, 0.0))
		Kit._part(chunk, Kit._prism(Vector3(0.5, 1.4, 0.5)), glow, Vector3(0.0, 1.3, 0.0), Vector3(0.0, 0.0, 0.15 * (i % 3 - 1)))
		_chunks.append(chunk)

	# Hive tower and spires.
	var base := CylinderMesh.new()
	base.top_radius = 1.4
	base.bottom_radius = 1.9
	base.height = 1.6
	base.radial_segments = 6
	Kit._part(_island, base, plate, Vector3(0.0, 1.4, 0.0))
	var mid := CylinderMesh.new()
	mid.top_radius = 0.9
	mid.bottom_radius = 1.3
	mid.height = 2.2
	mid.radial_segments = 6
	Kit._part(_island, mid, top_material, Vector3(0.0, 3.3, 0.0))
	Kit._part(_island, Kit._prism(Vector3(1.1, 3.2, 1.1)), plate, Vector3(0.0, 6.0, 0.0))
	Kit._part(_island, Kit._blob(0.3), glow, Vector3(0.0, 7.7, 0.0))
	Kit._part(_island, Kit._blob(0.5), Fx.glow_material(CORE_COLOR), Vector3(0.0, 4.2, -1.0))
	for i in 4:
		var angle := i * TAU / 4.0 + PI * 0.25
		var at := Vector3(cos(angle) * 3.6, 0.0, sin(angle) * 3.6)
		Kit._part(_island, Kit._prism(Vector3(0.9, 2.6, 0.9)), plate, at + Vector3(0.0, 1.9, 0.0))
		Kit._part(_island, Kit._blob(0.2), glow, at + Vector3(0.0, 3.3, 0.0))

	# Glowing ring of eight segments.
	_ring = Node3D.new()
	_ring.position = Vector3(0.0, 0.7, 0.0)
	_island.add_child(_ring)
	for i in 8:
		var angle := i * TAU / 8.0
		Kit._part(_ring, Kit._box(Vector3(2.4, 0.18, 0.5)), glow,
			Vector3(cos(angle) * 6.9, 0.0, sin(angle) * 6.9), Vector3(0.0, -angle - PI * 0.5, 0.0))

	# The core, held under the island by claws.
	Kit._part(_island, Kit._blob(1.25), _core_material, Vector3(0.0, -5.4, 0.0))
	for i in 3:
		var angle := i * TAU / 3.0
		Kit._part(_island, Kit._prism(Vector3(0.4, 1.8, 0.4)), plate, Vector3(cos(angle) * 1.1, -4.6, sin(angle) * 1.1))

	# A few small rocks drifting around it.
	for i in 6:
		var rock := Node3D.new()
		Kit._part(rock, Kit._blob(0.5 + (i % 3) * 0.2), _hull_material, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.8, 1.0))
		rock.set_meta("angle", randf() * TAU)
		rock.set_meta("radius", 10.0 + (i % 3) * 1.5)
		rock.set_meta("height", -2.0 + (i % 4) * 1.4)
		rock.set_meta("speed", 0.3 + (i % 3) * 0.12)
		_island.add_child(rock)
		_debris.append(rock)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_clock += delta
	_angle += ORBIT_SPEED * delta
	_altitude = move_toward(_altitude, ALTITUDES[_phase()], 2.0 * delta)
	global_position = _orbit_position()
	rotation.y += delta * 0.12
	_animate_island(delta)

	_think_timer -= delta
	if _think_timer <= 0.0:
		_think_timer = 0.4
		_pick_target()
		_update_shield()
		var now := _phase()
		while _last_phase < now:
			_last_phase += 1
			_break_chunks(CHUNK_PHASES[_last_phase])

	var phase := _phase()
	_fire_cooldown -= delta
	if _fire_cooldown <= 0.0 and _target != null:
		_fire_cooldown = FIRE_INTERVALS[phase]
		_fire_volley(phase)

	_launch_timer -= delta
	if _launch_timer <= 0.0:
		_launch_timer = LAUNCH_INTERVALS[phase]
		if _escort_count() < MAX_ESCORTS[phase]:
			_launch_escort(phase)


func _animate_island(delta: float) -> void:
	_island.position.y = sin(_clock * 0.8) * 0.35
	_island.rotation.z = sin(_clock * 0.5) * 0.03
	_ring.rotation.y += delta * 0.4
	_core_material.emission_energy_multiplier = 1.2 + 0.5 * sin(_clock * 4.0) + (0.0 if shielded else 1.5)
	for rock in _debris:
		var angle: float = float(rock.get_meta("angle")) + float(rock.get_meta("speed")) * delta
		rock.set_meta("angle", angle)
		var radius: float = rock.get_meta("radius")
		rock.position = Vector3(cos(angle) * radius, float(rock.get_meta("height")), sin(angle) * radius)
		rock.rotation.y += delta


## Rim chunks break off and fall; they are scenery, they do no damage.
func _break_chunks(indices: Array) -> void:
	for i in indices:
		var chunk := _chunks[i]
		if not is_instance_valid(chunk):
			continue
		chunk.reparent(get_tree().current_scene, true)
		var tween := chunk.create_tween().set_parallel(true)
		var start := chunk.global_position
		tween.tween_property(chunk, "global_position", start + Vector3(randf_range(-6.0, 6.0), -45.0, randf_range(-6.0, 6.0)), 3.2).set_ease(Tween.EASE_IN)
		tween.tween_property(chunk, "rotation", Vector3(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0), randf_range(-2.0, 2.0)), 3.2)
		get_tree().create_timer(3.4).timeout.connect(chunk.queue_free)
	Sfx.play("hit", -4.0)


func _orbit_position() -> Vector3:
	return _center + Vector3(cos(_angle) * ORBIT_RADIUS, _altitude, sin(_angle) * ORBIT_RADIUS)


## 0, 1 or 2.
func _phase() -> int:
	var fraction := float(health) / max_health
	if fraction > 0.66:
		return 0
	if fraction > 0.33:
		return 1
	return 2


func phase_number() -> int:
	return _phase() + 1


func _pick_target() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player != null:
		_target = player
		return
	_target = get_tree().get_first_node_in_group("base") as Node3D


func _fire_volley(phase: int) -> void:
	var bolts := 3 if phase == 2 else 1
	for i in bolts:
		var aim := _target.global_position + Vector3(randf_range(-1.5, 1.5), 1.0, randf_range(-1.5, 1.5))
		if global_position.distance_to(aim) > FIRE_RANGE:
			return
		if _target.has_method("take_damage") and randf() < 0.6:
			_target.take_damage(BOLT_DAMAGE)
		Fx.tracer(self, global_position + Vector3(0.0, -5.0, 0.0), aim, RING_COLOR, 0.12)
	Sfx.play("alien_bolt", -6.0)


func _launch_escort(phase: int) -> void:
	var roll := randf()
	var escort: CharacterBody3D
	if phase == 2 and roll < 0.35:
		escort = HeavyScript.new()
	elif phase >= 1 and roll < 0.6:
		escort = SoldierScript.new()
	else:
		escort = FlyerScript.new()
	escort.position = Vector3(global_position.x + randf_range(-3.0, 3.0), 0.2, global_position.z + randf_range(-3.0, 3.0))
	get_tree().current_scene.add_child(escort)
	_escorts.append(escort)
	Sfx.play("radio", -10.0)


func _escort_count() -> int:
	var alive: Array[Node] = []
	for escort in _escorts:
		if is_instance_valid(escort) and escort.is_in_group("enemies"):
			alive.append(escort)
	_escorts = alive
	return alive.size()


func _update_shield() -> void:
	shielded = _escort_count() > 0
	_shield_mesh.visible = shielded


# --- Damage ---

func take_hit(damage: int) -> void:
	if _dead:
		return
	var factor := SHIELD_FACTOR if shielded else 1.0
	health -= maxi(1, roundi(damage * factor))
	Sfx.play("hit", -12.0)
	_hull_material.albedo_color = Color.WHITE
	get_tree().create_timer(0.08).timeout.connect(_restore_color)
	if health <= 0:
		_die()


func _restore_color() -> void:
	if not _dead:
		_hull_material.albedo_color = ROCK_COLOR


func _die() -> void:
	_dead = true
	Sfx.play("explosion", 0.0)
	Music.set_floor(0.1)
	remove_from_group("enemies")
	_shape.set_deferred("disabled", true)
	_shield_mesh.visible = false
	for escort in _escorts:
		if is_instance_valid(escort) and escort.has_method("take_hit"):
			escort.take_hit(9999)
	died.emit()
	EventBus.enemy_killed.emit("mothership")
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ZERO, 1.2)
	tween.tween_callback(queue_free)
