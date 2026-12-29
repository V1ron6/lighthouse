extends Node3D
## A person living in the lighthouse. Strolls near home, stops now and then, and does little
## things: waves, stretches, thinks, works, sweeps, jumps (kids). Walk up and they stop, turn
## to you and wait; press E to talk.
## Actions are poses blended on top of the walk cycle (CharacterKit rigs expose their arms,
## head and torso as meta). Which actions someone does is the `acts` list in
## data/dialogue_data.gd.

const Kit := preload("res://scripts/character_kit.gd")
const WeatherKit := preload("res://scripts/weather_kit.gd")
const ColonyData := preload("res://data/colony_data.gd")
const NpcNav := preload("res://scripts/npc_nav.gd")
const SPEED := 1.2
const DEFAULT_ACTS := ["wave", "stretch", "look", "think", "work"]
const ARM_REST := Vector3(0.1, 0.0, 0.0)

var display_name := "Crew"
var ring_radius := 5.6
var angle := 0.0
var _target_angle := 0.0
var _wait := 0.0
var _rig: Node3D
var _walking := false
## Person id in data/dialogue_data.gd, and how far from the home angle they may wander.
var person_id := ""
var home_angle := 0.0
var arc := TAU
## Set by the room while the player is close: stand still and look at them.
var hold := false
var sleeping := false
## Seated people (operators at a desk) stay put and keep typing; the rig sinks into the chair.
var seated := false
var seat_drop := 0.4
var _home_parent: Node
var _player_pos := Vector3.ZERO

var acts: Array = DEFAULT_ACTS
var _action := ""
var _pose_action := ""
var _action_left := 0.0
var _blend := 0.0
var _t := 0.0
var _phase_offset := 0.0
var _arm_l: Node3D
var _arm_r: Node3D
var _head: Node3D
var _upper: Node3D

# --- Mind (Stage 82): awareness, memory, small talk and reactions ---
const GREET_RANGE := 5.5
const LOOK_RANGE := 8.0
const CHAT_RANGE := 5.0
const SMALL_TALK := [
	["Did you hear that humming from the north last night?", "The hive? Every night. I stopped noticing.", "I haven't."],
	["Is it lunch yet?", "You asked ten minutes ago.", "And I'll ask again in ten."],
	["How do you think the next raid goes?", "Badly for them. The turrets are good.", "From your mouth to the walls."],
	["My feet are killing me.", "Should have taken the buggy.", "And miss the scenery? Never."],
	["I miss the rain back home.", "Mine was snow. Proper snow.", "Here we get alien sky and sand."],
	["Did you see the new supplies?", "Same crates as always.", "The paint is new. That counts."],
	["What do you do when you can't sleep?", "Count the beams on the tower.", "Does that work?", "I'm out by forty."],
	["Do you think the colonies are holding?", "They have to be.", "Yeah. They have to be."],
	["I'm learning to cook something new.", "Is it edible?", "Ask me tomorrow."],
	["Did you write home this week?", "Every week. The signal is bad, but I try.", "That's what matters."],
	["Look at the sky tonight.", "Stars, and the pink glow from the north.", "Both of them beautiful, in their way."],
	["Who do you think will be promoted next?", "The pilot, obviously.", "Obviously."],
]
const COWER_LINES := ["Take cover!", "Get down!", "They're here!", "Heads down, everyone!", "Not again..."]
const RELIEF_LINES := ["Is everyone alright?", "We held. Thank God.", "Count heads, quickly.", "That was close."]
const BARRACKS_LINES := ["Stand to!", "Weapons up, they are here!", "Positions, now!"]
const GUARD_LINES := ["Hold the line!", "Stand firm, they won't pass!", "On me, steady!"]
const STORM_SHELTER_LINES := ["Inside, quick!", "Not staying out in this.", "Get under cover!"]
const ERRAND_ACTS := ["look", "think", "stretch"]
const RUN_SPEED := 3.3
const STORM_LINES := ["Wind's getting wild.", "That storm looks nasty.", "Hold onto your hat.", "Nobody fly in this."]

static var _all: Array = []
## Stage 109: places to sit. The lighthouse interior fills this: {"node": Node3D holder,
## "local": Vector3 seat point, "face": Vector3 (the way a sitter looks, in the holder's space),
## "kind": "chair"/"sofa"/"bench"/"pew" (or "bed"/"gym", which only the player uses), "user"}.
static var seats: Array = []
const SIT_DROP := 0.4
const SEAT_ACTS := {
	"chair": ["work", "think", "read", "look"],
	"sofa": ["read", "think", "look", "stretch"],
	"bench": ["eat", "eat", "talk", "look"],
	"pew": ["pray", "think", "look"],
}
## Chance, each time this person is idle, to wander over and sit for a while.
var seat_chance := 0.0
var _seat: Dictionary = {}
var _seat_state := ""  # "", "going", "sitting" or "leaving"
var _seat_left := 0.0
var _base_ring := 0.0
static var _alert_until := 0.0
static var _last_script := -1

