extends RefCounted
## The people who live in the fourteen colonies. `locals_for(colony)` lists who stands where in a
## colony town (scenes/colonies/colony_town.gd); `person(id)` builds what they say, in the same
## format as data/dialogue_data.gd, so the normal dialogue panel runs it.
##
## Person ids look like "col:ashgrove:trader0". Their lines mention the colony's own trade:
## which convoys are due, which goods are cheap right now (scripts/trade_sim.gd).
## Option effect "action:trade" tells the town scene to open the Market for that colony.

const ColonyData := preload("res://data/colony_data.gd")
const ItemData := preload("res://data/item_data.gd")
const TradeSim := preload("res://scripts/trade_sim.gd")
const GameClock := preload("res://scripts/game_clock.gd")

## Per colony: tint of its buildings, what it makes best, and flavour for the talk.
const PROFILES := {
	"ashgrove": {"biome": "desert", "houses": "rows", "stalls": "line", "streets": 4, "spin": 0, "tint": Color(0.66, 0.54, 0.4), "makes": "supplies", "mayor": "Odalys", "place": "terraced orchards on a sunny slope", "worry": "the dust storms that strip the terraces", "fact": "Ashgrove grows most of the fruit the coast eats"},
	"northreach": {"biome": "mountain", "houses": "cluster", "stalls": "arc", "streets": 3, "spin": 20, "tint": Color(0.5, 0.58, 0.68), "makes": "fuel", "mayor": "Brenn", "place": "refinery stacks above the cold fields", "worry": "the long winter and the ice on the roads", "fact": "Northreach refines nearly all the fuel in the north"},
	"helix_point": {"biome": "rocky", "houses": "ring", "stalls": "ring", "streets": 5, "spin": 10, "tint": Color(0.6, 0.45, 0.62), "makes": "ammo", "mayor": "Sunita", "place": "a spiral of foundries around a quiet square", "worry": "the noise that keeps the little ones awake", "fact": "Helix Point casts the shells that guard half the coast"},
	"dunmore": {"biome": "desert", "houses": "scatter", "stalls": "line", "streets": 3, "spin": 30, "tint": Color(0.5, 0.62, 0.42), "makes": "supplies", "mayor": "Pell", "place": "wide farm plots and long barns", "worry": "pests in the grain stores", "fact": "Dunmore's barns feed three colonies besides its own"},
	"sable_bay": {"biome": "shore", "houses": "rows", "stalls": "arc", "streets": 4, "spin": 45, "tint": Color(0.36, 0.5, 0.58), "makes": "fuel", "mayor": "Karo", "place": "a harbour of tank farms and cranes", "worry": "storms taking the moorings", "fact": "Sable Bay loads fuel cells onto anything with wheels"},
	"ironvale": {"biome": "rocky", "houses": "cluster", "stalls": "ring", "streets": 4, "spin": 0, "tint": Color(0.52, 0.45, 0.42), "makes": "ammo", "mayor": "Hild", "place": "mine heads and ore carts", "worry": "tunnels that groan after rain", "fact": "Ironvale digs the metal that becomes ammunition"},
	"kestrel_hold": {"biome": "mountain", "houses": "ring", "stalls": "arc", "streets": 3, "spin": 35, "tint": Color(0.46, 0.5, 0.56), "makes": "ammo", "mayor": "Aurel", "place": "thick walls on a high rock", "worry": "being the first thing the aliens see", "fact": "Kestrel Hold has never once let its walls fall"},
	"lumen_reach": {"biome": "desert", "houses": "ring", "stalls": "ring", "streets": 5, "spin": 18, "tint": Color(0.78, 0.72, 0.5), "makes": "fuel", "mayor": "Imani", "place": "fields of mirrors and bright white roofs", "worry": "the dark days when the mirrors starve", "fact": "Lumen Reach makes clean fuel from sunlight"},
	"tidewater": {"biome": "shore", "houses": "cluster", "stalls": "line", "streets": 4, "spin": 25, "tint": Color(0.4, 0.6, 0.62), "makes": "supplies", "mayor": "Tove", "place": "stilt houses and drying racks", "worry": "the tide creeping closer each year", "fact": "Tidewater dries and packs the fish the colonies live on"},
	"vantage": {"biome": "mountain", "houses": "scatter", "stalls": "ring", "streets": 5, "spin": 5, "tint": Color(0.7, 0.7, 0.76), "makes": "supplies", "mayor": "Cass", "place": "a relay tower and a ring of observatories", "worry": "the signal going quiet", "fact": "Vantage listens to every colony on the radio all night"},
	"halcyon": {"biome": "shore", "houses": "rows", "stalls": "arc", "streets": 4, "spin": 12, "tint": Color(0.5, 0.68, 0.72), "makes": "supplies", "mayor": "Ioana", "place": "pale boats and a lighthouse of its own", "worry": "fog that hides the reefs", "fact": "Halcyon smokes the fish that half the colonies eat in winter"},
	"obsidian_gate": {"biome": "rocky", "houses": "cluster", "stalls": "ring", "streets": 5, "spin": 40, "tint": Color(0.32, 0.3, 0.36), "makes": "ammo", "mayor": "Takeshi", "place": "black glass walls around a deep pass", "worry": "rockfalls on the only road in", "fact": "Obsidian Gate cuts the blades and plates the other colonies cannot make"},
	"wrens_rest": {"biome": "mountain", "houses": "scatter", "stalls": "line", "streets": 3, "spin": 22, "tint": Color(0.62, 0.66, 0.6), "makes": "fuel", "mayor": "Ngozi", "place": "wind turbines on a quiet saddle of rock", "worry": "the gales that tear at the blades", "fact": "Wren's Rest turns wind into fuel cells when everyone else is out of oil"},
	"solace": {"biome": "desert", "houses": "ring", "stalls": "ring", "streets": 4, "spin": 8, "tint": Color(0.82, 0.66, 0.5), "makes": "supplies", "mayor": "Yaw", "place": "a walled garden city with a cool central well", "worry": "the well running lower every year", "fact": "Solace is where the colonies send their tired and their wounded"},
}

