# A01. First-person hands and light items: the state machine (audit, 2026-12-28)

**Кратко (RU)**
1. Главная причина «фонарик выскакивает снизу и падает вниз»: в игре ДВА фонарика. Тот, что в руке, по F мгновенно исчезает, а его копия вылетает от бедра; при выключении копия перепрыгивает в ЛЕВУЮ руку и падает, а первый мгновенно возвращается в правую.
2. Вещь почти никогда не едет в руке: рука идёт своим путём, вещь летит к ней от бедра отдельно (зазор 10–17 см), и на экране весь путь виден всего 4–5 кадров.
3. Телефон слева «искажается» из-за одной ошибки: для левой руки не отзеркален наклон большого пальца, поэтому рука держит телефон сверху и рукав закрывает пол-экрана. Чинится быстро.
4. Подбор, бросок на землю, еда, питьё, выбрасывание мёртвого фонарика идут без движения руки: вещь просто исчезает или появляется. Звук подбора и фонарика один: щелчок выключателя.
5. Найдена ошибка сети: у гостя мёртвый фонарик на чужих экранах остаётся в руке навсегда и не удаляется из его рюкзака.
6. План: сначала 8 быстрых правок (примерно день), потом одна машина состояний на две руки: левая для света и телефона, правая для вещей и камеры. F становится щелчком кнопки, а не «достать и убрать».

---

## 0. How this was checked

| Mark | Meaning |
|---|---|
| **[film]** | I looked at rendered frames. The coordinator's tool `tools/capture_hand_film.gd` had already filmed these cases on 28.12 at 01:22 (`D:/CowHorror-scratch/film/*.jpg`, 15 cells a second). I did not start Godot |
| **[code]** | Read in the code at commit 67033c4, the consequence follows from the lines named. Not seen running |
| **[calc]** | Worked out from the constants with a small script. Where the idle hand hangs is my estimate |
| **[guess]** | Judgement, needs a playtest or the owner's eye |

All paths are inside `D:/CowHorror/.claude/worktrees/p23-station/` (the same commit as main).

**The task and some documents are out of date:**
- There is **no hotbar 1-4 and no wheel switching** any more. The game has one hand + a backpack of 6 + the camcorder strap + a phone and a lighter outside it (`game/items/inventory_model.gd:1-19`). Digits work only while the backpack is open (`ui/hud/backpack_panel.gd:112`). The wheel only zooms the camera (`inventory.gd:72-75`). The actions `slot_1..slot_4` in `project.godot:97-116` are read by nobody.
- `docs/MOVEMENT_CONTROLS.md` §5 says 12 minutes of battery and a "last-ditch beam". The code: 270 s, then thrown away (`flashlight.gd:12, 29`).
- `docs/MECHANICS_AUDIT.md` MA-35 says teammates see a low battery flicker. They do not: see H08.

---

## 1. Why the owner sees "it hops in from below and falls down out of the hand"

Five separate causes add up. The first one is the big one.

### Cause 1. Two flashlights exist (the bug) [film] [code]

- The flashlight you picked up is a `WorldItem` in the right hand.
- The flashlight that "shines" is a second model, `HandTorch`, built by the body (`character_animator.gd:199-220`).
- F does not press a button on the first one. It swaps the two:

| Moment | What the code does | What the player sees |
|---|---|---|
| F, on, frame 0 | `world_item.gd:107` + `:132-133` hide the held one at once. `player_sync.gd:139-140` says the hand is empty. The right arm's weight goes from 1 to 0.07 in one tick. The beam is already on (`flashlight.gd:151`, `:387-389`) | The flashlight and the hand vanish. Light comes out of nothing |
| 0 to 0.18 s | `HandTorch` starts at `HeldPose.POCKET`, the right hip (`held_pose.gd:16`, `held_hands.gd:212`) | An EMPTY open hand rises first (film `f_once`, cell 6) |
| 0.18 to 0.25 s | The model catches up with the hand | The flashlight jumps up into the palm from below |
| F, off, frame 0 | The held one is visible again at full draw: `_draw` never left 1 (`world_item.gd:103` runs before the visibility test). An item is now in the right hand, so `torch_side()` answers LEFT (`held_hands.gd:59-64`) | **Two flashlights at once.** The left arm pops up fully in one tick with the copy in it |
| 0 to 0.25 s | The copy goes to the pocket, always the RIGHT hip, also from the left hand (`held_hands.gd:212`: `POCKET` is not mirrored) | The copy drops out of the left hand and slides across the body (film `f_once_side`, cells 20-22) |

This is the usual case: the first thing picked up goes into the free hand (`inventory_model.gd:62-65`).
When the flashlight is in the backpack there is only one model, and the hop and the fall remain (causes 2-4).

### Cause 2. The thing does not travel in the hand [film] [calc]

`HeldHands.plan` gives the arm the FINAL hold point and only fades its weight (`held_hands.gd:113-116`).
`HeldHands.place` moves the thing along a straight line from the hip to wherever the hand is now (`:202`, `:212`).
Two different paths, two different curves. They meet only at the end.