var _size := 1.0
var _mind_tick := randf_range(0.0, 0.25)
var _look_yaw := 0.0
var _greet_cd := 0.0
var _chat_cd := randf_range(10.0, 40.0)
var _chat_partner: Node = null
var _chat_driver := false
var _chat_script: Array = []
var _chat_line := 0
var _chat_timer := 0.0
var _cowering := false
var _cower_until := 0.0
var _relief_due := false
var _storm_said := false
var _bubble: Label3D = null
var _bubble_left := 0.0
var _cam_distance := 99.0

# --- Stage 86: plans, pathfinding, shelter ---
## Chance, each time this person picks something to do, of walking to a place of their own
## choosing (the bus station, the garden...) and back. 0 = stays at their post.
var errand_chance := 0.0
var _route: Array = []  # world waypoints still to walk
var _route_kind := ""  # "shelter", "errand" or "home"
var _route_time := 0.0
var _step_clock := 0.0
var _sheltered := false
var _shelter_reason := ""
var _at_errand := false
var _errand_name := ""
var _errand_stay := 0.0


func setup(npc_name: String, start_angle: float, radius: float, body_color: Color, variant: int, look: Dictionary = {}) -> void:
	display_name = npc_name
	angle = start_angle
	ring_radius = radius
	_target_angle = angle
	_rig = Kit.comrade(body_color, body_color.lightened(0.4), variant, false, look)
	add_child(_rig)
	_arm_l = _rig.get_meta("arm_l", null)
	_arm_r = _rig.get_meta("arm_r", null)
	_head = _rig.get_meta("head_node", null)
	_upper = _rig.get_meta("upper_node", null)
	_wait = randf_range(0.5, 4.0)
	_phase_offset = randf() * 10.0
	home_angle = start_angle
	_place()
	_all.append(self)
	EventBus.raid_arrived.connect(_on_raid_arrived)


## Kids are smaller; `wander` limits how far (radians) they roam from where they start.
func configure(id: String, size: float, wander: float, action_list: Array = [], show_tag: bool = true) -> void:
	person_id = id
	_size = size
	_rig.scale = Vector3.ONE * size
	arc = wander
	if not action_list.is_empty():
		acts = action_list
	if not show_tag:
		return
	var tag := Label3D.new()
	tag.text = display_name
	tag.font_size = 36
	tag.pixel_size = 0.006
	tag.outline_size = 8
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position = Vector3(0.0, 2.25 * size, 0.0)
	tag.modulate = Color(0.85, 1.0, 1.0)
	add_child(tag)


## Called every frame by the room: true while the player is within talking distance.
func set_hold(on: bool, player_pos: Vector3) -> void:
	hold = on
	_player_pos = player_pos


## Sit at a desk facing `yaw` and type until told otherwise.
func sit(yaw: float) -> void:
	seated = true
	rotation.y = yaw
	_action = "work"
	_pose_action = "work"


## Lie down on a cot (the cot node's local +Z is toward the pillow).
func sleep_at(cot: Node3D) -> void:
	if sleeping:
		return
	_cancel_seat()
	sleeping = true
	hold = false
	_stop_action()
	_walking = false
	_home_parent = get_parent()
	reparent(cot, false)
	position = Vector3(0.0, 0.3, -0.85)
	rotation = Vector3.ZERO
	Kit.animate(_rig, 0.0, 0.0)
	_rig.rotation.x = PI * 0.5
	_rig.position.y = 0.0


## Get up and go back to the ring on the home floor.
func wake() -> void:
	if not sleeping:
		return
	sleeping = false
	_rig.rotation.x = 0.0
	if _home_parent != null and is_instance_valid(_home_parent):
		reparent(_home_parent, false)
	_wait = randf_range(0.5, 3.0)
	_place()
	rotation = Vector3(0.0, randf() * TAU, 0.0)


func _process(delta: float) -> void:
	_move(delta)
	if not sleeping:
		_mind(delta)


func _exit_tree() -> void:
	_all.erase(self)
	if EventBus.raid_arrived.is_connected(_on_raid_arrived):
		EventBus.raid_arrived.disconnect(_on_raid_arrived)


