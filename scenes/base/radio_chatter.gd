extends Node
## Ambient and event-driven radio chatter: the tower crew, radar and comms talk to each other and
## to the player. Everything goes through RadioVoice.say (subtitles, speech voice or a crackle),
## so it follows the Voice and subtitles settings. Lines are throttled so it never becomes spam.

const WeatherKit := preload("res://scripts/weather_kit.gd")
const AlienNest := preload("res://scenes/base/alien_nest.gd")

const CREW := {
	"ground": "Tower, Yuki (Ground)",
	"radar": "Tower, Kojo (Radar)",
	"weather": "Tower, Priya (Weather)",
	"lights": "Tower, Lars (Lights)",
	"comms": "Tower, Abena (Comms)",
	"chief": "Tower, Chief Nana",
	"pool": "Motor pool",
	"hangar": "Hangar crew",
}

const AMBIENT := [
	["ground", "All stands report ready. Fuel trucks are on the heliport apron."],
	["radar", "Radar is clean to the north. Hive pulse is steady."],
	["weather", "Wind is gusting, mostly from the west. Rain bands are forming over the plains."],
	["lights", "Approach lights tested green. Runway edge lights are at full power."],
	["comms", "Colony convoy check-in received. Trucks are on schedule."],
	["chief", "Shift change in ten minutes. Everybody stay sharp."],
	["pool", "Armoured car is fuelled and armed. Tank crews, check your tracks."],
	["hangar", "Heliport crew here, pad lights are on. Sweeping the apron for debris."],
	["weather", "Pressure is falling slowly. Expect weather by the evening."],
	["radar", "Birds on the scope near the garden. No threat."],
	["ground", "Tow tractor crossing the taxiway. All traffic hold short."],
	["comms", "Freight depot says the next hauler is loaded and rolling."],
	["chief", "Reminder: nobody on the runway without clearance."],
	["lights", "Replacing a burnt bulb on the approach strobes. Two minutes."],
	["radar", "Faint contact far to the north, probably the hive. Watching it."],
	["pool", "Mechanics, the buggy suspension is checked. Good to roll."],
]

var _t := 0.0
var _last_line := -100.0
var _ambient_at := 45.0
var _poll := 0.0
var _storm_on := false
var _hive_warned := false
var _gust_cool := 0.0
var _recent: Array = []


func _ready() -> void:
	EventBus.base_attacked.connect(_on_attacked)
	EventBus.colony_fell.connect(_on_fell)
	EventBus.colony_retaken.connect(_on_retaken)
	EventBus.mission_started.connect(_on_mission_started)
	EventBus.mission_completed.connect(_on_mission_done)


func _exit_tree() -> void:
	for pair in [[EventBus.base_attacked, _on_attacked], [EventBus.colony_fell, _on_fell], [EventBus.colony_retaken, _on_retaken],
			[EventBus.mission_started, _on_mission_started], [EventBus.mission_completed, _on_mission_done]]:
		var sig: Signal = pair[0]
		if sig.is_connected(pair[1]):
			sig.disconnect(pair[1])


func _say(who: String, text: String, force: bool = false) -> void:
	# Cooldown so messages do not stack up; important ones (force) always go out.
	if not force and _t - _last_line < 12.0:
		return
	_last_line = _t
	RadioVoice.say(str(CREW.get(who, who)), text)


func _callsign(craft) -> String:
	return str(craft.display_name)


func _wind_text() -> String:
	var compass := ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]
	var heading := wrapf(atan2(WeatherKit.wind_dir.y, WeatherKit.wind_dir.x), 0.0, TAU)
	var from_name: String = compass[(int(round(heading / (TAU / 8.0))) + 4) % 8]
	return "wind from the %s at %d kilometres an hour" % [from_name, int(WeatherKit.wind_strength * 14.0)]


# --- Called by the base ---

func takeoff(craft) -> void:
	var kind := String(craft.spec["kind"])
	var who := _callsign(craft)
	if kind == "jet":
		_say("ground", "%s, Tower. Runway clear, %s. Cleared for takeoff, catapult is hot." % [who, _wind_text()], true)
	elif kind == "car":
		_say("pool", "%s, the gate is open. Drive safe out there." % who, true)
	else:
		_say("ground", "%s, Tower. Heliport clear, %s. Cleared for vertical lift." % [who, _wind_text()], true)


func landing(quality: String, craft) -> void:
	var who := _callsign(craft)
	match quality:
		"smooth":
			_say("ground", "%s, smooth touchdown. Welcome home." % who, true)
		"rough":
			_say("hangar", "%s, that was a rough one. Engineers are on their way." % who, true)
		"crash":
			_say("chief", "Mayday, mayday! Crash crews to the %s, now!" % who.to_lower(), true)
		"assisted":
			_say("ground", "%s, parked and safe. Rotors and engines are shutting down." % who, true)


# --- Events ---

func _on_attacked(strength: int) -> void:
	_say("radar", "%d hostile contacts inbound on the lighthouse. Turrets, comrades, stand to!" % strength, true)


func _name_of(id: String) -> String:
	return id.replace("_", " ").capitalize()


func _on_fell(id: String) -> void:
	_say("comms", "We have lost contact with %s. The colony has fallen." % _name_of(id), true)


func _on_retaken(id: String) -> void:
	_say("comms", "%s reports it is ours again. Well done, everyone." % _name_of(id), true)


func _on_mission_started(_id: String) -> void:
	_say("comms", "Mission accepted. Command is listening. Good hunting.")


func _on_mission_done(_id: String, success: bool) -> void:
	if success:
		_say("comms", "Mission complete. Command is pleased. Come home safe.", true)
	else:
		_say("comms", "Mission failed. We pulled back what we could.", true)


# --- Ambient ---

func _process(delta: float) -> void:
	_t += delta
	_gust_cool = maxf(0.0, _gust_cool - delta)
	_poll -= delta
	if _poll <= 0.0:
		_poll = 1.0
		_watch()
	if _t >= _ambient_at:
		_ambient_at = _t + randf_range(70.0, 140.0)
		_ambient()


func _watch() -> void:
	var storming := WeatherKit.storm > 0.5
	if storming and not _storm_on:
		_say("weather", "Storm cell over the field. All aircraft are grounded until it passes.", true)
	elif not storming and _storm_on:
		_say("weather", "The storm has passed. Aircraft are cleared again.", true)
	_storm_on = storming
	var flying := get_tree().get_first_node_in_group("jet") as Node3D
	if flying != null and WeatherKit.gust > 0.85 and _gust_cool <= 0.0:
		_gust_cool = 75.0
		_say("weather", "Gusts picking up, %s. Expect turbulence." % _wind_text())
	var subject: Node3D = flying if flying != null else get_tree().get_first_node_in_group("player") as Node3D
	if subject != null and not _hive_warned and not AlienNest.defeated():
		var d := Vector2(subject.global_position.x - AlienNest.POS.x, subject.global_position.z - AlienNest.POS.z).length()
		if d < 3500.0:
			_hive_warned = true
			_say("radar", "You are getting close to the hive. Expect guards on the ground and fliers in the air.", true)
		elif d > 6000.0:
			_hive_warned = false


func _ambient() -> void:
	var pick := randi() % AMBIENT.size()
	if pick in _recent:
		return
	_recent.append(pick)
	if _recent.size() > 8:
		_recent.pop_front()
	var line: Array = AMBIENT[pick]
	_say(str(line[0]), str(line[1]))
