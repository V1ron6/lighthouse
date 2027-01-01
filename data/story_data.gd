extends RefCounted
## All story text: the first-launch intro, radio transmissions and the two endings.
## Radio messages play once, when their trigger fires (see GameManager).

const INTRO_PAGES: Array[String] = [
	"The sky went quiet first.\n\nBirds stopped mid-song. Satellites went dark one by one, and for eleven minutes nobody on Earth could say why. Pilots later swore the stars had moved.",
	"Then they came down. Not machines, not animals. Both. Flesh grown around metal, metal threaded through flesh, shapes no engineer would draw and no butcher would name.\n\nThe old armies met them in the fields and lost within a week.",
	"Cities emptied. Roads filled with people walking away from lights that were failing behind them. The swarm did not chase them. It did not stop to loot. It crossed the land in straight lines, as if following a smell.",
	"It took the survivors a month to see where the lines led. They all ended at one cliff, on one coast, at one lighthouse that had stood there longer than any record could explain.",
	"Inside it sits the Core. A sphere of slow light, the size of a house, that turns the planet's grid, its engines, its tides of power. Nobody built the machines around it. They were built to be near it, the way a village forms around a well.",
	"The lighthouse held. Not because of walls, but because a few hundred people, engineers, soldiers, cooks and schoolteachers, stayed when everyone else ran. They called themselves the Agency. It had no budget, no flag and no plan, only a rule: the light stays on.",
	"The aliens did not come for our land, our cities or our people. They came for the Core. It is their food. Everything else is in the way.\n\nThat is the one thing the Agency knows for certain.",
	"What it does not know is why the Core is here. Or who lit the first lamp above it. Or why the swarm, after all this time, still arrives like a tide that knows the hour.",
	"Fourteen colonies stand with the lighthouse, each run by its own people, each living on whatever the land lets them grow, forge or trade. They send goods, news and prayers. In return they need the one thing only you can give: a reason to believe tomorrow will come.",
	"Down in the lighthouse there are children learning to read by lamplight, a doctor who never sleeps, a scientist who asks too many questions of the things in his cells, and a cook who feeds all of them from one pot. They are why the light matters.",
	"You are the newest recruit of the Agency. You carry a rifle, a rank of nothing, and a key to a jet in the hangar. The base will be attacked when you are least ready. You will have to choose between the mission and the people.\n\nThere is no right answer. Only consequences.",
	"Keep the light on.",
]

