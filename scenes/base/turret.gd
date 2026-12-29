extends StaticBody3D
## Vantage-point gun tower (Stage 95). A steel tower with a twin-barrel gun on top, placed on
## the perimeter where it can see over the fence. It fires on its own at the nearest alien in
## range. Walk to the foot of the tower and take the "Man the turret" prompt to sit behind the
## gun yourself: the mouse aims, fire shoots (faster and harder than the automatic gun), the gun
## heats up and locks briefly if you hold the trigger too long.
## base_defence.gd handles the prompt and moves the player; this script handles the rest.

const DetailKit := preload("res://scripts/detail_kit.gd")
const Fx := preload("res://scripts/fx.gd")
const Keybinds := preload("res://scripts/keybinds.gd")

const RANGE := 95.0
const FIRE_INTERVAL := 0.4
const DAMAGE := 26
const BOLT_COLOR := Color(1.0, 0.8, 0.4)
const TOWER_HEIGHT := 7.0
## How close to the foot of the tower you must stand to man the gun.
const MOUNT_REACH := 5.5
const MANUAL_RANGE := 170.0
const MANUAL_INTERVAL := 0.12
const MANUAL_DAMAGE := 30
const HEAT_PER_SHOT := 3.2
const COOL_RATE := 26.0
const PITCH_MIN := -0.45
const PITCH_MAX := 1.15

var mounted := false
## Stage 103: the tower's level (1 to 3) and the pad it stands on.
var level := 1
var pad := -1
var _plate: MeshInstance3D = null
var _plate_mesh: BoxMesh = null
var _tag: Label3D = null

var _head: Node3D
var _cam: Camera3D
var _muzzles: Array[Node3D] = []
var _dish: Node3D
var _beacon: MeshInstance3D
var _cooldown := 0.0
var _clock := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _heat := 0.0
var _locked := false
var _side := 0
var _kick := 0.0
var _touch = null
var _skip: Array[RID] = []
var _layer: CanvasLayer = null
var _label: Label = null


func _ready() -> void:
	add_to_group("turrets")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, TOWER_HEIGHT, 3.0)
	shape.shape = box
	shape.position = Vector3(0.0, TOWER_HEIGHT * 0.5, 0.0)
	add_child(shape)
	_build_tower()
	_build_gun()
	_build_level_marks()
	apply_level(level)


# --- Building ---

func _mat(color: Color, metallic: float = 0.6, rough: float = 0.55) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = rough
	return m