const FEMALE := ["Mara", "Joss", "Ines", "Tali", "Reva", "Nell", "Okoye", "Sanne", "Lucia", "Hana", "Wren", "Dara", "Mina", "Eira"]
const MALE := ["Pell", "Tomas", "Idris", "Bram", "Kofi", "Anders", "Rafe", "Dov", "Emeka", "Silas", "Orin", "Jules", "Cato", "Teo"]
const HAIRS := [Color(0.1, 0.08, 0.07), Color(0.3, 0.2, 0.1), Color(0.55, 0.35, 0.15), Color(0.7, 0.7, 0.72), Color(0.15, 0.1, 0.08), Color(0.45, 0.2, 0.1)]
const GOODS := ["ammo", "fuel", "supplies"]


static func profile(colony_id: String) -> Dictionary:
	return PROFILES.get(colony_id, PROFILES["ashgrove"])


## Who lives in a colony town. Each entry: {id, name, role, kind, look, color, variant, size,
## where, slot}. `where` is "stall", "plaza", "street", "depot", "pad" or "wander"; `slot` picks
## which stall / street / depot. Fewer people when the detail level is low.
static func locals_for(colony_id: String, detail: float = 1.0) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(colony_id)
	var prof := profile(colony_id)
	var tint: Color = prof["tint"]
	var list: Array = []
	var names_used: Array = []
	var plan: Array = []
	for k in 6:
		plan.append(["trader", "stall", k, "Trader"])
	plan.append(["mayor", "plaza", 0, "Mayor"])
	plan.append(["engineer", "plaza", 1, "Engineer"])
	plan.append(["guard", "street", 0, "Guard"])
	plan.append(["guard", "street", 2, "Guard"])
	plan.append(["dockhand", "depot", 0, "Dockhand"])
	plan.append(["dockhand", "depot", 1, "Dockhand"])
	plan.append(["clerk", "hall", 0, "Clerk"])
	plan.append(["medic", "hall", 1, "Medic"])
	if detail >= 0.75:
		plan.append(["kid", "wander", 0, "Child"])
		plan.append(["kid", "wander", 1, "Child"])
		plan.append(["citizen", "wander", 2, "Resident"])
		plan.append(["citizen", "wander", 3, "Resident"])
		plan.append(["elder", "wander", 4, "Elder"])
	var counts := {}
	for entry in plan:
		var kind: String = entry[0]
		var n: int = counts.get(kind, 0)
		counts[kind] = n + 1
		var female := rng.randf() < 0.5
		var pool: Array = FEMALE if female else MALE
		var person_name: String = pool[rng.randi() % pool.size()]
		if kind == "mayor":
			person_name = str(prof["mayor"])
			female = person_name in FEMALE or person_name.ends_with("a") or person_name.ends_with("i")
		var tries := 0
		while person_name in names_used and tries < 40:
			person_name = pool[rng.randi() % pool.size()]
			tries += 1
		names_used.append(person_name)
		var styles: Array = ["long", "bun"] if female else ["short", "beard", "short"]
		var look := {"female": female, "hair": HAIRS[rng.randi() % HAIRS.size()], "style": styles[rng.randi() % styles.size()]}
		var colour := Color.from_hsv(rng.randf(), 0.35, 0.6).lerp(tint, 0.3)
		if kind == "guard":
			colour = Color(0.28, 0.36, 0.5)
		elif kind == "dockhand":
			colour = Color(0.8, 0.55, 0.2)
		list.append({
			"id": "col:%s:%s%d" % [colony_id, kind, n], "name": person_name, "role": "%s of %s" % [entry[3], ColonyData.colony_name(colony_id)],
			"kind": kind, "look": look, "color": colour, "variant": rng.randi_range(0, 7),
			"size": 0.72 if kind == "kid" else 1.0, "where": entry[1], "slot": entry[2],
		})
	return list


