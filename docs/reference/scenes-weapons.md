# Weapons

Folder: `scenes/weapons`

Back to [index](README.md).


---

## `scenes/weapons/energy_rifle.gd`

**What it is:** Starter energy rifle. Child of the player's camera. Hitscan, hold to fire. Each shot builds heat. At 100 the rifle overheats and locks until it has cooled to 40. No reloading, so it suits touch controls.

**Script:** extends `Node3D`.

**Signals:** `fired`, `heat_changed(heat: float, overheated: bool)`

**Public functions:** `configure()`

**Constants:** `COOL_RATE`, `COOL_DELAY`, `OVERHEAT_AT`, `RECOVER_AT`

**Used by:**

- `scenes/player/player.gd` (path reference (preload/load/scene change))


---

## `scenes/weapons/machete.gd`

**What it is:** Machete: melee. Hold to swing. Hits every enemy in a short forward cone. Same interface as the energy rifle so the player can swap freely.

**Script:** extends `Node3D`.

**Signals:** `fired`, `heat_changed(heat: float, overheated: bool)`

**Public functions:** `configure()`

**Constants:** `CONE_DOT`

**Used by:**

- `scenes/player/player.gd` (path reference (preload/load/scene change))


---

## `scenes/weapons/weapon_models.gd`

**What it is:** Builds the first-person 3D model of every ranged weapon and the two blades from boxes and low-sided cylinders.

**Script:** extends `RefCounted`.

**Public functions:** `build()`, `build_melee()`

**Constants:** `BASE`

**Notes:** Models are guesses made without running Godot; adjust BASE or per-weapon offsets if one sits wrong on screen.

**Used by:**

- `scenes/weapons/energy_rifle.gd` (path reference (preload/load/scene change))
- `scenes/weapons/machete.gd` (path reference (preload/load/scene change))

