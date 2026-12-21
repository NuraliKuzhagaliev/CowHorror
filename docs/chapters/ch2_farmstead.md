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
| `game/farmstead/farm_pickup.gd` | the truck: tarp, six steps, five things to find, shotgun under the seat (`docs/PICKUP_TRUCK.md`) |
| `game/farmstead/farmstead_farmer.gd` | the farmer: his speeds and senses, steps and doors of this house, the search, whom he takes |
| `game/farmstead/giant_rig.gd`, `giant_stride.gd` | his body: 1.5 times the model, walk, run, stoop and hands made in code |
| `game/farmstead/farm_carry.gd`, `carry_seat.gd`, `carried_pose.gd` | from the catch to the cage, and the one on his shoulder |
| `game/farmstead/farm_voice.gd` | everything that is heard of him, and the lamps that falter near him |
| `game/farmstead/farm_hunters.gd` | his navigation mesh, his points, Zorka in the corn |
| `game/farmstead/farm_cages.gd` | the three cages of the barn |
| `game/farmstead/sack_walk.gd` | the man with the sack (first meeting) |
| `game/farmstead/carcass_heads.gd` | the heads of the dead cows that turn |
| `game/story/farmstead/farmstead_story.gd` | the story on the host |

## Beats (host)

| Phase | Starts | What happens |
|---|---|---|
| ARRIVE | level ready | out of the corn at the hole in the fence; a bell behind the team after 2 s |
| MEETING | somebody inside the yard (z < -1.5) | a lantern crosses the yard: the farmer carries a sack to the barn and whistles (about 45 s). After 9 s: "That whistle was on the recording". Coming nearer than 6 m ends it at once and he hunts |
| SEARCH | he has put the sack down | he walks his round. The truck under the tarp, then the parts in any order |
| START | four parts in | the engine coughs twice and runs at the third try; every try is heard everywhere and brings him |
| ESCAPE | engine runs | through the chained gate; the farmer comes for the truck every 5 s; past x = 146 with everybody alive aboard the chapter ends. A wrecked truck or an empty tank: back to the checkpoint |
| DONE | 3 s later | he stands in the broken gate with the lantern, a bell beside him; black; chapter 3 |

## The truck

It stands by the garage, nose to the gate **[D: the map has it inside the garage, the script wants it found in the
yard]**. The model, the seats and the driving: `docs/PICKUP_TRUCK.md`.

| Part | Where | Steps (hold E) |
|---|---|---|
| wheel | hay barn (wheel), slaughterhouse (jack) **[D: the script has the jack in the garage]** | jack up 4 s, on 7 s, jack down 3 s; two players halve the long one. The rear right wheel is missing, so there is none to take off |
| battery | cellar of the house, heavy | 4 s |
| belt | workbench in the cowshed | 4 s |
| keys | peg by the bedroom door, second floor | 1 s |

Every part is a checkpoint (`cp2_1` to `cp2_4`, beside the truck). With every part he looks at the truck more often
(100 s down to 30 s) and whistles less often (9 s up to 40 s), so he is harder to hear. The parts cannot be lost
(`KeyItemKeeper`).

## Being caught

Changed after the owner's playtest of 2026-12-20:

- He lifts whom he gets onto his shoulder and runs to the barn (10.8 m/s, three times his old run), puts them into the
  emptiest cage and bolts it. No darkness: the carried one looks back over the yard. What they carried lies where they were
  caught. Then he runs off and for 16 s does not mind noise from the barn.
- A prisoner cannot get out: a friend opens the bolt from outside (3 s). Only when nobody is free any more (alone, or
  everybody caught) can it be worked loose from inside, 12 s and loud **[D: else a solo game would be stuck]**.
- The third time (per player; whoever dies starts from nothing, so does a loaded checkpoint) he kills, see "The last time". The voice of his one sentence is our
  own generated one, not an imitation of an actor **[D]**.
- A flare or a shot while he carries somebody makes him drop them free **[D]**.
- Whoever is out of the cage, by whatever way, is prey again and can do everything (`FarmCages._let_go_of_those_outside`).
- Beyond the fence he does not follow. In the corn the bell goes quiet (a warning), farther out Zorka runs the player
  down and kills.
- The calf pen of the map is not used as a cage: a carcass fills the stall behind its door **[D]**.

## The last time

