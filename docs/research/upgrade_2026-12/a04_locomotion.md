# A04. How everybody moves: own body, friends, NPCs, monsters

**Кратко (6 строк)**
1. Главная беда не в модельках, а в том, что у всех людей есть только «вперёд»: вбок и назад друзья бегут ногами вперёд и скользят, а на лестнице и крутом склоне игра включает им прыжок.
2. Обычный «шаг» 3,74 м/с у Алины, Данила и Киры играется бегом. С аккумулятором в руках и с великом рядом это бег в замедленной съёмке. Спринт – тот же самый клип, только быстрее.
3. Тимур хуже всех: у него старый скелет без стоп. Ноги скользят до 43 см за шаг, а в приседе носок уходит в пол на 15 см. Его надо пересадить на общий скелет.
4. С велика и на велик Арман переходит за один кадр, упавшие с велика друзья не падают, а едут на корточках. К дереву Арман уходит семенящим шагом (3,6 шага в секунду), хотя это его последний выход.
5. Лучше всех ходит великан на ферме: его ноги считаются от настоящей скорости. Но лестниц он не чувствует. Корова на пятиметровых ногах перебирает ими на 45 % быстрее, чем едет.
6. Самый дешёвый путь: два-три дня мелких правок в коде, затем процедурный слой (поворот таза по ходу, скрутка корпуса), затем около 15 новых клипов на общий скелет (сначала попробовать CC0-библиотеку), и Тимур на тот же скелет.

Audit of the code at commit 67033c4, 2026-12-28. Read-only: Godot and Blender were not started.

## 0. How this was checked

| Mark | Meaning |
|---|---|
| **[M]** | Measured. A Python script read the `.glb` files and worked out where each bone is in each frame (forward kinematics). Accuracy about 1 cm |
| **[C]** | Read in the code, file and line given |
| **[I]** | Inferred from [M] and [C] together. Nobody has watched it in the game in this audit |

I did not see the game move. Every [I] line needs one look in a capture before work starts on it (section 8 lists the captures).

## 1. What exists

### 1.1 Clips

| Actor | Skeleton | Clips | Really played in chapters 1-2 | Never played |
|---|---|---|---|---|
| Timur (`timur_skater.glb`) | Old rig: hips, spine, head, arms, thigh, shin. Hands with fingers were added later. **No foot, neck, chest or shoulder bones** | 10: idle, walk, run, crouch_idle, crouch_walk, jump, sit, carry, throw, interact | idle, walk, run, crouch, jump (one frozen pose), sit, carry | - |
| Alina, Danil, Kira (`char_p2/3/4.glb`) | `rig_human`: feet, toes, neck, chest, shoulders, five fingers | 24 | idle, walk, run, crouch_idle, crouch_walk, jump, bike_idle, bike_ride, hay_hide, locker_idle, idle_scared (only in the kill scene) | bike_mount, bike_dismount, caught, interact, talk, locker_enter, locker_exit, phone_check, hold_phone, hold_flashlight, climb_ladder. `climb_ledge` is wired, but no level of chapters 1-2 has a `Climbable` |
| Arman (`char_p5.glb`) | `rig_human` | the same 24, 3 of his own, and `p5_panic_run` in its own file | idle, talk, walk, panic run, bike clips | `p5_walk_away` and `p5_at_tree` (only the old N1 story asks for them), bike_mount, bike_dismount |
| Cashier | `rig_human` | 4: idle, talk, walk, counter | all | - |
| Farmer in chapter 2 | `rig_farmer`, 24 bones | 3 baked, not used there | `GiantStride`: worked out in code | farmer_idle, farmer_walk, farmer_lean |
| Cow, ordinary | 27 bones | 15 | idle, walk, trot, run and one-shots | - |
| Cow, stage 4 and 4.5 | 39 bones | 8 | run_spider, idle_spider, attack, scream, transform | **turn_spider_l, turn_spider_r** |
| Dog | 7 stiff pieces, no skeleton | none, code swings the legs | - | - |
| Herd cows | 6 stiff pieces | none, code swings the legs | - | - |

**Missing for everybody:** walk back, strafe left and right, start, stop, turn on the spot, fall, land, knocked down, get up, crawl, a jog and a sprint that look different, walk with a heavy thing.

