extends Node
## Global signal hub (autoload: EventBus).
## Scenes emit and listen here so they never depend on each other directly.

# --- Economy ---
signal qubits_changed(new_amount: int)
signal item_purchased(item_id: String, price: int)
signal item_sold(item_id: String, price: int)

# --- Rank ---
signal points_changed(new_points: int)
signal rank_changed(new_index: int, old_index: int)

# --- Base ---
signal base_health_changed(current: int, maximum: int)
signal core_integrity_changed(current: int, maximum: int)
signal core_destroyed
signal base_attacked(strength: int)
## The hive throbs. strength 0 = idle heartbeat, 1 = a raid is about to launch.
signal hive_pulse(strength: int)
## A raid left the hive. target is a display name; at_colony false means the lighthouse.
signal raid_launched(target: String, count: int, seconds: int, at_colony: bool)
## The swarm reached its target.
signal raid_arrived(target: String, at_colony: bool)
## choice is "defend" or "continue"
signal base_attack_resolved(choice: String)

# --- Combat ---
signal enemy_killed(enemy_type: String)
## The player (on foot or flying) damaged an enemy. Drives the hit marker.
signal hit_landed
signal wave_started(wave: int)
signal wave_cleared(wave: int)

# --- Missions ---
signal mission_started(mission_id: String)
signal mission_completed(mission_id: String, success: bool)
signal mission_abandoned(mission_id: String)

# --- Colonies ---
signal colony_fell(colony_id: String)
signal colony_retaken(colony_id: String)
## A stranded survivor was reached (world events). Later stages let them move in.
signal survivor_rescued(survivor_name: String)

# --- Story ---
signal radio_message(message_id: String)
## Same moment as radio_message, with the full text for the voice and subtitles.
signal radio_spoken(title: String, text: String)