func _move(delta: float) -> void:
	_t += delta
	if sleeping:
		return
	if _seat_state != "":
		if _cowering or _route_kind == "shelter" or seated:
			_cancel_seat()
		else:
			# Talk to someone and they stand up; they head back to their rounds afterwards.
			if hold and _seat_state == "sitting":
				_begin_leave()
			if not hold:
				_seat_step(delta)
				return
	if seated:
		if hold:
			face(_player_pos)
		_apply_pose(delta)
		_rig.position.y = -seat_drop
		return
	if _route_kind == "shelter":
		_route_step(delta)
		return
	if hold:
		_walking = false
		_wait = 1.0
		_stop_action()
		Kit.animate(_rig, delta, 0.0)
		face(_player_pos)
		_apply_pose(delta)
		return
	if _cowering:
		_walking = false
		_action = "cower"
		_pose_action = "cower"
		Kit.animate(_rig, delta, 0.0)
		_apply_pose(delta)
		return
	if _chat_partner != null:
		if is_instance_valid(_chat_partner):
			_walking = false
			face((_chat_partner as Node3D).global_position)
			Kit.animate(_rig, delta, 0.0)
			_apply_pose(delta)
			return
		_end_chat()
	if _route_kind != "":
		_route_step(delta)
		return
	if _sheltered or _at_errand:
		_idle_spot(delta)
		return
	if _walking:
		var diff := wrapf(_target_angle - angle, -PI, PI)
		var step := SPEED / ring_radius * delta
		if absf(diff) <= step:
			angle = _target_angle
			_walking = false
			_wait = randf_range(1.5, 5.0)
		else:
			angle += signf(diff) * step
		_place()
		Kit.animate(_rig, delta, SPEED * 3.0 if _walking else 0.0)
		if _walking:
			var facing := signf(diff)
			# Tangent direction of travel around the ring.
			var tangent := Vector3(-sin(angle), 0.0, cos(angle)) * facing
			rotation.y = atan2(-tangent.x, -tangent.z)
	else:
		Kit.animate(_rig, delta, 0.0)
		if _action != "":
			_action_left -= delta
			if _action_left <= 0.0:
				_stop_action()
				_wait = randf_range(1.0, 3.5)
		else:
			_wait -= delta
			if _wait <= 0.0:
				if _start_errand():
					return
				if _try_seat():
					return
				if _try_chat():
					return
				if randf() < 0.6:
					_start_action()
				else:
					_start_walk()
	_apply_pose(delta)


# --- Sitting (Stage 109) ---

func _seat_point() -> Vector3:
	var holder := _seat["node"] as Node3D
	var local: Vector3 = _seat["local"]
	return holder.to_global(local)


func _seat_yaw() -> float:
	var holder := _seat["node"] as Node3D
	var face: Vector3 = _seat["face"]
	var dir: Vector3 = holder.global_transform.basis * face
	return atan2(-dir.x, -dir.z)


## Maybe pick a free seat nearby on this floor and walk to it.
func _try_seat() -> bool:
	if seat_chance <= 0.0 or seats.is_empty() or randf() > seat_chance:
		return false
	if NpcNav.raid_on() or WeatherKit.storm > 0.2 or _cowering or sleeping:
		return false
	var parent := get_parent()
	if parent == null:
		return false
	var options: Array = []
	for entry in seats:
		var holder_ref: Variant = entry["node"]
		if not is_instance_valid(holder_ref) or not SEAT_ACTS.has(str(entry["kind"])):
			continue
		var user_ref: Variant = entry["user"]
		if user_ref != null and is_instance_valid(user_ref):
			continue
		var holder := holder_ref as Node3D
		if not parent.is_ancestor_of(holder):
			continue
		var local: Vector3 = entry["local"]
		var spot := holder.to_global(local)
		if Vector2(spot.x - global_position.x, spot.z - global_position.z).length() < 11.0:
			options.append(entry)
	if options.is_empty():
		return false
	_seat = options.pick_random()
	_seat["user"] = self
	_seat_state = "going"
	_base_ring = ring_radius
	_walking = false
	_stop_action()
	return true