**The four human bodies have the same clips to the last digit** [M]: idle, walk, run and crouch_walk of Danil, Kira and Arman differ from Alina's by 0.0000 m. That is bad for character, but good for cost: **one new clip serves five people**.

### 1.2 How clips are joined

- One `AnimationPlayer`, `play(clip, 0.15)` (`character_animator.gd:12, 600-601, 619-620`). No `AnimationTree`, no blend space.
- The new clip always starts from its first frame, whatever foot is on the ground.
- The clip is chosen by speed only, never by direction (`human_rig.gd:100-107`, `character_animator.gd:125-138`).
- On top come good layers in code: feet on uneven ground (`FootPlanter`), hands, trunk lean, head look.

### 1.3 Does the stride match the speed? [M]

Hips of `rig_human` stand 0.93 m high, legs are 0.83 m from hip to ankle.

| Who and when | Clip and rate | Foot goes back at | Body goes at | Slide | Steps per second | Step length |
|---|---|---|---|---|---|---|
| Alina, walk | **run** x0.83 | 3.72 | 3.74 | 0 | 2.5 | 1.50 m |
| Alina, sprint | run x1.16 | 5.17 | 5.20 | 0 | 3.5 | 1.50 m |
| Alina, crouch | crouch_walk x1.75 | 1.40 | 1.40 | 0 | **2.9** | 0.48 m |
| Alina, walking a bike | run x0.66 | 2.97 | 2.99 | 0 | 2.0 | 1.50 m |
| Alina, with a battery (x0.7) | run x0.58 | 2.6 | 2.62 | 0 | **1.75** | 1.50 m |
| Alina, reading the phone | walk x1.20 | 1.68 | 1.68 | 0 | 2.4 | 0.70 m |
| Alina, backwards | run **forwards** x0.62 | 2.8 the wrong way | 2.81 | **5.6 m/s** | 1.9 | - |
| Alina, sideways | run **forwards** x0.75 | 3.3 across the way | 3.37 | **about 4.7 m/s** | 2.2 | - |
| Timur, walk | walk x1.0 | 2.2 on average (0 to 3.1) | 3.74 | **1.5 m/s, 43 cm a step** | 2.4 | 1.56 m |
| Timur, sprint | run x1.0 | 4.5 on average | 5.2 | 0.7 m/s, 15 cm a step | 3.2 | 1.63 m |
| Timur, crouch | crouch_walk x1.0 | 0.8 on average | 1.4 | 0.6 m/s, 31 cm a step | 1.8 | 0.76 m |
| Arman, ordinary walk 1.5 | walk x1.07 | 1.50 | 1.50 | 0 | 2.1 | 0.70 m |
| Arman to his bike 2.2 | walk x1.57 | 2.20 | 2.20 | 0 | **3.1** | 0.70 m |
| **Arman to the tree 2.55** | walk x1.80 (the limit) | 2.52 | 2.55 | 0 | **3.6** | 0.71 m |
| Arman, panic run 4.8 | panic x1.0 | **about 9** | 4.8 | **about 4 m/s** | 3.5 | 1.36 m |
| Cashier to the counter 1.7 | walk x1.0 | 1.15 | 1.70 | 0.55 m/s | 1.6 | 1.08 m |
| Cow on long legs, 5.9 | run_spider x0.74, stride x1.45 | 8.5 | 5.9 | **2.6 m/s** | 3.7 | - |
| Giant farmer, any speed | worked out from speed | = body | - | 0 on flat ground | 2.3 at 5.4 m/s | 2.4 m |

Reading the table: the `rig_human` clips are honest. Going straight ahead, feet do not slide. Their weakness is **which** clip plays, not the clip.

`DRAWN_SPEED` for Timur (`character_animator.gd:14`) says 3.74 / 5.2 / 1.4. The clips do not do that. The numbers are the game's own speeds, not the clips' speeds.

## 2. Problems, worst first

Severity: **A** breaks the feeling, **B** clearly noticeable, **C** polish. Cost: S under a day of Claude work, M 1-3 days, L a week or more.

### L01. On stairs and steep ground a friend plays the jump (A, S) [I]

- **Player sees:** a friend going down to the cellar squats, floats up almost a metre and hangs there with bent legs while gliding down the stairs.
- **Cause:** "in the air" means "moves up or down faster than 1.6 m/s" (`character_animator.gd:11`, `human_rig.gd:103`, call at `character_animator.gd:616`). For a remote body the speed is measured from its place (`player_sync.gd:99`), so stairs count as air. The owner's own body is not hit, its vertical speed on a floor is 0.
- **Numbers** (angles [M], speeds computed for a walk):

