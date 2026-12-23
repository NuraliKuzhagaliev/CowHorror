# Chapter 1: the chase from the bikes to the farm

**Owner's design of 2026-12-22.** It replaces the herd stampede of 2026-12-21. The code is in:

- `game/story/steppe/steppe_chase.gd`: `SteppeChase`, the chase itself;
- `game/story/steppe/herd_scatter.gd`: `HerdScatter`, the herd and her flicker;
- `game/monsters/zorka_leg_growth.gd`: stage 3.5.

The story calls it through small hooks in `steppe_story.gd`. The host decides everything; every peer sees it by RPC.

**Map v15 (2026-12-22, `docs/story/SCRIPT_2026-12-22.md`)** moved the chase and put these before it (`steppe_story.gd`):

| Part | Code | What happens |
|---|---|---|
| Fog | `RoadFog` | thickens along the 450 m of road, a clear bubble round every player, thickest at the tree; clears by itself for the scenes that must be seen |
| Thorns | `ThornStop`, `BikeTyres` | every tyre goes flat, the bikes stop by the tree; hold E three times on a bike (tape, lighter, pump), quicker for two. No tape in the team: a spare roll lies by Arman's bike. The tape is used up when every bike is mended |
| Arman | `TreeLoss`, `FogLeash`, `ArmanFootage` | he leaves for the tree as soon as the tyres are flat; whoever follows him loses the way in the fog and comes out by the bikes; when the last bike is mended he screams, unseen; his hand, a piece of his jacket, blood and the recording camera lie there |
| His camera | `CameraMenu`, `CameraFiles`, `ArmanReel` | whoever takes it has it in the backpack; a click opens the files. Recordings live in memory: after the game is restarted the older videos show as damaged |
| The reveal | `CowReveal` | back at the bikes the look is held on her under the lamp behind them, her red legs grow to 5 m; checkpoint cp1_5 |

| Moment | What happens |
|---|---|
| Back on the bikes | After `CowReveal`, when the last living player sits on a bike (`SteppeChase.all_riding`), the cow comes. If a bike is wrecked, it is enough that no whole bike is left free. If she stands in the world (under her lamp on the road behind), she runs from there; otherwise she runs from 45 m behind the last of them. |
| The road | Bikes left behind, guardrails and lamp posts do not hold her up (`_nothing_stops_her`: she used to hang on a spare bike at the parking place), and bikes pass through each other for every rider (`_apply_free_way`). She keeps about 10 m behind a rider at full speed (`ChaseRubber`, up to 16 m/s when far behind) and never falls below her own 5.9 m/s (`PACE`; 4.4 behind a bike that strayed off the track into the corn): full speed (6.5 m/s) gets away, 80 % of it, running (5.2) and walking do not. Nearer than 7 m she warns: a roar, red light on the road, the camera shakes, "She is right behind you!"; for the first 1.5 s of it she cannot take anybody. Anyone slower than 1.2 m/s for 0.8 s is run down at 12 m/s and caught within 2 m. The caught player is put off the bike first. |
| The lamps | Every street lamp she passes under (within 6 m) bursts: a flash, breaking glass, sparks, and the lamp goes dark. |
| Near the herd | Once the last of them is past `marker_cow_vanish` and nobody looks at her, she is gone from behind. |
| The burst | She bursts out when the last of them is 7 m short of `trigger_herd_cow_burst` (about 33 m before the turn), or anyone is already down off the road within 60 m of the turn. She appears at `marker_cow_herd_behind`, beyond the far end of the herd, as she was on the road, with a red glow on her and on the cows she throws (`ChaseGlow`, a `FigureLight`: the road stays dark). "Turn right, into the corn!" shows (`FR_HINT_TURN_RIGHT`). Until every peer has her other body she comes at a trot, and the cows she trots through are already thrown. |
| Through the herd | Once she is in the tentacle form she runs. A herd cow within 5.5 m and not behind her is thrown: a `RigidBody3D` with the cow's box, 450 kg, pushed sideways at 9 m/s and upwards at 5.5 m/s, spinning. Her front legs grab at it. After 2.6 s the host sends where it lies, it stays down 3 s, then gets up; every third one thrown stays dead in its blood. Cows within 12 m shy off with a moo, but not those ahead on her line: those wait for her legs and are thrown. |
| The corn | She chases through the trampled strip and the corn the same way (bikes are slower in the corn, and so is she). Whoever is through at `trigger_load_farm` is safe; the farm begins when all the living are (an idle one is brought along after 45 s, `TeamPatience`), which also ends the chase. |
| The lights ahead | `FarmAhead`: the artist's `env_loc03_farm_far_*` lanterns; their far glows shine through the corn from 240 m before `trigger_load_farm`, only to an eye in that field. |
| A catch | While anybody else is alive (the owner's rule of 2026-12-22): that one dies, Arman's camera passes to somebody who rides on, the cow stays over the body for 9 s (`HELD`), then she goes on after the living. Nobody waits for the dead anywhere on this level (`SteppeStory.living`); they get up at the farm's first checkpoint. The last one alive is caught: everyone starts again at the parking place, and the bikes stand in a file along the road just ahead of them. The herd, the lamps and her own legs are put back. A wrecked bike stays wrecked. |

**Stage 3.5** (`Zorka.set_leg_length(Zorka.GIANT_LEGS)`): the S3 tentacle form unchanged, except that the four red flesh legs measure 5 m from root to claw tip.

- Each leg's root bone is scaled on top of whatever clip plays. `ZorkaLegGrowth` is a `SkeletonModifier3D`; `ZorkaLegReach` still grabs, now with the long legs.
- The legs grow over 1.2 s.

**Farm, the crawl gap** (`game/story/farmstead/farm_gap_rule.gd`, `FarmGapRule`):

- The team arrives at the gap under the fence. The cow does not chase them there.
- Exactly 60 s after they arrive, anyone still outside the fence is hunted down: `FarmHunters.hunt_down` sends the corn cow, she does not give up on open ground, and she takes them one after another.
- Whoever gets inside meanwhile is let be, even if she is already running at them.
- A checkpoint loaded in place starts the minute again. A level that begins with everybody inside, by the truck, switches the rule off.
- The level says what counts as outside through `is_outside_fence(point)`. This is built by the map-edges work. Without it the rule never fires.

A peer who joins in the middle of the chase gets the dark lamps, her legs and where the herd is (`SteppeChase.send_state`).

**QA bot** (`tools/qa/qa_bot.tscn`, `run=bike_chase`) rides from the bikes down the road, through the turn and the corn to the farm.

- `until=stop` stands still on the road for 4 s.
- `until=film` and `until=stop_film` add a camera that keeps the rider and the cow in view.

**Results** (solo, 2026-12-22):

| Run | What happened |
|---|---|
| Riding on | She closed to 10 m on the road at bike speed (6.5 m/s) and 5 lamps burst. She burst out at the turn and changed. In the strip and the corn she came up to 10 m behind; 4 cows thrown and 4 shied. No catch. |
| Stopping | Caught about 2 s after the bike stopped. |
