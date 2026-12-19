extends RefCounted
## Where each mission is played in the grounds. Every mission has a fixed site out in the world,
## 600 m to 2.5 km from the lighthouse, always clear of the colonies. The last mission (the
## Mothership) is fought at the alien hive.

const MissionData := preload("res://data/mission_data.gd")
const FarColonies := preload("res://scenes/base/far_colonies.gd")
const AlienNest := preload("res://scenes/base/alien_nest.gd")
const ColonyData := preload("res://data/colony_data.gd")

const GOLDEN_ANGLE := 2.39996
const MIN_FROM_COLONY := 500.0


static func position_of(mission_id: String) -> Vector3:
	if mission_id == AlienNest.FINAL_MISSION:
		return AlienNest.POS + Vector3(0.0, 0.0, 420.0 * AlienNest.HIVE_SCALE)
	var index := 0
	for i in MissionData.MISSIONS.size():
		if str(MissionData.MISSIONS[i]["id"]) == mission_id:
			index = i
	var distance := 600.0 + 95.0 * float(index)
	var angle := float(index) * GOLDEN_ANGLE + 0.7
	for attempt in 30:
		var p := Vector3(cos(angle), 0.0, sin(angle)) * distance
		if _clear_of_colonies(p):
			return p
		angle += 0.35
	return Vector3(cos(angle), 0.0, sin(angle)) * distance


static func all_positions() -> Array[Vector3]:
	var list: Array[Vector3] = []
	for mission in MissionData.MISSIONS:
		list.append(position_of(str(mission["id"])))
	return list


static func _clear_of_colonies(p: Vector3) -> bool:
	for i in ColonyData.ids().size():
		var c := FarColonies.position_of(i)
		if Vector2(p.x - c.x, p.z - c.z).length() < MIN_FROM_COLONY:
			return false
	return true