func _seat_step(delta: float) -> void:
	var holder_ref: Variant = _seat.get("node")
	if not is_instance_valid(holder_ref):
		_cancel_seat()
		return
	match _seat_state:
		"going":
			if _walk_flat(_seat_point(), delta):
				_seat_state = "sitting"
				_seat_left = randf_range(14.0, 40.0)
				_action_left = 0.0
				var spot := _seat_point()
				global_position = Vector3(spot.x, global_position.y, spot.z)
				rotation.y = _seat_yaw()
				angle = atan2(position.z, position.x)
		"sitting":
			rotation.y = _seat_yaw()
			Kit.animate(_rig, delta, 0.0)
			_action_left -= delta
			if _action_left <= 0.0:
				var list: Array = SEAT_ACTS[str(_seat["kind"])]
				_action = str(list.pick_random())
				_pose_action = _action
				_action_left = randf_range(4.0, 9.0)
			_apply_pose(delta)
			_rig.position.y = -SIT_DROP
			_seat_left -= delta
			if _seat_left <= 0.0:
				_begin_leave()
		"leaving":
			var parent := get_parent() as Node3D
			var goal := Vector3(cos(angle) * _base_ring, 0.0, sin(angle) * _base_ring)
			if parent != null:
				goal = parent.to_global(goal)
			if _walk_flat(goal, delta):
				_seat_state = ""
				_seat = {}
				ring_radius = _base_ring
				_place()
				_wait = randf_range(1.5, 4.0)


func _begin_leave() -> void:
	_seat_state = "leaving"
	_seat["user"] = null
	_stop_action()


func _cancel_seat() -> void:
	if _seat_state == "":
		return
	if not _seat.is_empty() and _seat.get("user") == self:
		_seat["user"] = null
	_seat = {}
	_seat_state = ""
	_stop_action()
	if _rig != null:
		_rig.position.y = 0.0
	if _base_ring > 0.0:
		ring_radius = _base_ring


## Walk in a straight line to a point on this floor. True on arrival.
func _walk_flat(goal: Vector3, delta: float) -> bool:
	var to := goal - global_position
	to.y = 0.0
	var dist := to.length()
	var step := SPEED * 1.15 * _unit() * delta
	if dist <= maxf(step, 0.08):
		return true
	var dir := to / dist
	global_position += dir * step
	rotation.y = atan2(-dir.x, -dir.z)
	Kit.animate(_rig, delta, SPEED * 3.45)
	_apply_pose(delta)
	return false


func _start_walk() -> void:
	_target_angle = angle + randf_range(-1.6, 1.6)
	if arc < PI:
		_target_angle = home_angle + clampf(wrapf(_target_angle - home_angle, -PI, PI), -arc, arc)
	_walking = true


func _start_action() -> void:
	_action = str(acts[randi() % acts.size()])
	_pose_action = _action
	_action_left = randf_range(3.0, 7.0)
	if _action == "wave":
		_action_left = randf_range(2.0, 3.5)
	# Workers turn to the wall (a desk or console); others keep their facing.
	if _action == "work" or _action == "sweep":
		rotation.y = atan2(-cos(angle), -sin(angle))


func _stop_action() -> void:
	_action = ""