| Ramp on the farm | Angle | Down | Up | Over 1.6? |
|---|---|---|---|---|
| house stairs, main part | 26 | 1.8 | 1.5 | down |
| hangar | 30 | 2.2 | 1.6 | down, up on the edge |
| cellar | 36 | 2.7 | 1.8 | both |
| house stairs, steep part | 42 | 3.4 | 1.9 | both |

- At a sprint every one of them is over 1.6 in both directions.
- The same happens for one or two ticks at each kerb the body is lifted onto (`player.gd:751`): the run starts again from its first frame.
- **Fix:** send one bit "on the floor" from the owner (`PlayerSync`), use it in place of the speed test. Keep 0.12 s of grace before the air pose.

### L02. Jump and fall (A, S now, M properly) [M + I]

- **Player sees:** in a jump a friend squats in the air, runs in the air at the top, squats again and lands. In a longer fall the body flies up out of its own place. In first person one's own legs come up into the view.
- **Cause 1:** the `jump` clip contains the whole jump: a squat for 0.25 s, then the **hips rise 0.90 m**, then the landing. The game lifts the body by another 0.9 m itself (`player.gd:69, 582`). The artist's own note warns about this (`p2/ASSETS.md`, point 5).
- **Cause 2:** the clip plays only above 1.6 m/s. A jump leaves at 4.2 m/s, so the clip runs for 0.27 s (only the squat), stops for 0.33 s at the top (run or idle in the air), then starts from the squat again.
- Timur's jump is one frozen pose for 0.5 s. That looks better than the "real" clip.
- There is no landing: from the air straight to idle or run in 0.15 s. The camera dips only after falls over 2 m, and that is a random shake (`player.gd:601`).
- **Fix now:** on `rig_human` hold the clip at 0.52 s and subtract its own hip lift. **Properly:** `jump_up`, `fall` (loop), `land_soft`, `land_hard`, all with the hips at their normal height.

### L03. Sideways and backwards the legs run forwards (A, M) [C]

- **Player sees:** a friend who backs away from the farmer, the most common thing in a horror game, runs forward with the legs and glides backwards. One's own legs do the same when looking down.
- **Cause:** `HumanRig.pick(speed, ...)` gets no direction; the body always faces the look (`body_turn.gd:41-54`).
- **Fix, cheapest:** turn the hips and legs towards the way of walking (up to 60-70 degrees), turn the chest back by the same angle, and for the back half play the clip backwards. The chest and head turns already exist (`InteractionDriver._plan_motion`, `HeadLook`). This works for all bodies and needs no new clip.
- **Later:** real strafe and back clips from a CC0 library.

### L04. Timur is a doll without ankles (A, M) [M]

- **Player sees:** Timur's shoes are nailed to his shins. The toes go through the ground and the feet skate, while Alina beside him jogs properly. He is the first character of the list, so many solo players look at his legs.
- **Numbers:** toe or heel under the floor: walk 6 cm, run 9 cm, crouch walk **15 cm**, crouch standing 13 cm. Slides: see the table. Shoulders and hips do not turn at all in his walk and run (0.0 degrees).
- **Cause:** the scan was hung on the first 11-bone rig (`art_source/characters/timur_skater/build_timur_skater.py`), and shoes are weighted to `shin`. `FootPlanter` only adds the height of the ground, it does not lift a toe that is already under it.
- **Fix:** run the same build with `rig_human` as the donor: feet, toes, chest, neck, shoulders. He then gets every clip of the others, and the second code path (sit, carry, bike planner for the old rig) can go. This replaces "needs art" in `docs/CHARACTER_AUDIT.md`, which is also out of date about his hands (he has fingers since 19 December).

### L05. There is no walk (A, M) [M + C]

