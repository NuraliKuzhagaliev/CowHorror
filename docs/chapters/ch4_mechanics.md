# Chapter 4 "The Barn": mechanics (builder C)

Status: 2026-12-13. Sources: GDD sections 8-15, SCRIPT section 6/8, `levels/farm/farm_layout.gd`. A number that is not
from those documents is marked **(D)** = my decision. Code: `levels/farm/farm.gd` (shell) + `game/ch4/*`. Tests:
`tests/test_ch4_*.gd`. The farm level is shared with chapter 5 (builder D hooks in through `farm_escape.gd`).

## 0. Map (graybox, metres, Z grows south, all fixed numbers from `FarmLayout`)

| Place | Box / point | Notes |
|---|---|---|
| Barn | x -14..14, z -30..0, h 5 | far-end doorway (south, x +-1.2) open; north front doors shut for good (solid wall with planks) |
| West half | stalls x -14..-8 with 6 tagged cows (Cow0..5) + 10 more cows along the east side of the aisle (x 4.6) = 16 | hayloft x -14..-6, z -30..-20.5, top y 2.6 |
| Office (south-east) | x 6..14, z -8..0, door at z -4 | freestanding fuse cabinet at `FUSE_BOX` (12,1.4,-2) with 3 coloured slots, note D4-1, clipping D4-11 |
| Feed kitchen (mid-east) | x 6..14, z -16..-8, door at z -11 | grinder, conveyor, note D4-7, **hatch** in the east wall at `HATCH` (14,0,-9) = Door |
| Milking room (north-east) | x 6..14, z -30..-16, door at z -20 | milk board, fuse niche (code lock) with Fuse A, stethoscope (E5), locker |
| Yard | compound x +-60, z -60..50, fence h 3 | south fence gap = the electric gate (`Gate`, closed) |
| Farmhouse | x 24..44, z -54..-30, h 4, no roof | rooms in section 0.1; front door nailed (solid); back window `HOUSE_BACK_WINDOW` |
| Cellar | x 24..44, z -54..-30, floor y -4 | stairs (ramp) from `CELLAR_STAIRS_TOP` (28,0,-36) to `CELLAR_STAIRS_BOTTOM` (28,-4,-42) |
| Generator shed | `GENERATOR_SHED` (-46,0,-4), 8x6, door east, locked | generator, plug socket, fuel, wrench-wedge |
| Machinery shed | `MACHINERY_SHED` (-46,0,-30), 14x10, wide open front | tractor (spark plug), workbench (wrench), canister (2 spots), shelf (matches for ch5), charger (ch5) |
| Yard things | `WATER_TOWER`, `SILO`, `FEEDING_BELL`, `POLICE_CAR`, `KREMEN_TRUCK`, `Gatehouse`, `Gate` | shells; D adds ch5 behaviour by node name |

### 0.1 Farmhouse and cellar rooms

House (x/z): kitchen 24..34 x -42..-30 (stair shaft x 27.3..28.7, z -42..-36, cellar door at z -36), living room 34..44 x
-42..-30 (CRT TV, champion photo D4-3), bedroom 24..30 x -54..-42 (earring E6 in a jar, note D4-5), back hall 30..38 x
-54..-42 (window x 33..35, back door x 36.5..37.5, table to climb out), office 38..44 x -54..-42 (desk closet NE with the
date lock). All inner doors are 1.0 m `Door`s: **Zorka (1.4 m) cannot enter any room**; the farmer ducks.
Cellar: stair hall 24..32 x -46..-32, den 24..32 x -54..-46, slaughter room 32..44 x -44..-30, cold room 32..40 x -54..-44
(Door at z -44), pantry 40..44 x -54..-44 (a 1 m gap), coal chute: a 1.4 m high tunnel from the den's west wall to the yard
at x 16, z -50 (the farmer cannot enter: too low; players crouch).

## 1. Beats and pacing (time from the first player's spawn, solo reference; each beat is host-driven)