## Blend the current action's pose over the walk cycle (and back out afterwards).
func _apply_pose(delta: float) -> void:
	_blend = move_toward(_blend, 1.0 if _action != "" else 0.0, delta * 3.0)
	if _blend <= 0.0 or _arm_l == null:
		if _arm_l != null:
			_arm_l.rotation = Vector3(_arm_l.rotation.x, 0.0, 0.0)
			_arm_r.rotation = Vector3(_arm_r.rotation.x, 0.0, 0.0)
			_head.rotation = Vector3.ZERO
			_upper.rotation = Vector3.ZERO
			_rig.position.y = 0.0
		return
	var t := _t + _phase_offset
	var left := ARM_REST
	var right := ARM_REST
	var head := Vector3.ZERO
	var upper := Vector3.ZERO
	var hop := 0.0
	match _pose_action:
		"wave":
			right = Vector3(2.5, 0.0, 0.45 + 0.4 * sin(t * 9.0))
			head = Vector3(-0.1, 0.35, 0.0)
		"stretch":
			left = Vector3(3.0, 0.0, -0.35)
			right = Vector3(3.0, 0.0, 0.35)
			upper = Vector3(-0.18 - 0.05 * sin(t * 2.0), 0.0, 0.0)
			head = Vector3(-0.3, 0.0, 0.0)
		"look":
			head = Vector3(0.0, sin(t * 1.1) * 0.9, 0.0)
		"think":
			right = Vector3(2.1, 0.0, -0.3)
			left = Vector3(1.2, 0.0, -0.25)
			head = Vector3(0.25, sin(t * 0.6) * 0.3, 0.0)
		"work":
			left = Vector3(1.0 + 0.12 * sin(t * 10.0), 0.0, 0.12)
			right = Vector3(1.0 + 0.12 * sin(t * 10.0 + 2.0), 0.0, -0.12)
			upper = Vector3(0.15, 0.0, 0.0)
			head = Vector3(0.3, 0.0, 0.0)
		"sweep":
			left = Vector3(0.9, 0.0, 0.1)
			right = Vector3(0.9, 0.0, -0.1)
			upper = Vector3(0.12, sin(t * 2.6) * 0.45, 0.0)
			head = Vector3(0.35, 0.0, 0.0)
		"jump":
			var hopping := absf(sin(t * 6.0))
			hop = hopping * 0.35
			left = Vector3(2.6, 0.0, -0.5)
			right = Vector3(2.6, 0.0, 0.5)
		"talk":
			left = Vector3(1.2 + 0.35 * sin(t * 4.0), 0.0, 0.25)
			right = Vector3(1.0 + 0.35 * sin(t * 4.6 + 1.0), 0.0, -0.25)
			head = Vector3(0.08 * sin(t * 6.0), 0.18 * sin(t * 2.2), 0.0)
		"eat":
			left = Vector3(1.0, 0.0, 0.1)
			right = Vector3(2.0 + 0.45 * maxf(0.0, sin(t * 2.2)), 0.0, -0.2)
			upper = Vector3(0.1, 0.0, 0.0)
			head = Vector3(0.18 + 0.12 * maxf(0.0, sin(t * 2.2)), 0.0, 0.0)
		"read":
			left = Vector3(1.3, 0.0, 0.3)
			right = Vector3(1.3, 0.0, -0.3)
			upper = Vector3(0.08, 0.0, 0.0)
			head = Vector3(0.5, sin(t * 0.5) * 0.12, 0.0)
		"pray":
			left = Vector3(1.6, 0.0, 0.15)
			right = Vector3(1.6, 0.0, -0.15)
			upper = Vector3(0.1, 0.0, 0.0)
			head = Vector3(0.6, 0.0, 0.0)
		"cower":
			left = Vector3(2.5, 0.0, 0.35)
			right = Vector3(2.5, 0.0, -0.35)
			upper = Vector3(0.7, 0.0, 0.0)
			head = Vector3(0.55, 0.0, 0.0)
			hop = -0.3
		"spin":
			left = Vector3(0.1, 0.0, -1.4)
			right = Vector3(0.1, 0.0, 1.4)
			rotation.y += 5.0 * delta * _blend
	_arm_l.rotation = Vector3(_arm_l.rotation.x, 0.0, 0.0).lerp(left, _blend)
	_arm_r.rotation = Vector3(_arm_r.rotation.x, 0.0, 0.0).lerp(right, _blend)
	_head.rotation = head * _blend
	_upper.rotation = upper * _blend
	_rig.position.y = hop * _blend


func _place() -> void:
	position = Vector3(cos(angle) * ring_radius, 0.0, sin(angle) * ring_radius)


## Turn to look at a point (used while talking).
func face(point: Vector3) -> void:
	var d := point - global_position
	d.y = 0.0
	if d.length() > 0.01:
		rotation.y = atan2(-d.x, -d.z)


# --- Mind ---

func _mind(delta: float) -> void:
	_greet_cd = maxf(0.0, _greet_cd - delta)
	_chat_cd = maxf(0.0, _chat_cd - delta)
	_bubble_left = maxf(0.0, _bubble_left - delta)
	if _bubble != null:
		_bubble.visible = _bubble_left > 0.0 and _cam_distance < 18.0
	_mind_tick -= delta
	if _mind_tick <= 0.0:
		_mind_tick = 0.25
		_sense()
	if _chat_driver:
		_chat_step(delta)
	if _cowering and Time.get_ticks_msec() / 1000.0 >= _cower_until:
		_cowering = false
		_action = ""
		_relief_due = true
	if _sheltered and _route_kind == "" and not _cowering and not NpcNav.raid_on() and WeatherKit.storm < 0.2:
		_sheltered = false
		_go_home()
	if _relief_due and not _cowering:
		_relief_due = false
		_say(RELIEF_LINES.pick_random(), 3.5)
	# The head follows the player when they are close and in front.
	var target := 0.0
	var cam := get_viewport().get_camera_3d()
	if cam != null and _head != null and _cam_distance < LOOK_RANGE + 2.0 and not seated and not _cowering and _chat_partner == null:
		var local := to_local(cam.global_position)
		if local.length() < LOOK_RANGE and local.z < 0.5:
			target = clampf(atan2(-local.x, -local.z), -1.0, 1.0)
	_look_yaw = lerpf(_look_yaw, target, 1.0 - exp(-5.0 * delta))
	if _head != null and absf(_look_yaw) > 0.01:
		_head.rotation.y += _look_yaw


