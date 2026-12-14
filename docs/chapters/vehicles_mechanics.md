# WP-C: vehicles, fuel, repair points, shotgun (as built)

> **Кратко (RU).** Реализованы: запуск двигателя (держать E 1,5 с, кашель после ремонта), расход топлива по поверхности, глохнет через 2 с «чихания»; фары, смена мест, взгляд назад, бардачок, поиск под сиденьем, багажник (6 вещей), капот, заливка и слив, `RepairPoint` (удержание, ускорение вдвоём, порядок шагов), дробовик (9 дробин, правило 3 попаданий, перезарядка, отдача, шум 60 м), погоня (`keep_position`, выстрел, потолок 15 м/с на асфальте, сдача при разрыве 60 м), ворота `VehicleBreakable`, потолки скорости велосипеда. Решает хост, клиент только просит. Звуки синтезированы кодом, их никто не слышал.

Numbers are from `NEW_MECHANICS.md` M9-M13; deviations are listed at the end.

## Design note (decisions before code)

* **Old cars stay as they were.** `Vehicle.create(kind, needs_ignition := false)`. Only `needs_ignition = true` (`ignition_required`) switches on the engine states, fuel burn and the stall. Chapter 2/3 builders create the UAZ with `Vehicle.create(Vehicle.Kind.CAR, true)`; the retired levels (ch1_steppe, ch2_police, ch5) keep driving without an ignition.
* **Seated actions by holding E.** Tap (< 0.3 s) = get off (as before). Hold: driver with the engine off = crank 1.5 s; seat 1 = glovebox 0.6 s; seats 2-3 = search under the seat 2.0 s; the driver below 2 m/s may open the glovebox. The owner sends `_request_seat_hold(on)`, the **host measures** the time (`_tick_seat_holds`). Ring on `VehicleDash`.
* **Outside parts** are small boxes on collision layer 3 (the E-ray layer) sticking out of the body box (`VehicleParts`): hood, trunk, filler cap (hold), glovebox window, rear window (hold 2 s). The car (mask 1) never collides with them.
* **Per-item state without editing `WorldItem`:** `FuelCan` (litres) and `ShotgunState` (loaded shells, the shot, the reload) are child nodes of the `WorldItem`, in group `stateful`, made on every peer by the level (`FuelCan.attach`, `ShotgunState.place/attach`).
* **RPC authority.** A `Vehicle`'s authority follows the driver, and its children inherit it, so every host-to-all call on the vehicle's children is `any_peer` + "sender is 0 or 1" (the `_restore` pattern).

## Per mechanic

