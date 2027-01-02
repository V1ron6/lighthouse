# Stage 121 - Environment decisions (tree of thought)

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

### D. Terrain relief (rejected for now)
Real hills need collision, road and colony height matching, and landing-strip changes. Too much risk to ship untested. The far mountains and hills are already there. Candidate for a later stage after testing.

## What was not done and why
- Nothing here has been run in Godot. Palm and reed densities, and the glow numbers, are first guesses.
- Wind sway on palms: vegetation_kit has a wind shader for the inland plants. Coast plants are static for now.
