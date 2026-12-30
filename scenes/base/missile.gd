extends Node3D
## Stage 114: the guided missile. It is ejected upward from the silo, the motor lights, and from
## then on you steer it with the mouse from the nose camera. It flies a ballistic arc: the motor
## burns for a few seconds, then gravity takes over and it falls. Steering needs airspeed and
## costs speed, so over-correcting shortens the range. Left click (or Fire) detonates it early;
## otherwise it explodes on whatever it hits.

signal finished(impact: Vector3)

const DetailKit := preload("res://scripts/detail_kit.gd")
const PhysKit := preload("res://scripts/phys_kit.gd")
const Keybinds := preload("res://scripts/keybinds.gd")

const GRAVITY := 16.0
const EJECT_TIME := 1.3     ## straight up, no steering yet
const BURN_TIME := 7.0      ## motor burn, counted from launch
const THRUST := 62.0
const MAX_SPEED := 150.0
const TURN_RATE := 1.1      ## radians per second at full airspeed
const SPEED_LOSS := 0.12    ## fraction of speed lost per radian turned
const LIFE := 60.0
const BLAST_RADIUS := 42.0
const BLAST_DAMAGE := 620
const BOSS_DAMAGE := 380    ## heavy, but the Mothership survives one missile
const ARM_TIME := 0.8       ## before this, a click does not detonate

var _vel := Vector3.ZERO
var _t := 0.0
var _alive := false
var _steer := Vector2.ZERO
var _cam: Camera3D
var _flame: MeshInstance3D
var _glow: OmniLight3D
var _body: Node3D
var _trail: CPUParticles3D
var _layer: CanvasLayer
var _label: Label
var _marker: MeshInstance3D
var _marker_mat: StandardMaterial3D


## Starts the flight at `from`, leaning toward `facing` (a horizontal direction).
func launch(from: Vector3, facing: Vector3) -> void:
	global_position = from
	var lean := Vector3(facing.x, 0.0, facing.z)
	lean = lean.normalized() * 0.25 if lean.length() > 0.01 else Vector3.ZERO
	_vel = (Vector3.UP + lean).normalized() * 14.0
	_alive = true
	_build_model()
	_build_hud()
	_cam.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sfx.play_at("explosion", from, -6.0, 300.0)


