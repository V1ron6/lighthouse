# scenes/pickups

Folder: `scenes/pickups`

Back to [index](README.md).


---

## `scenes/pickups/health_pickup.gd`

**What it is:** A health pack dropped by a dead alien. It falls and bounces like a real object, spins, glows, and heals whoever walks over it. It fades out after 40 seconds.

**Script:** extends `RigidBody3D`.

**Used by:**

- `scenes/base/mission_runner.gd` (path reference (preload/load/scene change))
- `scripts/phys_kit.gd` (path reference (preload/load/scene change))