`FarmChoke` (the scene, its clock and camera), `ChokePose` (the victim's body), `GiantRig.choke*` (his arm). Owner's wish of
2026-12-20, after a well-known film scene; the timing is ours. Every peer plays it from one start, the host ends it.

| Stage | Seconds | What happens |
|---|---|---|
| TURN | 0.8 | only if they do not face him (35 degrees): the hand takes the shoulder and wrenches them round |
| SEIZE | 0.65 | the left hand closes on the throat |
| LIFT | 1.9 | he straightens to his full height, the arm goes up as far as it reaches; they kick and hold his wrist |
| CHOKE | 5.4 | the lantern is held up to the face, the skin goes dark blue (`PsxMaterial.drain_skin`), the struggle dies down |
| SNAP | 1.3 | the neck breaks with its sound 0.22 s in |
| WORDS | 6.0 | the body still in his hand, he turns his head to the nearest living player within 30 m who is not hidden and says "This time… no resurrections"; with nobody near he goes on looking at the dead one |
| FALL | 1.8 | he opens the hand |

- The victim sees him with their own eyes until they hang, then the picture leaves them: alone, too, one sees the face and
  the neck **[D]**.
- A flare or a shot saves them until the neck breaks; after it he only drops the body **[D]**. He can be hit
  from his feet to his hat (`FarmsteadFarmer._upper`), not in the raised arm. As everywhere, a farmer who was just stunned shakes off the next one.
- Under a ceiling and before a wall the arm stays as high and as far as there is room.
- The body lies there until a checkpoint raises the player.
- **The background keeps quiet** (owner, 2026-12-20: the tune was too loud): the scene is in the group `MusicDirector.QUIET` (score at
  a quarter), the drone round him goes down 14 dB, he breathes calmly and not at all while he speaks. The whistle of the first
  meeting (`SackWalk`, a quiet scene too) is 10 dB lower than his whistle later in the chapter, which stays: it tells where he is.
- **His voice** was designed from a description (ElevenLabs voice design: an old giant, very low, slow, calm, weary), saved in the
  developer's library as "CowHorror Farmer". The owner asked for the voice of a film's Russian dub: a real actor's voice is not
  copied without their consent. `tools/farmer/make_sounds.py RAW voice` cuts the line.
- Look at it with `tools/farmer/capture_choke.tscn`.

## The farmer in numbers

3.2 m tall (1.5 times), folds down to 1.78 m under ceilings and is slower folded (0.55). Walk 2.4, search 3.9, run 5.4, lunge
8 m/s: all 1.5 times the farmer of the old chapters. Sees 28 m in the dark, 55 m a lit torch, 70 degrees to each side; feels
somebody 4 m behind him (12 m if they run). Out of sight for 5 s he goes to where he saw them last, then through four places
near it, then on his round, mostly towards places near free players. He never vanishes: `go_backstage` does nothing here, the
first walk starts inside the slaughterhouse, and at the end he runs to the gate.

**These numbers are for four players** (owner, 2026-12-21). The host counts the living players and, between two hunts
(never under a chase), tunes him for that many: speed x0.75 / 0.84 / 0.92 / 1.0 and sight (range, angle, feel) x0.65 /
0.76 / 0.88 / 1.0 for 1 / 2 / 3 / 4 (`DifficultyTable.pace_for`, `sight_for`, `FarmsteadFarmer.tune_for_team`). Solo he hunts
at 4.05 m/s: slower than a sprint (5.2), faster than a walk (3.74). Carrying somebody he is as fast for every team.

**In a chase he never stands** (fixed 2026-12-21 after the owner's playtest: "he stops without catching me, then runs again"):
- The lunge is a burst on the run (8 m/s x pace for 0.6 s within 1.6-4.2 m, every 2.5 s, solo every 4 s). It used to stand
  0.8 s for a wind-up and 1 s to recover: the runner got 4 m away during the wind-up, the lunge missed, then he stood again.
- Out of sight he still knows for 1.5 s where they ran (`HUNCH_SECONDS`); where he lost them he starts to look round at once
  instead of standing out the 5 s.
- Stepping up (`_step_up`) only lifts him: it also put him 0.14 m ahead every tick, and every bump of the ground counted as a
  step, so over uneven ground he ran up to 14.6 m/s and through the edges of things.
- Clients show him (and every cow) as the players are shown: 0.1 s late, blended between two poses in the physics step
  (`Zorka._follow_host_poses`). Chasing the newest pose in `_process` cut corners through walls and stuttered.
- `tools/qa/farmer_chase.tscn` (headless, about 20 s for 8 chases) counts stalls, stuck seconds, overlaps with the walls and
  speed above his lunge: `godot --headless --fixed-fps 60 --path . res://tools/qa/farmer_chase.tscn -- runs=8 players=1`.

His collision body stays 1.65 m high, see `TALL`. Look at the gait with `tools/farmer/capture_giant.tscn` (`held=shoulder`).

His sounds were generated (ElevenLabs, 2026-12-20, 348 credits) and cut by `tools/farmer/make_sounds.py`; the drone is
computed there. Nobody has heard them in the game yet.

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
copies `net_farm`, `net_farm_leave` and `net_farm_freed`. `tests/test_farm_giant.gd`: his size, senses and the whole way
from the catch to the cage.

## Not built

- The four dreams of the script: whoever is stunned sees only darkness.
- Voices for the new lines: subtitles only.