| Time of 0.25 s | Thing is this far on its way | Gap between palm and thing |
|---|---|---|
| 0.05 s | 31% | about 13 cm |
| 0.10 s | 57% | about 17 cm |
| 0.15 s | 78% | about 12 cm |
| 0.20 s | 93% | about 5 cm |
| 0.25 s | 100% | 0 |

In the left hand the gap is larger, 25 to 50 cm, because the path starts at the other hip.
The film of the lighter shows it best: an open hand is already up, the lighter arrives under it (`lighter`, cells 6-7).

### Cause 3. Almost the whole way is off screen [calc] [film]

- Field of view 75 degrees. The front of the flashlight enters the picture at 0.18 s, the palm at 0.22 s, everything stops at 0.25 s.
- So the visible part is **4 to 5 frames at 60 fps**, for the flashlight and for a bottle alike (a bottle is quicker, but taller).
- The final palm stands at 81% of the way from the middle to the bottom edge, so there is little to see of the hand itself.

### Cause 4. The way back is the way in, played backwards [code]

`ease(x, 0.6)` starts fast and brakes. Reversed, it starts slowly and speeds up: **that is the curve of a falling object**.
The hand opens at the same time (the finger weight fades with the same number), so the eye reads "dropped", not "put away".
The flashlight also keeps pointing straight ahead the whole time, like on a lift: it never tips.

### Cause 5. F means "take out AND switch on", without any brake [film] [code]

- `Flashlight.toggle()` (`flashlight.gd:132-152`) has no cooldown, no queue and no "it is still moving".
- Key repeat is not the problem: an echo is ignored by `is_action_pressed` (`:106`). Every real press flips everything.

| Presses a second | What the draw amount does | What is seen |
|---|---|---|
| up to 4 | 0 to 1 | full hop and fall every time |
| 5 | 0 to 0.8 | the tip peeks over the edge and falls back |
| 6 to 10 | 0 to 0.4-0.67 | never arrives: the light strobes from nowhere, an empty hand twitches at the edge (film `f_spam`) |

- With the flashlight held it is worse: at 7-8 presses a second the held one blinks in and out of existence.
- The own body jumps 14 cm forward and back in 0.07 s, because `_holds_up()` flips at 0.5 (`character_animator.gd:336-337, 426-429`). It shows when looking down.
- 10 presses a second is 5 full-screen flashes a second. The usual photosensitivity limit is 3 a second.

---

## 2. Full table: thing x event

Common numbers: pocket things 0.25 s (`character_animator.gd:39`), items 0.20 s (`world_item.gd:25`), linear amount through `ease(x, 0.6)`, straight line, start at the right hip.

### 2.1 Take out and put away

| Thing | Hand | Path and time | Hand seen on the way | Light and sound | Verdict |
|---|---|---|---|---|---|
| Flashlight, held in the hand (F) | right; the copy falls from the left | vanishes, hop 0.25 s; back: instant + a falling copy | empty hand first | beam and click at frame 0, 0.18 s before the thing is seen | broken |
| Flashlight from the backpack (F) | right, or left with an item | hop 0.25 s, fall 0.25 s | empty hand first | same | bad |
| Lighter (L) | same | same. The lid is already open when it arrives | empty hand first | lid sound at frame 0; first strike at 0.55 s, well timed (`pocket_lighter.gd:158`) | timing good, path bad |
| Phone, shine (F without a flashlight) | same | same | same | light and "switch" at frame 0 | bad |
| Phone, read (Q) | same | hip straight to the face, 0.28 s | yes, big | **the view zooms 75 to 48 degrees at once, before the phone is there** (`pocket_light.gd:72`, `camera_feel.gd:70`) [film `q_once`, cells 5-7] | right hand good at the end, left hand broken (H02) |
| Camcorder (Z) | right | 0.2 s from the hip, then 0.44 s to the face, 0.36 s to the eye. Reversible at any point | yes | `cam_open` at frame 0, `cam_close` at the right place (`camera_strap.gd:269`) | **the best one in the game**; only the first 0.2 s is the old hop, and it starts at the pocket, not at the strap where it hung |
| Item from the backpack | right | hop 0.20 s | empty hand first | no sound at all | bad |
| Item put away | right | falls 0.20 s | arm drops in one tick | no sound | bad |

### 2.2 Direct switch to another thing

