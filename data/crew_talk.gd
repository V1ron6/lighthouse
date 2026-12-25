extends RefCounted
## Stage 86: what the ground crew (ids "gr_<role>") say when you press E on them.
## One shared script per role; the speaker's own name and what they are doing right now are set
## by the scene just before the talk opens. Options are filtered by the dialogue engine's
## conditions (base_low, core_low, fallen, raid, storm, bond>=N...), so the same question gets a
## different answer depending on what is happening. Bond opens up their story and a small gift.

## Set by the caller just before opening a talk.
static var speaker := ""
static var doing := ""
static var talking_id := ""

const ROLES := {
	"mechanic": {"title": "Mechanic", "idle": "Checking over the aircraft.",
		"hello": "Mind the oil. If it flies, I probably fixed it, or I'm about to.",
		"again": "Back again, {rank}? Whatever it is, it was not my fault.",
		"work": "Every craft that lands gets checked. Hydraulics, rotors, all of it. Pilots who bring them back in one piece make my week.",
		"story": "I learned on tractors back home. Then the sky changed, and engines were suddenly the only thing that mattered."},
	"fuel_tech": {"title": "Fuel technician", "idle": "Watching the fuel gauges.",
		"hello": "Fuel is life out here. And please, no sparks near me.",
		"again": "Hello again, {rank}. Tanks are healthy, so I am too.",
		"work": "Every litre in these tanks is counted. Run dry in the air and there is nobody to catch you.",
		"story": "I worked a refinery before. Same smell, worse company. Now the stakes are real."},
	"marshal": {"title": "Flight marshal", "idle": "Watching the apron.",
		"hello": "Marshal's rule: nothing moves on the deck until I say so.",
		"again": "{rank}. Apron is clear. Land clean and we stay friends.",
		"work": "I wave, you fly. Simple as that. The trick is being the calmest person on the deck when it is not.",
		"story": "I guided ships into a harbour once. Aircraft are just ships that forgot the water."},
	"guard": {"title": "Gate guard", "idle": "Standing watch.",
		"hello": "Gate duty. State your business, {rank}. Actually, never mind, you are on the list.",
		"again": "{rank}. All quiet at the gate. I do not trust quiet.",
		"work": "Eyes open, rifle ready. The quiet nights are the ones that worry me most.",
		"story": "Army family. My father walked a border, now I walk a fence. Different fence, same patience."},
	"walker": {"title": "Resident", "idle": "Out for a walk.",
		"hello": "Oh, hello. Just stretching my legs. The compound is bigger than it looks.",
		"again": "Hello again, {rank}. I keep finding new corners to walk to.",
		"work": "I do not have a job, exactly. I check on things, carry messages, talk to whoever will listen.",
		"story": "I came in on one of the evacuations. Everything I own fit in one bag. The people here made it feel like a place again."},
	"gardener": {"title": "Gardener", "idle": "Tending the garden.",
		"hello": "Careful, those are my tomatoes. Well. Alien-adjusted tomatoes.",
		"again": "Back for the garden, {rank}? It is the nicest place on the base, I promise.",
		"work": "If the colonies fall, someone has to grow food that does not taste like ration packs. That is me.",
		"story": "My grandmother grew yams behind her house. I swore I would never garden. Look at me now."},
	"child": {"title": "Child", "idle": "Playing near the garden.",
		"hello": "Hi! Are you the pilot? Can you do a barrel roll?",
		"again": "You came back! Did you fly today? Did you see the hive?",
		"work": "I help! I carry water, and I count the aircraft. There are lots.",
		"story": "I was little when we came here. Mama says home was green. I like the lighthouse, it has the best stairs."},
	"electrician": {"title": "Electrician", "idle": "Checking the power lines.",
		"hello": "Power is steady, so do not touch anything and we will stay friends.",
		"again": "{rank}. Grid is holding. I would knock on wood, but it is all steel here.",
		"work": "Turbines, solar, the lamps at dusk. If the grid fails the turrets go dark. I do not sleep much.",
		"story": "I wired a stadium once. Forty thousand fans. Now it is forty lamps and a hive. Better odds, honestly."},
	"dockhand": {"title": "Dockhand", "idle": "Moving crates.",
		"hello": "Crates do not carry themselves. Well. Some do now, on the cart.",
		"again": "Back again, {rank}. Anything you need moved, I am your person.",
		"work": "Everything that arrives goes through me. Rations, parts, mail. The mail is the heavy one, emotionally.",
		"story": "I grew up on the water. When the coast road was cut I ended up here. A dock is a dock."},
	"settler": {"title": "Settler", "idle": "Settling in.",
		"hello": "Hello. I was rescued not long ago. Still getting used to the quiet.",
		"again": "Hello, {rank}. You are the one who came for us. I do not forget that.",
		"work": "Mostly I help where I can. Mending, carrying, listening. It feels good to be useful.",
		"story": "I lived out past the ridge. When the glow started, we ran. Then you came. That is all I need to say."},
}


