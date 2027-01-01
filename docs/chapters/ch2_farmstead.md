# Chapter 2 "The Farm" on the artist's map

Source of the story: `docs/story/SCRIPT_2026-12-22.md`. Source of the map: `docs/reference/artist_v15/ASSETS_farm.md` (map set v15).
Replaces the built chapter `n2` (`docs/chapters/n2_mechanics.md`, level 9), which is kept in the repository but is no
longer reached from the game. `Chapters.TABLE` id 2 plays `Main.LEVELS` index **14** (`levels/farmstead/farmstead.tscn`).

Mark **[D]** = a decision where the script or the map is silent, or where the two disagree.

## Code

| File | What |
|---|---|
| `levels/farmstead/farmstead.gd` | builds the level on every peer: map, night, slabs under the ground, items, gate, hiding places (`HIDES`, `MOVED`, `WAYS_OUT`) |
| `game/farmstead/hide_cover.gd` | what stands or hangs in front of each hiding place: curtains, sacks, crates, bales, thrown-over cloth, each with a gap to look out through |
| `game/farmstead/farmstead_kit.gd` | places the artist's models, hangs the doors, takes pieces out of the map |
| `game/farmstead/farmstead_rules.gd` | pure numbers and rules (tests read these) |
| `game/farmstead/farm_pickup.gd` | the truck: tarp, seven steps, six things to find (`docs/PICKUP_TRUCK.md`) |
| `game/farmstead/farmstead_farmer.gd` | the farmer: his speeds and senses, steps and doors of this house, the search, whom he takes |
| `game/farmstead/giant_rig.gd`, `giant_stride.gd` | his body: 1.5 times the model, walk, run, stoop and hands made in code |
| `game/farmstead/farm_carry.gd`, `carry_seat.gd`, `carried_pose.gd` | from the catch to the cage, and the one on his shoulder |
| `game/farmstead/farm_voice.gd` | everything that is heard of him, and the lamps that falter near him |
| `game/farmstead/farm_hunters.gd` | his navigation mesh, his points, Zorka in the corn |
| `game/farmstead/farm_cages.gd` | the three cages of the barn |
| `levels/farmstead/farm_fence.gd`, `game/story/farmstead/farm_gap_rule.gd` | the crawl gap, the bikes left before it, who stays outside for 60 s is hunted |
| `game/story/farmstead/arrival_chase.gd` | the cow behind the team on the way in, her stop at the fence, the bell |
| `game/farmstead/rammed_gate.gd`, `garage_gate.gd`, `yard_gate.gd` | the two gates the truck rams: three hits and two |
| `game/farmstead/farm_crows.gd` | crows on the slaughterhouse roof |
| `game/story/farmstead/farm_finale.gd`, `farm_finale_show.gd` | the live end; `game/rendering/storm.gd` is its weather |
| `game/farmstead/sack_walk.gd` | the man with the sack (first meeting) |
| `game/farmstead/carcass_heads.gd` | the heads of the dead cows that turn |
| `game/story/farmstead/farmstead_story.gd` | the story on the host |

## Beats (host)

| Phase | Starts | What happens |
|---|---|---|
| ARRIVE | level ready | on the bikes through the corn, 90 m; the cow follows 9 to 17 m behind; the bikes stay before the fence, the only way in is the bent gap, crouched, one at a time. She stops at the fence, 2 s later a bell |
| MEETING | somebody inside the yard (z < -1.5) | a lantern crosses the yard: the farmer carries a sack to the barn and whistles (about 45 s). After 9 s: "That whistle was on the recording". Coming nearer than 6 m ends it at once and he hunts |
| SEARCH | he has put the sack down | he walks his round. The truck under the tarp, then the parts in any order |
| CAPTURE, BASEMENT, KEY | all parts in | the underground part (`game/farmstead/underground/`); without it the story goes on to START |
| START | the ring is back in the lock | the engine coughs twice and runs at the third try; every try is heard everywhere and brings him |
| ESCAPE | engine runs | three rams open the garage gate; two more the main gate (no lock, no key); behind it the storm begins, the truck stalls, he comes running, the cow tears him apart, the engine catches. `marker_exit_end` with everybody alive aboard ends the chapter (`docs/CUTSCENES.md`, section 4). A wrecked truck or an empty tank: back to the checkpoint |

## Gates and ways of the farmer

- The garage gate counts hits from 1.6 m/s, one per run (0.7 s); a hit throws the truck back.
- While it is shut the farmer gets into the garage only by the back door; once broken a `NavigationLink3D` (`GarageWay`)
  leads him through it. He never leaves by the gap in the fence.

## The truck

It stands in the garage under a tarp, nose to the chained gate. The model, the seats and the driving: `docs/PICKUP_TRUCK.md`.
**[D]** The artist's `veh_pickup_farm.glb` is not used: it has three seats in the cab and one mark in the bed, two doors and
no pedals, ours has four and four and is what the physics, seats and hands are fitted to. Because the parts are seen on
the truck after they are put in, they keep our models as well; the fuel can is the artist's.