const RADIO := {
	"start_lost_patrol": {
		"title": "Command: a patrol gone quiet",
		"text": "Patrol Nine stopped answering four hours ago. Their last words were not a report. The operator says one of them was laughing. Find them.",
	},
	"done_lost_patrol": {
		"title": "Medic: the patrol's story",
		"text": "They are alive. All three say the same thing: they heard someone calling their names from inside the ridge, in the voice of someone they'd lost. Whitlock wants to talk to them. So do I.",
	},
	"start_dead_drop": {
		"title": "Quartermaster: crates in the grass",
		"text": "A supply drop missed the compound by two kilometres. Four crates, medical stock and ammunition, lying in open ground. The scouts have noticed too.",
	},
	"done_dead_drop": {
		"title": "Quartermaster: counted twice",
		"text": "Four of four, and every seal intact. Odd thing: the crates were warm, as if something had been sleeping against them. I have moved them indoors anyway.",
	},
	"start_hive_tap": {
		"title": "Whitlock: what the scouts are fed",
		"text": "I traced the scouts' routes on the map and they converge on two points. Please do not go near them without fire. The structures are humming at the Core's pitch. It is not a coincidence.",
	},
	"done_hive_tap": {
		"title": "Whitlock: the nests were singing",
		"text": "When the nests fell, three people in the lab stopped talking mid-sentence and started again an hour later with no memory of the gap. Something was on the air. I am calling it the Hallucination.",
	},
	"start_hold_the_relay": {
		"title": "Signals: a relay to keep",
		"text": "The relay on the hill is the only thing that still reaches the colonies. If it goes down they will not hear us and we will not hear them. Ninety seconds. Make them count.",
	},
	"done_hold_the_relay": {
		"title": "Signals: the relay held",
		"text": "Colonies are answering again. Two of them reported the same thing, an hour before the attack: a lullaby on an empty channel. Nobody was transmitting it.",
	},
	"start_lightning_raid": {
		"title": "Command: no time to think",
		"text": "Intelligence says a raiding party is massing at the ridge and will scatter by dawn. Hit it fast and hit it hard. A hundred seconds is all the dark will give you.",
	},
	"done_lightning_raid": {
		"title": "Command: raiders broken",
		"text": "They died faster than they should have, almost eager. The surviving scouts did not run. They stood and waited, facing the lighthouse, as if listening.",
	},
	"start_ghost_signal": {
		"title": "Signals: five voices",
		"text": "A dead channel has come alive. Five distinct voices, asking to be fetched. Some of the pods match no deployment on our books. Go carefully, and take nothing on trust.",
	},
	"done_ghost_signal": {
		"title": "Medic: the voices were real",
		"text": "All five are human and none of them knew each other. Every one of them says the voice told them where to wait. It spoke gently, they say. It knew their names. It was not a person.",
	},
	"start_burn_the_brood": {
		"title": "Whitlock: four nests in a ring",
		"text": "Four brood nests in a ring around the old quarry. I believe they are not nests at all but antennas. Burn every one and keep your helmet on. Please.",
	},
	"done_burn_the_brood": {
		"title": "Whitlock: the ring is broken",
		"text": "The signal drops when each nest falls. When the last one burned the entire lab felt it, like a held breath let go. The Hallucination was coming from them, and they were listening to something above them.",
	},
	"start_convoy_salvage": {
		"title": "Quartermaster: what is left of the convoy",
		"text": "A convoy was cut to pieces in the night. Seven crates still unaccounted for. The drivers are gone and nobody will say where. Bring the cargo back.",
	},
	"done_convoy_salvage": {
		"title": "Quartermaster: the drivers' notes",
		"text": "One crate held a driver's logbook. The last entry reads: 'It asked us to stop, so we stopped.' The aliens did not touch the cargo. They only wanted the road empty.",
	},
	"start_siege_of_the_relay": {
		"title": "Signals: three minutes",
		"text": "The swarm wants the relay and it wants it badly. Three minutes. If it falls, the Hallucination will have no rival on the air.",
	},
	"done_siege_of_the_relay": {
		"title": "Signals: the relay stands",
		"text": "The relay is scorched but standing. While you held it we picked up the source: one signal, one pitch, repeating. It is not coming from the swarm. It is coming from beneath us.",
	},
	"start_fever_dream": {
		"title": "Command: silence it",
		"text": "We have found the carrier. A relay, far out, repeating the signal into every mind within a day's march. Take it down. Whatever you hear on the way, it is not your name.",
	},
	"done_fever_dream": {
		"title": "Command: the signal is gone",
		"text": "It went quiet at nineteen minutes past. People across the compound woke up as if from a fever. The swarm stopped in mid-field and has not moved. Keeper, whatever speaks through the Core wanted you to hear it. Now you know it can speak.",
	},
	"mission_2": {
		"title": "Command: scouts regrouping",
		"text": "Two sorties down. The scouts are scattering, but not retreating. They are gathering somewhere. Keep your ammunition counted and your head down.",
	},
	"mission_4": {
		"title": "Lab: a sample worth keeping",
		"text": "Whitlock, in the laboratory. One of the soldiers came back with a living fragment on your boots. It was warm and it was humming at the same pitch as the Core. I would like more, and I would like to know why.",
	},
	"mission_5": {
		"title": "Colony relay: quiet nights",
		"text": "Colony relay net. Three colonies report their first quiet night since the landing. The children are asking for you by your rank. We told them you were busy. You are.",
	},
	"mission_8": {
		"title": "Command: the swarm has a shape",
		"text": "We plotted every attack since the landing. They are not random. They arrive in a spiral that tightens around the lighthouse. Whatever is leading them is closer than it was last year.",
	},
	"mission_12": {
		"title": "Archive: older than the cliff",
		"text": "Library and archive. We have dated the stone beneath the lamp room. It predates the cliff above it. Someone lifted a lighthouse onto the coast and built the coast around it afterward.",
	},
	"mission_15": {
		"title": "Command: they are afraid",
		"text": "Intercepted swarm traffic. The soldiers are calling for their larger kin. The larger kin are slow to answer. For the first time, the swarm is short of something. Press the advantage before it finds it.",
	},
	"mission_18": {
		"title": "Core room: the hum has changed",
		"text": "Reactor control. The Core is no longer humming at the same note. It is rising, slowly, like a held breath. Marsh says it is ripening. Marsh does not say that lightly.",
	},
	"mission_20": {
		"title": "Command: the last sortie",
		"text": "That is every mission we can brief you for. What is left is not on any map. Rest. Eat at the mess hall. Visit the school. When you are ready, rank will bring you to the last transmission.",
	},
	"first_fall": {
		"title": "Colony relay: we lost one",
		"text": "A colony has fallen. Nobody tells you this part of the job. The people there are not dead, they are scattered, and some of them are walking toward the lighthouse. Win missions and we will take their home back.",
	},
	"first_retake": {
		"title": "Colony relay: they are home",
		"text": "A colony is ours again. The traders are returning, the lamps are being lit, and a banner with your rank on it has been hung over the gate. It is not a good banner. They are very proud of it.",
	},
	"mothership_down": {
		"title": "Command: the Queen is dead",
		"text": "She is down in the dust and the hive has gone silent. The swarm has lost its mind. Whatever comes next, you made it possible.",
	},
	"mission_1": {
		"title": "Command: well done, Recruit",
		"text": "Command to lighthouse. First sortie logged. The scouts you met are the cheapest thing the swarm owns. They do not think. Others will.",
	},
	"mission_3": {
		"title": "Command: they are learning",
		"text": "Soldiers are in the field now. They hold range, they shoot, they pull back when hurt. Do not chase a retreating soldier into open ground.",
	},
	"mission_6": {
		"title": "Colony relay: thank you",
		"text": "This is the colony relay net. Every colony is watching your missions. Fewer colonies fall when you win. Remember that when the base is under attack and the reward looks good.",
	},
	"mission_10": {
		"title": "Command: the Core is singing",
		"text": "Engineers report the Core hums louder each month. That sound reaches further than we thought. The aliens can hear it from beyond the Moon.",
	},
	"rank_1": {
		"title": "Command: promoted to Cadet",
		"text": "You have earned your first stripe. Better weapons and another comrade slot are open to you.",
	},
	"rank_2": {
		"title": "Command: promoted to Operative",
		"text": "Operative. You no longer follow the plan, you write it. The interceptor jet is now yours to command.",
	},
	"rank_3": {
		"title": "Command: promoted to Sentinel",
		"text": "Sentinel. Be careful: the swarm raises its own officers when we raise ours. Expect cunning from the soldiers now. They flank, and they fall back to fight again.",
	},
	"rank_4": {
		"title": "Command: promoted to Warden",
		"text": "Warden. The plasma cannon is cleared for you. The colonies call your name when they pray for the lights.",
	},
	"rank_5": {
		"title": "Command: promoted to Commander",
		"text": "Commander. We found the first record of the Core in the cliff itself. Someone built the lighthouse to feed it, not to guard it. We do not yet know who.",
	},
	"rank_6": {
		"title": "Command: Keeper of the Light",
		"text": "Keeper. Every colony stands because of you. There is one transmission left that only a Keeper may answer. Open the final transmission when you are ready.",
	},
}