### Part 4A Barn (target 20 min)
| t | Trigger | What happens |
|---|---|---|
| 0 s | spawn at (0,.5,-26), `cp4_0` trigger at spawn | StartKit (pistol + 3 flares) lies at spawn+2 m; objective `OBJ_CH4_START`; Zorka patrols **only the yard** |
| any | read D4-1 on the fuse cabinet | bark `C4_BARK_FUSES`; objective `OBJ_C4_FUSES` "Find fuses A and B" |
| any | read board D4-2 / walk the stalls | ear tags readable at <= 3.5 m; cows alarm on sprint or light in face at <= 4 m (HerdCow) |
| 180 s | clock | Zorka's zone set gains `barn`: she may enter through the far-end doorway |
| any | Fuse A item taken | `fuse_a_taken`; `cp4_1` armed (zone in the milking room); **scare: herd turn** (section 4); objective stays |
| any | Fuse B item taken | `fuse_b_taken` |
| both fuses taken | player in zone outside the hatch (x 14.5..20, z -14..-4) | `cp4_2` saved; objective `OBJ_C4_KEY` "Find the generator shed key"; D4-12 on the shed door says the key is in the house |
Exit rule: the far-end doorway and the hatch are both always usable (no gate on leaving the barn); only `cp4_2` is gated.

### Part 4B Farmhouse (target 15 min)
| t | Trigger | What happens |
|---|---|---|
| any | window sill (y 1.9) | needs a boost (BoostSpot, 2 players) or the **crate** (heavy item, in the yard at (20,0,-40)) placed in its socket; Climbable ledge |
| any | player inside the hall | `cp4_3` (auto, no gate) |
| any | 3 notes + P9 | photo, calendar, D4-5 give the date; the desk closet opens; shed key, Fuse C, diary 1 (D4-6) inside |
| any | **TV scare** | first player in the living room: after 2.0 s the CRT turns itself on (advert text, 8 s), then static; once |
| key taken | `farmer_reveal` timeline (section 4.2) | farmer climbs out of the cellar door; house = his ground |
| after the reveal | players outside the house (back yard zone) | `cp4_4` saved; objective `OBJ_C4_GEN` |
Exits from the house: back door (bolted from inside: a bolt interactable inside unbolts it) or the window (climb the table, then the sill).

### Part 4C Power (target 15 min)
| t | Trigger | What happens |
|---|---|---|
| any | shed key + door lock | generator shed door opens (key stays in the pocket) |
| any | tractor hold 6 s | spark plug appears; noise 10 m every 2 s while held |
| any | canister (heavy) | at spot `canister_spot(seed)`; carrying slows x0.7 (existing) |
| any | generator P10 | section 2.4; engine running -> `cp4_5` armed in the shed |
| gen running + 3 fuses placed | in either order | **power on** (section 4.4) -> `cp4_6` armed at the cabinet; "the farm wakes up": Zorka zones = everywhere reachable, farmer zones = everywhere; objective `OBJ_C4_KEYS` |

### Part 4D Cellar (target 15 min)
| t | Trigger | What happens |
|---|---|---|
| power on | cellar bulbs on, hoist lever live | `cp4_7` saved when a player reaches the bottom of the stairs (auto) |
| any | P12 hoist | hold 8 s; body lowers 3 s; car keys + badge (E7) become takeable; the farmer is drawn to the hoist noise |
| any | optional | diary 2 (D4-9), ledger (D4-10), the pantry (jacket, bark, loud noise) |
| keys + badge taken, every living player in the yard zone | `YardExit` | `complete_chapter()` -> chapter 5 (same level) |
Zorka cannot enter the house or cellar; the farmer prefers the cellar zone while players are below y -2.

## 2. Puzzles as state tables

Wrong input never softlocks: every puzzle can be retried at once except where stated.

### 2.1 P7 milk-tank valve (3 digits), seeded
State: LOCKED -> SOLVED (door of the niche unlocks, Fuse A reachable). Input: the 3 ear tags of the 3 cows named on the board (D4-2),
in the board's order. Seed: `chosen_cows(seed)` (3 of 6) and `ear_tags(seed)` (copied from barn_east). Wrong: `CodeLock` answers "wrong"; 5 wrong ->
10 s lockout (existing CodeLock). Solo: read board, walk to the cows, type. Co-op: one reads tags, one types. Hints 3/6/10 min: `HINT_BARN_1..3` (existing).