- **Player sees:** friends never walk. In the quiet scenes everybody jogs with 1.5 m strides. Carrying a battery or walking a bike over the bridge, they run in slow motion. Sprint looks the same as "walk", only faster, so nobody reads "he is running from something".
- **Cause:** from 2.3 m/s the run is used (`human_rig.gd:52`). The game's walk is 3.74 m/s. People change from walking to running at about 2 m/s, so 3.74 really is a jog. Heavy load: 3.74 x 0.7 = 2.62. Bike: 3.74 x 0.8 = 2.99. Both are just above the border, so the run plays at 0.58 and 0.66 of its speed.
- Timur changes at 4.4 m/s and plays `walk` at the same moment, so two friends side by side move differently.
- **Fix:** three new clips: `jog` drawn for 3.7 (low arms, straight back, short steps about 1.2 m), `sprint` for 5.2-6 (lean, high knees, hard arms), `walk_loaded` for 2.6 (short, heavy steps; also for the bike). One border for all bodies.
- **Optional question for the owner:** lower the walk to about 2.6-2.8 m/s? It would make quiet places calmer and the sprint more valuable. It also makes every distance on foot 35 % longer, so it needs a test on the farm first. I do not propose to change it silently.

### L06. On and off the bike in one frame (A, M) [C]

- **Player sees:** Arman sits on the saddle, and in the next frame he stands beside a parked bike. In the normal course of chapter 1 he gets off three times near the team (station, after the bridge, thorns: `riverside_story.gd:653, 743`, `steppe_story.gd:589`) and gets on again as often. Whether a black cut hides one of them I did not check.
- **Cause:** `road_friend.gd:601-623` hides one bike, makes another and turns the riding off. No clip is played.
- Players: the model slides from the ground to the saddle in 0.3 s in a straight line (`character_animator.gd:519-534`). The hop that hides it exists only for Timur's rig (`interaction_driver.gd:205, 287`).
- `bike_mount` and `bike_dismount` (1.9 s each) lie ready in all five models and nobody plays them.
- **Fix:** play them at 1.5x for Arman, with the bike staying the same object. For players a short version of 0.7 s seen by the others; the rider's own camera may stay quick. The clip was drawn for a bike with saddle 0.90 m, bars 1.05 m: check it against our bike.

### L07. A fall from the bike is not a fall (A, M) [C]

- **Player sees:** at the farm fence, a scripted moment of the story, a friend is thrown off and then slides forward **on their haunches, stepping quickly**, for 1.3 s, and stands up in 0.15 s. The same after every crash.
- **Cause:** `Player.knock` only sets "crouched" for the others (`player.gd:682-699`, `stance.gd:44`, `walk_bike_zone.gd:48-53`).
- In first person it is better: the eye goes to 0.45 m and tips by 26 degrees. But there are no hands on the ground and no push to get up.
- **Fix:** clips `knock_forward` and `get_up` (or the limp pose of `KillPose` plus one get-up clip), one more replicated state "down", own hands on the ground while getting up.

### L08. Arman snaps between poses, and his last walk is a shuffle (A, S) [C + M]

- **Player sees:** the most important NPC changes from standing to walking to talking in one frame, spins on the spot to the new way in one frame, starts and stops at full speed. He goes to the tree to die with 3.6 tiny steps per second.
- **Cause:** `arman_npc.gd:241-243` calls `play()` with no blend. `scripted_mover.gd:29-35` and `road_friend.gd:204-205` put him on the new heading at once when a path starts. `steppe_story.gd:28` sends him at 2.55 m/s, "just short of a run", and the clip is at its limit of 1.8x.
- **Fix:** blend 0.2-0.25 s; turn first (0.3-0.5 s), then go; speed up and slow down over 0.4 s. Walk to the tree at 1.6-1.8 m/s for the first metres with the unused `p5_walk_away` (he waves and looks back), then faster once the fog has him. Mind the timing rule in the comment at `steppe_story.gd:26`.

### L09. Arman's panic run skates (B, S) [M]

- **Player sees:** when the bridge falls he runs like a cartoon: feet spin under him about twice as fast as he moves, and dip up to 13 cm into the deck.
- **Cause:** the clip was keyed with sine waves, without putting a foot on the ground (`build_panic_run.py`, thigh swing of 50 degrees each way). The foot goes back at about 9 m/s, the code believes 4.8 (`arman_npc.gd:25`). Both feet are in the air for most of the cycle, up to 28-31 cm.
- **Fix:** key it again with the feet solved to the ground at 4.8 m/s, or make it from the new `sprint` plus the arms and the look back.

### L10. A crouched friend is 1.35 m tall in a 1.1 m tunnel (B, M) [M + C]