## Four times a second: notice the player, greet them, react to the weather.
func _sense() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_cam_distance = global_position.distance_to(cam.global_position)
	if _cam_distance < GREET_RANGE and absf(global_position.y - cam.global_position.y) < 3.0 and _greet_cd <= 0.0 and not hold and not _cowering and _chat_partner == null and not seated and _route_kind != "shelter":
		_greet(cam.global_position)
	if person_id.begins_with("gr_"):
		if WeatherKit.storm > 0.6 and not _sheltered and _route_kind != "shelter" and not _cowering and not seated and not _is_guard():
			_flee("storm")
		if WeatherKit.storm > 0.6 and not _storm_said and _cam_distance < 25.0:
			_storm_said = true
			_say(STORM_LINES.pick_random(), 3.5)
		elif WeatherKit.storm < 0.2:
			_storm_said = false


func _short_name() -> String:
	return display_name.get_slice(" (", 0)


func _greet(player_pos: Vector3) -> void:
	_greet_cd = randf_range(120.0, 200.0)
	var key := "met_" + (person_id if person_id != "" else display_name)
	var first := not bool(GameManager.npc_flags.get(key, false))
	GameManager.npc_flags[key] = true
	var who := GameManager.player_name if GameManager.player_name != "" else "pilot"
	var text := ""
	if first:
		text = "Hello! I don't think we've met. I'm %s." % _short_name()
	else:
		var options: Array = ["Good to see you again, %s." % who, "%s! Welcome back." % who, "Ah, %s. Stay safe out there." % who, "%s. All quiet, for now." % GameManager.get_rank_name()]
		if not GameManager.fallen_colonies.is_empty() and randf() < 0.4:
			options = ["Terrible about %s, %s. We have to do something." % [ColonyData.colony_name(GameManager.fallen_colonies[0]), who]]
		elif Time.get_ticks_msec() / 1000.0 < _alert_until:
			options = ["Stay sharp, %s. They are close." % who]
		text = str(options.pick_random())
	_say(text, 4.0)
	if _action == "" and not _walking and not seated and _route_kind == "":
		face(player_pos)
		_action = "wave"
		_pose_action = "wave"
		_action_left = 2.5


## A line floating above the head for a few seconds.
func _say(text: String, seconds: float = 4.0) -> void:
	if _bubble == null:
		_bubble = Label3D.new()
		_bubble.font_size = 34
		_bubble.pixel_size = 0.005
		_bubble.outline_size = 12
		_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_bubble.width = 440.0
		_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_bubble.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_bubble.modulate = Color(1.0, 1.0, 0.85)
		_bubble.position = Vector3(0.0, 2.45 * _size, 0.0)
		add_child(_bubble)
	_bubble.text = text
	_bubble_left = seconds


# --- Reactions ---

func _on_raid_arrived(_target: String, at_colony: bool) -> void:
	if at_colony or sleeping:
		return
	_alert_until = Time.get_ticks_msec() / 1000.0 + 45.0
	NpcNav.raid_until = _alert_until
	if person_id.begins_with("gr_"):
		await get_tree().create_timer(randf_range(0.0, 2.0)).timeout
		if not is_inside_tree() or seated or sleeping:
			return
		if _is_guard():
			_say(GUARD_LINES.pick_random(), 3.5)
			return
		_cower_until = Time.get_ticks_msec() / 1000.0 + 45.0
		if _sheltered and _route_kind == "":
			_shelter_reason = "raid"
			_cowering = true
			_say(COWER_LINES.pick_random(), 3.0)
		elif not _flee("raid"):
			_cowering = true
			_say(COWER_LINES.pick_random(), 3.0)
	elif person_id.begins_with("tw_"):
		_say("Raid! Keep your heads down and the radios open.", 4.0)
	elif person_id.begins_with("br_"):
		await get_tree().create_timer(randf_range(0.0, 1.5)).timeout
		if is_inside_tree():
			_say(BARRACKS_LINES.pick_random(), 3.5)
	elif not person_id.begins_with("col:") and person_id != "patient":
		# Staff and residents inside the lighthouse take cover where they stand.
		await get_tree().create_timer(randf_range(0.0, 2.5)).timeout
		if is_inside_tree() and not seated and not sleeping:
			_cowering = true
			_cower_until = Time.get_ticks_msec() / 1000.0 + 30.0
			_say(COWER_LINES.pick_random(), 3.0)


# --- Stage 86: plans, pathfinding and shelter ---

func _is_guard() -> bool:
	return person_id == "gr_guard" or person_id == "gr_marshal"


