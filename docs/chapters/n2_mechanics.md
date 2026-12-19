# Chapter 2 "The Farm": mechanics (WP-F)

> Retired 2026-12-19: the game plays `ch2_farmstead.md` instead. The code and the level stay in the repository.

RU summary: глава 2 построена как серый блок целиком в коде (`levels/n2_farm`, классы `N2*` в `game/story/n2`).
Игроки выходят из кукурузы на ферму, фермер просыпается, команда вместе чинит УАЗ (4 детали), заводит, корова
убивает фермера, погоня (поле, затем асфальт), на указателе деревни кончается бензин. Всё хост-авторитетно.
Глава работает на настоящих системах WP-C/D: `Vehicle.create(CAR, true)` (зажигание удержанием E на месте водителя, топливо, капот, поиск в салоне), `RepairPoint`, `FuelCan`, `VehicleBreakable`, `ShotgunState`, `CarPursuit.begin(keep_position)`, `Zorka.scripted_charge`. Собственные заглушки удалены.

## Beats (N2Story.Phase)
ARRIVE (0.3 s line) -> EXPLORE (4 s) -> REVEAL (player enters the house box or 150 s: creak, chain at 3 s, farmer at the shaft at 4 s) ->
FIND_CAR (any player within 6 m of the UAZ) -> REPAIR (first part) -> START (all four parts) -> ESCAPE (second crank) -> CHASE (all living aboard, after the kill)
-> ROAD (asphalt, or the cow gave up) -> STALL (sign box or dry tank) -> DONE (`complete_chapter(2)`, flags car_health, has_shotgun, shells).

## Repair (N2Repair, M11)
| Step | Hold s | Needs | Refused when |
|---|---|---|---|
| JACK_UP | 3 | jack in slots | done |
| PULL_BLOCK | tap | - | jack not up |
| WHEEL_ON | 3 | wheel in hands (consumed) | block in |
| NUTS | 6 (3 with two holders) | lug wrench | wheel off |
| JACK_DOWN | 3 | jack | nuts not done |
| BATTERY | 5 | battery in hands (consumed), hood open | hood shut |
| ROTOR | 2 | rotor (consumed), hood open | hood shut |
| PETROL | 3 | small can (consumed), adds 0.55 L | - |
Items are consumed only on success. Hood: the vehicle's own tap pad. Petrol is the vehicle's own pour (can with 0.55 L, hold 1.5 s at the filler cap); the petrol part is done when the tank gets petrol. Ignition: hold E in the driver's seat; the first crank after the last part coughs, the second runs (`Vehicle.note_repaired`). Rotor: `DateLock` code of the desk closet. The shotgun (2 shells loaded) and 4 shells are stashed in the cabin: rear window pad outside, hold 2 s.
Hint ladder per missing part: 180 s spoken, 360 s notebook, 600 s sound at the spot. After each part the farmer is sent to the shed 15 s later.

## Escape (N2Escape)
Engine runs -> farmer (AI parked) walks the nav path to K (-22,0,-38) at 3.6 m/s. Cow appears at the north fence (-20,0,-61) when
the farmer is within 12 m of K, or the car left the shed, or 20 s. `Zorka.scripted_charge` (wind-up 0.8 s with a bellow, charge 8.5 m/s), planks break, she gores him at K,
stands 2 s. A player on foot within 10 m of her afterwards is charged. Players keep control (scene `n2_farmer_kill` is sound only).
## Chase (N2Chase)
`CarPursuit.begin(keep_position = true)` (she keeps her real place) with chapter-5 numbers; cow cap 15 m/s on asphalt vs car 19.4; give up at a 60 m gap on the road; she walks away. Four rams
wreck the car and kill occupants (reload cp2_3). Fuel floor 0.05 L during the chase (the pursuit sets it; after she gave up `N2Chase` keeps it). Gate: `VehicleBreakable`, broken by the vehicle itself at 5 m/s or more.
Obstacles (`N2Obstacle`): bale, tractor, ditch (cap 9 m/s). Stall: sign box 20x20 m at x=1700, the floor is dropped and the tank emptied: the vehicle sputters 2 s and stalls, then `n2_to_n3` fade and completion.
## Checkpoints
cp2_0 start; cp2_1 after the car is found; cp2_2 after two parts; cp2_3 after the engine starts (restored as "repaired, engine off"); cp2_4 on the asphalt at x=600.
## Decisions and deviations
- Cellar not built (pit filled); pantry remains are a prop in the kitchen; the farmer comes out of a chained shaft door.
- The kill is an in-world event, not a camera cutscene (SPEC); sounds through `CutsceneLibrary` scenes with `takes_camera=false`.
## What could break
Real multi-peer play is untested; real two-peer play, the shotgun on the chase and the ignition hold were not run by hand; sounds are unheard; the farmer nav bake on the graybox was only exercised headless.