- **Player sees:** in the tunnels under the farm and in the hole in the fence the friend ahead has their head inside the ceiling or the bars.
- **Numbers:** top of the head crouched: 1.31-1.39 m for all bodies. The capsule is 0.95 m (`stance.gd:7, 61`), tunnels are 1.1 m, the bars of the hole hang at 1.16-1.18 m (`farm_fence.gd:21-24`).
- The capsule was made lower for the tunnels, the pose was not. The story says "crawl", and the starved farmer does go on all fours there: next to him players look wrong.
- **Fix:** `crawl_idle` and `crawl` on hands and knees (top at 0.85-0.9 m), used when the ceiling is lower than 1.45 m. The test "how low is it here" already exists for the farmer (`FarmsteadFarmer.free_height`). In first person: hands come forward in turn at the bottom of the view.

### L11. Legs, sound and camera run on three clocks (B, S) [M + C]

| At | Legs | Footstep sound | Camera dips |
|---|---|---|---|
| walk 3.74 | 2.5 / s | **4.2 / s** (every 0.90 m) | 2.4 / s |
| sprint 5.2 | 3.5 / s | 4.2 / s (every 1.25 m) | 3.3 / s |
| crouch 1.4 | 2.9 / s | 2.2 / s (every 0.65 m) | 0.9 / s |

- **Player hears** a small person running beside a friend who takes long strides. Walk and sprint have the **same** number of steps per second, so running does not sound like running.
- **Cause:** `footstep_emitter.gd:11`, `camera_feel.gd:18` and the clip each count on their own. The comment "one step every 0.8 m" in `camera_feel.gd:17` is wrong: one full wave is 1.57 m.
- **Fix:** one step phase per body (metres walked / stride of the gait). Clip position, sound and bob all read it. The `stepped` signal then also places the sound at the foot. The noise monsters hear must keep its radius; the number of noises per second changes, so check the hearing tests.

### L12. Every floor sounds like concrete (B, S-M) [C]

- **Player hears** the same hard step on grass, straw, planks, corn ground and the metal catwalk.
- **Cause:** a floor says what it is made of with the `surface` metadata (`footstep_emitter.gd:127-131`). In the whole project only old levels set it (`n1_world.gd:59`, `n2_field.gd:91`, a test level). The three maps of chapters 1-2 set none in code or scene files, and the four big map `.glb` files carry no extra data that could do it [M]. Seven recorded sets, six variants each, are in the game and unused.
- It also switches off a game rule: metal x1.5, hay x0.6 for how far monsters hear.
- **Fix:** a table "collider name to surface" for the three maps, set when the level loads (`env_farm_ground` grass, `farm_barn` wood, `farm_hangar_catwalk` metal and so on). For big mixed meshes use the material of the triangle that was hit.
- The change makes monsters hear differently, so mention it in the playtest notes.

### L13. No start, no stop, no turn (B, M) [C]

- **Player sees:** a friend is a statue, then at full run 0.3 s later. When they look round, the whole figure turns like on a plate, with still legs.
- **Cause:** full speed in 0.31 s, stop in 0.27 s (`player.gd:73-74`), and during it idle, walk and run change in 0.15 s each from their first frame. Standing, the body follows the look at 229 degrees a second with the idle clip (`body_turn.gd:12`).
- **Fix:** walk and run in one blend with a common phase; the lean on start and stop is already there, make it stronger (`ACCEL_LEAN`). Turning: lift the feet one after another by code (a 45 degree turn = one step), or two clips `turn_l`, `turn_r`. Same helper for Arman and the farmer.

### L14. Four people, one body language (B, S) [M]

- **Player sees:** friends stand and breathe in step, walk in step, and all hold the back like a board.
- **Numbers:** in the run the shoulders turn 3 degrees each way, the pelvis never tips (0.0 degrees). Every body starts `idle` at frame 0 (`character_animator.gd:157`).
- **Fix:** start idle at a random place and rate (0.93-1.07); add by code at the step phase: chest turn 6-8 degrees against the hips, pelvis drop 3-4 degrees, a small head delay. One small table per person: Danil wide and heavy, Kira light and narrow, Alina quick, Timur loose shoulders. The taste numbers need a look on screen.

### L15. The cow's giant legs go too fast (B, S) [M + C]