# --- Dialogue ---

static func _o(t: String, go: String = "", cond: String = "", effect: String = "") -> Dictionary:
	return {"t": t, "go": go, "if": cond, "do": effect}


## The dialogue dictionary for a person id ("col:<colony>:<kind><n>"), or {}.
static func person(person_id: String) -> Dictionary:
	var parts := person_id.split(":")
	if parts.size() != 3:
		return {}
	var colony_id := parts[1]
	for entry in locals_for(colony_id):
		if str(entry["id"]) == person_id:
			return _build(entry, colony_id)
	return {}


static func _build(entry: Dictionary, colony_id: String) -> Dictionary:
	var prof := profile(colony_id)
	var town := ColonyData.colony_name(colony_id)
	var kind := str(entry["kind"])
	var nodes := {}
	var shared := {
		"town": {"text": "%s: %s. Our worry is %s." % [town, _cap(str(prof["place"])), prof["worry"]],
			"options": [_o("What does %s make?" % town, "makes"), _o("Back.", "again")]},
		"makes": {"text": "%s. Our best export is %s." % [prof["fact"], ItemData.item_name(str(prof["makes"])).to_lower()],
			"options": [_o("Who buys it?", "supply"), _o("Back.", "again")]},
		"supply": {"text": _convoy_text(colony_id),
			"options": [_o("And prices?", "prices"), _o("Back.", "again")]},
		"prices": {"text": _price_text(colony_id),
			"options": [_o("Let's trade.", "", "", "action:trade"), _o("Back.", "again")]},
		"lighthouse": {"text": "So you keep the lighthouse. {standing} colonies still answer the roll call, and we are one of them. Your beam is the first thing our children learn to look for.",
			"options": [_o("I'll keep it lit.", "", "", "bond:+1"), _o("Back.", "again")]},
	}
	for key in shared:
		nodes[key] = shared[key]
	var hello := ""
	var again := ""
	var options: Array = []
	match kind:
		"trader":
			hello = "Welcome to %s, %s! Honest weights, fair prices. What can I get you?" % [town, "{rank}"]
			again = "Back again? The stall's still open."
			options = [_o("Show me your stock.", "", "", "action:trade"), _o("What's cheap today?", "prices"), _o("Where does it all come from?", "supply"), _o("Tell me about %s." % town, "town"), _o("Goodbye.")]
		"mayor":
			hello = "I am Mayor %s. %s. You must be from the lighthouse. We saw the beam last night." % [entry["name"], prof["fact"]]
			again = "Welcome back to %s. Anything I can do?" % town
			options = [_o("How is the colony?", "town"), _o("How does trade work here?", "supply"), _o("About the lighthouse...", "lighthouse"), _o("I want to trade.", "", "", "action:trade"), _o("Goodbye.")]
		"engineer":
			hello = "Careful of the cables. I keep the tower's beacon and the power running. Fuel arrives by convoy; when a tanker is late I count the hours."
			again = "Still here, still fixing."
			options = [_o("When's the next convoy?", "supply"), _o("Is there a power problem?", "power"), _o("Tell me about %s." % town, "town"), _o("Goodbye.")]
			nodes["power"] = {"text": "The tower draws more at night. Fuel from %s keeps it lit, and a gap of more than a day would put us in the dark. So I watch the roads." % ("home" if str(prof["makes"]) == "fuel" else "the fuel colonies"),
				"options": [_o("Back.", "again")]}
		"guard":
			hello = "Move along calmly. No weapons out in the square, if you please. The rail keeps the town on its platform and the roads are watched day and night."
			again = "All quiet. Keep it that way."
			options = [_o("What are you guarding against?", "danger"), _o("Tell me about %s." % town, "town"), _o("Goodbye.")]
			nodes["danger"] = {"text": "Aliens come for the light, and trucks run the roads in between. If the road falls, the colony starves a week later. That's what we guard.",
				"options": [_o("Back.", "again")]}
		"dockhand":
			hello = "Mind the yard, trucks don't stop for people. I load and unload everything that comes through the depot gate."
			again = "Another truck any minute."
			options = [_o("What's coming in?", "supply"), _o("How are the prices?", "prices"), _o("I'd like to trade.", "", "", "action:trade"), _o("Goodbye.")]
		"clerk":
			hello = "Town Hall, %s. Registers, rations and rumours, I handle all three. Mind the cots, the clinic shares the room." % town
			again = "Back at the hall? The ledger never closes."
			options = [_o("Any word from the lighthouse?", "base_low", "base_low"), _o("The alarm. What do we do?", "raid", "raid"), _o("How are the colonies?", "colonies"), _o("When is the next convoy?", "supply"), _o("Tell me about %s." % town, "town"), _o("Goodbye.")]
			nodes["base_low"] = {"text": "We heard the lighthouse is taking damage. If it falls, so does our beam. Whatever you need from this colony, say it.",
				"options": [_o("Back.", "again")]}
			nodes["raid"] = {"text": "The shutters are going down and the square is clearing. Stay inside the hall; the walls here are thick.",
				"options": [_o("Back.", "again")]}
			nodes["colonies"] = {"text": _colonies_text(colony_id),
				"options": [_o("Back.", "again")]}
		"medic":
			hello = "Clinic. Sit if you're hurt, stand if you're just curious. I'm %s." % entry["name"]
			again = "Back again? Any aches?"
			options = [_o("Any soldiers from the lighthouse here?", "soldiers"), _o("How is the town's health?", "health"), _o("Anyone fallen?", "fallen", "fallen"), _o("Tell me about %s." % town, "town"), _o("Goodbye.")]
			nodes["soldiers"] = {"text": _wounded_text(colony_id),
				"options": [_o("Back.", "again")]}
			nodes["health"] = {"text": "Mostly dust, burns and bad backs from hauling. The worst winter is the one where fuel is late. Keep the convoys moving and I keep my cots empty.",
				"options": [_o("Back.", "again")]}
			nodes["fallen"] = {"text": "We lost people in the last attack. The soldiers in the lighthouse ward got the best beds and the best care I know how to give.",
				"options": [_o("Back.", "again")]}
		"kid":
			hello = "Are you really from the lighthouse? Is it true the beam reaches the stars?"
			again = "Tell me about the lighthouse again!"
			options = [_o("It reaches very far.", "far"), _o("Who are you?", "me"), _o("Goodbye.")]
			nodes["far"] = {"text": "I knew it! I'm going to fly a starship up there one day. After school. And chores.",
				"options": [_o("Back.", "again")]}
			nodes["me"] = {"text": "I help at the stalls. Mostly I carry crates that don't need carrying.",
				"options": [_o("Back.", "again")]}
		"elder":
			hello = "Sit a while. I remember when %s was three huts and a well." % town
			again = "Ah, the lighthouse visitor. Sit."
			options = [_o("What was it like?", "past"), _o("And now?", "town"), _o("Goodbye.")]
			nodes["past"] = {"text": "Quiet, hard, and honest. Then the convoys started and everyone needed everyone. I think that's what kept us alive.",
				"options": [_o("Back.", "again")]}
		_:
			hello = "Hello there, traveller. Busy day on the square."
			again = "Hello again."
			options = [_o("Tell me about %s." % town, "town"), _o("How's trade?", "supply"), _o("About the lighthouse...", "lighthouse"), _o("Goodbye.")]
	nodes["hello"] = {"text": hello, "options": options.duplicate()}
	var again_options: Array = []
	for option in options:
		again_options.append(option)
	nodes["again"] = {"text": again, "options": again_options}
	# Every "Back." returns to the opening menu; options pointing at missing nodes just end.
	var flag := "flag:met_%s" % str(entry["id"])
	return {
		"name": str(entry["name"]), "role": str(entry["role"]),
		"start": [[flag, "again"], ["", "hello"]],
		"nodes": nodes,
	}