| Mechanic | Rule as built | Files |
|---|---|---|
| Engine (M10) | OFF, CRANKING (1.2 s, noise 20 m), RUNNING, STALLED. `can_start()` + fuel needed; `note_repaired()` makes the first crank cough (`Ch5Rules.START_ATTEMPTS_TO_RUN`), later starts take one crank. Throttle ignored unless RUNNING. Noise 20 m only while RUNNING (even with nobody inside). Restore: engine OFF. | `vehicle.gd`, `vehicle_rules.gd` |
| Fuel (M13) | burn per metre: road 0.18 L/km, off-road 0.25 L/km, idle (< 1 m/s) 0.8 L/h; empty: sputter 2 s (speed fades), then STALLED; `floor_litres` keeps the chase floor (0.05 L); litres replicated every 1 s and on change > 0.05 L | `fuel_tank.gd` |
| Cans (M13.4) | `FuelCan` litres per item (10 / 0.55 / 6); pour = hold `max(L/2, 1.5)` s at the filler, all or nothing, the rest stays in the can; a poured-out can stays the same item at 0 L | `fuel_can.gd`, `vehicle.gd` |
| Siphon (M13.5) | hose + empty (light `canister_empty` or a drained can in the hands), hold 10 s, slurp noise 6 m / 2 s, once; the empty is consumed, `SiphonedCanister` (6 L) appears | `siphon_point.gd` |
| Headlights | L (driver) or `set_headlights`; two spots 35 m / 40 deg, a `LitArea` box lights the occupants for monster eyes | `vehicle.gd` |
| Seats / look back | crouch = next free seat (driver only below 5 km/h); driver holds `look_back`: view yaw + 180 deg, steering works; solo driver aiming steers at 0.5 | `vehicle.gd` |
| Glovebox / cabin / trunk / hood | `stash_in_glovebox/cabin(item)` (dormant until opened, once), `VehicleStorage` 6 items (heavy ok, litres kept), hood toggle; all saved | `vehicle.gd`, `vehicle_storage.gd` |
| Repair point (M11) | hold with `needs_in_hands/slots`, `may_start` order hook (holder let go at once with a message), assisted = half time with 2 holders, noise while holding, `completed(player)` host only | `repair_point.gd` |
| Shotgun (M12) | LMB fires (0.35 s between barrels), R reloads 1.2 s per shell (interrupted by firing, a vehicle, another item), 9 pellets in 3.5 deg, 25 m, hit = 3 pellets on one monster, cow: `on_shot` + 8 s immunity, farmer: stagger 1.5 s via `on_stunned`, car chase: `CarPursuit.shot_hit`, noise 60 m, recoil 5 deg / 0.3 s, spread x1.5 moving, x1.3 vehicle, x2 solo driver; shot leaves the window 1.2 m out and aims at the crosshair point | `shotgun_*.gd` |
| Pursuit (M10.9-10) | `begin(..., keep_position)` seeds the trail from the monster, `shot_hit` 15 m back / 4 s immune, road: top 15 m/s and gives up at gap 60 m (`gave_up`), fuel floor while running | `car_pursuit.gd`, `ch5_chase_model.gd`, `ch5_rules.gd` |
| Gates (M10.9) | `VehicleBreakable`: breaks at >= 5 m/s (host decides, client reports), -10 health, vehicle keeps 70 % of speed, leaves fall 0.6 s, bang 30 m | `vehicle_breakable.gd`, `vehicle.gd` |
| Bike (M9) | caps ruts 9, corn 3.5, grass 8, dirt 12 m/s (fade, not snap), corn steering x0.6, corn rustle 10 m / 0.5 s above 2 m/s | `vehicle_rules.gd`, `vehicle.gd` |
| Dash (M13.2) | needle, reserve lamp < 5 L, litres, engine word, hold ring | `ui/vehicle/vehicle_dash.gd` |

## How chapter builders use it

```gdscript
var uaz: Vehicle = Vehicle.create(Vehicle.Kind.CAR, true)      # ignition + fuel
uaz.can_start = func() -> bool: return wheel_on and battery_in and rotor_in
uaz.stash_in_glovebox(shell_item)   # dormant WorldItems, created on every peer
uaz.stash_in_cabin(gun_item)
# when the last repair completes (host):  uaz.note_repaired()
var gun: WorldItem = ShotgunState.place(level, "Shotgun", at, 2)
FuelCan.attach(canister_item, 10.0)
SiphonPoint.build(level, "Siphon", filler_at, canister_at)
var pursuit: CarPursuit = CarPursuit.new(); level.add_child(pursuit); pursuit.begin(uaz, cow, true)
```
`RepairPoint` is a `StaticBody3D`: set `prompt_key`, `seconds`, `needs_*`, `may_start`, connect `completed`.

## Sounds (synthesised by numpy, no downloads, no third-party material)

`assets/audio/sfx/vehicles/`: crank, cough, glug, ratchet, shot, dry_click, reload, jack, slurp, rummage (22.05 kHz mono WAV). Generator: `scratchpad/synth_veh.py` is not shipped; sounds are procedural noise and sine sweeps, so no credits are owed. **Nobody has heard them.** `ratchet`, `jack` and `slurp` exist but nothing plays them yet (they are for the chapter-2 repair steps and the siphon: set `RepairPoint.step_sound`). A missing file falls back to a library sound.

## Deviations and decisions

1. Bike on grass is capped at 8 m/s (M9): the old assertion of `test_vehicle_rules` (14) was changed to 8.
2. A poured-out canister stays the same `WorldItem` with 0 L (the shared `WorldItem` cannot swap its data). The siphon accepts it as "empty".
3. A client-reported "moving" hint widens the shotgun spread; the host cannot see a remote player's velocity.
4. One pourer at a time is not enforced (two players pouring different cans both complete).
5. `RepairPoint` reads `Interactable._holders` (no public accessor) to see holders and to halve the time.

## What could break

* Items stashed in a trunk/glovebox are dormant: a checkpoint restore of a stashed item (`WorldItem.set_state` on a dormant item) is stored and applied when it comes out; the order with `VehicleStorage.set_state` was not stress-tested.
* `SiphonedCanister` is created at runtime; a peer joining later does not get it unless the host re-sends (not built).
* Nothing here was run with a second real peer.