- **Player sees:** a creature 4 m up runs with quick insect steps, and the claws slide on the road. It looks light.
- **Cause:** the clip covers 8 m/s with her own legs. On the long legs each stride is made 1.45 times longer (`zorka_leg_growth.gd:23, 96`), but the playing rate is still counted for 8 (`zorka_form.gd:183`, `zorka_clips.gd:76`). At 5.9 m/s the claws go back at 8.5 m/s.
- **Fix:** nominal speed x `lerp(1, STRIDE, share)`: the rate falls from 0.74 to 0.51. Then raise STRIDE to 2.0-2.2 for slower, longer steps (about 2 per second), and tie the step sound and camera shake to the existing `stride` signal.
- Below 4 m/s she has no walk at all: the run plays at half speed. One slow stalking clip, or longer pauses by code, for the moments when she stands over the corn.

### L16. The giant does not feel stairs (B, M) [C + I]

- **Player sees:** the farmer comes up the stairs of the house with one foot inside the steps and the other in the air.
- **Cause:** `GiantStride` puts both feet on one flat floor at his origin. A foot goes 0.75 m ahead and behind; on the house stairs (26-42 degrees) the ground there is 0.37-0.67 m higher or lower. `FootPlanter` is used only for players (`character_animator.gd:163`).
- **Fix:** two rays, one per foot, in `_pose_leg`: add the height of the ground, drop the hips to the lower foot. The method is the one of `FootPlanter`.
- Also: he is lifted onto steps of 0.22 / 0.42 / 0.62 m in one tick (`farmstead_farmer.gd:434-445`). Smooth the drawn body over 0.15 s.
- **Small:** when he looks round he turns with still feet (`farmstead_farmer.gd:677`). Use the turning helper of L13.

### L17. The cashier skates to his place (B, S) [M + C]

- **Player sees:** right after the best scare of the station he goes to the counter with feet slower than the floor, and turns corners like a chess piece.
- **Cause:** he moves at 1.7 m/s, the clip is for 1.15 and plays at 1.0 (`cashier_scare.gd:38, 254`). The heading comes straight from the line (`path_walker.gd:39`), and his way has several corners.
- **Fix:** rate 1.45, or better go at 1.2 m/s (heavier, more unpleasant; his way of about 12 m then takes 10 s instead of 7, so check that the talk still fits); turn the heading with a limit of 4-5 rad/s.

### L18. The dog has four sticks (B, M) [M + C]

- **Player sees:** the only warm creature of the game walks like a wind-up toy. Legs without knees, no neck, "sitting" is the hind legs turned under a tipped body.
- **Numbers:** at a walk a paw travels 0.19 m while the body goes 0.31 m; beside a bike 0.67 against 0.90. 13 degrees of swing at a walk.
- **Cause:** 7 stiff pieces, `stray_dog.gd:518-543`.
- **Fix:** a small skeleton (spine 3, neck, head, tail 2, legs with 3 bones) and 7 clips: walk, trot, gallop, sit, lie, eat, sniff. For little money: cut each leg at the knee and add neck and ear movement in code (S), which gives perhaps half of the effect.

### L19. Frightened friends stand calmly (B, S) [C]

- **Player sees:** at the tree, after the tape, with the fear at 60, friends stand like at a bus stop.
- **Cause:** `idle_scared` (3 s loop, bent knees, hands up) exists in every human model and plays only in the kill scene (`kill_body.gd:13`).
- **Fix:** use it in place of `idle` when fear is over 45 or a monster hunts within 25 m, and look round now and then. The fear of a remote player may need one small replicated number: check first.

### L20. Waking up like a plank (B, M) [C]

- **Player sees:** a friend saved from a dream rises from the floor in one piece, straight as a board, round the heels, in 1.7 s.
- **Cause:** `_lie` turns the whole model by 90 degrees (`character_animator.gd:360-378`).
- **Fix:** the same `get_up` clip as in L07, played from "lying on the back".

### L21. Kerbs jolt the view, landings do not (B, S) [C]

- **Player feels:** at a kerb, a threshold or a stone the picture jumps by up to 30 cm in one tick; after a jump of 0.9 m nothing happens at all.
- **Cause:** `player.gd:751` lifts the body at once and the eyes follow the body directly (`player.gd:615-616`). Farm stairs have ramps, so they are smooth. Landing: only the shake over 2 m. Crouching goes at an even 4 m/s without easing (`stance.gd:51`).
- **Fix:** keep the step height as an offset of the eye that goes to 0 in 0.12 s; a dip of 3-6 cm on landing by the speed of the fall, back in 0.25 s; ease the crouch. All of it under the existing "head bob" setting.

