extends Node
## Stage 83: troop dispatch. Press K (rebindable) to open the dispatch board, pick how many
## soldiers (comrades) to send to a standing colony, and a military bus carries them from the
## gate to the colony's bus stop. Garrisoned colonies are much harder for a raid to overrun
## (raid_director scales its fall damage by GameManager.garrison_ready) and the soldiers shoot
## raiders during the attack, but some do not come home. The soldiers wait at the colony stop.

const TradeSim := preload("res://scripts/trade_sim.gd")
const ColonyData := preload("res://data/colony_data.gd")
const Kit := preload("res://scripts/character_kit.gd")
const RoadBus := preload("res://scenes/vehicles/road_bus.gd")
const Layout := preload("res://scripts/station_layout.gd")
const Keybinds := preload("res://scripts/keybinds.gd")

const BUS_SPEED := 105.0
const EMERGENCY_SPEED := 150.0
const LEADER := "Captain Novak"
const GameClock := preload("res://scripts/game_clock.gd")
const SOLDIER_POOL := ["Pvt Haas", "Cpl Alves", "Pvt Tanaka", "Pvt Kowalski", "Cpl Bhatt", "Pvt Moreau", "Pvt Asante", "Cpl Quartey",
	"Pvt Lindqvist", "Pvt Rahman", "Cpl Dubois", "Pvt Park", "Pvt Ortega", "Cpl Nkrumah", "Pvt Petrov", "Pvt Mensah",
	"Cpl Rossi", "Pvt Hassan", "Pvt Eriksen", "Cpl Boateng", "Pvt Chen", "Pvt Costa", "Cpl Ito", "Pvt Dlamini"]
const STOP_GAP := 28.0

var _colonies: Array = []
var _chatter: Node = null
var _hud: Node = null
var _player: Node = null
var _layer: CanvasLayer = null
var _rows: Dictionary = {}  # colony id -> {"count": Label, "send": int}
var _status: Label = null
var _guards: Dictionary = {}  # colony id -> Array[Node3D]
var _t := 0.0
var _recover_poll := 0.0
var _auto: Dictionary = {}  # colony id -> true while the leader's own deployment is out there
var can_open: Callable = Callable()
## Set by base_defence: true while the player stands inside the barracks.
var in_barracks: Callable = Callable()


func setup(colonies: Array, chatter: Node, hud: Node, player: Node) -> void:
	_colonies = colonies
	_chatter = chatter
	_hud = hud
	_player = player
	process_mode = Node.PROCESS_MODE_ALWAYS
	for entry in _colonies:
		_refresh_guards(entry)
	EventBus.raid_launched.connect(_on_raid_launched)


## The soldiers' leader reacts to a raid on a colony without waiting for the player: he sends
## about half the swarm's size in soldiers (1 to 4) on the troop bus, keeping one at the lighthouse.
func _on_raid_launched(target: String, count: int, seconds: int, at_colony: bool) -> void:
	if not at_colony or not GameManager.auto_dispatch:
		return
	var entry := {}
	for candidate in _colonies:
		if str(candidate["name"]) == target:
			entry = candidate
	if entry.is_empty() or bool(entry["fallen"]):
		return
	var id := str(entry["id"])
	var want := clampi(ceili(float(count) * 0.5), 1, 4) - GameManager.garrison_ready(id) - int(GameManager.garrison_transit.get(id, 0))
	var spare := GameManager.usable_comrades() - 1
	var n := mini(want, spare)
	if n <= 0:
		_say(LEADER, "%s is under threat but I have nobody to spare. Hold on, %s!" % [target, target])
		return
	if not GameManager.garrison_add(id, n):
		return
	_auto[id] = true
	_dispatch_bus(entry, n, EMERGENCY_SPEED)
	_hud_say("%s is sending %d soldier%s to %s." % [LEADER, n, "" if n == 1 else "s", target])
	var eta := int(Layout.TROOP_BAY.distance_to(stop_position(entry)) / EMERGENCY_SPEED)
	var timing := "We should beat them there." if eta < seconds else "The swarm will reach them first, but we are going anyway."
	_say(LEADER, "Raid heading for %s! I'm sending %d soldier%s on the troop bus, about %d seconds away. %s" % [target, n, "" if n == 1 else "s", eta, timing])
	_update_info(id)