| Part | Where | Steps (hold E) |
|---|---|---|
| fuel | the can by the truck in the garage | 4 s |
| wheel | hay barn (wheel), slaughterhouse (jack) | jack up 4 s, on 7 s, jack down 3 s; two players halve the long one. The rear right wheel is missing, so there is none to take off |
| battery | cellar of the house, heavy | 4 s |
| belt | workbench in the cowshed | 4 s |
| keys | peg by the bedroom door, second floor | 1 s |

Places are the map's `part_spawn_<part>_01`; `_02` is the other place the artist drew. The start of the search is a checkpoint (`cp2_10`), and so is every part (`cp2_1` to `cp2_5`, then `cp2_6` before the drive, beside the truck). With every part he looks at the truck more often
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
- A flare while he carries somebody makes him drop them free **[D]**.
- Whoever is out of the cage, by whatever way, is prey again and can do everything (`FarmCages._let_go_of_those_outside`).
- Beyond the fence he does not follow. In the corn the bell goes quiet (a warning), farther out Zorka runs the player
  down and kills.
- The calf pen of the cowshed is no cage any more: its bars and its door are taken out of the map (`FarmsteadKit.REMOVED`).
  Arman lies on its straw between the rails, his head at the trough; E reaches him over it from the aisle (the owner, 2026-12-23).

## The last time

