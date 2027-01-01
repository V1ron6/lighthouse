extends RefCounted
## Stage 119: the alien hive as a society, saved with the game (GameManager.hive).
##  food       eaten-and-examined food the queen holds
##  pending    food that raiders just carried home and the examiners have not looked at yet
##  delivered  all food ever delivered; rejected  all food the examiners threw out
##  daughters  hives founded by young queens: {id, angle, dist, born (game day), destroyed}
## A daughter hive is being built on its birth day, growing for the next days and mature after
## MATURE_DAYS, when it can launch raids of its own.

const FOOD_PER_DAUGHTER := 5
const MAX_DAUGHTERS := 4
const BUILD_DAYS := 1
const MATURE_DAYS := 4


static func data() -> Dictionary:
	var h: Dictionary = GameManager.hive
	if h.is_empty():
		h["food"] = 0
		h["pending"] = 0
		h["delivered"] = 0
		h["rejected"] = 0
		h["next_id"] = 1
		h["daughters"] = []
	return h


static func geti(key: String) -> int:
	return int(data().get(key, 0))


static func bump(key: String, amount: int) -> void:
	data()[key] = geti(key) + amount


## Raiders that got home alive hand their loads to the examiners.
static func deliver(loads: int) -> void:
	if loads > 0:
		bump("pending", loads)


static func daughters() -> Array:
	return data()["daughters"]


static func state_of(d: Dictionary) -> String:
	if bool(d.get("destroyed", false)):
		return "destroyed"
	var age := GameManager.day_count - int(d.get("born", 0))
	if age < BUILD_DAYS:
		return "building"
	if age < MATURE_DAYS:
		return "growing"
	return "mature"


static func position_of(d: Dictionary) -> Vector3:
	var a := deg_to_rad(float(d.get("angle", 0.0)))
	var r := float(d.get("dist", 0.0))
	return Vector3(cos(a) * r, 0.0, sin(a) * r)


static func alive() -> Array:
	var result: Array = []
	for d in daughters():
		if not bool(d.get("destroyed", false)):
			result.append(d)
	return result


static func mature() -> Array:
	var result: Array = []
	for d in daughters():
		if state_of(d) == "mature":
			result.append(d)
	return result


## Compass word for a bearing in the map's own angles (270 is north).
static func compass(angle_deg: float) -> String:
	var heading := fposmod(angle_deg + 90.0, 360.0)
	var names := ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]
	return names[int(roundf(heading / 45.0)) % 8]