func _box(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node


func _build_tower() -> void:
	var steel := _mat(Color(0.2, 0.26, 0.36))
	var dark := _mat(Color(0.12, 0.15, 0.2))
	var trim := Fx.glow_material(Color(0.3, 0.88, 1.0))
	# Four legs and a core column.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(self, Vector3(sx * 1.3, TOWER_HEIGHT * 0.5, sz * 1.3), Vector3(0.32, TOWER_HEIGHT, 0.32), steel)
	_box(self, Vector3(0.0, TOWER_HEIGHT * 0.5, 0.0), Vector3(0.9, TOWER_HEIGHT, 0.9), dark)
	# Cross-bracing at three heights.
	for y in [1.4, 3.4, 5.4]:
		for s in [-1.3, 1.3]:
			_box(self, Vector3(0.0, y, s), Vector3(2.6, 0.14, 0.14), steel)
			_box(self, Vector3(s, y, 0.0), Vector3(0.14, 0.14, 2.6), steel)
	# Concrete foot.
	_box(self, Vector3(0.0, 0.2, 0.0), Vector3(3.6, 0.4, 3.6), _mat(Color(0.42, 0.44, 0.46), 0.1, 0.9))
	# A ladder on the +Z face.
	for sx in [-0.35, 0.35]:
		_box(self, Vector3(sx, TOWER_HEIGHT * 0.5, 1.62), Vector3(0.07, TOWER_HEIGHT, 0.07), steel)
	for i in 14:
		_box(self, Vector3(0.0, 0.5 + float(i) * 0.46, 1.62), Vector3(0.7, 0.05, 0.05), steel)
	# Deck, armour panels and rail.
	_box(self, Vector3(0.0, TOWER_HEIGHT, 0.0), Vector3(4.4, 0.3, 4.4), dark)
	_box(self, Vector3(0.0, TOWER_HEIGHT - 0.2, 0.0), Vector3(4.6, 0.1, 4.6), trim)
	for s in [-2.15, 2.15]:
		_box(self, Vector3(0.0, TOWER_HEIGHT + 0.5, s), Vector3(4.4, 0.7, 0.1), steel)
		_box(self, Vector3(s, TOWER_HEIGHT + 0.5, 0.0), Vector3(0.1, 0.7, 4.4), steel)
		_box(self, Vector3(0.0, TOWER_HEIGHT + 1.05, s), Vector3(4.4, 0.07, 0.07), trim)
		_box(self, Vector3(s, TOWER_HEIGHT + 1.05, 0.0), Vector3(0.07, 0.07, 4.4), trim)
	# Sandbag ring and ammo crates at the foot, hazard stripes on the legs, a floodlight under the deck.
	var sand := _mat(Color(0.55, 0.48, 0.34), 0.0, 0.95)
	var stripe := _mat(Color(0.9, 0.7, 0.1), 0.1, 0.8)
	for i in 14:
		var a := TAU * float(i) / 14.0
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.45:
			continue  # keep the ladder side clear
		var bag := _box(self, Vector3(cos(a) * 3.1, 0.3, sin(a) * 3.1), Vector3(1.0, 0.5, 0.5), sand)
		bag.rotation.y = -a + PI * 0.5
	_box(self, Vector3(-2.2, 0.35, 2.0), Vector3(0.9, 0.7, 0.6), _mat(Color(0.25, 0.32, 0.2), 0.2, 0.8))
	_box(self, Vector3(-2.3, 0.9, 2.0), Vector3(0.7, 0.4, 0.5), _mat(Color(0.25, 0.32, 0.2), 0.2, 0.8))
	for sx in [-1.3, 1.3]:
		for sz in [-1.3, 1.3]:
			_box(self, Vector3(sx, 0.9, sz), Vector3(0.36, 0.5, 0.36), stripe)
	_box(self, Vector3(0.0, TOWER_HEIGHT - 0.5, 2.1), Vector3(0.5, 0.25, 0.3), Fx.glow_material(Color(1.0, 0.95, 0.8)))
	# A blinking beacon on a corner mast.
	_box(self, Vector3(1.95, TOWER_HEIGHT + 1.2, 1.95), Vector3(0.08, 2.4, 0.08), steel)
	_beacon = _box(self, Vector3(1.95, TOWER_HEIGHT + 2.5, 1.95), Vector3(0.24, 0.24, 0.24), Fx.glow_material(Color(1.0, 0.2, 0.2)))
	_detail_tower()


func _build_gun() -> void:
	var steel := _mat(Color(0.22, 0.28, 0.38))
	var dark := _mat(Color(0.12, 0.15, 0.2))
	var pedestal := CylinderMesh.new()
	pedestal.top_radius = 0.8
	pedestal.bottom_radius = 0.95
	pedestal.height = 0.9
	pedestal.material = steel
	var ped := MeshInstance3D.new()
	ped.mesh = pedestal
	ped.position = Vector3(0.0, TOWER_HEIGHT + 0.6, 0.0)
	add_child(ped)

	_head = Node3D.new()
	_head.position = Vector3(0.0, TOWER_HEIGHT + 1.55, 0.0)
	add_child(_head)
	_box(_head, Vector3.ZERO, Vector3(1.7, 0.8, 1.9), steel)
	_box(_head, Vector3(0.0, 0.46, 0.0), Vector3(1.9, 0.12, 2.0), dark)
	for sx in [-0.95, 0.95]:
		_box(_head, Vector3(sx, 0.05, -0.1), Vector3(0.12, 0.9, 1.5), dark)
	_box(_head, Vector3(0.0, 0.65, -0.9), Vector3(0.34, 0.3, 0.4), Fx.glow_material(Color(1.0, 0.95, 0.7)))
	for sx in [-0.45, 0.45]:
		_box(_head, Vector3(sx, 0.0, -1.2), Vector3(0.32, 0.32, 1.0), dark)
		_box(_head, Vector3(sx, 0.0, -2.4), Vector3(0.18, 0.18, 3.0), steel)
		_box(_head, Vector3(sx, 0.0, -3.9), Vector3(0.12, 0.12, 0.2), Fx.glow_material(Color(0.3, 0.88, 1.0)))
		var muzzle := Node3D.new()
		muzzle.position = Vector3(sx, 0.0, -4.05)
		_head.add_child(muzzle)
		_muzzles.append(muzzle)
	# Radar dish on a mast.
	_box(_head, Vector3(0.8, 0.8, 0.5), Vector3(0.06, 0.7, 0.06), steel)
	_dish = Node3D.new()
	_dish.position = Vector3(0.8, 1.2, 0.5)
	_head.add_child(_dish)
	var dish_mesh := CylinderMesh.new()
	dish_mesh.top_radius = 0.5
	dish_mesh.bottom_radius = 0.08
	dish_mesh.height = 0.18
	dish_mesh.material = _mat(Color(0.7, 0.75, 0.8), 0.8, 0.4)
	var dish := MeshInstance3D.new()
	dish.mesh = dish_mesh
	dish.rotation.x = deg_to_rad(70.0)
	_dish.add_child(dish)
	_detail_gun()
	# The gunner's camera sits behind and above the barrels.
	_cam = Camera3D.new()
	_cam.position = Vector3(0.0, 0.8, 0.9)
	_cam.fov = 68.0
	_cam.far = 1500.0
	_head.add_child(_cam)


# --- Levels (Stage 103) ---

func damage_scale() -> float:
	return 1.0 + 0.35 * float(level - 1)


func fire_interval() -> float:
	return FIRE_INTERVAL * pow(0.85, float(level - 1))


func shot_range() -> float:
	return RANGE + 15.0 * float(level - 1)


## A glowing plate under the deck and a level tag; both change with the level.
func _build_level_marks() -> void:
	_plate_mesh = BoxMesh.new()
	_plate_mesh.size = Vector3(4.7, 0.08, 4.7)
	_plate = MeshInstance3D.new()
	_plate.mesh = _plate_mesh
	_plate.position = Vector3(0.0, TOWER_HEIGHT - 0.28, 0.0)
	add_child(_plate)
	_tag = Label3D.new()
	_tag.font_size = 56
	_tag.pixel_size = 0.012
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.position = Vector3(0.0, TOWER_HEIGHT + 4.2, 0.0)
	_tag.outline_size = 10
	add_child(_tag)


func apply_level(new_level: int) -> void:
	level = clampi(new_level, 1, 3)
	if _plate == null:
		return
	var colors := [Color(0.3, 0.88, 1.0), Color(1.0, 0.8, 0.3), Color(1.0, 0.35, 0.3)]
	var color: Color = colors[level - 1]
	_plate_mesh.material = Fx.glow_material(color)
	_tag.text = "LV %d" % level
	_tag.modulate = color


# --- Manning the gun ---

func can_mount_from(p: Vector3) -> bool:
	if mounted:
		return false
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() <= MOUNT_REACH and p.y - global_position.y < 3.5


## Where a gunner stands when climbing down.
func exit_point() -> Vector3:
	return global_position + global_transform.basis * Vector3(0.0, 0.2, 3.4)


## Where the player's body waits while they man the gun.
func seat_point() -> Vector3:
	return global_position + Vector3(0.0, TOWER_HEIGHT + 0.3, 0.0)


func mount(player) -> void:
	mounted = true
	_touch = player.get("touch")
	_skip = [get_rid()]
	if player is CollisionObject3D:
		_skip.append((player as CollisionObject3D).get_rid())
	_yaw = _head.rotation.y
	_pitch = _head.rotation.x
	_heat = 0.0
	_locked = false
	_cam.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_layer = CanvasLayer.new()
	_layer.layer = 4
	add_child(_layer)
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_label.offset_top = -78.0
	_label.offset_left = -300.0
	_label.offset_right = 300.0
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", Color(0.6, 0.95, 1.0))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_label.add_theme_constant_override("outline_size", 5)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_label)
	var cross := Label.new()
	cross.text = "+"
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross.offset_left = -20.0
	cross.offset_right = 20.0
	cross.offset_top = -20.0
	cross.offset_bottom = 20.0
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cross.add_theme_font_size_override("font_size", 34)
	cross.add_theme_color_override("font_color", Color(1.0, 0.8, 0.4))
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(cross)


func dismount() -> void:
	mounted = false
	_touch = null
	if _layer != null:
		_layer.queue_free()
		_layer = null
	_cam.current = false


func _unhandled_input(event: InputEvent) -> void:
	if not mounted:
		return
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		_aim(motion.relative * 0.0025 * Quality.mouse_sens)


func _aim(amount: Vector2) -> void:
	_yaw -= amount.x
	_pitch = clampf(_pitch - amount.y, PITCH_MIN, PITCH_MAX)


# --- Firing ---

func _physics_process(delta: float) -> void:
	_clock += delta
	_cooldown -= delta
	_kick = move_toward(_kick, 0.0, delta * 5.0)
	_dish.rotate_y(delta * 1.6)
	_beacon.visible = fmod(_clock, 1.6) < 0.25
	if mounted:
		_manual(delta)
	else:
		_heat = move_toward(_heat, 0.0, COOL_RATE * delta)
		_auto()


func _auto() -> void:
	var target := _nearest_enemy()
	if target == null:
		return
	var aim_point := target.global_position + Vector3(0.0, 0.5, 0.0)
	var to_target := aim_point - _head.global_position
	if absf(to_target.normalized().dot(Vector3.UP)) < 0.99:
		_head.look_at(aim_point, Vector3.UP)
	if _cooldown <= 0.0:
		_cooldown = fire_interval()
		target.take_hit(int(float(DAMAGE) * damage_scale() * (1.3 if GameManager.has_research("turret") else 1.0)))
		Fx.tracer(self, _next_muzzle().global_position, aim_point, BOLT_COLOR)
		_kick = 0.5
		Sfx.play("turret", -7.0)


func _next_muzzle() -> Node3D:
	_side = (_side + 1) % _muzzles.size()
	return _muzzles[_side]


func _manual(delta: float) -> void:
	if _touch != null:
		_aim(_touch.consume_look() * 0.004)
	_head.rotation = Vector3(_pitch, _yaw, 0.0)
	_head.position.z = _kick * 0.12
	_heat = maxf(0.0, _heat - COOL_RATE * delta * (1.6 if _locked else 1.0))
	if _locked and _heat <= 30.0:
		_locked = false
	var trigger: bool = Input.is_action_pressed("fire") or (_touch != null and bool(_touch.fire_held))
	if trigger and _cooldown <= 0.0 and not _locked:
		_fire_manual()
	var heat_pct := int(_heat)
	_label.text = "TURRET   heat %d%%%s\nmouse aims, fire shoots, [%s] to climb down" % [heat_pct, "  OVERHEATED" if _locked else "", Keybinds.label("use")]
	_label.modulate = Color(1.0, 0.45, 0.35) if _locked else Color(1, 1, 1)


func _fire_manual() -> void:
	_cooldown = MANUAL_INTERVAL
	_heat += HEAT_PER_SHOT
	if _heat >= 100.0:
		_locked = true
		_heat = 100.0
	var from := _cam.global_position
	var dir := -_cam.global_transform.basis.z
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * MANUAL_RANGE)
	query.exclude = _skip
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var end: Vector3 = from + dir * MANUAL_RANGE
	if not hit.is_empty():
		end = hit["position"]
		var collider: Object = hit["collider"]
		if collider != null and collider.has_method("take_hit"):
			collider.take_hit(int(float(MANUAL_DAMAGE) * damage_scale() * (1.3 if GameManager.has_research("turret") else 1.0)))
			EventBus.hit_landed.emit()
	var muzzle := _next_muzzle().global_position
	Fx.tracer(self, muzzle, end, BOLT_COLOR)
	_kick = 1.0
	Sfx.play("turret", -4.0)


