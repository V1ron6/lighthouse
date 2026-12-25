extends RefCounted
## Runs conversations from data/dialogue_data.gd: conditions, effects, text placeholders.
## Dialogue memory (flags and bond) lives in GameManager so it is saved.

const DialogueData := preload("res://data/dialogue_data.gd")
const LoanSystem := preload("res://scripts/loan_system.gd")
const ColonyData := preload("res://data/colony_data.gd")
const CrewTalk := preload("res://data/crew_talk.gd")
const NpcNav := preload("res://scripts/npc_nav.gd")
const WeatherKit := preload("res://scripts/weather_kit.gd")


## First opening node whose condition holds.
static func start_node(person: String) -> String:
	var data := DialogueData.get_person(person)
	for entry in data.get("start", []):
		if check(str(entry[0]), person):
			return str(entry[1])
	return "hello"


## True if every space-separated condition holds.
static func check(condition: String, person: String) -> bool:
	if condition.strip_edges() == "":
		return true
	for part in condition.split(" ", false):
		if not _check_one(part, person):
			return false
	return true


static func _check_one(part: String, person: String) -> bool:
	var negate := part.begins_with("!")
	if negate:
		part = part.substr(1)
	var result := false
	if part.begins_with("flag:"):
		result = bool(GameManager.npc_flags.get(part.substr(5), false))
	elif part.begins_with("rank>="):
		result = GameManager.rank_index >= int(part.substr(6))
	elif part.begins_with("qubits>="):
		result = GameManager.qubits >= int(part.substr(8))
	elif part.begins_with("bond>="):
		result = int(GameManager.npc_bond.get(person, 0)) >= int(part.substr(6))
	else:
		match part:
			"debt":
				result = LoanSystem.total_debt() > 0
			"lent":
				result = LoanSystem.total_lent() > 0
			"fallen":
				result = GameManager.fallen_colonies.size() > 0
			"core_low":
				result = not GameManager.core_off() and GameManager.core_integrity * 2 < GameManager.MAX_CORE_INTEGRITY
			"core_off":
				result = GameManager.core_off()
			"base_low":
				result = GameManager.base_health * 2 < GameManager.MAX_BASE_HEALTH
			"requests":
				result = GameManager.loan_requests.size() > 0
			"raid":
				result = NpcNav.raid_on()
			"storm":
				result = WeatherKit.storm > 0.4
	return (not result) if negate else result


## Applies comma separated effects such as "flag:x,points:+10,bond:+1".
static func apply(effects: String, person: String) -> void:
	if effects.strip_edges() == "":
		return
	for part in effects.split(",", false):
		if part.begins_with("flag:"):
			GameManager.npc_flags[part.substr(5)] = true
		elif part.begins_with("bond:"):
			GameManager.npc_bond[person] = clampi(int(GameManager.npc_bond.get(person, 0)) + int(part.substr(5)), 0, 5)
		elif part.begins_with("qubits:"):
			var amount := int(part.substr(7))
			if amount >= 0:
				GameManager.add_qubits(amount)
			else:
				GameManager.spend_qubits(-amount)
		elif part.begins_with("points:"):
			GameManager.add_points(int(part.substr(7)))


static func fill(text: String) -> String:
	var fallen := "a colony"
	if GameManager.fallen_colonies.size() > 0:
		fallen = ColonyData.colony_name(GameManager.fallen_colonies[0])
	var out := text
	# Spoken to you as "keeper": use your name instead (the job in general stays "a keeper").
	for pattern in ["(?<=, )keeper\\b", "(?<=^)Keeper(?=[!,.?])", "(?<=[.!?] )Keeper(?=[!,.?])"]:
		var address := RegEx.new()
		address.compile(pattern)
		out = address.sub(out, GameManager.display_name(), true)
	return out.format({
		"name": GameManager.display_name(),
		"rank": GameManager.get_rank_name(),
		"qubits": GameManager.qubits,
		"debt": LoanSystem.total_debt(),
		"fallen": fallen,
		"doing": CrewTalk.doing_text(CrewTalk.talking_id),
		"standing": ColonyData.COLONIES.size() - GameManager.fallen_colonies.size(),
		"core": "offline" if GameManager.core_off() else "%d%%" % int(100.0 * GameManager.core_integrity / GameManager.MAX_CORE_INTEGRITY),
		"base": "%d%%" % int(100.0 * GameManager.base_health / GameManager.MAX_BASE_HEALTH),
	})