## Soldiers from this colony in the lighthouse's recovery ward right now, live.
static func _wounded_text(colony_id: String) -> String:
	var names: Array[String] = []
	for entry in GameManager.wounded:
		if str(entry["colony"]) == colony_id:
			names.append(str(entry["name"]))
	var total: int = GameManager.wounded.size()
	if names.is_empty():
		if total == 0:
			return "None. The lighthouse ward is empty, and I hope it stays that way."
		return "None of ours. %d soldiers from other colonies are healing at the lighthouse." % total
	return "%s from our garrison is healing in the lighthouse ward. I send word every few days. They are in good hands." % ", ".join(PackedStringArray(names))


static func _colonies_text(colony_id: String) -> String:
	var standing := ColonyData.COLONIES.size() - GameManager.fallen_colonies.size()
	if GameManager.fallen_colonies.is_empty():
		return "All %d colonies still answer the roll call. That is rare, and we do not take it for granted." % standing
	return "%d of %d colonies still answer the roll call. We keep the names of the others on the wall by the door." % [standing, ColonyData.COLONIES.size()]


static func _cap(text: String) -> String:
	return text.substr(0, 1).to_upper() + text.substr(1)


## What the convoys do for this colony, live from the trade simulation.
static func _convoy_text(colony_id: String) -> String:
	var t := TradeSim.clock()
	var lines: Array = []
	var town := ColonyData.colony_name(colony_id)
	for i in TradeSim.CONVOYS.size():
		var c: Dictionary = TradeSim.CONVOYS[i]
		if str(c["a"]) != colony_id and str(c["b"]) != colony_id:
			continue
		var s := TradeSim.state(i, t, GameManager.fallen_colonies)
		var incoming := str(s["to"]) == town
		if bool(s["suspended"]):
			lines.append("%s is stopped, a colony on its road has gone silent." % s["name"])
		elif str(s["status"]) == "EN ROUTE" and incoming:
			lines.append("%s is bringing %s, due in about %s." % [s["name"], ItemData.item_name(str(s["cargo"])).to_lower(), GameClock.span(float(s["eta"]))])
		elif str(s["status"]) == "EN ROUTE":
			lines.append("%s just left with %s for %s." % [s["name"], ItemData.item_name(str(s["cargo"])).to_lower(), s["to"]])
		else:
			lines.append("%s is %s at the depot." % [s["name"], str(s["status"]).to_lower()])
	if lines.is_empty():
		return "No convoy runs through %s right now. Everything comes by air or on foot." % town
	return " ".join(PackedStringArray(lines.slice(0, 3)))


## Which goods are cheap and dear here right now.
static func _price_text(colony_id: String) -> String:
	var t := TradeSim.clock()
	var cheap := ""
	var dear := ""
	var lo := 9.0
	var hi := 0.0
	for good in GOODS:
		var m := TradeSim.price_mod(colony_id, good, t)
		if m < lo:
			lo = m
			cheap = good
		if m > hi:
			hi = m
			dear = good
	return "Right now %s is cheap here (%+d%%) and %s is dear (%+d%%). A delivery landed or a load went out, that's all it is. Prices move with the trucks." % [
		ItemData.item_name(cheap).to_lower(), roundi((lo - 1.0) * 100.0), ItemData.item_name(dear).to_lower(), roundi((hi - 1.0) * 100.0)]