## One global metre per local unit of the parent (the crew holders cancel the grounds scale).
func _unit() -> float:
	var parent := get_parent() as Node3D
	if parent == null:
		return 1.0
	return maxf(0.001, parent.global_transform.basis.x.length())


func _home_point() -> Vector3:
	var parent := get_parent() as Node3D
	var local := Vector3(cos(angle) * ring_radius, 0.0, sin(angle) * ring_radius)
	return parent.to_global(local) if parent != null else local


func _begin_route(kind: String, goal: Vector3) -> void:
	var path: Array = NpcNav.find_path(global_position, goal)
	if path.is_empty():
		path = [goal]
	_route = path
	_route_kind = kind
	_route_time = 0.0
	_walking = false
	_at_errand = false
	_stop_action()


## Run to the nearest shelter. False when there is none within reach.
func _flee(reason: String) -> bool:
	var spot := NpcNav.nearest_shelter(global_position, 220.0)
	if is_inf(spot.x):
		return false
	spot += Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(0.0, 2.5))
	_shelter_reason = reason
	_cowering = false
	_sheltered = false
	_begin_route("shelter", spot)
	if reason == "raid":
		_say(COWER_LINES.pick_random(), 2.5)
	else:
		_say(STORM_SHELTER_LINES.pick_random(), 2.5)
	return true


func _go_home() -> void:
	_begin_route("home", _home_point())


## Picks a place of interest and walks there, if this person is the kind who does.
func _start_errand() -> bool:
	if errand_chance <= 0.0 or randf() > errand_chance or NpcNav.pois.is_empty():
		return false
	if WeatherKit.storm > 0.2 or NpcNav.raid_on() or not person_id.begins_with("gr_"):
		return false
	var options: Array = []
	for entry in NpcNav.pois:
		var spot: Vector3 = entry["pos"]
		var d := Vector2(spot.x - global_position.x, spot.z - global_position.z).length()
		if d > 10.0 and d < 170.0:
			options.append(entry)
	if options.is_empty():
		return false
	var pick: Dictionary = options.pick_random()
	var target: Vector3 = pick["pos"]
	target += Vector3(randf_range(-2.0, 2.0), 0.0, randf_range(-2.0, 2.0))
	_errand_name = str(pick["name"])
	_begin_route("errand", target)
	return true


func _route_step(delta: float) -> void:
	_route_time += delta
	var unit := _unit()
	var running := _route_kind == "shelter"
	var speed := (RUN_SPEED if running else SPEED * 1.15) * unit
	if _route.is_empty() or _route_time > 150.0:
		_route_done()
		return
	var target: Vector3 = _route[0]
	var to := target - global_position
	to.y = 0.0
	var dist := to.length()
	var step := speed * delta
	if dist <= maxf(step, 0.25 * unit):
		_route.remove_at(0)
		if _route.is_empty():
			global_position = Vector3(target.x, global_position.y, target.z)
			_route_done()
			return
	else:
		var dir := to / dist
		global_position += dir * step
		rotation.y = atan2(-dir.x, -dir.z)
	Kit.animate(_rig, delta, 7.0 if running else SPEED * 3.45)
	_apply_pose(delta)
	_step_clock -= delta
	if running and _step_clock <= 0.0:
		_step_clock = 0.28
		var cam := get_viewport().get_camera_3d()
		if cam != null and cam.global_position.distance_to(global_position) < 18.0:
			Sfx.play_at("step", global_position, -10.0, 20.0)


func _route_done() -> void:
	var kind := _route_kind
	_route = []
	_route_kind = ""
	_wait = randf_range(1.0, 3.0)
	match kind:
		"shelter":
			_sheltered = true
			if _shelter_reason == "raid":
				_cowering = true
				_cower_until = maxf(_cower_until, Time.get_ticks_msec() / 1000.0 + 8.0)
		"errand":
			_at_errand = true
			_errand_stay = randf_range(8.0, 16.0)
			if _cam_distance < 20.0:
				_say("Nice spot, the %s." % _errand_name, 3.0)
		"home":
			_place()


## Standing at a shelter or an errand stop: idle, now and then look about.
func _idle_spot(delta: float) -> void:
	Kit.animate(_rig, delta, 0.0)
	if _at_errand:
		_errand_stay -= delta
		if _errand_stay <= 0.0:
			_at_errand = false
			_stop_action()
			_go_home()
			return
	if _action == "":
		_wait -= delta
		if _wait <= 0.0:
			_wait = randf_range(3.0, 6.0)
			_action = str(ERRAND_ACTS.pick_random())
			_pose_action = _action
			_action_left = randf_range(2.5, 5.0)
	else:
		_action_left -= delta
		if _action_left <= 0.0:
			_stop_action()
	_apply_pose(delta)