const FINAL_PAGES: Array[String] = [
	"FINAL TRANSMISSION\n\nKeeper, we have decoded the signal behind the swarm. It is not an invasion. It is a harvest, and it has been repeating for ten thousand years.",
	"The archive found them first: the Builders. They never fought the swarm. They did not need to. They planted the Core on this coast, wound a lighthouse around it, and left, trusting that someone would keep it safe until it was ripe.",
	"The Core is a seed, and a very patient one. It drinks a planet's slow light for ten thousand years, and when it is full, it blooms. What it blooms into, the records do not say. Only that the swarm returns on the hour it is ready.",
	"Every cycle has a Keeper. Every cycle the Keeper holds the light, rebuilds the walls, trains the next. Every cycle the swarm comes, and the Keeper survives it. And every cycle, in the end, the Core is picked.",
	"There are bones in the cliff beneath the lamp room. Ninety-one of them, each with a lantern. The earliest lantern is older than any language we still speak. The last is warm.",
	"You hold the switch.\n\nSever the Core and the swarm starves. The grid dies with it, and the colonies will have to learn the dark again.\n\nKeep the light and the Core stays. The grid stays. So does the harvest, and the next Keeper after you.",
]

## Added after the ending pages when the Hallucination arc was finished (Fever dream won).
const ARC_EPILOGUE := {
	"sever": "In the quiet afterwards you remember the voice from the pods, from the nests, from the relay. It never asked for anything cruel. It only asked to be let in. You wonder, sometimes, what it was going to say.",
	"keep": "The voice never came back. But some nights, when the lamp turns, the people of the lighthouse hum a tune together without knowing why. You have stopped asking whose it was.",
}