| From, to | What happens | Verdict |
|---|---|---|
| Item to item (backpack) | `_hands.item` changes in one tick (`character_animator.gd:434-441`). The old one sinks alone without a hand, the new one rises on the same line at the same time: they pass through each other. The arm snaps from 1 to 0.08 | bad |
| Flashlight to phone (Q) | with the flashlight held: the copy pops into the left hand and falls (film `f_then_q`, row 3), the phone comes to the left hand. **Closing the phone does not bring the light back**: the player stands in the dark and has to press F | broken |
| Lighter to flashlight (F) | lighter down 0.25 s, new model built, up 0.25 s; the beam is on from frame 0, so 0.43 s of light without a lamp | bad |
| Phone to camera (Z) | waits for the phone: `_raise_next` (`camera_strap.gd:301`) | logic good |
| Camera to phone (Q) | waits for the camera: `_after_camera` (`pocket_light.gd:70`), up to 1.0 s with no sign that the key was heard | logic good |
| An item comes into the right hand while the right hand has a lit flashlight | `torch_side()` flips as soon as `draw > 0`: the flashlight **teleports from the right hand to the left** in one tick, and back when the item goes | broken |
| Two flashlights carried | F takes the FULLEST, not the one in the hand (`inventory.gd:212-217`): the yellow one in the hand turns into the army one | confusing |

### 2.3 Spam (ten presses)

| Key | Limit | Seen | Heard | Network |
|---|---|---|---|---|
| F | none | strobe, twitching hand | 10 clicks, only for the owner | state in the 30 Hz packet: fine |
| L | none, but it never lights (the strike clock restarts, `:158`) | hand twitches | open/close/open... | a reliable RPC for each press |
| Q | none | **the whole view pumps 75-48-75** | clicks | a reliable RPC for each press |
| Z | none, but `lift` is continuous | smooth back and forth | `cam_open`/`cam_off` for each press | request + broadcast for each press |
| G | one item | nothing after the first | - | - |
| Left button on food | the item is gone after the first | - | - | the host checks it |
| Left button, a throw | `_throw_pending` guards it (`inventory.gd:405`) | good | - | - |

### 2.4 Interrupted half way

| Case | Now |
|---|---|
| Same key during a draw | turns round at once from where it is; direction flips in one frame. No jump, but a jerk |
| Another light during a draw | old one down first, then the new one: right |
| E (door, button) with an item right and a light left | `needs_torch_hand()` (`interaction_driver.gd:280`) pulls the light out of the left hand: **it falls to the right hip, the left hand works the door 1.08 s, the light hops back**. At every door. The beam stays on all the time |
| Burning lighter in that case | goes into the pocket still burning [code] |
| Drop during a draw | the thing appears before the chest wherever it was |
| Throw, thing taken away meanwhile | checked again at the release (`inventory.gd:422-427`): good |

### 2.5 Body states

