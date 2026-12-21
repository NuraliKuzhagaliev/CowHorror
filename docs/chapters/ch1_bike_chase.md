# Chapter 1: the chase from the bikes to the farm

**Owner's design of 2026-12-22.** It replaces the herd stampede of 2026-12-21. The code is in:

- `game/story/steppe/steppe_chase.gd`: `SteppeChase`, the chase itself;
- `game/story/steppe/herd_scatter.gd`: `HerdScatter`, the herd and her flicker;
- `game/monsters/zorka_leg_growth.gd`: stage 3.5.

The story calls it through small hooks in `steppe_story.gd`. The host decides everything; every peer sees it by RPC.

| Moment | What happens |
|---|---|
| Back on the bikes | After the tape, when the last living player sits on a bike (`SteppeChase.all_riding`), the cow comes. If a bike is wrecked, it is enough that no whole bike is left free. If she stands in the world (the silhouette on the road behind), she runs from there; otherwise she runs from 45 m behind the last of them. |
| The road | She keeps about 10 m behind whoever is nearest to her (`ChaseRubber`: at bike speed at 10 m, slower when nearer, up to 16 m/s when far behind). A rider is never caught. Anyone slower than 1.2 m/s for 0.7 s is run down at 12 m/s and caught within 2 m. The caught player is put off the bike first. |
| The lamps | Every street lamp she passes under (within 6 m) bursts: a flash, breaking glass, sparks, and the lamp goes dark. |
| Near the herd | Once the first of them is within 50 m of the herd and nobody looks at her, she is gone from behind. |
| The burst | She bursts out when the last of them is within 10 m of the turn into the field, or within 10 m of a herd cow on the road, or anyone is already down off the road within 60 m of the turn. The road turns about 20 m before the first cow, so the turn counts. She appears 6 m beyond the far end of the herd and changes into her tentacle form. Its four flesh legs grow to 5 m (**stage 3.5**). The hint "Turn right, into the corn!" shows (`FR_HINT_TURN_RIGHT`). While she changes she comes at a trot, and the cows she trots through are already thrown. |
| Through the herd | Once she is in the tentacle form she runs. A herd cow within 5.5 m and not behind her is thrown: a `RigidBody3D` with the cow's box, 450 kg, pushed sideways at 9 m/s and upwards at 5.5 m/s, spinning. Her front legs grab at it. After 2.6 s the host sends where it lies, it stays down 3 s, then gets up. Cows within 12 m shy off with a moo, but not those ahead on her line: those wait for her legs and are thrown. |
| The corn | She chases through the trampled strip and the corn the same way (bikes are slower in the corn, and so is she). The story ends the chapter at the farm, which also ends the chase. |
| A catch | With three or four players and nobody dead yet: that one dies, she stays over the body for 9 s (`HELD`), then the chase goes on where it was. Solo, with two players, or when a death would doom the team: everyone starts again at the parking place, and the bikes stand in a file along the road just ahead of them. The herd, the lamps and her own legs are put back. A wrecked bike stays wrecked. |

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