static func _o(t: String, go: String = "", cond: String = "", effect: String = "") -> Dictionary:
	return {"t": t, "go": go, "if": cond, "do": effect}


static func person(id: String) -> Dictionary:
	talking_id = id
	var role := id.substr(3)
	var r: Dictionary = ROLES.get(role, ROLES["settler"])
	var gift := "flag:%s_favour,bond:+1,qubits:+60" % id
	var menu: Array = [
		_o("What are you up to?", "doing"),
		_o("Tell me about your work.", "work", "", "bond:+1"),
		_o("How is the base holding up?", "base_low", "base_low"),
		_o("How is the base holding up?", "core_low", "!base_low core_low"),
		_o("How is the base holding up?", "base_ok", "!base_low !core_low"),
		_o("Any news from the colonies?", "news_fallen", "fallen"),
		_o("Any news from the colonies?", "news_ok", "!fallen"),
		_o("Shouldn't we be under cover?", "raid", "raid"),
		_o("That is some weather.", "storm", "storm !raid"),
		_o("How did you end up here?", "story", "bond>=2"),
		_o("Is there anything I can do for you?", "favour", "bond>=3 !flag:%s_favour" % id),
		_o("Goodbye."),
	]
	var back: Array = [_o("Okay.", "again")]
	var nodes := {
		"hello": {"text": str(r["hello"]), "options": menu},
		"again": {"text": str(r["again"]), "options": menu},
		"doing": {"text": "{doing}", "options": back},
		"work": {"text": str(r["work"]), "options": [_o("Interesting.", "again")]},
		"story": {"text": str(r["story"]), "options": [_o("Thank you for telling me.", "again", "", "bond:+1")]},
		"base_low": {"text": "Honestly? The walls have seen better days and the repair crews are stretched. The base is at {base}. Anything you can do out there helps.", "options": back},
		"core_low": {"text": "The core is at {core}. Everyone feels it in the lights. Please, keep it fed.", "options": back},
		"base_ok": {"text": "Solid for now. Base at {base}, core at {core}, and {standing} colonies still standing. We mean to keep it that way.", "options": back},
		"news_fallen": {"text": "{fallen} went silent. Nobody says it loudly, but we all think about it. {standing} colonies still hold, {rank}.", "options": back},
		"news_ok": {"text": "Every colony still answering. {standing} of them. Long may it last.", "options": back},
		"raid": {"text": "No time to chat! Get to cover, {rank}, you cannot help anyone from out here!", "options": back},
		"storm": {"text": "With wind like that I do not trust the fences. Keep clear of the tower if it gets worse.", "options": back},
		"favour": {"text": "You keep us alive, {name}. You have done more than enough already. Please take this, I have no use for it.", "options": [_o("Thank you.", "again", "", gift)]},
	}
	var shown := speaker if speaker != "" else str(r["title"])
	var idle := str(r["idle"])
	return {"name": shown, "role": str(r["title"]), "floor": 0, "ring": 0.0, "angle": 0.0, "arc": 0.0,
		"color": Color(0.2, 0.5, 0.58), "scale": 1.0, "variant": 1, "acts": [],
		"idle": idle, "start": [["bond>=1", "again"], ["", "hello"]], "nodes": nodes}


## What they are doing (their own words), or their usual work when nothing special.
static func doing_text(role_id: String) -> String:
	if doing != "":
		return doing
	var r: Dictionary = ROLES.get(role_id.substr(3), ROLES["settler"])
	return str(r["idle"])