func _build_model() -> void:
	_body = Node3D.new()
	add_child(_body)
	var b := DetailKit.Batch.new()
	var white := DetailKit.mat(Color(0.82, 0.84, 0.88), 0.0, 0.4, 0.5)
	var grey := DetailKit.mat(Color(0.22, 0.24, 0.28), 0.0, 0.5, 0.5)
	var red := DetailKit.mat(Color(0.8, 0.12, 0.1), 0.0, 0.2, 0.6)
	var yellow := DetailKit.mat(Color(0.95, 0.75, 0.1), 0.0, 0.0, 0.8)
	var black := DetailKit.mat(Color(0.05, 0.05, 0.06), 0.0, 0.3, 0.7)
	var steel := DetailKit.mat(Color(0.5, 0.53, 0.58), 0.0, 0.9, 0.35)
	var olive := DetailKit.mat(Color(0.3, 0.36, 0.26), 0.0, 0.3, 0.6)
	# Stage 115: more detail. Segmented body with panel rings, a seeker window, stripes,
	# canards, bigger tail fins with root strakes, a nozzle with a lip, and a few fairings.
	b.tube_z(white, Vector3(0.0, 0.0, 0.2), 0.35, 4.6, 14)
	b.tube_z(olive, Vector3(0.0, 0.0, 1.2), 0.352, 1.1, 14)
	b.cone_z(red, Vector3(0.0, 0.0, -2.5), 0.35, 1.6, 14)
	b.cone_z(black, Vector3(0.0, 0.0, -3.35), 0.09, 0.5, 8)
	b.tube_z(steel, Vector3(0.0, 0.0, -1.75), 0.355, 0.1, 14)
	b.tube_z(black, Vector3(0.0, 0.0, -2.0), 0.343, 0.22, 14)  # seeker band
	for ring_z in [-1.1, -0.4, 0.3, 0.75, 2.2]:
		b.tube_z(grey, Vector3(0.0, 0.0, ring_z), 0.358, 0.05, 14)
	b.tube_z(yellow, Vector3(0.0, 0.0, -0.8), 0.362, 0.18, 14)
	b.tube_z(yellow, Vector3(0.0, 0.0, 0.52), 0.362, 0.18, 14)
	b.tube_z(red, Vector3(0.0, 0.0, 0.52 + 0.3), 0.36, 0.08, 14)
	b.tube_z(grey, Vector3(0.0, 0.0, 2.6), 0.32, 0.3, 12)
	b.tube_z(black, Vector3(0.0, 0.0, 2.78), 0.24, 0.12, 12)
	b.tube_z(steel, Vector3(0.0, 0.0, 2.86), 0.27, 0.05, 12)  # nozzle lip
	for k in 4:
		var a := PI * 0.25 + PI * 0.5 * float(k)
		var fin_basis := Basis(Vector3.BACK, a - PI * 0.5)
		b.box(grey, Vector3(cos(a) * 0.6, sin(a) * 0.6, 2.0), Vector3(0.06, 0.95, 0.9), fin_basis)
		b.box(steel, Vector3(cos(a) * 0.9, sin(a) * 0.9, 2.25), Vector3(0.07, 0.2, 0.45), fin_basis)
		b.box(red, Vector3(cos(a) * 0.45, sin(a) * 0.45, 1.9), Vector3(0.07, 0.22, 0.5), fin_basis)
		# small canards behind the seeker
		var ca := a + PI * 0.25 + PI * 0.25
		b.box(grey, Vector3(cos(ca) * 0.5, sin(ca) * 0.5, -1.35), Vector3(0.04, 0.4, 0.34), Basis(Vector3.BACK, ca - PI * 0.5))
	for k in 3:  # cable fairings along the body
		var ra := float(k) * TAU / 3.0 + 0.4
		b.box(black, Vector3(cos(ra) * 0.37, sin(ra) * 0.37, 0.9), Vector3(0.07, 0.07, 2.2), Basis(Vector3.BACK, ra))
	b.flush(_body)
	var flame_mat := DetailKit.mat(Color(1.0, 0.6, 0.2), 3.0)
	var flame_mesh := CylinderMesh.new()
	flame_mesh.top_radius = 0.28
	flame_mesh.bottom_radius = 0.02
	flame_mesh.height = 2.2
	flame_mesh.radial_segments = 8
	flame_mesh.rings = 1
	_flame = MeshInstance3D.new()
	_flame.mesh = flame_mesh
	_flame.material_override = flame_mat
	_flame.rotation.x = PI * 0.5
	_flame.position = Vector3(0.0, 0.0, 3.7)
	_body.add_child(_flame)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.6, 0.25)
	_glow.light_energy = 4.0
	_glow.omni_range = 30.0
	_glow.position = Vector3(0.0, 0.0, 4.0)
	_body.add_child(_glow)
	_cam = Camera3D.new()
	_cam.position = Vector3(0.0, 0.5, -0.6)
	_cam.fov = 78.0
	_cam.far = 4000.0
	add_child(_cam)
	_trail = CPUParticles3D.new()
	_trail.amount = 90
	_trail.lifetime = 4.0
	_trail.local_coords = false
	_trail.direction = Vector3(0.0, 0.2, 1.0)
	_trail.spread = 6.0
	_trail.initial_velocity_min = 1.0
	_trail.initial_velocity_max = 3.0
	_trail.gravity = Vector3.ZERO
	_trail.scale_amount_min = 0.7
	_trail.scale_amount_max = 1.6
	var puff := SphereMesh.new()
	puff.radius = 0.5
	puff.height = 1.0
	puff.radial_segments = 6
	puff.rings = 3
	var smoke := StandardMaterial3D.new()
	smoke.albedo_color = Color(0.75, 0.75, 0.78, 0.55)
	smoke.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = smoke
	_trail.mesh = puff
	_trail.position = Vector3(0.0, 0.0, 3.0)
	_body.add_child(_trail)


func _build_hud() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	_label = Label.new()
	_label.position = Vector2(24.0, 20.0)
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.4))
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
	cross.add_theme_color_override("font_color", Color(1.0, 0.3, 0.2))
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(cross)
	var hint := Label.new()
	hint.text = "Mouse: steer    Click or %s: detonate" % Keybinds.label("fire")
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_top = -60.0
	hint.offset_left = -300.0
	hint.offset_right = 300.0
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 20)
	hint.add_theme_color_override("font_color", Color(0.6, 0.95, 1.0))
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	hint.add_theme_constant_override("outline_size", 4)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(hint)
	# A glowing ring on the ground where it would land if the motor cut now.
	_marker_mat = StandardMaterial3D.new()
	_marker_mat.albedo_color = Color(1.0, 0.25, 0.15, 0.6)
	_marker_mat.emission_enabled = true
	_marker_mat.emission = Color(1.0, 0.25, 0.15)
	_marker_mat.emission_energy_multiplier = 2.0
	_marker_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var ring := TorusMesh.new()
	ring.inner_radius = 0.85
	ring.outer_radius = 1.0
	ring.rings = 24
	ring.ring_segments = 4
	_marker = MeshInstance3D.new()
	_marker.mesh = ring
	_marker.material_override = _marker_mat
	_marker.top_level = true
	add_child(_marker)


func _unhandled_input(event: InputEvent) -> void:
	if not _alive:
		return
	var motion := event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_steer += motion.relative * 0.0025 * Quality.mouse_sens
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and _t > ARM_TIME:
		_explode(global_position)
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and Keybinds.matches(int(key.keycode), "fire") and _t > ARM_TIME:
		_explode(global_position)