## Where the bus stops: just outside the colony mound, on the lighthouse side.
static func stop_position(entry: Dictionary) -> Vector3:
	var pos: Vector3 = entry["pos"]
	var toward := Vector3(-pos.x, 0.0, -pos.z)
	if toward.length() < 1.0:
		toward = Vector3(0.0, 0.0, 1.0)
	toward = toward.normalized()
	var p := pos + toward * (ColonyData.mound_radius(str(entry["id"])) + STOP_GAP)
	p.y = TradeSim.terrain_height(p.x, p.z)
	return p


func _process(delta: float) -> void:
	_t += delta
	_recover_poll -= delta
	if _recover_poll <= 0.0:
		_recover_poll = 1.0
		for who in GameManager.take_recovered():
			_say("comms", "%s is out of the lighthouse hospital and back on duty." % who)
	if _layer != null and _status != null:
		_status.text = "Soldiers at the lighthouse: %d   |   posted: %d" % [GameManager.usable_comrades(), GameManager.garrisoned_total()]


func _unhandled_input(event: InputEvent) -> void:
	if Keybinds.hit(event, "dispatch"):
		if _layer == null:
			if in_barracks.is_valid() and not bool(in_barracks.call()):
				_hud_say("Soldiers are directed from the barracks command table, north of the lighthouse.")
				return
			_open()
		else:
			_close()
		get_viewport().set_input_as_handled()


# --- Panel ---

## Opens the dispatch board (used by the command table in the barracks).
func open_board() -> void:
	if _layer == null:
		_open()