func _nearest_enemy() -> Node3D:
	var best: Node3D = null
	var best_distance := shot_range()
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var enemy_3d := enemy as Node3D
		if enemy_3d == null or not is_instance_valid(enemy_3d):
			continue
		var distance := _head.global_position.distance_to(enemy_3d.global_position)
		if distance < best_distance:
			best_distance = distance
			best = enemy_3d
	return best

# --- Stage 112: realistic detail (merged meshes, no collision) ---

func _detail_tower() -> void:
	var b := DetailKit.Batch.new()
	var steel := DetailKit.mat(Color(0.22, 0.28, 0.38), 0.0, 0.6, 0.55)
	var dark := DetailKit.mat(Color(0.12, 0.15, 0.2), 0.0, 0.6, 0.55)
	var warm := DetailKit.mat(Color(1.0, 0.95, 0.8), 2.0)
	# X bracing on all four faces, between the cross-bars.
	var rise := 2.0
	var run := 2.6
	var diag := sqrt(run * run + rise * rise)
	var ang := atan2(rise, run)
	for y0 in [1.4, 3.4]:
		var mid := float(y0) + rise * 0.5
		for edge in [-1.3, 1.3]:
			b.box(steel, Vector3(0.0, mid, edge), Vector3(diag, 0.07, 0.07), Basis(Vector3.BACK, ang))
			b.box(steel, Vector3(0.0, mid, edge), Vector3(diag, 0.07, 0.07), Basis(Vector3.BACK, -ang))
			b.box(steel, Vector3(edge, mid, 0.0), Vector3(0.07, 0.07, diag), Basis(Vector3.RIGHT, -ang))
			b.box(steel, Vector3(edge, mid, 0.0), Vector3(0.07, 0.07, diag), Basis(Vector3.RIGHT, ang))
	# Foot plates and anchor bolts, deck joists, ladder cage hoops.
	for sx in [-1.3, 1.3]:
		for sz in [-1.3, 1.3]:
			b.box(dark, Vector3(sx, 0.48, sz), Vector3(0.65, 0.08, 0.65))
			for bx in [-0.22, 0.22]:
				for bz in [-0.22, 0.22]:
					b.cyl(steel, Vector3(sx + bx, 0.56, sz + bz), 0.04, 0.08, 6)
	for k in 5:
		b.box(dark, Vector3(-1.8 + 0.9 * float(k), TOWER_HEIGHT - 0.3, 0.0), Vector3(0.1, 0.2, 4.2))
	for hoop in [2.0, 3.2, 4.4, 5.6]:
		b.box(steel, Vector3(0.0, float(hoop), 1.95), Vector3(0.9, 0.05, 0.05))
		b.box(steel, Vector3(-0.45, float(hoop), 1.78), Vector3(0.05, 0.05, 0.35))
		b.box(steel, Vector3(0.45, float(hoop), 1.78), Vector3(0.05, 0.05, 0.35))
	# Corner floodlights on the rail.
	for fx in [-2.2, 2.2]:
		for fz in [-2.2, 2.2]:
			b.box(steel, Vector3(fx, TOWER_HEIGHT + 1.0, fz), Vector3(0.06, 0.5, 0.06))
			b.box(warm, Vector3(fx, TOWER_HEIGHT + 1.3, fz), Vector3(0.22, 0.12, 0.22))
	b.flush(self)