const ENDINGS := {
	"sever": [
		"You pull the lever.\n\nThe Core goes dark for the first time in ten thousand years. Across the planet the lights fail, the engines stop, the tides of light go still. For a moment nobody breathes.",
		"In the lighthouse, Marsh takes off her headset and sets it down very carefully. Whitlock closes his notebook. In the mess, someone laughs once, and then the whole room is laughing, and some of it is crying.",
		"In orbit, the swarm falters. Without the scent of the Core they have nothing to follow. Within a month the sky is empty, and the stars have settled back where they belong.",
		"The colonies light fires and learn the dark. It is slow. It is hard. Old skills come back first: how to forge, how to mend, how to read by a lamp that you filled yourself. It is theirs.",
		"The school stays open. The children are taught what the Core was, and why it was lost. Some of them will grow up to rebuild what the Builders planted. Some will not forgive you. Most will.",
		"ENDING: THE DARK DAWN\n\nThe lighthouse stands empty on its cliff, a monument and a warning. The Keeper walks down to the first town and asks for work. The last lantern in the cliff goes cold, and nobody lights another.",
	],
	"keep": [
		"You step back from the lever.\n\nThe Core steadies. The lights hold. The colonies cheer, and the sound reaches the lighthouse on the wind.",
		"You know what that means. The harvest is not ended, only delayed. You will train a Keeper after you, and they will train another, and the bones in the cliff will grow by one.",
		"The mess hall fills that night. Dot serves soup until the pot is empty. The jukebox plays its three songs and everybody sings the wrong words to all of them. For one night the harvest is just a rumour.",
		"Down in the laboratory, Whitlock starts a new notebook. He believes the swarm can be understood, and that understanding may one day turn the harvest into a conversation. He may be wrong. He is the only one still asking.",
		"The Agency grows. The colonies send engineers instead of prayers. A second lighthouse is planned, and a third. The Core steadies under the weight of so many hands.",
		"ENDING: THE ETERNAL WATCH\n\nThe lighthouse never goes dark. Neither does the fight. Somewhere in the sky, patient, the swarm begins to turn back toward home, and somewhere in the cliff, a new lantern waits to be lit.",
	],
}