### 2.2 P8 hayloft (Fuse B), seeded 3 spots
State: loft unreachable -> reachable. Solo: carry the ladder (heavy, two-person; solo allowed) from (-4,0.3,-12) to the ladder spot, `ItemSocket` makes the ramp appear
(Zorka's nav mesh is baked without it, so she cannot climb). Co-op alternative: BoostSpot at the loft edge + Climbable edge (boost +0.9 m).
Fuse B spot = `fuse_spot(seed)` of 3. Wrong: none possible (no wrong input). Hints `C4_HINT_LOFT_1..3`.

### 2.3 P9 desk date lock (DD.MM, 4 digits), seeded
Seed gives: photo date (4 candidates), circled August day (4 candidates), rule (ribbon day or "the day she first ate"). Real code = photo date if rule = ribbon, else calendar day + ".08".
Class `DateLock extends CodeLock` overrides `expected_code()`. The photo (living room), the calendar (kitchen) and D4-5 (bedroom, text depends on rule) are all free to read once inside.
Wrong: as CodeLock (5 wrong -> 10 s). Solo = co-op. Success opens the closet door: shed key, Fuse C, diary 1. Hints `C4_HINT_DESK_1..3`.

### 2.4 P10 generator (extends `Generator`)
Sequence (MA-17, `FarmGenerator.phase()`): EMPTY -> (fuel) FUELED -> (spark plug; refused before the fuel) PLUGGED -> CHOKED -> RUNNING. The choke is "set" when (a) wedged with the wrench (permanent, wrench consumed; refused before fuel and plug) or (b) somebody is holding E on the choke;
the cord (hold 1.5 s = one pull) counts pulls only while the choke is set: pull 1 and 2 = sputter (12 m engine noise each), pull 3 = RUNNING and a 25 m start noise (`START_NOISE_RADIUS`), so every pull is a noise event. A pull with the choke not set coughs (22 m noise, `MSG_GEN_COUGH`)
and resets the pulls to 0. A pull with no plug: `MSG_GEN_NO_PLUG`, 12 m noise. No fuel: `MSG_GEN_NEEDS_FUEL`. Fuel spot seeded (2): `canister_spot(seed)`. Running noise 25 m every 2 s (`Generator.RUN_NOISE_RADIUS`, GDD).
Solo: take the wrench from the machinery shed workbench, tap the wedge. Co-op: one holds the choke, the other pulls three times. Hints `C4_HINT_GEN_1..3`.

### 2.5 P11 fuse box (3 coloured slots), seeded
Fuses: red = A (barn niche), blue = B (hayloft), yellow = C (desk). Slots 0..2 carry coloured labels in the order `label_order(seed)` (a permutation). Each slot accepts only its colour.
Wrong colour in a slot: `MSG_FUSE_WRONG_SLOT`, spark noise 10 m, nothing is lost. Solo = co-op. Power on when 3 placed AND the generator runs. Hints `C4_HINT_BOX_1..3`.

### 2.6 P12 cold-room hoist
State: DEAD (no power) -> READY -> HOLDING (progress) -> LOWERED. Hold E on the lever 8 s (Interactable HOLD; progress drains 3x faster when released; existing). No power: `MSG_NO_POWER`.
While progress > 0: engine noise 22 m every 2 s. Completion: body lowers 3 s; the keys/badge appear on the body. Solo: just hold. Co-op: one holds, one watches the door.
After LOWERED the state is permanent. Hints `C4_HINT_HOIST_1..3`.

## 3. Key-item dependency graph (no softlock)

```
spawn -> board D4-2 + cows -> P7 -> Fuse A(red) ----------------------------------+
spawn -> ladder -> loft (or boost) -> Fuse B(blue) --------------------------------+
yard -> crate -> window (or boost) -> house -> photo+calendar+D4-5 -> P9 -> shed key, Fuse C(yellow)
shed key -> generator shed (door lock)                                              |
machinery shed -> canister, wrench (workbench), spark plug (tractor hold)           |
generator: canister + plug + (wrench | second player) -> RUNNING --+                |
fuse box: red + blue + yellow, matched to the slot colours ---------+-> POWER ON <--+
POWER ON -> hoist (hold 8 s) -> car keys + badge(E7) -> yard -> complete_chapter()
```
Every node is reachable without another node that is behind it. Leaves a player cannot get stuck on: ladder/crate/fuses/keys can be carried anywhere and are returned to their home spot after 30 s
if they are out of reach (below the world, outside the fence); items dropped by a dead player stay where he stood (existing). Consumed items: fuel (into the generator), wrench (into the choke),
spark plug (into the socket), fuses (into the slots) - all only after the step succeeded; a reload of a checkpoint restores them.
The back door can always be unbolted from inside; the window can always be climbed out of; the coal chute is a third exit from the cellar; the cellar door stays broken open after the reveal.

## 4. Scripted events

### 4.1 Herd turn (once)
Trigger: Fuse A is taken. t0 all 16 cows snap their heads (HerdCow head, private `_head`) towards the nearest player, regardless of the 8 m rule, for 4.0 s; no sound, no Director noise.
Non-lethal. Solo/co-op identical. If nobody is alive: skipped.

### 4.2 Farmer reveal (once)
Trigger: the shed key leaves `IN_WORLD`. Host timeline:
| t | event |
|---|---|
| 0 | floor creak (`hit_wood`) at the cellar door, farmer hum starts, a 15 m noise at the door |
| 3.0 | chain snaps: the cellar door unlocks and swings open (slam), 15 m noise |
| 4.0 | farmer becomes active at the stair shaft, bent; unfolds over 2.5 s; the nearest player is alerted to him; bark `C4_BARK_SEE_FARMER` |
| 5.0+ | AI active: zone `house`; he investigates the alerted position |
Players can: run (sprinting 14 m noise), hide (locker-less house: bed, wardrobe), use a flare (stun 3 s x0.6), leave by back door / window. Solo: same; Director's `scare_multiplier` has no effect here.
If a player dies: normal death (restart at `cp4_3`, the reveal re-arms because the key returns to the desk closet via the checkpoint state). If everyone leaves the house he patrols his zone (house + cellar); he is leashed: outside the house footprint and not hunting for 10 s he goes backstage into the cellar.
Disconnect: nothing depends on one player.

### 4.3 CRT TV (once)
Trigger: first player in the living room. After 2.0 s the TV box lights up; `C4_TV_AD` text (the 2006 advert) is shown as a HUD message for 8 s; then `C4_TV_STATIC`. A stub sound (`switch`) plays; real audio is later. **STUB: advert is text only.**

### 4.4 Power on ("the farm wakes up"), once
Trigger: generator RUNNING and 3 colour fuses placed. t0: floodlights on (6 lights), siren sound **STUB (engine_car sample at low pitch)** for 5.0 s with a 60 m engine noise at t0, house/cellar bulbs on,
conveyor and grinder start (grinder blade spins, 30 m noise), barn lamps on. t+5: both monsters released: Zorka zones = yard+barn+machinery+gate, farmer zones = whole farm (house, cellar, yard). The Director keeps the one-hunter rule.
Bark `C4_BARK_POWER`. Objective `OBJ_C4_KEYS`. Saved at `cp4_6`.

### 4.5 Grinder
At power-on only (above). In 4A the hopper has fresh blood (red box) and the bark `C4_BARK_GORE` plays when a player first looks at (interacts with) the grinder.

### 4.6 Pantry
Optional. Interact with the jacket: bark `C4_PANTRY` (Danil's own line when he is the speaker; loud 12 m voice noise either way); objective unaffected. Boxes only, no gore models.

## 5. Monster pacing per part

| Part | Zorka (yard AI) | Farmer |
|---|---|---|
| 4A | yard only until 180 s, then yard + barn; Director dispatch every 20 s; peak rule after 85 menace or 40 s chase | inactive (not in the world) |
| 4B | yard + barn; cannot enter the house (nav check) | inactive until the key is taken, then house + cellar only |
| 4C | yard + barn + sheds; drawn by generator/plug noise | house + cellar |
| 4D (after power-on) | everywhere reachable | whole farm; prefers cellar zone while a player is below y -2 |
One hunter at a time (existing `MonsterDirector.may_hunt`). After a peak the chaser goes backstage for 40-75 s (1-2 players), 35-60 (3), 30-50 (4). Farmer sight meter and hide-check chance from `DifficultyTable`.

## 6. Resources (found items, GDD 10.1)
| Players | Found flares | Spare batteries | Firecrackers |
|---|---|---|---|
| 1 | 1 | 2 | 2 |
| 2 | 2 | 4 | 4 |
| 3 | 3 | 6 | 6 |
| 4 | 4 | 8 | 8 |
Plus the start kit (pistol + 3 flares) from `StartKit`. Fixed spawn lists (the first N entries are used): flares: barn office shelf, farmhouse kitchen table, machinery shed bench, cellar hall; batteries and firecrackers: 8 slots spread over the parts. Bottles: 6 spread.

## 7. Checkpoints (store = existing snapshot: stateful nodes, inventories, notebook, flags, seed; my `Ch4Progress` stores the phase flags so monsters/scenes are re-applied)
| id | place | armed when | extra stored |
|---|---|---|---|
| cp4_0 | spawn | always | all initial |
| cp4_1 | milking room, east of the niche | Fuse A taken | fuse A, lock solved |
| cp4_2 | outside the hatch (x 14.5..20, z -14..-4) | Fuses A and B taken | both fuses; zorka zone barn |
| cp4_3 | back hall under the window | always | crate/boost state |
| cp4_4 | back yard (34,0,-57.5) | farmer revealed | key taken, farmer active |
| cp4_5 | generator shed interior | generator running | stage RUNNING |
| cp4_6 | office at the cabinet | power on | slots filled, power flag, monsters released |
| cp4_7 | bottom of the cellar stairs | always | -- |
Restore re-applies: phase flags, light state, grinder, monsters' zones and start positions (Zorka to a yard start, farmer inactive or at the cellar), the broken cellar door.

## 8. Softlock and edge-case list
1. Fuse dropped into the pit/outside the fence: returns home after 30 s (`KeyItemKeeper`); out-of-reach = y < -8 outside the cellar or beyond the fence.
2. Both players inside the loft, ladder removed: the loft edge can always be jumped down from (drop 2.6 m is allowed); ladder item can be taken back.
3. Window: crate lost -> returns; boost needs 2 players but crate works solo; back door can always be unbolted.
4. Farmer reveal while a player stands in the stair shaft: the shaft door is a monster-door; he pushes through; players are caught only by the normal rules.
5. Generator without wrench and alone: the wrench is on the shed workbench which is open; choke can never be set by a non-player.
6. Fuse placed in the wrong slot: refused, nothing consumed.
7. Power on before cellar visit: allowed; reaching `cp4_7` just saves.
8. Hoist at 0 power (generator killed by a checkpoint restore): restore restores the generator stage and power flag consistently from the same snapshot.
9. Zorka stuck at a doorway: the stuck check (existing) re-picks a patrol goal; the farmer leash returns him.
10. Dying with a key item: it drops where the player stood; if that is unreachable it is returned after 30 s.
11. Evidence E7 only from the badge item; `complete_chapter()` waits for keys + badge taken (the chapter cannot end without them).
12. Joining/leaving players: items of a leaving player drop (existing); `YardExit` counts living players only.
13. `complete_chapter()` runs once (flag `chapter_done`).
14. A restored checkpoint before the plug is taken: the plug returns to the tractor (state CONSUMED/hidden) and the hold can be repeated.

## 9. Decisions (the docs were silent)
- Window sill is 1.9 m high (the layout y 1.0 is the reference point of the opening); the crate is a new heavy item (`game/ch4/data/crate.tres`, built-in box model).
- Fuses are three item resources (red/blue/yellow) so P11 has something to match; names `ITEM_FUSE_RED/BLUE/YELLOW`.
- The cellar escape ends when *all living* players are in the yard zone (`YardExit`), so nobody is stranded downstairs with the farmer.
- The farmer's navigation mesh uses a smaller margin (r 0.2, cell 0.25) than Zorka's (r 0.7, cell 0.35) so he fits through 1 m doors; his body is the GDD capsule size (0.7 x 1.9).
- Two navigation maps are used (one per monster) instead of the default map.


## 9. Implementation notes (after build)
- Facts: `inside` was added (CP4.3 sets it); `GatedCheckpoint.flag_on_reach` sets a fact before the snapshot is taken (cp4_2 -> hatch, cp4_3 -> inside, cp4_4 -> escaped).
- The window sill is 0.8 m deep and the lintel 0.2 m thick so a standing player fits on the sill (found by the climb test).
- Power checks run at the end of the frame, so restoring a checkpoint node by node cannot trip the power-on.
- The chapter ends when every living player stands in `YardExit` with the keys and the badge taken.
- Not verified: real multiplayer, audio, the `farm_escape.gd` hook (builder D's file does not exist in this copy).

## 10. As-built: weak barriers, breakable doors, lit places (F1, 2026-12-13)
- **Weak barriers** (`WeakBarrier`): `BarnNorthPlanks` (the barn's north wall now has a 4.2 m gap closed by planks instead of a solid wall; the doors were never usable), `YardHayStack` (-19.5, 21), `GateCrates` (-12, 43). They are not in the navigation bake, so a monster may path into one and stand there; they break only in chapter 4 after 2 escapes in their zone (zone = nearest `zorka_points` marker), a charge at once, pushing 1.5 s. Saved in checkpoints (`broken`). None lies on a puzzle or exit path (test).
- **Doors:** barn wing doors and hatch, the five inner house doors and the cold door are `breakable`; Niche, Back, Cellar, Closet and the generator shed door are puzzle doors and never break. No plain door starts locked, so the farmer's 4 s break is dormant in play until a door is locked by a script.
- **Lit places:** `LitArea` per floodlight (7), the barn, the house and the cellar, lit only while their lamps are on (after power-on).
- Not verified: how the cow and the farmer behave at the planks on the real navigation mesh (stuck handling, escalation timing), the sounds of a breaking barrier.