func _open() -> void:
	if get_tree().paused or GameManager.current_mission_id != "":
		return
	if can_open.is_valid() and not bool(can_open.call()):
		return
	_layer = CanvasLayer.new()
	_layer.layer = 40
	add_child(_layer)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(560.0, 0.0)
	_layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var title := Label.new()
	title.text = "TROOP DISPATCH"
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)
	_status = Label.new()
	box.add_child(_status)
	var help := Label.new()
	help.text = "A military bus carries soldiers to a colony. Garrisoned colonies hold out much longer in a raid, but not every soldier comes back."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(help)
	_rows.clear()
	for entry in _colonies:
		var id := str(entry["id"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		box.add_child(row)
		var name_label := Label.new()
		name_label.custom_minimum_size = Vector2(170.0, 0.0)
		name_label.text = str(entry["name"]) + ("  (LOST)" if bool(entry["fallen"]) else "")
		row.add_child(name_label)
		var info := Label.new()
		info.custom_minimum_size = Vector2(150.0, 0.0)
		row.add_child(info)
		_rows[id] = {"info": info, "send": 1}
		if bool(entry["fallen"]):
			info.text = "overrun"
			continue
		var minus := Button.new()
		minus.text = "-"
		minus.pressed.connect(_adjust.bind(id, -1))
		row.add_child(minus)
		var amount := Label.new()
		amount.custom_minimum_size = Vector2(24.0, 0.0)
		amount.text = "1"
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_rows[id]["amount"] = amount
		row.add_child(amount)
		var plus := Button.new()
		plus.text = "+"
		plus.pressed.connect(_adjust.bind(id, 1))
		row.add_child(plus)
		var send := Button.new()
		send.text = "Send"
		send.pressed.connect(_send.bind(entry))
		row.add_child(send)
		var recall := Button.new()
		recall.text = "Recall"
		recall.pressed.connect(_recall.bind(entry))
		row.add_child(recall)
		_update_info(id)
	var auto := CheckButton.new()
	auto.text = "Leader may send soldiers to a threatened colony on his own"
	auto.button_pressed = GameManager.auto_dispatch
	auto.toggled.connect(func(on: bool) -> void: GameManager.auto_dispatch = on)
	box.add_child(auto)
	var close := Button.new()
	close.text = "Close (%s)" % Keybinds.label("dispatch")
	close.pressed.connect(_close)
	box.add_child(close)
	if _player != null:
		_player.process_mode = Node.PROCESS_MODE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close() -> void:
	if _layer != null:
		_layer.queue_free()
	_layer = null
	_status = null
	_rows.clear()
	if _player != null and is_instance_valid(_player):
		_player.process_mode = Node.PROCESS_MODE_INHERIT
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _adjust(id: String, amount: int) -> void:
	if not _rows.has(id):
		return
	var n := clampi(int(_rows[id]["send"]) + amount, 1, maxi(1, GameManager.usable_comrades()))
	_rows[id]["send"] = n
	(_rows[id]["amount"] as Label).text = str(n)


func _update_info(id: String) -> void:
	if not _rows.has(id):
		return
	var posted := GameManager.garrison_ready(id)
	var moving := int(GameManager.garrison_transit.get(id, 0))
	var text := "garrison: %d" % posted
	if moving > 0:
		text += " (+%d on the bus)" % moving
	(_rows[id]["info"] as Label).text = text


func _send(entry: Dictionary) -> void:
	var id := str(entry["id"])
	var n := int(_rows[id]["send"])
	if not GameManager.garrison_add(id, n):
		_hud_say("Not enough soldiers at the lighthouse.")
		return
	Sfx.play("click")
	_dispatch_bus(entry, n)
	_update_info(id)
	_hud_say("%d soldier%s boarding the bus to %s." % [n, "" if n == 1 else "s", str(entry["name"])])


func _recall(entry: Dictionary) -> void:
	var id := str(entry["id"])
	var posted := GameManager.garrison_ready(id)
	if posted <= 0:
		_hud_say("No soldiers posted at %s." % str(entry["name"]))
		return
	GameManager.garrison_remove(id, posted)
	_refresh_guards(entry)
	_update_info(id)
	_hud_say("%d soldier%s ordered home from %s." % [posted, "" if posted == 1 else "s", str(entry["name"])])
	_return_bus(entry, posted)


func _hud_say(text: String) -> void:
	if _hud != null and _hud.has_method("show_alert"):
		_hud.show_alert(text, 3.0)


# --- Buses ---

func _dispatch_bus(entry: Dictionary, count: int, speed: float = BUS_SPEED) -> void:
	var bus := RoadBus.new()
	bus.setup("troop", speed)
	get_parent().add_child(bus)
	var start := Layout.TROOP_BAY
	bus.global_position = start
	var stop := stop_position(entry)
	bus.goto(stop)
	bus.arrived.connect(_on_troops_arrived.bind(bus, entry, count), CONNECT_ONE_SHOT)
	_say("ground", "Troop bus leaving the barracks with %d soldiers for %s." % [count, str(entry["name"])])


func _on_troops_arrived(bus: RoadBus, entry: Dictionary, count: int) -> void:
	var id := str(entry["id"])
	GameManager.garrison_arrived(id, count)
	_refresh_guards(entry)
	_update_info(id)
	_say("comms", "%d soldiers have arrived at %s and are taking positions." % [count, str(entry["name"])])
	await get_tree().create_timer(8.0).timeout
	if not is_instance_valid(bus):
		return
	bus.goto(Layout.TROOP_BAY)
	bus.arrived.connect(bus.queue_free, CONNECT_ONE_SHOT)


func _return_bus(entry: Dictionary, count: int, hurt: bool = false) -> void:
	var bus := RoadBus.new()
	bus.setup("troop", BUS_SPEED)
	get_parent().add_child(bus)
	bus.global_position = stop_position(entry)
	bus.goto(Layout.TROOP_BAY)
	bus.arrived.connect(bus.queue_free, CONNECT_ONE_SHOT)
	if hurt:
		Sfx.play_at("siren", bus.global_position, -4.0, 120.0)
		_say("ground", "Ambulance bus inbound from %s with %d wounded. Hospital is ready." % [str(entry["name"]), count])
	else:
		_say("ground", "Troop bus inbound from %s with %d soldiers." % [str(entry["name"]), count])


func _say(who: String, text: String) -> void:
	if _chatter != null and _chatter.has_method("assault_call"):
		_chatter.assault_call(who, text)


# --- Soldiers waiting at the stop ---

## Rebuilds the little squad standing at the colony's bus stop to match the garrison.
func _refresh_guards(entry: Dictionary) -> void:
	var id := str(entry["id"])
	for old in _guards.get(id, []):
		if is_instance_valid(old):
			old.queue_free()
	var made: Array = []
	var posted := GameManager.garrison_ready(id)
	var stop := stop_position(entry)
	var pos: Vector3 = entry["pos"]
	var face := Vector3(pos.x - stop.x, 0.0, pos.z - stop.z).normalized()
	var side := Vector3(-face.z, 0.0, face.x)
	for i in mini(posted, 8):
		var guard: Node3D = Kit.comrade(Color(0.28, 0.34, 0.2), Color(0.4, 0.9, 1.0), i, true)
		get_parent().add_child(guard)
		var spot := stop + face * 4.0 + side * (float(i) - float(mini(posted, 8) - 1) * 0.5) * 1.6
		spot.y = TradeSim.terrain_height(spot.x, spot.z)
		guard.global_position = spot
		guard.rotation.y = atan2(-face.x, -face.z)
		made.append(guard)
	_guards[id] = made


## A visible shot: a short glowing tracer from one of the colony's posted soldiers to the target.
func tracer(colony_id: String, target_pos: Vector3) -> void:
	var guards: Array = _guards.get(colony_id, [])
	if guards.is_empty():
		return
	var guard: Node3D = guards.pick_random()
	if not is_instance_valid(guard):
		return
	var from := guard.global_position + Vector3(0.0, 1.4, 0.0)
	var length := from.distance_to(target_pos)
	if length < 1.0:
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.12, 0.12, length)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.9, 0.4)
	var beam := MeshInstance3D.new()
	beam.mesh = mesh
	beam.material_override = mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(beam)
	beam.global_position = (from + target_pos) * 0.5
	var up := Vector3.UP if absf((target_pos - from).normalized().y) < 0.99 else Vector3.RIGHT
	beam.look_at(target_pos, up)
	get_tree().create_timer(0.14).timeout.connect(beam.queue_free)


