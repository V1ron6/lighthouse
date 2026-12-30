extends RefCounted
## Service ribbons (Stage 94). Each is earned when a counted stat reaches `need`, and pays qubits.
## Stats are counted by GameManager.bump_stat: kills, kills_<type>, missions, retaken, rescues,
## recovered (soldiers healed in the ward).

const RIBBONS: Array[Dictionary] = [
	{"id": "dutiful", "name": "Dutiful", "stat": "duty_days", "need": 3, "reward": 300, "blurb": "Finished a full day of duties three times."},
	{"id": "steady_hand", "name": "Steady Hand", "stat": "duties", "need": 25, "reward": 400, "blurb": "25 daily duties done."},
	{"id": "long_reach", "name": "Long Reach", "stat": "missiles", "need": 5, "reward": 500, "blurb": "Launched five missiles from the silo."},
	{"id": "first_blood", "name": "First Blood", "stat": "kills", "need": 1, "reward": 50, "blurb": "Your first alien."},
	{"id": "hunter", "name": "Alien Hunter", "stat": "kills", "need": 25, "reward": 150, "blurb": "25 aliens down."},
	{"id": "exterminator", "name": "Exterminator", "stat": "kills", "need": 100, "reward": 400, "blurb": "100 aliens down."},
	{"id": "slayer", "name": "Slayer of the Swarm", "stat": "kills", "need": 500, "reward": 1500, "blurb": "500 aliens down."},
	{"id": "heavy_hitter", "name": "Heavy Hitter", "stat": "kills_heavy", "need": 10, "reward": 500, "blurb": "10 heavies brought down."},
	{"id": "sky_sweeper", "name": "Sky Sweeper", "stat": "kills_flyer", "need": 25, "reward": 350, "blurb": "25 flyers shot out of the sky."},
	{"id": "island_breaker", "name": "Island Breaker", "stat": "kills_mothership", "need": 1, "reward": 2000, "blurb": "You brought down a Mothership."},
	{"id": "operator", "name": "Field Operator", "stat": "missions", "need": 5, "reward": 250, "blurb": "5 missions won."},
	{"id": "specialist", "name": "Mission Specialist", "stat": "missions", "need": 15, "reward": 600, "blurb": "15 missions won."},
	{"id": "liberator", "name": "Liberator", "stat": "retaken", "need": 1, "reward": 400, "blurb": "You helped retake a colony."},
	{"id": "liberator_2", "name": "Liberator of the Realm", "stat": "retaken", "need": 3, "reward": 1000, "blurb": "Three colonies retaken."},
	{"id": "rescuer", "name": "Rescuer", "stat": "rescues", "need": 3, "reward": 300, "blurb": "3 survivors brought home."},
	{"id": "lifeline", "name": "Lifeline", "stat": "rescues", "need": 10, "reward": 1000, "blurb": "10 survivors brought home."},
	{"id": "medic", "name": "Ward Guardian", "stat": "recovered", "need": 5, "reward": 300, "blurb": "5 wounded soldiers healed in the lighthouse ward."},
]


static func count() -> int:
	return RIBBONS.size()