### L22. Running feels calmer than walking (C, S, owner decides) [C]

- The bob is 1.5 cm at a walk and **0.6 cm at a sprint** (`camera_feel.gd:13-14`), the field of view stays the same, there is no side movement. That was done on purpose, because the camera "jolted" (`docs/CHARACTER_AUDIT.md`).
- The jolt probably came from the size and from the clock that did not match the steps. After L11 try: 1.0 cm up and down, 0.6 cm sideways, 0.3 degrees of roll at a sprint, +4 degrees of view over 0.3 s. Keep it behind the setting.

### L23. Small things (C, S each)

| Id | What | Where | Fix |
|---|---|---|---|
| L23a | The head turns up to 50 degrees on one joint, the neck stays | `head_look.gd:72-80` | Give the neck 40 %. `SittingPose` does it already |
| L23b | Feet follow the height of a slope but not its tilt | `foot_planter.gd:52-57` | Turn `foot` by the normal of the hit (after L04, for everybody) |
| L23c | The own thing in the hand does not move at all while walking, it is glued to the glass | `held_hands.gd` has only the "shaken torch" movement | 4-6 mm at the step phase of L11. Belongs to the hands audit, named here because it needs the same clock |
| L23d | The cow's turning clips are never used, she turns with still legs | `zorka_clips.gd:187-199` | Play `turn_spider_l/r` over 40 degrees |
| L23e | Herd cows slide when they move slowly (0.24 m of leg for 1.31 m of way at 0.8 m/s) | `limb_animator.gd:92-102` | Mostly they stand. Raise the swing at low speed |

## 3. Who looks like a puppet, and why

| Actor | Plainly | Why | Cheapest cure |
|---|---|---|---|
| **Timur** | A wooden doll on skates | No ankles, no turning trunk, clips not made for his speeds | New rig (L04). Nothing smaller helps |
| **Alina, Danil, Kira** | Good straight ahead, a sliding cut-out in every other direction | Only forward clips; jump on stairs; no start, stop or turn | Code: L01, L03, L13. Then clips |
| **Own body** | Same legs, seen when looking down | The same | The same, plus L21 |
| **Arman** | An actor who teleports between poses | No blending, one-frame turns, bike in one frame | Code: L08; clips that exist: L06 |
| **Cashier** | A chess piece with a good face | Wrong rate, corners | Code: L17 |
| **Bench couple** | Fine | They sit, hold hands, nod while they speak | Leave |
| **Dog** | A wind-up toy | Stiff pieces | Small skeleton (L18) |
| **Farmer (giant)** | The best mover of the game: weight, both feet, stoop, crawl | Worked out from real speed | Only stairs and turning (L16) |
| **Cow, ordinary** | Good: clips match their speeds within 3 % | Rigged clips | Leave |
| **Cow, 4.5** | Terrible shape, light feet | Rate not told about the longer stride | One line, then tune (L15) |
| **Herd** | Toys, but they stand in the dark | Stiff pieces | Leave |

## 4. Which approach is cheapest

| Approach | Good for | Weak at | Cost | Verdict |
|---|---|---|---|---|
| **Fix the choice and the clock in code** | L01, L08, L11, L12, L15, L17, L19 | Makes no new movement | S each | **First. The most effect per hour** |
| **Procedural layer on top** (hips turned to the way, trunk, steps on the spot, foot tilt) | L03, L13, L14, L16, for all actors at once | Needs tuning by eye | M | **Second** |
| **CC0 clip library, baked onto `rig_human` in Blender** | Jog, sprint, strafe, back, fall, land, knock, get up, crawl | Bones must be mapped once; style may be too "gamey" | M for the converter, then about 1 hour a clip | **Third, try on 3 clips first** |
| **Own clips from a Blender script** | Bike, loaded walk, crawl under the fence, things no library has | Sine keys look like sine keys: see the panic run (L09) | 2-4 hours a clip, more to make it good | For what the library lacks |
| **Godot's own IK nodes** | `TwoBoneIK3D` came with Godot 4.6 | Our own solver works and is tested | - | No need to change |
| **Physics ragdoll** | Deaths, falls | Network sync, does not get up | L | Not now |