## Called by the raid director when a raid at a colony ends. `fell` means the colony was overrun.
## Stage 89: each soldier hit is either wounded (sent home on a bus to the lighthouse hospital) or
## killed (gone for good, remembered on the memorial). Returns how many were hit.
func resolve_raid(colony_id: String, fell: bool) -> int:
	var posted := GameManager.garrison_ready(colony_id)
	if posted <= 0:
		return 0
	var colony := ColonyData.colony_name(colony_id)
	var killed: Array[String] = []
	var hurt: Array[String] = []
	for _i in posted:
		if not fell and randf() >= 0.3:
			continue
		var soldier := _soldier_name(killed + hurt)
		if randf() < (0.55 if fell else 0.4):
			killed.append(soldier)
		else:
			hurt.append(soldier)
	var lost := killed.size() + hurt.size()
	if lost > 0:
		GameManager.garrison_remove(colony_id, lost)
	for who in killed:
		GameManager.soldier_killed(who, colony_id)
	for who in hurt:
		GameManager.admit_wounded(who, colony_id)
	var here := {}
	for entry in _colonies:
		if str(entry["id"]) == colony_id:
			here = entry
			_refresh_guards(entry)
	if _auto.has(colony_id) and not fell:
		_auto.erase(colony_id)
		var home := GameManager.garrison_ready(colony_id)
		if home > 0 and not here.is_empty():
			GameManager.garrison_remove(colony_id, home)
			_refresh_guards(here)
			_return_bus(here, home)
			_say(LEADER, "%s is safe. Soldiers, back on the bus, we go home." % colony)
	elif fell:
		_auto.erase(colony_id)
	if not hurt.is_empty() and not here.is_empty():
		_return_bus(here, hurt.size(), true)
	if not killed.is_empty():
		_say(LEADER, "We lost %s at %s. Their names go on the memorial." % [", ".join(killed), colony])
	if not hurt.is_empty():
		var longest := 0.0
		for w in GameManager.wounded:
			if hurt.has(str(w["name"])):
				longest = maxf(longest, float(w["left"]))
		_say("chief", "%d wounded from %s are on their way to the lighthouse hospital: %s. Recovery will take up to %s." % [hurt.size(), colony, ", ".join(hurt), GameClock.span(longest)])
	if lost == 0:
		_say("chief", "The garrison at %s held without a single loss." % colony)
	return lost


## A name for a soldier who is hurt, avoiding anyone already in hospital or named in this fight.
func _soldier_name(avoid: Array) -> String:
	var taken: Array = avoid.duplicate()
	for w in GameManager.wounded:
		taken.append(str(w["name"]))
	var options: Array = []
	for n in SOLDIER_POOL:
		if not taken.has(n):
			options.append(n)
	if options.is_empty():
		return "Pvt Reyes %d" % (taken.size() + 1)
	return str(options.pick_random())