## What this person is doing right now, in their own words ("" = just their usual work).
func status_line() -> String:
	if _seat_state == "sitting":
		return "Just taking the weight off my feet."
	if _route_kind == "shelter":
		return "Getting to cover!"
	if _sheltered:
		return "Keeping my head down until the all clear." if _shelter_reason == "raid" else "Sitting out the storm in here."
	if _route_kind == "errand":
		return "On my way to the %s." % _errand_name
	if _at_errand:
		return "Taking a break at the %s." % _errand_name
	if _route_kind == "home":
		return "Heading back to my post."
	return ""


## The crew member closest to a point (and in reach), made to stand and face the player. Everyone
## else is released. Runners heading for shelter are never picked.
static func pick_talk(pos: Vector3, reach: float) -> Node3D:
	var best: Node3D = null
	var best_d := reach
	for entry in _all:
		if not is_instance_valid(entry):
			continue
		var npc := entry as Node3D
		if not str(npc.get("person_id")).begins_with("gr_") or not npc.is_visible_in_tree():
			continue
		if str(npc.get("_route_kind")) == "shelter" or absf(npc.global_position.y - pos.y) > 3.0:
			continue
		var d := Vector2(npc.global_position.x - pos.x, npc.global_position.z - pos.z).length()
		if d < best_d:
			best_d = d
			best = npc
	for entry in _all:
		if not is_instance_valid(entry):
			continue
		var other := entry as Node3D
		if str(other.get("person_id")).begins_with("gr_"):
			other.call("set_hold", other == best, pos)
	return best


# --- Small talk ---

func _free_to_chat() -> bool:
	return _route_kind == "" and not _sheltered and not _at_errand and not sleeping and not seated and not hold and not _cowering and _chat_partner == null and _chat_cd <= 0.0 and not _walking and _action == ""


## Called when this person is about to pick something to do: maybe start talking to a neighbour.
func _try_chat() -> bool:
	if randf() > 0.3 or not _free_to_chat():
		return false
	var best: Node = null
	var best_d := CHAT_RANGE
	for other in _all:
		if other == self or not is_instance_valid(other) or (other as Node).get_parent() != get_parent():
			continue
		if not other._free_to_chat():
			continue
		var d := global_position.distance_to((other as Node3D).global_position)
		if d < best_d:
			best_d = d
			best = other
	if best == null:
		return false
	_begin_chat(best)
	return true


func _begin_chat(other) -> void:
	_chat_driver = true
	_chat_partner = other
	other._chat_partner = self
	other._chat_driver = false
	var pick := randi() % (SMALL_TALK.size() + 1)
	if pick == SMALL_TALK.size() and not GameManager.fallen_colonies.is_empty():
		var colony := ColonyData.colony_name(GameManager.fallen_colonies[0])
		_chat_script = ["Have you heard anything from %s?" % colony, "Nothing. The radio is silent there.", "Then the pilots will have to get there."]
	else:
		pick = pick % SMALL_TALK.size()
		if pick == _last_script:
			pick = (pick + 1) % SMALL_TALK.size()
		_last_script = pick
		_chat_script = SMALL_TALK[pick]
	_chat_line = 0
	_chat_timer = 0.3


func _chat_step(delta: float) -> void:
	if _chat_partner == null or not is_instance_valid(_chat_partner):
		_end_chat()
		return
	_chat_timer -= delta
	if _chat_timer > 0.0:
		return
	if _chat_line >= _chat_script.size():
		_end_chat()
		return
	var speaker = self if _chat_line % 2 == 0 else _chat_partner
	var listener = _chat_partner if _chat_line % 2 == 0 else self
	var text := str(_chat_script[_chat_line])
	speaker._say(text, 4.2)
	speaker._action = "talk"
	speaker._pose_action = "talk"
	listener._action = ""
	_chat_line += 1
	_chat_timer = clampf(1.6 + 0.045 * float(text.length()), 2.2, 5.0)


func _end_chat() -> void:
	var other = _chat_partner
	_chat_partner = null
	_chat_driver = false
	_action = ""
	_wait = randf_range(2.0, 5.0)
	_chat_cd = randf_range(60.0, 140.0)
	if other != null and is_instance_valid(other):
		other._chat_partner = null
		other._chat_driver = false
		other._action = ""
		other._wait = randf_range(2.0, 5.0)
		other._chat_cd = randf_range(60.0, 140.0)