| State | Flashlight | Lighter | Phone | Camera | Item |
|---|---|---|---|---|---|
| **Heavy thing in both hands** | goes out with a click, message: good. But the model disappears in one frame (`torch_side()` = -1) | same | same | "hands full": good | what the hand held waits unseen and comes back: good |
| **Canister in one hand** | refused as "both hands", though the left hand is visibly free. The owner's rule; it only looks odd | same | same | same | - |
| **Hidden in a cupboard** | off, falls away. F does nothing and **says nothing** | same silence | same silence | **bug: Z makes the opening sound and marks it as out, nothing is seen** (`_request_raise` does not ask about hiding, `:142-157`; `hands_free()` is false, so `_draw` stays 0). It then jumps up when you climb out | goes to the pocket, comes back: good |
| **Riding a bike** | works, the hand leaves the bar smoothly: good | works | works | "you are driving": good | pocket: good |
| **Walking a bike** | **beam and no flashlight** (`hands_free()` false, `toggle()` does not ask) | **orange light, strikes heard, no lighter** | **the view zooms, digits and mouse are captured, no phone is seen** | as in a cupboard | pocket |
| **In the pickup** | same as walking a bike | driver: headlights, good; passenger: as walking a bike | same as walking a bike | driver refused; passenger as in a cupboard | pocket; the document promises throwing out of the window |
| **Running** | no change: the thing is nailed to the picture | flame bends: good | cannot run: good | goes back to "before the face": good | nailed to the picture |
| **Crouched** | not checked: the own body stands 40 cm behind the camera (`:33`), the arm is 0.66 m long, it may not reach. Film it | same | same | same | same |
| **Wall ahead** | hand lowers. **Not smoothed**: one ray each tick. Turning past a post at 0.5 m throws the hand 55 cm down in one tick, then back [calc]. A teammate walking past does the same (the ray uses the player's whole mask, `held_pose.gd:51-53`) | same | reading: ignored, good | ignored, good | same |
| **Looking down** | from 20 degrees down the hand sinks, at 49 it is at the hip. The beam still comes from the eyes, so light without a lamp when you look for things on the ground | same | same | fine | sinks: good |
| **Empty** | 1.6 s, then a copy flies off by itself. No arm movement. **The one in the hand still sinks to the pocket for 0.25 s: two again** (`flashlight.gd:283-296`, `held_hands.gd:205`) | two dry strikes: a lovely detail. Then the same double (`pocket_lighter.gd:243-246`) | never | - | - |

### 2.6 The world to the hand and back

| Event | Now | Seen |
|---|---|---|
| **Pick up** (E) | the thing leaves the table at frame 0 (`interactor.gd:65-74`, `world_item.gd:385-401`), the hand needs 0.22 s to get there (`pose_planner.gd:277`) | the thing vanishes, the hand grabs air, the thing flies from the HIP to the reaching hand |
| Pick up, hand full | goes to the backpack | it vanishes; no movement at all |
| **First pick-up of each kind**, standing still | inspection opens at once (`item_inspect.gd:203-212`) | the thing jumps from the table to the middle of the screen, floats there **with no hand**, while an empty fist stays at the right (the arm still holds the hidden item). Closing: it pops into the fist |
| **Drop** (G) | placed 0.55 m before the chest, turned to the world's axes (`inventory.gd:398`, `world_item.gd:417`) | jumps 20-25 cm to the middle of the screen, stands upright in the air, falls. The arm is gone in the same frame [film `drop`, cell 15] |
| **Throw** | arm swings, leaves the hand at 0.22 s: good | flies without any spin and snaps upright (`:417, :420`). A tap shorter than 0.2 s makes the arm twitch back for nothing (`inventory.gd:113-115`) |
| **Eat, drink** | consumed at once (`shop_service.gd:70`) | the bottle blinks out of the hand, a UI "click", a text line. No sip, no bite, no wrapper |
| Battery into a flashlight | same (`inventory.gd:490`) | same |

---

## 3. Problems, worst first

### H01. Two flashlights: F swaps the real one for a copy
- **Where:** `world_item.gd:107, 132-133`; `player_sync.gd:139-140`; `held_hands.gd:59-64, 212`; `character_animator.gd:432-448`.
- **Fix now:** the thing in the hand IS the lamp. If `flashlight.item` is the held item: do not hide it, do not build `HandTorch`, only switch the beam and light its lens. `best_torch()` prefers the held one while it has charge.
- **Result:** in the most common case F becomes a pure click with no movement. This one change removes most of what the owner describes.
- Cost S.

### H02. The phone in the left hand: a sleeve over half the screen
- **Seen:** [film `bottle_f_q`, row 5; `f_then_q`, row 4]. In the right hand the same phone looks good [film `q_once`].
- **Cause, found in the data:** `item_grip.gd:209` uses the table's `along` as it is for both hands. `faces` and `UPTURNED` are mirrored, `along` is not. The baked book shows it:

| Grip | Thumb, right | Thumb, left | Mirrored? |
|---|---|---|---|
| flashlight | 0.51, -0.13, -0.85 | **-0.51**, -0.13, -0.85 | yes |
| lighter | 0.14, 0.84, 0.52 | **-0.14**, 0.84, 0.52 | yes |
| phone | 0.42, 0.91, 0 | **+0.42**, 0.91, 0 | **no** |

  So the left fingers point down and to the right, and the forearm has to come from ABOVE the phone.
- **Fix:** `thumb = side_way(along, side)`, bake `phone` again (`tools/hands/bake_grips.tscn -- phone`), add a test that the left axes are the mirror of the right ones for every kind that has a left grip. The phone is the only thing with `along` and a left grip.
- **Second part of the "distortion":** the zoom to 48 degrees also magnifies whatever the right hand holds by 1.7 and pushes it over the edge. While the phone is read, lower the right hand, and start the zoom only when the phone is over half way up.
- Cost S.

### H03. Things do not travel in the hand
- **Where:** `held_hands.gd:113-116, 184-212`; `world_item.gd:112-118`; `held_pose.gd:16, 81-83`.
- **Fix:** the hand goes to the pocket, closes, and comes back WITH the thing. The thing is always placed by the palm. See section 4.
- Cost M.

### H04. F is "take out and switch on" in one, with no brake
- **Where:** `flashlight.gd:132-152`.
- **Fix:** a click is a click. Tap F: the thumb presses, the beam changes, the flashlight stays in the hand. Hold F for 0.35 s: put away. At least 0.17 s between two changes of the beam (3 flashes a second).
- Cost S together with H01, the rest with section 4. The new meaning of F needs the owner's yes.

### H05. Picking up: the thing vanishes and comes from the hip
- **Where:** `interactor.gd:65-74`; `world_item.gd:385-401`; `item_inspect.gd:203-212`.
- **Fix:** the thing stays on the table for the eye until the palm is there (0.18-0.22 s), then moves with the hand. For the backpack: hand to the shoulder, out of sight. Inspection starts from the hand and the hand holds the thing.
- Cost M.

### H06. Eating, drinking, a new battery: the thing blinks out of existence
- **Where:** `shop_service.gd:58-91`; `eat_tool.gd:11-13`; `inventory.gd:474-502`.
- **Why it matters:** food and water are what a player can DO against fear. It should be a small ritual, and it has no body.
- **Fix:** drink: 0.35 s to the mouth, the view tips up 6-8 degrees, two or three gulps, 1.2 s in all, the effect at the end, the empty bottle is tossed aside with `ThrownAway`. Snack: tear, two bites. It can be broken off, and then nothing is used up. Real sounds in place of "click".
- Cost M.

### H07. The light jumps between hands, and every door knocks it out
- **Where:** `held_hands.gd:59-64`; `interaction_driver.gd:270-281`.
- **Fix:** each hand has its job: LEFT for light and phone, RIGHT for items and the camera. Grips for exactly these pairs are already baked. For a door or a button the right hand goes with the thing still in its fingers; the light never leaves the left hand.
- Cost M (part of section 4).

### H08. A guest's flashlight is half dead on all other screens (real bug) [code]
- **Where:** `player.gd:270-271` switches off the process of the flashlight on every remote body, but `Flashlight._process` (`:305-328`) is where these things happen "on every peer":
  - the dead one is thrown and used up. A guest's own machine throws a copy, but only the host may use it up (`world_item.gd:293-295`), and the host never gets there. **The guest keeps the dead flashlight.**
  - `_throw_clock` stays at 1.6 for ever on other machines, so `is_in_hand()` stays true: **teammates see the dead flashlight in that hand for as long as that body lives, and never see that player's phone or lighter again** (`player_sync.gd:63-65`);
  - the beam that sinks, the flicker and the shaking sound are not shown, and the host does not let monsters hear a guest's rattle (`:229-238`).
- **Why tests miss it:** `test_flashlight_rules.gd:270` runs alone and calls `_process` by hand.
- **Fix:** let the script run on remote bodies (only its input off), the host uses the item up on its own clock, a two-peer test like `test_handheld_net.gd`.
- Cost S. I have not seen it happen; the lines are clear, but reproduce it first.

### H09. Dropping and throwing: leaves from the wrong place, no spin, the arm disappears
- **Where:** `inventory.gd:396-398`; `world_item.gd:405-422`; no gesture in `_request_drop`.
- **Fix:** send the full transform and a spin with the release. Drop: the hand goes forward and down 0.15 s, opens, the thing leaves from there. Throw: spin 4-8 rad/s. After any release the arm sinks over 0.2 s instead of one tick.
- Cost S.

### H10. Light and phone work without a lamp or a phone (walking a bike, in the pickup)
- **Where:** `character_animator.gd:231-232, 443`; no check in `flashlight.gd:132`, `pocket_light.gd:104, 146`, `pocket_lighter.gd:148`.
- **The worst of them:** Q in the pickup zooms the view and takes the mouse and the digits, and no phone is seen.
- **Fix:** one question for all, `can_use_hand(side)`. A passenger has free hands. The driver and somebody walking a bike get a short message; the bike has a headlamp anyway.
- Cost S.

### H11. The hands are nailed to the picture
- **Where:** `held_pose.gd:64-71` places the hand from the camera only; `test_viewmodel_steady.gd:12, 64-65` even demands less than 1 cm of movement at a run.
- **Seen:** walking, running, breathing, turning: the bottle does not move by a pixel. The beam is fixed to the camera too (`player.tscn:72-74`): shaking the flashlight does not shake its light.
- **Fix:** a small smooth layer on the hold point: lag behind a turn (up to 2-3 cm, spring about 0.12 s), a step swing tied to the bob phase (0.8 cm walking, 1.5 cm running), breathing 0.2 cm, lowered and turned in at a sprint. The beam follows the flashlight's direction by about a third. The test must then forbid jitter (frame to frame), not movement.
- Cost S to M. Follows the head-bob setting.

### H12. Wall and door frames throw the hand up and down
- **Where:** `player_sync.gd:70`; `held_pose.gd:42-55`; `character_animator.gd:449`.
- **Fix:** follow at 6 per second down and 4 up; a thin ball instead of a ray; only the world layer, not players.
- Cost S.

### H13. The dead flashlight and the empty lighter throw themselves
- **Where:** `flashlight.gd:283-296`; `pocket_lighter.gd:249-255`; `held_hands.gd:205`.
- **Fix now:** hide the model in the hand in the frame the copy flies. Then: two shakes, a look at it, the throw gesture, release at 0.22 s.
- Cost S.

### H14. After the phone or a cupboard you stand in the dark
- **Where:** `pocket_light.gd:159-160`; `hide_controller.gd:142-143, 167`.
- **Fix:** remember what the left hand had. Phone closed: the light comes back, on if it was on. After a cupboard: the flashlight comes back dark and one F lights it (keeps the tension) [guess].
- Cost S after section 4.

### H15. Sounds: wrong, too early, or only for yourself
- F, the phone and EVERY pick-up play the room-light sample "switch" (`flashlight.gd:137, 152`; `pocket_light.gd:162`; `world_item.gd:388`). The right one, `fl_click.wav`, lies in `assets/audio/sfx/items/` and is used by nobody.
- F is heard only by its owner (`Sfx.play_flat`). In co-op a friend's click in the dark is worth a lot.
- There is no cloth, pocket or backpack sound at all.
- **Fix:** `fl_click` in space on the click frame; 3-4 cloth rustles, a zip, a bottle, gulps, a wrapper. Fire them on state changes, never on key presses.
- Cost S. The owner has to listen.

### H16. Silence instead of an answer
- F, L, Q in a cupboard: nothing (`flashlight.gd:133`, `pocket_light.gd:147-152`). Z there plays the sound and does nothing.
- **Fix:** a small muffled fumble sound; Z is refused by the host while hiding.
- Cost S.

---

## 4. One clean architecture: two hands, one machine

### 4.1 Why the present code cannot be patched for ever

Who is in the hands is decided today in **seven places**, each with its own clock and its own waiting flag:

| Place | Its state | Its private queue |
|---|---|---|
| `Flashlight` | `is_on`, `_throw_clock` | - |
| `PocketLight` | `kind`, `is_reading`, `lift` | `_after_camera`, `_reads_after` |
| `PocketLighter` | `_dying`, `_strike_clock` | - |
| `CameraStrap` | `is_raised`, `lift` | `_raise_next`, `_night_next` |
| `WorldItem` | `_draw` | - |
| `Inventory` | `strap_out`, `_charge` | `_throw_pending` |
| `CharacterAnimator` | `torch_amount`, `_torch_kind` | the wait in `_change_torch` |

"Which hand" is not state at all: `torch_side()` works it out again every frame. That is why things teleport.

### 4.2 The rule of the hands

| Hand | Holds | Never |
|---|---|---|
| **LEFT** | flashlight, lighter, phone (one at a time: the owner's rule comes for free) | items |
| **RIGHT** | the item, the camcorder | lights |
| **Both** | a heavy thing; walking a bike; the wheel | anything else |

- Phone and camera never together: raising one stows the other (already the rule).
- The light is on the left also when the right hand is empty. Then doors, pick-ups and buttons are always done by the right hand and the light never moves.
- A flashlight picked up goes to the left hand's things, not into the item hand. In the backpack it takes its place as now.
- On a bike the LEFT hand leaves the bar.

### 4.3 States of one hand

```
            want(thing)                amount reaches 1
 EMPTY ───────────────► DRAWING ───────────────────────► READY ◄──────┐
   ▲                      │  ▲                          │  │  │        │ clip over
   │ amount reaches 0     │  │ want(same thing again)   │  │  └► USING ┘
   │                      ▼  │                          │  │     (click, read, strike, drink, shake, throw)
   └──────────────────── STOWING ◄──────────────────────┘  │
   ▲                         want(nothing / other thing)   │
   └──────────────────────── LEAVING ◄─────────────────────┘  dropped, thrown, eaten, dead: the thing leaves the palm,
                                                              the arm sinks alone over 0.2 s
```

One hand has five numbers: `state`, `thing`, `amount` (0..1), `wanted`, `clock`. Nothing else decides.

| State | The thing is | The hand is | Light |
|---|---|---|---|
| EMPTY | not drawn | the walk clip's | none |
| DRAWING | from "grab" (amount 0.25) on, always in the palm | on the path, fingers closing before the grab | may start from amount 0.85 |
| READY | in the palm | hold point + sway | as `beam_wanted` says |
| USING | in the palm | the clip of the use | as the use says |
| STOWING | in the palm until amount 0.25 | on the path, fingers closed | off at the first frame, or kept on if the owner likes it |
| LEAVING | its own body in the world | opens, sinks | none |

### 4.4 The path

- **Start points per hand** (seen from the eyes, metres, first try): left pocket (-0.24, -0.80, 0.02), right pocket mirrored, strap = the real `hip_place()`, backpack = over the right shoulder (0.20, 0.05, 0.25), world = where the thing lies.
- **A curve, not a line:** pocket, then a point low at the outer side (0.30, -0.42, -0.26), then the hold point. The elbow leads.
- **The thing turns on the way:** a flashlight comes up pointing at the ground (-70 degrees) and levels out over the last half; a phone comes face down and turns; a bottle comes tilted.
- **Time follows what is seen.** Off screen quick, on screen slow:

| | Now | Proposed |
|---|---|---|
| Draw, pocket thing | 0.25 s, seen 0.07 s | 0.42 s: 0.12 unseen, 0.30 seen |
| Draw, item | 0.20 s, seen about 0.07 s | 0.40 s |
| Stow | 0.25 s, speeds up downwards | 0.32 s, starts and ends softly, fingers closed till out of sight |
| Fast stow (cupboard, heavy, danger) | - | 0.18 s |
| Click | - | thumb 0.06 s, light and sound on the same frame |
| Curve | `ease(x, 0.6)` both ways | draw: cubic ease-out with a 3% overshoot that settles in 0.08 s; stow: smoothstep |

These numbers are a starting point [guess]. Tune them on the film strips, then with the owner.

### 4.5 Keys, buffer and cancel

Keys never move anything. They only set what is wanted, and the machine goes there.

| Key | In EMPTY | While DRAWING | In READY | While STOWING |
|---|---|---|---|---|
| F tap | want flashlight, beam wanted ON | flips `beam_wanted` only | flips the beam (at most every 0.17 s) | turns round, beam ON |
| F held 0.35 s | - | stow | stow | - |
| L | want lighter | same key: stow | stow | turns round |
| Q | want phone, reading | same key: stow | stow and bring back what was there | turns round |
| Z | want camera (right) | same key: back | back | turns round |
| Other thing | - | finishes to "grab", then changes | stow, then draw | keeps stowing, then draws the new one |

- **Buffer:** one wish for each hand, the last press wins, it lives until it is done. No lists, no timers of its own.
- **Turning round** keeps the amount and blends the speed over 0.06 s.
- **Sounds and RPCs** happen on a change of state, never on a press. Ten presses of L give one sound.
- **Idle:** a flashlight that is off is held low after 4 s and stowed after 12 s [guess, tune].

| Interruption | What it does |
|---|---|
| Cupboard, knocked down, heavy thing | fast stow of both, wishes forgotten, the left thing remembered |
| Taken by the farmer, asleep, dead | EMPTY at once; items fall from the hand's real place |
| E tap or a door | the right hand goes with the thing in its fingers; no change of state |
| E held (work) | right hand: stow, work, draw again; left untouched |
| Sprint | READY with a lowered pose; drinking is broken off, nothing is used up |
| Cutscene | both stow softly, brought back afterwards |
| Level change | states are kept, places are found anew |

### 4.6 What goes over the network

Today: two booleans in the 30 Hz packet, plus reliable RPCs for the light kind, the raised camera, shaking, sinking and the carried item, plus **four separate "tell the newcomer after 2 seconds" functions** (`flashlight.gd:163`, `pocket_light.gd:61`, `pocket_lighter.gd:327`, `camera_strap.gd:245`).

Proposed:

| What | Who decides | How |
|---|---|---|
| `net_left`: thing wanted, beam wanted, lamp, reading, shaking (one small integer) | the owner | in the existing PlayerSync packet. Late joiners get it by themselves |
| Right hand: which item | the host | as now (`InventoryModel`) |
| Camera up | the owner asks, the host allows | as now, plus "not while hiding" |
| Take, drop, throw, eat | the owner starts the movement at once, the host confirms at the moment of contact or release | drop and throw carry position, turn, speed and spin |
| Amounts, sway, fingers | nobody | every machine works them out from the wishes |
| Flashlight dead, lighter empty | the owner says so, **the host uses the item up** | one reliable RPC |

### 4.7 Files

**New** (`game/player/hands/`):

| File | Job | Size |
|---|---|---|
| `hand_slot.gd` | one hand: the five numbers, `want()`, `step(delta)`. Pure, no nodes | ~120 lines |
| `hand_thing.gd` | what a thing is for a hand: grip, pocket, times, turn on the way, when it may shine, sounds | ~80 |
| `hand_path.gd` | the curve and the turning. Pure | ~80 |
| `hand_sway.gd` | lag, steps, breathing, sprint. Pure | ~80 |
| `hands_controller.gd` | node on the player, both slots, reads the keys, asks `can_use_hand`, fires sounds, packs `net_left` | ~250 |

**Changed:**

| File | Change |
|---|---|
| `game/player/flashlight.gd` | only the beam, the charge, the contact. `toggle()` and `_throw_away()` go to the controller. **Runs on remote bodies** |
| `game/player/pocket_light.gd` | only the lamp, radio and post. `kind`, `is_reading`, `lift` become read-only answers of the controller |
| `game/player/pocket_lighter.gd` | gas, strikes, flame. Starts to strike when its hand is READY |
| `game/player/camera_strap.gd` | loses `_raise_next`; the lift stays as the USING of the right hand |
| `game/player/character_animator.gd` | `_build_torch`, `_change_torch`, `light_*`, `_update_hands` go; it only hands the two slots to `HeldHands`. Phone and lighter models are made once and kept |
| `game/player/pose/held_hands.gd` | two equal slots in place of "item + torch"; `torch_side()` goes; the thing is always placed by the palm |
| `game/player/pose/interaction_driver.gd` | `needs_torch_hand()` goes, `_free_side()` becomes "right unless both arms are full" |
| `game/player/player_sync.gd` | `net_left` in place of `net_flashlight`; tuck smoothed |
| `game/player/player.gd`, `hide_controller.gd` | call `hands.force_empty()` / `hands.fast_stow()` in place of `set_on(false)` + `locked_off` in five places |
| `game/player/camera_feel.gd`, `game/items/phone_screen.gd` | the zoom and the sharp screen follow the real place of the phone |
| `game/items/world_item.gd` | `_draw` goes; released with a full transform and spin; `_apply_held` remembers where it lay |
| `game/items/inventory.gd` | drop, throw, battery through USING / LEAVING; `best_torch()` prefers the held one |
| `game/shop/eat_tool.gd`, `shop_service.gd` | eat at the end of the clip |
| `game/items/item_inspect.gd` | starts from the hand, the hand holds the thing |
| `game/items/thrown_away.gd` | takes the hand's speed |
| `game/items/held_pose.gd`, `item_grip.gd`, `grip_book.tres` | pockets for each side; `along` mirrored; `phone/l` baked again |

**Kept as they are for others to read:** `Flashlight.is_on` (herd_cow.gd:76, zorka.gd:1205, farm_crows.gd:116), `PocketLight.kind` (steppe_story.gd:767), `is_shining()` (stress_director.gd:331, 355), `shine(NONE)` (steppe_story.gd:553).

**Tests that will need new numbers:** test_flashlight_rules, test_pocket_lighter, test_phone, test_camera_strap, test_hands_two_peers, test_handheld_net, test_bike_one_hand, test_body_motion, test_human_rig, test_held_pose, test_viewmodel_steady.

---

## 5. Order of work

| Step | What | Cost | What the owner notices |
|---|---|---|---|
| **1. First aid** | H01 (one flashlight), H02 (phone mirror + bake), H04 brake 0.17 s, H08 (guest's dead flashlight), H09 (drop from the hand, spin), H12 (soft wall), H13 (no double), H15 (`fl_click`) | S, about a day | F in the hand is a click. The phone on the left is readable. Most of the complaint is gone |
| **2. The machine, left hand** | `hand_slot`, `hand_thing`, `hand_path`, controller; flashlight, lighter, phone; `net_left` | M | things come out of a pocket in the hand and go back in the hand |
| **3. The right hand** | items, camera, pick-up from the table, backpack, drop, throw; H05, H07, H10, H16 | M | the hand really takes and gives |
| **4. Uses** | drink, eat, battery, dead flashlight, inspection in the hand; H06, H14 | M | rituals |
| **5. Life** | H11 sway, beam follow, sounds of cloth | S to M | the hands breathe |

Step 1 does not have to be thrown away in step 2: the mirror, the network fix, the release transform, the soft wall and the sounds stay.

### How to know that it is done (numbers, not taste)

1. While a thing is drawn, palm and thing are never more than 1 cm apart.
2. No hand moves more than 8 cm in one 60 Hz tick (`tests/pose_watch.gd` already measures this).
3. Never two models of one thing in the picture.
4. No light from a lamp that is not at least 85% up.
5. The visible part of a draw is at least 0.25 s.
6. Ten presses of F, L, Q, Z in one second: at most 6 beam changes, one sound for each real change, the end state is what the last press asked for.
7. The same film strips again (`tools/capture_hand_film.gd`) + new cases: door with both hands full, crouch, looking down, walking a bike, pickup, first pick-up, drinking, the dead flashlight, a wall edge.
8. Two peers: a guest's flashlight dies, the guest takes out the phone, the host sees both.

---

## 6. What works well and must stay

- **The camcorder's `lift`** (0 hand, 1 face, 2 eye): one number, reversible at any point, the same for everybody. It is the model for the rest.
- **Five-finger hands with grips baked on the real models**: the held poses themselves look right.
- **The phone in the right hand** in front of the face, sharp screen over it.
- **The lighter's life**: opens, waits, sparks, catches, bends when you run, two dry strikes at the end.
- **The bike hand** that leaves the bar as the light comes up.
- **The throw**: the arm swings, the bottle leaves at the right moment, from the hand, not through walls.
- **Hands lower at walls** (the idea is right, only the smoothing is missing).
- **Everything held is worked out on every machine from little data**: cheap and already tested with two peers.
- **The host decides about items**: keep it.

---

## 7. Questions for the owner (none of them changes the story)

1. **F as a click:** tap = on/off with the flashlight staying in the hand, hold = put away. Yes? (I recommend it.)
2. **Light always in the left hand**, things in the right. Yes? (I recommend it. Today it is right when the right hand is free.)
3. After the phone is closed, should the flashlight come back on by itself? (I would say yes.)
4. After a cupboard, should it come back dark? (I would say yes, for the tension.)
5. The canister hangs from one hand but forbids a light. Keep the rule and carry it with both hands for the eye, or allow a light with it? The rule is yours; today the picture and the rule disagree.

---

## 8. Not checked

- Nothing was run by me. H05, H06, H08, H10, H13, H14, H16 and the wall jump are read from the code, not seen.
- Crouching: whether the arm reaches its hold point.
- How it looks for the other three heroes (the film is hero 0, with a sleeve on the left arm and a bare right one).
- The film stage is a grey field: how the hop looks in the dark with only the beam is not judged.
- The feel at 30-40 fps on a weak laptop. The draw amount moves on the 60 Hz physics tick, the picture on frames.
- The phone's inside, the look of the hands, textures and light on them: other areas.
- Sounds: I looked at names and calls, I did not hear anything.