func _detail_gun() -> void:
	var b := DetailKit.Batch.new()
	var steel := DetailKit.mat(Color(0.22, 0.28, 0.38), 0.0, 0.6, 0.55)
	var dark := DetailKit.mat(Color(0.12, 0.15, 0.2), 0.0, 0.6, 0.55)
	var glow := DetailKit.mat(Color(0.3, 0.88, 1.0), 1.6)
	for sx in [-0.45, 0.45]:
		for k in 6:
			b.box(dark, Vector3(sx, 0.0, -1.5 - 0.3 * float(k)), Vector3(0.28, 0.28, 0.05))
		b.tube_z(steel, Vector3(sx, 0.0, -3.72), 0.14, 0.26, 8)
		b.box(glow, Vector3(sx, 0.0, -3.5), Vector3(0.2, 0.2, 0.03))
	for side in [-1.0, 1.0]:
		b.box(dark, Vector3(side * 1.15, -0.15, 0.3), Vector3(0.35, 0.4, 0.55))
		b.box(steel, Vector3(side * 0.95, -0.05, 0.55), Vector3(0.5, 0.06, 0.06))
	b.box(steel, Vector3(0.0, 0.5, -1.05), Vector3(1.6, 0.1, 0.5), Basis(Vector3.RIGHT, 0.3))
	b.box(dark, Vector3(0.0, 0.0, 1.25), Vector3(1.4, 0.5, 0.5))
	b.cyl(steel, Vector3(0.5, 0.55, 0.5), 0.25, 0.1, 10)
	b.cyl(dark, Vector3(0.5, 0.63, 0.5), 0.18, 0.08, 8)
	b.box(steel, Vector3(-0.6, 0.52, 0.3), Vector3(0.05, 0.12, 0.05))
	b.ball(glow, Vector3(-0.6, 0.62, 0.3), 0.1)
	for k in 5:
		b.box(dark, Vector3(0.0, 0.47, 0.6 + 0.12 * float(k)), Vector3(0.5, 0.02, 0.05))
	b.flush(_head)
