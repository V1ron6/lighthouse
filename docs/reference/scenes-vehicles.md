# Aircraft

Folder: `scenes/vehicles`

Back to [index](README.md).


---

## `scenes/vehicles/aircraft.gd`

**What it is:** Base for everything the player can fly. Subclasses: fighter_jet.gd (plane physics) and helicopter.gd (rotor physics). Shared here: boarding and parking, the launch and landing flow, damage, weapons, the chase camera and the readout.  Controls (touch has matching buttons): W throttle up (hold; it falls back by itself when you let go), S brake, A/D turn left/right, Up arrow nose down (helicopter: tilt forward), Down arrow nose up, F cut throttle / descend (helicopter), Space fire. T flight assist, L landing assist, G launch assist (catapult / vertical take-off).  Landing: with landing assist on, the autopilot brings you onto the pad when you are close. With it off you touch down yourself. A rough landing costs hull, a crash costs a lot, and landing damage is paid for in qubits when you leave the aircraft (combat damage is free).

**Script:** extends `Node3D`.

**Signals:** `shot_down`, `landed(info: Dictionary)`

**Public functions:** `setup()`, `toggle()`, `park()`, `take_off()`, `can_board()`, `can_exit()`, `runway_info()`, `can_autoland()`, `start_autoland()`, `take_damage()`, `start_patrol()`, `stop_patrol()`, `altitude()`, `speed_kmh()`, `status_text()`

**Constants:** `GROUND_Y`, `OBSTACLE_LAYER`, `REPAIR_TIME`, `REPAIR_COST_PER_HULL`, `ARENA_RADIUS`, `MAX_ALTITUDE`, `ASSIST_DOT`, `BOLT_COLOR`, `AUTOLAND_TIME`, `EXIT_DISTANCE`, `LAND_ZONE`, `LAND_ZONE_ALT`, `PAD_RADIUS`, `WEAPON_RANGE`, `MODEL_SCALE`, `ITEM_SCALE`, `SPECS`

**Notes:** New aircraft types: add an entry to SPECS here and to VEHICLE_ORDER in base_defence.gd, plus an item in data/item_data.gd and a model in scripts/aircraft_kit.gd.

**Used by:**

- `autoload/game_manager.gd` (path reference (preload/load/scene change))
- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/ui/audio_panel.gd` (path reference (preload/load/scene change))
- `scenes/ui/vehicle_hud.gd` (path reference (preload/load/scene change))
- `scenes/vehicles/fighter_jet.gd` (path reference (preload/load/scene change))
- `scenes/vehicles/ground_vehicle.gd` (path reference (preload/load/scene change))
- `scenes/vehicles/helicopter.gd` (path reference (preload/load/scene change))


---

## `scenes/vehicles/convoy_truck.gd`

**What it is:** A scenery trade truck (tanker, transport or hauler) merged into one mesh per material, with a fixed-size name label. Moved by base_defence.gd from scripts/trade_sim.gd.

**Script:** extends `Node3D`.

**Public functions:** `setup()`

**Notes:** Models face -Z. Add a design by writing a _build_* function and a case in setup().

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/colonies/colony_town.gd` (path reference (preload/load/scene change))


---

## `scenes/vehicles/fighter_jet.gd`

**What it is:** Fixed-wing aircraft with a simple but honest flight model. thrust     throttle times the engine's maximum, along the nose lift       grows with the square of airspeed and with angle of attack, and collapses past the stall angle: slow and nose high means you fall drag       grows with the square of speed; the airbrake adds more gravity    always Controls bite harder the faster you go. Launched by catapult (launch assist) at 40 m/s.  Flight assist (on by default): wings level and flight path level when you let go, stall protection (limits nose-up and adds power when slow), and a pull-up near the ground. Turn it off (T) for raw control.

**Script:** extends `res://scenes/vehicles/aircraft.gd`.

**Public functions:** `can_autoland()`, `start_autoland()`

**Constants:** `CATAPULT_ACCEL`, `CATAPULT_TIME`, `DRAG_K`, `BRAKE_DRAG`, `INDUCED_K`, `LIFT_K`, `AOA_GAIN`, `CL_MAX`, `STALL_AOA`, `PITCH_RATE`, `ROLL_RATE`, `CONTROL_SPEED`, `THROTTLE_RATE`, `THROTTLE_DECAY`, `APPROACH_SPEED`, `FINAL_SPEED`, `GLIDE`, `TOUCHDOWN_PAST`, `TURN_RATE`, `FLARE_HEIGHT`, `CAPTURE_RANGE`, `FAF_DIST`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/vehicles/ground_vehicle.gd`

**What it is:** Drivable land vehicles (buggy, armoured car, battle tank) built from boxes and cylinders. Extends aircraft.gd for boarding, hull, weapons and camera; replaces flight with driving.

**Script:** extends `res://scenes/vehicles/aircraft.gd`.

**Public functions:** `start_guard_route()`, `can_exit()`, `can_autoland()`, `status_text()`

**Constants:** `ACCEL_FACTOR`, `BRAKE_RATE`, `COAST_DRAG`, `REVERSE_FACTOR`, `OBSTACLES`, `HANGAR_RECT`, `BOOST_SPEED`, `RAM_MIN_SPEED`, `SPLASH_RADIUS`

**Notes:** Speeds, turn rates and hull values are the SPECS entries in aircraft.gd (speed, turn). Obstacles are the OBSTACLES list and HANGAR_RECT.

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/vehicles/helicopter.gd`

**What it is:** Rotor aircraft. Thrust points along the rotor axis, so tilting forward flies forward and the rotor must also hold the aircraft up against gravity. Up/Down arrows  tilt forward / back     A/D  turn (the helicopter banks into the turn) W  climb (let go and it hovers)         F  descend        S  descend too   B  brake (bleeds off speed fast) Flight assist (on by default): the collective becomes a climb-rate command (let go and it hovers), and the aircraft levels itself when you let go. Off: the collective is raw power (hover is about half), and tilt stays where you put it. Vertical take-off with launch assist: spin up, then rise straight up to 9 m.

**Script:** extends `res://scenes/vehicles/aircraft.gd`.

**Public functions:** `can_autoland()`, `start_autoland()`

**Constants:** `SPIN_UP_TIME`, `RISE_TIME`, `RISE_HEIGHT`, `MAX_TILT`, `YAW_RATE`, `CLIMB_RATE`, `DESCENT_RATE`, `HORIZONTAL_DRAG`, `VERTICAL_DRAG`, `THROTTLE_RATE`, `LAND_RANGE`, `TRANSIT_SPEED`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/vehicles/road_bus.gd`

**What it is:** Stage 83: a bus that drives in a straight line between points (pure scenery, no boarding). "troop" is the olive armoured military bus; "coach" is the white-and-amber civilian coach. Forward is -Z, the origin is on the ground in the middle. Call goto(target) and wait for `arrived`. Wheels spin, and the bus hides itself when it is far from the camera.

**Script:** extends `Node3D`.

**Signals:** `arrived`

**Public functions:** `setup()`, `door_position()`, `goto()`, `set_passengers()`, `set_display()`

**Constants:** `LENGTH`, `WIDTH`, `HIDE_DISTANCE`, `SEAT_ROWS`

**Used by:**

- `scenes/base/coach_service.gd` (path reference (preload/load/scene change))
- `scenes/base/dispatch_service.gd` (path reference (preload/load/scene change))