About the library: the [Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html) is CC0, more than 120 clips, with FBX, GLB and Blend files; its page names movement in 8 directions, jog, sprint, crawling and deaths. A [second part](https://quaternius.com/packs/universalanimationlibrary2.html) adds 130 more. **Not verified:** which clips are in the free part, and whether there is a "knocked down" and a "get up". Check the list before planning on it, and write the source into the credits file. Godot IK: [article of the engine team](https://godotengine.org/article/inverse-kinematics-returns-to-godot-4-6/).

Why one clip file is enough: all five human bodies have the same skeleton. The way to add a clip without exporting the models again is already in the game (`arman_npc.gd:252-260`): a small `.glb` with the clip goes into the animation library at start.

## 5. The new clips, in order of need

| # | Clip | Drawn for | Used by |
|---|---|---|---|
| 1 | `jog` | 3.7 m/s | all four, Arman |
| 2 | `sprint` | 5.4 m/s | all four, Arman (with his panic arms) |
| 3 | `fall` loop, `land_soft`, `land_hard` | - | all |
| 4 | `knock_forward`, `get_up` | 1.0 s and 1.2 s | fence, crashes, waking up |
| 5 | `crawl`, `crawl_idle` | 1.4 m/s, under 0.9 m high | tunnels, the hole in the fence |
| 6 | `walk_loaded` | 2.6 m/s | battery, wheel, canister, bike by the bars |
| 7 | `walk_back`, `strafe_l`, `strafe_r` | 2.8 and 3.4 m/s | only if the turned hips of L03 do not look good enough |
| 8 | `turn_l`, `turn_r` | 90 degrees | all, Arman |
| - | `bike_mount`, `bike_dismount`, `idle_scared`, `talk`, `p5_walk_away` | **exist already** | L06, L08, L19 |

## 6. Order of work

1. **Quick repairs, 2-3 days, code only:** L01, L02 (hold the pose), L08, L11, L12, L15, L17, L19, L14 (idle out of step), L21. After this nobody flies on the stairs, Arman stops snapping, steps sound like steps.
2. **The layer, 2-3 days:** L03 and L13 with one step phase for everybody, then L14 trunk, L16 stairs for the giant.
3. **Timur, 2-3 days:** L04. Before the clips, so that they are made once.
4. **Clips, about a week:** the converter and 3 test clips, look, then the list of section 5. With them L02 properly, L05, L07, L09, L10, L20.
5. **The bike, 1-2 days:** L06.
6. **The dog, 2 days:** L18.

If there is time for one thing only: step 1.

## 7. How to know it is done

- `jump` is never the current clip while the body is on the floor: a test walks a remote body down each of the four ramps of the farm.
- In every gait and in 8 directions a planted foot moves less than 0.3 m/s over the ground.
- No sole is more than 2 cm under the floor in any clip (the script of this audit can do both checks on the `.glb`, without Godot).
- A step is heard within 50 ms of the foot coming down.
- Crouched under 1.1 m, no vertex of the head is above 1.05 m.
- The owner watches a 40 s film of four friends and Arman without being told what changed, and says who still looks wrong.

## 8. What to capture before starting

New states for `tools/capture_character_audit.gd`, for Timur and Alina: walk left, walk back, down a 36 degree ramp, jump (12 frames), thrown off at the fence, turn on the spot, crouch under 1.1 m, with the battery. For the others: Arman getting off at the station, his walk to the tree, the cow of 4.5 from the side, the farmer on the house stairs.

## 9. Not checked

- Nothing was seen in motion. L01, L02 and L16 are worked out from code and clips.
- How the pickup's getting in and out looks (`TruckClips`), the kill scenes, the carrying on the shoulder, the dreams' figures.
- Steam delay on bodies: only the 0.1 s buffer was read (`net_interpolator.gd:6`).
- Sound: nobody listened. The numbers of steps are counted from the code.
- What the free part of the CC0 library holds.
- Chapters 3 and 4.

## 10. Corrections to older documents

- `docs/CHARACTER_AUDIT.md`: "no foot sliding" is true only straight ahead and only for `rig_human`. Timur has fingers now, but still no feet.
- `docs/MOVEMENT_CONTROLS.md`: crouched eye height is 0.82 m in the code, not 0.95.
- `docs/ART_AUDIO.md:189` already lists strafe, back, fall and land as needed. They were never made.
