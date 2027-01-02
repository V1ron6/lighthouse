# Stages 121 and 122 - Environment decisions (tree of thought)

Goal from the brief: the world looked lifeless next to a Roblox map; make it realistic, needed, and worth showing off, without breaking a 4 GB-class budget.

## Root question: what makes a world look dead?

```
Dead-looking world
|-- A. Nothing living where a place would have life ........ (CHOSEN, stage 121)
|-- B. Lighting too flat or too harsh ........................ (CHOSEN, stage 121)
|-- C. Time does not matter (sun and game clock disagree) .... (CHOSEN, stage 121)
|-- D. Terrain is flat ....................................... (REJECTED for now)
|-- E. Props are boxes ....................................... (already worked on in stages 111-116)
```

### A. Life where a place would have it
- A1 Scatter more trees everywhere. Rejected: the plains already have forests (vegetation_kit.gd). More of the same adds draw calls, not believability.
- A2 Give each place the life it would really have. Chosen. The new coast (stage 118) and the south bay (118b) were bare sand and foam. A real coast has palms on the dry edge, reeds in the shallows, driftwood and kelp on the tide line.
  - Palms: leaning, three-section trunks and seven fronds, none across the bay mouth, 90 m apart on average.
  - Reeds and cattails: both banks of the bay, in the shallows.
  - Driftwood and kelp: along the whole beach.
  - Cost check: 24 sectors, each one PropBatch (about eight meshes), switched off beyond 5.5 km. A few dozen draw calls in total.
- A3 Animated fauna along the coast. Postponed: gulls and the harbour already exist; new animals need AI and sound.

### B. Lighting
- B1 Add more lights. Rejected: the compound already felt over-lit, and point lights are the costly part on weak GPUs.
- B2 Lower glow and bloom. Chosen: bloom threshold 1.0 to 1.6, intensity 0.9 to 0.45, strength 1.0 to 0.7, bloom 0.04 to 0.015. All emissive surfaces are 60% of their old energy. Light pools 30% fainter. Day sun 1.1 to 1.0, ambient 0.8 to 0.65.

### C. Time
- C1 Keep the separate day/night loop in the scene. Rejected: it drifted from the game clock (sleeping, the room panel and colony visits change GameManager.day_time).
- C2 One clock. Chosen: WorldEnv.follow_game_clock reads GameManager.day_time. Sun angle, sky colours, fog, ambient, stars, lamps and windows all follow it. The HUD shows the same clock (HH:MM, part of day, date).

### D. Terrain relief (stage 122)
- D1 Displace the whole ground into a heightfield. Rejected: roads, colonies, the runway, lakes and rivers all assume flat ground at y 0; changing that everywhere is the risky part.
- D2 Sculpt hills only where nothing else is. Chosen: 70 smooth bells (`relief_kit.gd`), 350 to 1300 m wide, up to 42 m high, slopes 2 to 5 degrees. The height is the sum of the bells (`ReliefKit.height_at`), so the mesh and every query agree.
  - Placement: outside 2.3 km of the lighthouse, away from colonies, mission sites and the hive, clear of every road and of the straight lines from the lighthouse to the colonies, away from the sea and the south bay.
  - Everything else keeps clear of the swells instead of snapping to them: lakes, rivers, cone hills, crystals (`LandscapeKit._clear`), satellite nests, daughter hives and expedition sites (`ReliefKit.blocked`).
  - Solid collision, flat-shaded, coloured green low down, ochre on crests, grey where steep.
- D3 Snap props to the ground. Rejected as the main method: dozens of systems place props at y 0. Avoidance is one rule.

### E. Wind on the coast (stage 122)
The palms and reeds use the same global wind as the inland plants (`wind_strength`, raised by storms), leaning by height above the sand, each with its own phase.

## What was not done and why
- Nothing here has been run in Godot. Palm and reed densities, and the glow numbers, are first guesses.
- Relief is gentle on purpose (no cliffs, no hills on roads). Steeper hills still come only from the cone hills and mountains.