`FarmChoke` (the scene, its clock and camera), `ChokePose` (the victim's body), `GiantRig.choke*` (his arm). Since the script
of 2026-12-22 a scare of about 2.5 s: turned round 0.25 (only if they face away), seized 0.2, lifted to his face 0.35, his
scream 1.0, the neck 0.4, dropped 0.5. The first two catches begin with a scream in the face (0.9 s) as well. He says
nothing any more. Every peer plays it from one start, the host ends it.

- The victim sees him with their own eyes until they hang, then the picture leaves them: alone, too, one sees the face and
  the neck **[D]**.
- A flare saves them until the neck breaks; after it he only drops the body **[D]**. He can be hit
  from his feet to his hat (`FarmsteadFarmer._upper`), not in the raised arm. As everywhere, a farmer who was just stunned shakes off the next one.
- Under a ceiling and before a wall the arm stays as high and as far as there is room.
- The body lies there until a checkpoint raises the player.
- The scene is in the group `MusicDirector.QUIET`: the score and the drone round him step back.
- Look at it with `tools/farmer/capture_choke.tscn`.

## Dreams (`game/farmstead/dreams/`)

Who is caught sleeps in one of four dreams (bridge, house, field, tree). It is played on the sleeper's own machine; the
host keeps the clock, who sleeps and what wakes them (`DreamDirector`): friends who open the cage and shake them (12 s) or
shout, dying in a dream that is near its end, the end of the dream itself (150 s of rise and 25 s at the top when everybody
is caught), and since 2026-12-23 **the way out**, found by oneself (`DreamGoal`, `wake(peer, &"found")`).

One pattern for all four, so that nobody has to be told: about two seconds after falling asleep one thing begins to call
ahead by light and sound, beyond the friends one follows. Go to it: it goes out, the world blinks, it calls again some 30 m
further on, and the sixth time it stands in a shaft of light from above: reaching it wakes for certain. Straight there it is
about a minute, for most people 1.5 to 2.5. The nearer, the more often the usual scares come (`DreamScares.tension`).
Every place is found by feeling the ground from the sleeper's feet on (`DreamPath`), so it can always be walked to; who strays
more than 44 m from it is called from nearer.

| Dream | What calls | The rule | Who breaks it |
|---|---|---|---|
| bridge | a barrel whose fire stands taller than a man, among the dead ones | be there before it burns down (its length of the way at 1.7 m/s and 11 s more; walking is 3.4) | dark, something jumps, the fire before it burns again |
| house | a door that stands by itself, light round its edges, bulbs along the way to it; steps follow | do not look back: 0.55 s back along the way one came | the door slams and is one room back |
| field | a cow bell on a scarecrow, a thin shaft of light above the corn | do not run: 2.6 s of running is heard; a rustle warns half-way | the thing in the corn comes, the bell rings elsewhere (no step lost) |
| tree | Arman's camera on its tripod under a thin column of red light, red lamp blinking, beeping | a tall shadow follows, slower than one walks, and stands while it is looked at | it touches the sleeper: one camera back |

Nobody dies of a broken rule, and after three of them (`MAX_SLIPS`) the rule no longer counts: whoever keeps going wakes.
The deaths that were there before (scares near the end of the dream, pits) stay. 20 s without coming nearer: one line of
help (`F2_DREAM_HINT_*`), again every 35 s. The host believes a way out from 25 s of sleep on (`believes_way_out`); too
early, the dream goes on.

**The sky** (map set v23): first the honest one (stars over house and field, clouds by the tree, blackness under the bridge); 10 s
after one knows it is a dream it gives way pixel by pixel in 22 s to a red sky with a huge moon (house, field) or an eclipse
(bridge, tree). Red noise over it comes with what happens (`DreamRules.SHOCKS`) and covers all of it once the sleeper is shaken
past half. **The holes** (`DreamHoles`, `DreamGround`) are washouts, forked cracks, collapses with islets, scattered pits and, in the
house, floors that gave way; none near the start, and the way out goes round them.

Checks: `tests/test_dream_goals.gd` (a walker gets out of every world from four seeds, the rules, the host);
pictures `tools/maps/dream_view.tscn -- THEME PREFIX SEED goal`.

## Things lying about (`FarmSupplies`, the owner, 2026-12-23)

Fixed places, ordinary items (taken for good, back with a checkpoint). What the map had before stays.

| In sight | Where |
|---|---|
| torch | the barn: the long table by the south wall |
| torch | the house: the sofa of the big room |
| bar | the house: the kitchen table |
| energy drink | the hay shed: the low bale in the middle |
| energy drink | the house: the sideboard of the south-west room |
| energy drink | the slaughterhouse: the left cutting table |

| In furniture (`Openables`, map set v23) | Where |
|---|---|
| bar | the garage: the upper shelf of the iron lockers |
| bar | the house, upstairs: the upper drawer of the nightstand, half open |
| soda | the house: the fridge, half open |
| soda | the hangar: the iron lockers by the south wall |
| soda | the cowshed: the top drawer of the workbench opposite Arman |
| energy drink | the house: the glass buffet of the north room |

**The fridge of the kitchen** (`FridgeStore`, the owner, 2027-01-01) is the best place of the house. It stands open, its cold light falls on the
boards, its compressor hums; with the last lamps of the house it goes dark and still. For one player six things: water, energy drink, kurt, bar,
an empty milk bottle (thrown, it draws the farmer) and the soda of the table above. For the second one water and kurt more, for the third an energy drink and a
bar, for the fourth water and soda. The host lays them in while nobody is within 12 m; what was given once stays. Asel's scare takes nothing away
(`tests/test_fridge_store.gd`).

| Hard to get | Where, and why it is hard |
|---|---|
| torch | the silo at the far north-east: on the grain behind the hoops of its opening, one has to reach in between them |
| bar | on the ground behind the wrecked combine in the north yard, seen from nowhere |
| soda | the slaughterhouse: the dark corner behind the vats, his own workplace |
| energy drink | the hangar: the far end of the catwalk, 4 m up, a dead end past the gap |

**In the chests and cupboards** (`FarmLarder`, 2027-01-01), with their own piece shut nothing of it is seen. For one player: a torch in the attic trunk, water in
the freezer, a bar in the trunk of the far room, an energy drink under the garage bench, empty bottles in the barn's chest and the slaughterhouse locker. The second
player brings water under the kitchen sink and a bar in the hall's lowest drawer, the third an energy drink in the hangar bench and a soda in the lower buffet, the
fourth water under the bench of the smoking room and a bar in the chest of the ruined room. What only lies there to be looked at is `FarmFinds`, what moves by
itself is `Poltergeist` (`docs/FARM_MENDS.md`, story bible 6.8 and 6.13).

Checks: `tests/test_farm_supplies.gd` (each lies on something, a walker gets there, the use ray hits it).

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
copies `net_farm`, `net_farm_leave` and `net_farm_freed`. Gates, fence, nav, crows, arrival and finale have their own
`tests/test_farm_*.gd` and `tests/test_arrival_chase.gd`. Frame time: `tools/maps/farm_frame_time.tscn`. `tests/test_farm_giant.gd`: his size, senses and the whole way
from the catch to the cage.

## Not built

- Voices for the new lines: subtitles only.

## Falling under the map

`MapBounds` puts whoever fell through the ground back where they last stood, and they see that it only seemed so (`UnderMap`): red
noise, the moon, a heartbeat, black, the eyes open twice under a red sky. Nobody else sees it, no message is shown, nothing is lost.

## Papers (map set v23)

`Papers.create(level, model)` lays a paper at every mark `paper_*` of a map (`game/papers/`). Newspapers (two on the farm, four on
the way) are read and stay. The farmer's diary lies in his wife's wardrobe upstairs (map set v25), one door of it ajar; fourteen lower halves of its pages are torn off: 1 to 7
about the yard, 8 to 14 under the ground, there only once the ways are open. Finds are the whole team's (`Diary`, a page of the
notebook, so checkpoints and late joiners have them). `PaperReader` shows a page before the eyes; E puts it away, X shows the words
in print, arrows or the wheel turn pages; with Tab held, E opens the diary. A step, a blow, sleep or a monster that hunts within
30 m closes it.
