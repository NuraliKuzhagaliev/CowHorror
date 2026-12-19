# Chapter 2 "The Farm" on the artist's map

Source of the story: `docs/story/SCRIPT_2026-12-16.md`. Source of the map: `docs/ASSETS_farm.md` (v8.1, location 4).
Replaces the built chapter `n2` (`docs/chapters/n2_mechanics.md`, level 9), which is kept in the repository but is no
longer reached from the game. `Chapters.TABLE` id 2 plays `Main.LEVELS` index **14** (`levels/farmstead/farmstead.tscn`).

Mark **[D]** = a decision where the script or the map is silent, or where the two disagree.

## Code

| File | What |
|---|---|
| `levels/farmstead/farmstead.gd` | builds the level on every peer: map, night, slabs under the ground, items, gate, hiding places |
| `game/farmstead/farmstead_kit.gd` | places the artist's models, hangs the doors, takes pieces out of the map |
| `game/farmstead/farmstead_rules.gd` | pure numbers and rules (tests read these) |
| `game/farmstead/farm_pickup.gd` | the truck: tarp, seven steps, four parts, shotgun under the seat |
| `game/farmstead/farmstead_farmer.gd` | the farmer: lantern, whistle, steps and doors of this house, grab instead of kill |
| `game/farmstead/farm_hunters.gd` | his navigation mesh, his points, Zorka in the corn |
| `game/farmstead/farm_cages.gd` | the three cages of the barn |
| `game/farmstead/sack_walk.gd` | the man with the sack (first meeting) |
| `game/farmstead/carcass_heads.gd` | the heads of the dead cows that turn |
| `game/story/farmstead/farmstead_story.gd` | the story on the host |

## Beats (host)

| Phase | Starts | What happens |
|---|---|---|
| ARRIVE | level ready | out of the corn at the hole in the fence; a bell behind the team after 2 s |
| MEETING | somebody inside the yard (z < -1.5) | a lantern crosses the yard: the farmer carries a sack to the barn and whistles (about 43 s). After 9 s: "That whistle was on the recording". Coming nearer than 6 m ends it at once and he hunts |
| SEARCH | he has put the sack down | he walks his round. The truck under the tarp, then the parts in any order |
| START | four parts in | the engine coughs twice and runs at the third try; every try is heard everywhere and brings him |
| ESCAPE | engine runs | through the chained gate; the farmer comes for the truck every 5 s; past x = 146 with everybody alive aboard the chapter ends. A wrecked truck or an empty tank: back to the checkpoint |
| DONE | 3 s later | he stands in the broken gate with the lantern, a bell beside him; black; chapter 3 |

## The truck

It stands by the garage, nose to the gate **[D: the map has it inside the garage, the script wants it found in the
yard]**.

| Part | Where | Steps (hold E) |
|---|---|---|
| wheel | hay barn (wheel), slaughterhouse (jack) **[D: the script has the jack in the garage]** | jack up 4 s, off 7 s, on 7 s, jack down 3 s; two players halve the two long ones |
| battery | cellar of the house, heavy | 4 s |
| belt | workbench in the cowshed | 4 s |
| keys | peg by the bedroom door, second floor | 1 s |

Every part is a checkpoint (`cp2_1` to `cp2_4`, beside the truck). With every part he looks at the truck more often
(100 s down to 30 s) and whistles less often (9 s up to 40 s), so he is harder to hear. The parts cannot be lost
(`KeyItemKeeper`).

## Being caught

- First time: dark for a few seconds, the player wakes in a cage of the barn, what they carried lies where they were
  caught. The farmer does not break his cages. From outside the bolt opens quickly, once the prisoner is awake; from inside it can be worked loose alone, slowly and loudly.
- Second time: death. A checkpoint load forgets who was caught.
- Beyond the fence he does not follow. In the corn the bell goes quiet (a warning), farther out Zorka runs the player
  down and kills.
- The calf pen of the map is not used as a cage: a carcass fills the stall behind its door **[D]**.

## Movement facts worth knowing

- A player steps over 0.3 m. The threshold of the house is 0.4 m: a board lies in front of it (`DOOR_STEP`).
- The farmer steps over up to 0.62 m and passes open door leaves. Check all his places after a change of the map:
  `godot --headless --fixed-fps 60 res://tools/qa/farmer_walk.tscn -- set=a` (and `b`, `c`), about a minute each.
- Two things exist only for his navigation mesh (`farm_hunters.gd`): a low step along the 0.48 m kerbs of the cowshed
  (`KERB_STEPS`, the bake climbs 0.375 m) and the narrow way to the workbench (`NARROW_WAYS`).
- The eyes of the two in the cab are 0.25 m lower than usual (`Vehicle.cab_eye_drop`): the roof is at 1.95 m.
- Behind the gate the ruts slow the truck to 18 km/h, so that the last look back ends before the map does.
- The truck drives over low ledges like the bikes do (`Vehicle._step_up`, only for a vehicle with a body of its own).

## Checks

`tests/test_farmstead_story.gd`, `tests/test_farmstead_level.gd`; the bot plays it with real keys
(`tools/qa/qa_bot.tscn`): `run=farm`, `farm_house`, `farm_gate`, `farm_cage`, `farm_corn`, `farm_hunted`, and with two
copies `net_farm` and `net_farm_leave`.

## Not built

- The four dreams of the script: whoever is stunned sees only darkness.
- The farmer carrying a stunned player is not shown.
- Voices for the new lines: subtitles only.