func _physics_process(delta: float) -> void:
	if not _alive:
		return
	_t += delta
	var speed := _vel.length()
	var dir := _vel.normalized() if speed > 0.01 else Vector3.UP
	# Steering: needs airspeed, is rate limited, and bleeds speed.
	if _t > EJECT_TIME and _steer != Vector2.ZERO:
		var authority := clampf(speed / 50.0, 0.2, 1.0)
		var limit := TURN_RATE * delta * authority
		var yaw := clampf(-_steer.x, -limit, limit)
		var pitch := clampf(-_steer.y, -limit, limit)
		dir = dir.rotated(Vector3.UP, yaw)
		var side := dir.cross(Vector3.UP)
		if side.length() > 0.05:
			dir = dir.rotated(side.normalized(), pitch)
		speed *= 1.0 - (absf(yaw) + absf(pitch)) * SPEED_LOSS
	_steer = Vector2.ZERO
	_vel = dir * speed
	if _t < BURN_TIME:
		_vel += dir * THRUST * delta
		if _vel.length() > MAX_SPEED:
			_vel = _vel.normalized() * MAX_SPEED
	_vel.y -= GRAVITY * delta
	_vel *= 1.0 - 0.015 * delta
	var from := global_position
	var to := from + _vel * delta
	var query := PhysicsRayQueryParameters3D.create(from, to)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and _t > 0.4:
		_explode(hit["position"])
		return
	global_position = to
	if to.y < -2.0 or _t > LIFE:
		_explode(to)
		return
	_orient()
	var burning := _t < BURN_TIME
	_flame.visible = burning
	_glow.visible = burning
	_trail.emitting = burning or _t < BURN_TIME + 3.0
	_update_hud()


func _orient() -> void:
	var look := _vel.normalized()
	if look.length() < 0.5:
		return
	var up := Vector3.UP if absf(look.y) < 0.97 else Vector3.BACK
	global_transform.basis = Basis.looking_at(look, up)


func _update_hud() -> void:
	var impact := _predict()
	_marker.global_position = impact + Vector3(0.0, 0.15, 0.0)
	var away := (impact - global_position).length()
	var size := clampf(away * 0.05, 2.0, 60.0)
	_marker.scale = Vector3(size, size, size)
	var phase := "EJECT" if _t < EJECT_TIME else ("MOTOR %.1fs" % (BURN_TIME - _t) if _t < BURN_TIME else "COAST")
	_label.text = "%s\nSpeed %d m/s   Altitude %d m\nIf the motor cut now: impact %d m away" % [phase, int(_vel.length()), int(global_position.y), int(Vector2(impact.x - global_position.x, impact.z - global_position.z).length())]


## Where the missile would hit flat ground if it flew on without thrust.
func _predict() -> Vector3:
	var p := global_position
	var v := _vel
	for _i in 300:
		v.y -= GRAVITY * 0.1
		p += v * 0.1
		if p.y <= 0.0:
			break
	return Vector3(p.x, 0.0, p.z)


func _explode(at: Vector3) -> void:
	if not _alive:
		return
	_alive = false
	_body.visible = false
	_marker.visible = false
	_trail.emitting = false
	var tree := get_tree()
	Sfx.play_at("explosion", at, 8.0, 600.0)
	PhysKit.blast(tree, at, BLAST_RADIUS + 8.0, 26.0)
	for node in tree.get_nodes_in_group("enemies"):
		var enemy := node as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var distance := enemy.global_position.distance_to(at)
		if distance > BLAST_RADIUS:
			continue
		var falloff := 1.0 - 0.5 * distance / BLAST_RADIUS
		var boss := enemy.get_script() != null and str((enemy.get_script() as Script).resource_path).ends_with("mothership.gd")
		enemy.call("take_hit", int(float(BOSS_DAMAGE if boss else BLAST_DAMAGE) * falloff))
	_fireball(at)
	global_position = at
	# Hold the view in the blast for a moment, then hand control back.
	tree.create_timer(1.8).timeout.connect(func():
		finished.emit(at)
		queue_free())


## A big expanding fireball and a ground shockwave, left in the scene after the missile is gone.
func _fireball(at: Vector3) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.6, 0.2, 0.7)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.5, 0.15)
	glow.emission_energy_multiplier = 3.0
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	sphere.material = glow
	var ball := MeshInstance3D.new()
	ball.mesh = sphere
	ball.top_level = true
	scene.add_child(ball)
	ball.global_position = at
	ball.scale = Vector3.ONE * 2.0
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.7, 0.35)
	flash.light_energy = 12.0
	flash.omni_range = BLAST_RADIUS * 2.0
	ball.add_child(flash)
	var tween := ball.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ball, "scale", Vector3.ONE * BLAST_RADIUS * 0.8, 1.4).set_ease(Tween.EASE_OUT)
	tween.tween_property(glow, "albedo_color:a", 0.0, 1.6)
	tween.tween_property(flash, "light_energy", 0.0, 1.6)
	tween.chain().tween_callback(ball.queue_free)
