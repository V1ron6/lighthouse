# Game design

*Lighthouse* is an Android-first, first-person shooter with base defence, trade and flight, in a low-poly futuristic style.

## Premise
The lighthouse is the headquarters of a secret agency and holds the **Core**, the power source that turns the planet's grid. Bio-mechanical aliens invade because the Core is their food. You are a recruit who rises through seven ranks, runs missions, trades with ten colonies and decides how the story ends.

## Loop
Home (the lighthouse interior) -> pick a mission or trade -> fight -> earn qubits and points -> upgrade -> repeat. While you are out, the base may be attacked.

## Base attack choice
During a mission the base can be attacked. You pick:
- **Defend:** abandon the mission (its reward is lost), fight at the lighthouse, earn points for repelling the attack.
- **Carry on:** turrets stop some attackers (4 per turret); the rest damage the base, then the core; you lose rank points.
Base damage stays until repaired for qubits. Core at 0 is game over.

## Ranks
Recruit, Cadet, Operative, Sentinel, Warden, Commander, Keeper of the Light. Thresholds are in `GameManager.RANK_THRESHOLDS`. Points can fall, which **demotes** you. Items and missions are rank-gated (`min_rank`).

## Economy
- Currency: the **qubit**. Start: 3,500.
- **Market:** buy and sell with a chosen colony. Raw goods (fuel, supplies) have changing prices; everything else has a fixed price. Fallen colonies pay 70% when you sell and charge 80% when you buy. Automated trade orders run once after every mission.
- **Loans** (Loans console):
  - Colonies lend to each other with interest (shown in a ledger).
  - Colonies ask the player for loans. Lend qubits and get principal plus 6-15% interest after 3-5 missions. If the borrower falls first, it defaults and the lender loses the money.
  - The player can borrow from a standing colony at 10% for 4 missions. Limit: 1,000 qubits per rank step, minus existing debt.
  - Unpaid debt pays what it can, rolls over at 10% for 2 missions and costs 20 points.
  - Loans tick after every mission (won or lost).
- **Starting loadout:** a fighter jet, one turret, 3,500 qubits, an energy rifle and a machete.

## Colonies
Ten NPC colonies (`data/colony_data.gd`). After missions one may **fall** (25% after a win, 35% after a loss, at most 5 at a time) and is **retaken** after 3 won missions.

## Aliens
Bio-mechanical, built in code (`scripts/character_kit.gd`), smarter with rank:
- **Scout:** small insect-like runner; instinct only.
- **Soldier:** hunched stalker with a ranged bolt; holds range, retreats when hurt.
- **Heavy:** slow four-legged armoured crawler with an exposed core; flanks and judges fights.
- **Flyer:** manta-like glider; strafing passes from the air.
- **Mothership:** the boss, a floating island with a hive tower and an exposed core; breakable rim chunks; three altitude phases.

## Weapons
Energy rifle, machete (melee), scatter blaster, pulse carbine, plasma cannon, arc launcher. Each has its own crosshair, heat and sound. Stats in `data/weapon_data.gd`.

## Aircraft
Fighter jet, interceptor, helicopter, gunship, launched from the hangar. Realistic-ish flight physics with manual throttle and brake. Assists (stall protection, auto-level, landing assist) are on by default and toggleable. Jets launch from a catapult, helicopters take off vertically. A bad landing costs hull and a qubit repair bill.

## Missions and environments
20 missions in four types (eliminate, survive, hunt, boss). Each has a biome (meadow, badlands, alien, frost) and a fixed time of day (`data/environment_data.gd`). **Night** is darker and shortens vision with dense fog. The home area has a slow day/night cycle.

## Story
A first-launch intro, radio transmissions that play once when triggered (rank-ups, mission counts, colony events), and two endings chosen at the **Final transmission**: *The Dark Dawn* (sever the Core) and *The Eternal Watch* (keep the light). Text in `data/story_data.gd`.

## Look and sound
Low-poly, faceted, minimal rounded HUD, Baloo 2 font, original icon set, per-weapon crosshair with hit and kill markers. Sound effects and music are synthesised in code; radio is spoken by the system text-to-speech voice with subtitles.
