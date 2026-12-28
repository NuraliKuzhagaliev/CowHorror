# R06. First-person hands and items: how good games do it (outside research, 2026-12-28)

**Кратко (RU)**
1. Наши 0,25 с на «достать» это нормальная скорость: в Penumbra 0,3 с, в Quake 3 0,25 с. Беда в том, что 0,18 с из них проходят за краем экрана и вещь летит отдельно от руки. Надо менять путь, а не время.
2. Главный урок 2026 года: Phasmophobia в мае добавила анимации рук на всё подряд, извинилась через 6 дней, убрала анимацию смены вещи, а в июле убрала у самого игрока руки при подборе, броске и дверях, «чтобы ускорить игру». Значит, анимация не должна заставлять ждать.
3. Правило: быстрые действия (F, подбор, дверь, бросок) срабатывают не позже 0,2 с, рука доигрывает потом. Медленные ритуалы (вода, починка, зажигалка) длятся 1–2 с, но их можно прервать.
4. Много нажатий F: в трёх играх с открытым кодом три решения. Нам подходит решение Penumbra (движение разворачивается с того же места) плюс «последнее нажатие побеждает» из Quake 3.
5. Свет в левой руке, вещи в правой: к тому же пришла Phasmophobia в мае 2026. Искажение рук по краям лечится своим углом обзора для рук, это есть в Godot с версии 4.5; начинать с 75°, пробовать 60°, 50° не выйдет (не хватит длины руки).
6. В конце лист рецептов на каждую вещь: фонарик, телефон, зажигалка, камера, бутылка, батончик, канистра, колесо, аккумулятор, ключи, бумага.

---

## 0. How to read this

| Mark | Meaning |
|---|---|
| **[read]** | I opened the page or the source file. The fetch tool gives me the text through a small model, so numbers from code were asked for as exact quotes |
| **[2nd]** | Only a search excerpt, or somebody else reporting it. The page itself did not open or did not contain it |
| **[calc]** | Worked out by me from numbers named in the line |
| **[ours]** | Read in our repository, commit 67033c4 |
| **[try]** | My proposal. A starting number for the film strips, not a fact |

What is wrong in our game today is in `a01_hands_state.md` (state machine) and `a02_phone_camera_combos.md` (phone, camera, drawing). This note does not repeat it. It says what the outside world does, confirms or corrects their numbers (section 8), and gives the recipe sheet (section 7).

I started no Godot and no Blender. Nothing below has been seen running in our game.

---

## 1. The most useful finding: Phasmophobia did in 2026 what we are about to do

It is the closest big co-op horror to ours, and it went the whole way there and half the way back within three months.

| Date | What happened | Source |
|---|---|---|
| 5 May 2026, v0.17.0.0 | Character animations for equipment, objects and the environment. All items visible on the body. **Flashlight in the left hand**, so the right one is free | [S1] [read] |
| 11 May 2026, v0.17.1.0 | Public apology. **"Removed the inventory swapping animation"**: the held thing changes at once. Most hold poses redone (wrists, elbows, place on the screen). Held things no longer stutter when turning. **Salt is placed at the start of its animation, not at the end** | [S2] [S3] [read] |
| 21 July 2026, v0.18.0.0 | Hand animations for grabbing, dropping, moving doors and hovering over things removed **"to speed up gameplay"**. Friends still see the drop, the player does not. **A Use animation can be cancelled by pressing Use again.** The walking body no longer moves the held things | [S4] [S5] [read] |
| December 2026, v0.21.0.0 | Still repairing: a hand that pops back, a hand that does not return to the side after cycling items, a camera dropped during its opening clip | [S6] [read] |

**What it means for us**

- The owner is right that dead hands feel cheap. Phasmophobia's players did not ask for no hands: the good poses, the visible body and the left-hand flashlight stayed.
- What they threw out was **waiting**. Every animation that stood between the key and the result went.
- Our game changes items far less often than theirs (they juggle three or four tools all the time; we have one hand and a backpack), so we can afford more. But not everywhere.
- Their bug list is our test list: stutter while turning, item seen at the feet, item stays in the hand after a combination, item used after switching, clip goes on after a drop.

**The rule I take from it**

> The hand may finish later than the result. It may never start the result later than 0.2 s after the key.

| Class | Actions | Key to result | Can be broken off | Locks legs or eyes |
|---|---|---|---|---|
| **Fast verbs** | F click, take out, put away, pick up, door, drop, throw, switch | at most 0.2 s | always, by any newer wish | never |
| **Rituals** | drink, eat, change the battery, shake the lamp, lighter, camera, tape and pump, pour petrol, bolts on the wheel | 0.8 to 2 s for one full round | until the first contact it costs nothing | never the eyes; the legs slow down at most |
| **Scenes** | first pick-up, Arman's camera, the tape, the key at the belt | free | step back | by the scene |

Our doors already obey this: the leaf waits 0.16 s for the hand and the 1.08 s gesture locks nobody [ours: `pose_planner.gd:214`, a03].

---

## 2. Hard numbers from other games

### 2.1 Taking out and putting away

| Game | Out | Away | Notes | Source |
|---|---|---|---|---|
| Doom (1993) | 0.457 s | 0.457 s | 96 units at 6 a tic, 35 tics a second = 16 tics [calc] | [S7] [S8] [read] |
| Quake III | 0.25 s | 0.20 s | numbers in the code are 250 and 200 ms | [S9] [read] |
| Penumbra: Overture | 0.3 s | 0.3 s | default in the code; an item's file may set its own. The light fades over 0.3 s | [S10] [read] |
| Amnesia: The Dark Descent | a clip | a clip | 0.2 s blend between clips; clip lengths are not in the code | [S11] [read] |
| Team Fortress 2 | 0.5 s for the whole change | | was 0.67 s; Valve made it quicker on 17 Dec 2015 | [S12] [read] |
| Counter-Strike 2 | 1.0 to 1.27 s | none | the field is `m_flDeployDuration`. I take it as "time until it may fire", a balance number, not the look of the motion | [S13] [read] |
| Phasmophobia since 11 May 2026 | 0 | 0 | removed after complaints | [S2] [read] |
| **Ours today** | 0.25 s | 0.25 s | **seen for 0.07 s only** (a01) | [ours] |

**So 0.25 s is not too quick.** It is what professionals use. Halo 2's animation guide [S14] says in one line what the other games also do: the "ready" clip runs from outside the screen to the idle pose. Nobody shows the way from the hip.

### 2.2 The light and the hand

| Game | When the light comes | Source |
|---|---|---|
| Penumbra | starts with the draw, full after 0.3 s, the same as the hand | [S10] [read] |
| Amnesia TDD, light on the walls | starts at the key press, full after about 1 s; off twice as fast | [S15] [read] |
| Amnesia TDD, glow of the lantern itself | starts with the draw state, own fade time per item; **flicker is held back until the fade is over** | [S16] [read] |

No game I could read makes the player wait in the dark until the hand has arrived. The honest compromise: the light starts while the hand is coming, and it starts **weak and in the wrong direction**, so it belongs to the hand.

### 2.3 What happens when a key is hammered

| Game | What the code does with the second press | Feels like |
|---|---|---|
| Doom | A raise is never stopped. The wish is kept, and carried out when the weapon is up [S7] [read] | heavy, late |
| Quake III | While it goes down, more presses are ignored, but **the weapon that comes up is the one wanted at that moment** [S9] [read] | quick, never wrong |
| Penumbra | The clock is turned round: `mfTime = 1 - mfTime`. It goes back from where it is. Another item: turn round, then bring the next [S10] [read] | natural |
| Amnesia TDD | The put-away clip starts at once with a 0.2 s blend; the thing wanted at its end is taken out. The lantern has no brake for its sounds [S11] [S15] [read] | soft |
| God of War (2005 generation) | A command is remembered until the window opens and **may be replaced by a newer one** [S17] [read] | quick |

**For us:** one wish per hand, last press wins (Quake III), the motion turns round where it is (Penumbra), sounds only on a real change (nobody above does it; Amnesia's lantern shows why it is needed).

### 2.4 Movement of the held thing

| What | Number | Source |
|---|---|---|
| Half-Life 2, lag behind the view | catches up at speed 5 a second = half the way in **0.14 s** [calc]. Above 1.5 it catches up quicker, so it never pops on a fast turn | [S18] [read] |
| Half-Life 2, looking up or down | the weapon slides by 0.035 forward, 0.03 sideways, 0.02 up for each degree | [S18] [read] |
| Halo 2 | ten key poses for the lag: arms back, front, left, right, and **the gun by itself** left, right, up, down. Two layers: arm first, thing second | [S14] [read] |
| Penumbra | turning is averaged over the last 16 frames; the step of the head goes to the hand at 10% | [S10] [read] |
| Amnesia TDD | camera bob, screen shake and hurt shake are **taken out** of the hands' position; a config value says how much | [S11] [read] |
| Amnesia TDD, lantern | a real pendulum: pulled down by `-sin(angle)`, pushed by walking speed, friction, a limit on both sides, no bounce | [S16] [read] |
| Cloud Crashers (after Overwatch's talk) | springs, not lerp, for walking, aiming and falling; springs stop when a frame is longer than 0.1 s | [S19] [read] |
| Breathing at rest | 12 to 18 breaths a minute | [S20] [read], a vendor's blog, weak |

### 2.5 Eating and flashes

| What | Number | Source |
|---|---|---|
| Minecraft, eating or drinking | 1.6 s; a light snack 0.8 s; a honey bottle 2 s | [S21] [read] |
| Three flashes rule | at most 3 flashes in any second, if the flashing area is over 25% of a 10 degree field. A flash is a change of 10% of full brightness and back | [S22] [read] |

**Our own problem found on the way [ours] [calc]:** `flashlight.gd:36, 417-419` flickers 14 steps a second and each step has a chance of 1 in 3 to fall to 25%. That is 3.1 dips a second **on average**, so many seconds have four or more. It runs when the charge is below 15% and whenever a monster is within 10 m, that is, for whole minutes. The settings have no switch against it.

---

## 3. What the praised games do with hands

| Game | The idea | Mark | For us |
|---|---|---|---|
| **Mirror's Edge** (GDC 2009 slides) | Own mesh for the first person, a second one of the whole body that only casts the shadow. The head's real motion on the camera looked bad, so they animated "what one feels". A hand can hang on the weapon, on the world or on the body, with a switch between them | [S23] [read] | The third point is ours: `hand space` = view, world (a door) or body (a pocket), blended by one number |
| **Overwatch** (report on the GDC 2017 talk) | The middle of the screen stays free. Soldier 76 changes the magazine with the left hand because the right one hid the view. Seen from outside the arms are "wrong", and it does not matter | [S24] [read] | Own view and friends' view may use different paths |
| **Resident Evil 7** | The palms press against a wall that is near; they rise in front of the face to guard | [S25] [read] | Replaces our drop of 55 cm at every post |
| **Resident Evil Requiem** (director, Jan 2026) | Grace's hands tremble, Leon's do not: "their responses are clearly different" | [S26] [read] | Our fear bar can live in the hands. Costs one number |
| **Half-Life 2** | One writer remembers for 13 years how the fingers close round a cup and open when it is thrown | [S25] [read] | Release = open fingers. We have finger bones |
| **Alien: Isolation** | Looking at the tracker blurs the room: information for blindness | [2nd] excerpts of TechRadar and GameSpot, both pages did not open for me | The phone should cost something, but not by zooming the world |
| **Amnesia: Rebirth** | A match burns out sooner when you hurry | [2nd] GameSpot quoting the studio | We have the bending flame already. Add: running costs gas |
| **Amnesia: The Bunker** | A dynamo lamp with a cord: light costs noise | [2nd] | We have it: R shakes the lamp and monsters hear it (`flashlight.gd:229-238`) |
| **Firewatch** | Fully animated own body; the map and the radio are things in the hands | [S27] [read], little detail | The same idea as our phone |
| **Half-Life: Alyx** | A door is not "press a button, it swings": the handle turns, the creak follows the speed | [S28] [read] | Our doors do it; the furniture does not (a03) |
| **Lethal Company** | A lit flashlight put into the pocket goes on shining from the helmet. Only one may shine; the bugs came from two at once | [S29] [read], a mod's list of repairs, so indirect | Exactly our "two flashlights" bug |

**Not found, so I do not claim it:** first-hand sources on hands in SOMA, Outlast, The Outlast Trials, R.E.P.O., Tarkov, and numbers from the GDC talks on Destiny, Overwatch and Medal of Honor (the talks are videos). The only frame number I found from Overwatch is in the talk's blurb: a revolver reload in 45 frames.

---

## 4. Principles, with numbers for our game

1. **Start at the edge of the picture, not at the hip.** For the own eyes the way begins just under the lower edge: palm at about (0.23, -0.37, -0.38) for a light [calc: 27% below the edge at 75 degrees]. That is a way of 12 cm in place of 60 cm, and **all of it is seen**. Friends see the same clock on the long way from the pocket.
2. **The thing is in the palm from the first frame it can be seen.** The fingers are closed before it enters the picture.
3. **Turn tells more than travel.** 12 cm of way and 50 degrees of turning read as "a hand brings it". 60 cm of way without turning reads as a lift.
4. **Out: quick start, soft end. Away: the wrist turns first, then it sinks.** Never the same curve backwards (a01, cause 4).
5. **The result first, the hand after, for a click.** Light and sound on the frame of the press; the thumb goes down 0.06 s and up 0.08 s while it already shines. Phasmophobia moved salt from the end to the start for the same reason.
6. **Two layers of lag.** The hand lags the view (half-life 0.10 s, at most 2.5 cm and 3 degrees). The thing lags the hand (half-life 0.06 s, at most 4 degrees, one small swing over). [try]
7. **Weight = time and lag, not size.** Light thing 0.30 s. Bottle 0.32 s. Canister 0.6 s and the eyes dip by 3 cm. Battery and wheel 0.8 s with a breath out.
8. **A leaving hand opens.** Drop, throw, throw away: fingers open over 0.08 s, the arm sinks over 0.2 s. Never gone in one tick.
9. **The middle of the picture stays free.** Nothing at rest nearer to the middle than 35% of the half width. Only the phone, paper and the camera may come in.
10. **A refused key moves the hand.** 3 cm up and back in 0.15 s with a cloth sound, then the words.

### 4.1 One number per hand, and it needs no curves

Curves are the reason why turning round jerks: "ease out" one way and "smoothstep" the other do not meet. A critically damped spring that chases 0 or 1 has no such problem. It starts softly, ends softly, keeps its speed when the wish changes, and does not depend on the frame rate [S30] [read].

```gdscript
## amount and speed of one hand; goal is 0 (away) or 1 (up). Exact for any delta (Holden's critical spring).
func step(goal: float, half_life: float, delta: float) -> void:
	var y: float = 2.0 * 0.693147 / half_life
	var offset: float = amount - goal
	var pull: float = speed + offset * y
	var fade: float = exp(-y * delta)
	amount = fade * (offset + pull * delta) + goal
	speed = fade * (speed - pull * y * delta)
```

| Wanted | Half-life | 90% after | 99% after |
|---|---|---|---|
| Out, light and small things | 0.062 s | 0.17 s | 0.30 s |
| Away | 0.046 s | 0.13 s | 0.22 s |
| Quick away (cupboard, battery, danger) | 0.030 s | 0.08 s | 0.14 s |
| Phone to the face | 0.070 s | 0.20 s | 0.34 s |

[calc] from the formula: 90% at 2.8 half-lives, 99% at 4.8. `amount` drives everything: place, turn, fingers, light, zoom of the phone. The camcorder's `lift` already works like this and is the best motion we have.

### 4.2 Keys

| Case | What to do |
|---|---|
| Same key again | the goal flips; no wait, no jump |
| Other thing, same hand | goal 0 with the quick away; at `amount < 0.05` the thing is changed; goal 1. Total about 0.45 s, the length of Quake III |
| Three keys in a row | only the last one counts |
| Beam | at least 0.17 s between two changes: 3 flashes a second. An earlier press is kept and carried out when the time is up |
| Ritual running, new key | before the first contact: broken off free. After it: the ritual ends by itself in 0.15 s |
| Sounds, RPCs | on a change of state only |
| Hit, caught, dead | everything 0 at once, things fall from the palm's real place |

---

## 5. Drawing: own angle, walls, shadow (Godot 4.7)

### 5.1 Facts from the engine

| Fact | Source |
|---|---|
| `fov` is the **vertical** angle by default. 75 there = **107.5 degrees** across at 16:9 | [S31] [read] |
| `use_z_clip_scale`, `z_clip_scale`, `use_fov_override`, `fov_override` in `BaseMaterial3D` came with **4.5** (merged 22 May 2025). The 4.4 page does not have them | [S32] [S33] [S34] [read] |
| They were made for hands, weapons and tools. Light and shadow stay right; SSAO and SSR may break at low values. Raise the value towards 1 when the hand must meet the scene | [S32] [S33] [read] |
| The author calls the old way, a second viewport on top, bad for performance. A reviewer keeps it only for see-through weapons | [S32] [read] |
| In our own shaders: `Z_CLIP_SCALE` can be written in `vertex()`. The engine applies it after `POSITION`, so it works with `psx_lit`, which writes `POSITION` | [S35] [S36] [read] |
| `fov_override` in a shader is five lines: two numbers of `PROJECTION_MATRIX`, not in the shadow pass | [S37] [read] |
| Known trap: things tied to the camera can vanish, because the engine culls with the camera's own view. Give them a large `custom_aabb` | [S32] [read] |
| Unreal went the same way in 5.6: own angle, own scale, and a separate whole body for shadows. Its rule: **the smallest scale that keeps the hands inside the player's own body** | [S38] [read] |

`a02` found the same recipe by reading the engine. Two independent ways, one answer: **do it in the shader, not with a SubViewport.**

### 5.2 The value for walls comes from one division

With near plane `n` and scale `s`, nothing is drawn deeper than `n / (1 - s)` [calc from S36]. Our near plane is 0.03 m and the body's radius is 0.30 m (`player.tscn:19, 67`):

> `s = 1 - 0.03 / 0.30 = 0.90`

So at 0.90 no held thing can ever be cut by a wall the body cannot enter, however long it is. This confirms a02. If the near plane is ever changed, change this too. When a hand goes to a door handle or a drawer, bring `s` back to 1 together with the reach, or fingers will be drawn in front of the thing they should go round.

### 5.3 Which own angle: 75, 60 or 50?

a02 says 75, a06 says about 50. Both have a point; here is the sum. Hold point (0.20, -0.27, -0.44), same place and size on the screen:

| Own angle | Stretch at the hand | Palm must be this far from the eyes | Can the real arm do it (0.66 m, a01)? |
|---|---|---|---|
| 75 | 26% | 0.44 m | yes, no work |
| 65 | 18% | 0.53 m | yes |
| **60** | 15% | 0.58 m | just |
| 50 | 10% | 0.72 m | **no**: the arm ends before |

[calc] stretch = 1 / cos of the angle off the middle. Our arms are the real arms of the body, moved by IK, so 50 is out unless the arms are made longer for the own eyes.

**Do:** 75 fixed first (nothing to tune again, and the player's own setting of 60 to 100 stops touching the hands). Then film 65 and 60 side by side and let the owner choose.

### 5.4 The phone

- The phone and its hand get their own angle, going from 75 to 48. **The world does not zoom any more.** The phone looks exactly as big as now.
- `phone_screen.gd:132` asks the camera where the corners are. It must use the phone's angle, or the sharp screen will not sit on the phone.
- Price for the player: dim the room by about 15% and take the high sounds away a little while reading. That is Alien's trade without the blur, which does not fit a PS1 picture. [try]
- A cow beside the phone stays its real size. Today she jumps to 1.7 times. For a horror game this alone is worth the work.

### 5.5 Shadow and light on the own hands

- Good already [ours]: the own beam neither lights nor shadows the own body (`flashlight.gd:88-89`), a small lamp lights the hands instead.
- Keep the shadow of the own body under **other** lights: yard lamp, moon, the farmer's lantern. Mirror's Edge and Unreal both keep a whole body only for that.
- The own angle must be off in the shadow pass (`IN_SHADOW_PASS`), or the shadow of the hand swims.

### 5.6 PS1 warp near the eyes

Nothing to do [ours]: `psx_lit` fades snapping and warp out near the camera, from 2.5 m and 2 m on the default setting, 1 m on the strongest (`psx_material.gd:28-39`). The hand is always inside. A held thing should stay rock-solid in form and chunky in texture; the wobble belongs to the world behind it.

---

## 6. Which Godot tool for what

| Job | Take | Not | Why |
|---|---|---|---|
| Out, away, to the face | one spring number per hand (4.1), poses baked as points | Tween | On two tweens the last one wins and the old one must be killed by hand [S39] [read]; the speed is lost at each turn |
| The same | | AnimationTree OneShot | It has only fade times, 0 by default; the page does not say what a second FIRE does while it runs [S40] [read]. No way back along the same path |
| Walk, run, sit, the bodies of friends | AnimationTree as now | springs | clips are better there |
| Rituals (drink, tear, tape) | short hand clips **as curves of the hand point**, 4 to 6 keys, played by the hand's own clock | full arm animation in Blender | the same clip works for four heroes, both hands, own and friends' view |
| Arm to the point | our own IK in `InteractionPose` | moving to `TwoBoneIK3D` now | The new node (4.6, Dec 2025) needs a pole target and gives the same result on every machine [S41] [S42] [read]. Good, but ours works and does fingers. Look at it when ours has to be rewritten |
| Safety net for snapping arms | `LimitAngularVelocityModifier3D`, last in the list, about 12 rad/s for the arm bones [try] | | The engine team names it for smoothing sudden IK turns; its default is 6.28 rad/s [S42] [S43] [read]. The held thing must be placed after it |
| Camera strap, key ring | `SpringBoneSimulator3D` or our `HairSway` | physics bodies | made for hair, cloth and tails [S44] [read] |
| Hand clock | `_process` | the physics tick | The project has physics interpolation on (`project.godot:254`). The docs say: look and camera every frame, straight from the mouse [S45] [read]. a01 and a02 found that the draw and the phone's lift run at 60 Hz ticks. "Stutter when turning" was also Phasmophobia's bug |

---

## 7. Recipe sheet

Left hand (L): light and phone. Right hand (R): things and camera. Times are from the key press. All numbers [try] unless marked; tune on film strips.

### Flashlight (L)

| | |
|---|---|
| Out | 0.30 s. Enters barrel down 50 degrees, levels out on the way |
| Light | first glow at 0.12 s, when the lens passes the edge; full at 0.20 s. **The beam follows the barrel while it comes up**: a spot runs from the feet to the wall. That is the proof that the light comes from this hand |
| Click (tap F, in the hand) | light and `fl_click` on the same frame, thumb 0.06 s down, 0.08 s up, the lamp nods by 1 degree |
| Away (hold F 0.35 s) | light off, barrel tips down, sinks: 0.22 s |
| Carried | the beam lags with the lamp by a third, at most 3 degrees |
| Sinking light | R: the wrist shakes 12 degrees, 6 times a second; the beam shakes with it |
| Flicker | at most 2 dips a second, never below 55%, each 0.06 to 0.12 s; one long dying dip at the very end |
| Dead | two shakes, tilt to look into the glass (0.5 s), toss to the side with open fingers |
| Hammering F | the last wish wins, 0.17 s between two changes of the light |

### Phone (L)

| | |
|---|---|
| Out | 0.34 s. Comes up face down, the wrist turns it to the eyes in the second half |
| Light | the screen lights at 0.15 s and puts blue on the chin and thumb of friends |
| Ready | keys count from 0.20 s; a key pressed earlier is kept |
| View | own angle 75 to 48, the world stays (5.4) |
| Keys | the thumb goes to the real key in 0.05 s; hold = it stays down |
| Fear | the hand trembles (0.5 mm at 45, 2 mm at 85), hand, phone and screen **together** |
| Flashlight was on | goes away with the quick away, 0.14 s, then the phone: about 0.45 s in all. The phone gone, the flashlight comes back as it was |
| Moving | above about 3 m/s it goes down by itself; on a bike the same |
| Chapter 1, the tree | first to take it out sees no signal: let the hand lift the phone higher and turn it, 1.5 s, looking for bars |

### Lighter (L)

| | |
|---|---|
| Out | 0.28 s, closed. Lid flicks at 0.30 s, first strike at 0.55 s (as now: `pocket_lighter.gd:27-28`, good) |
| Sparks | each strike lights the fingers for one frame before the flame stands |
| Carried | flame leans against the movement (have). **Running costs double gas** (Amnesia: Rebirth) |
| Wind | if R is empty and the wind is strong, R comes up as a cup round it. Beautiful picture on the steppe |
| Away | lid shut is the sound, light gone on the same frame, 0.22 s |
| Tyre in chapter 1 | the same lighter in the same hand burns the tape: no flame hanging by itself |

### Camcorder (R)

| | |
|---|---|
| Keep | the one number `lift`, reversible. The model for all others |
| Out | from the strap where it hangs, not from the pocket: the band runs through the fingers. What R held goes first, 0.14 s |
| To the eye | as now. The screen flips open at `lift` 0.5 with a click, the picture wakes 0.2 s later with a line of noise |
| Record | the finger presses, a small dip of the camera |
| Refused (hiding, driving, both hands full) | the hand touches the strap and lets go, 0.2 s |

### Bottle, can (R)

| | |
|---|---|
| Out | 0.32 s, tilted 25 degrees, the liquid swings after it |
| Drink | 0.35 s to the mouth, bottle at the lower edge of the picture; three gulps of 0.3 s, the view tips up 6 degrees; 0.25 s down. **About 1.5 s** (Minecraft: 1.6) |
| Result | **by gulps**: water takes 14, 13 and 13 from the fear, on each gulp. Before the first gulp it costs nothing to stop; after it the bottle is spent |
| Can | the ring first: hiss at 0.2 s. A hiss carries 3 m, a friend turns his head |
| After | the empty one is thrown aside, it may be kicked and rings |
| Legs | walking yes, running breaks it off |

### Chocolate bar (R)

| | |
|---|---|
| Eat | tear with the teeth 0.3 s, two bites, wrapper crumpled and let go. 1.2 s. Result by bites, 5 and 5 |
| In the hand | half the wrapper is folded down after the first bite: one extra mesh |

### Canister (R, at the side)

| | |
|---|---|
| Take | bend 0.15 s, hand on the handle, the arm goes straight, then the weight: eyes dip 3 cm. 0.6 s |
| Carried | a pendulum as Amnesia's lantern: pulled down, pushed by the steps, friction, limit 12 degrees. The slosh plays at the two ends of the swing, so it is always in time |
| Down | set down in 0.35 s, metal and a slosh. G never lets it fall unless you run |
| Pour | R holds the handle, L goes under: the only honest reason why there is no light with it. The level is heard: the note rises as the tank fills |

### Wheel, battery (both arms)

| | |
|---|---|
| Take | 0.8 s, both hands on the sides, a breath out, the top edge comes into the lower 20% of the picture |
| Carried | slow sway by the steps, 1.5 degrees; the edge hides the ground, so a friend with a light in front is worth something |
| Two people | one hand each on their own side (a03, no. 11) |
| Door in the way | an elbow or a foot: the leaf is pushed, 0.3 s |
| Put in | hand contact at the place first, then the slide 0.4 s, then the clunk |

### Keys (R)

| | |
|---|---|
| Out | 0.25 s between thumb and finger; the bunch swings 0.4 s longer than the hand |
| Use | tip to the lock 0.2 s, a quarter turn 0.2 s, click on the last frame |
| Wrong key | goes in, does not turn, rattles 0.3 s. An answer without words |
| Noise | the bunch rings when you run with it in the hand. In the pocket it is silent. The player can choose |

### Paper (both, or R alone)

| | |
|---|---|
| Up | taken from its place, unfolded 0.35 s; thumbs at both edges |
| Own angle | as the phone; the room is dimmed, not blurred |
| Light | the paper is lit by what is there. In the dark: the lighter in L, paper in R. One hand holds, the edges curl |
| Away | folded once, 0.2 s; put back where it lay |

### Tape, pump, tools (chapter 1 and 2)

| | |
|---|---|
| Rule | what the prompt names is in the hand. The thing's own movement follows `progress` |
| Tape | R pulls round the tyre, the roll gets smaller, a tearing sound at a third and two thirds |
| Pump | both hands on the handle, 3 strokes in 2 s, the tyre grows by strokes |
| Jack, wrench | the body of the truck rises with the strokes, not after the hold |

### Walls and posts (every item)

From 0.45 m: pull the hand back 10 cm and tip the thing up 25 degrees, over 0.15 s. Do not drop it by 55 cm. With `Z_CLIP_SCALE` 0.90 nothing can be cut by the wall, so lowering is only for the look. With **empty** hands at a wall nearer than 0.4 m and the fear above 45: a palm on the wall (Resident Evil 7). [try]

---

## 8. Where I correct or confirm the earlier notes

| Note | Says | Outside evidence says |
|---|---|---|
| a01, 4.4 | out 0.42 s, 0.12 of it unseen; away 0.32 s; together 0.74 s | Slower than every fast game I could measure (Quake III 0.45, Team Fortress 2 0.5, Penumbra 0.6). Take away the unseen part: **0.30 and 0.22 s, all of it seen** |
| a01, 4.3 | light from amount 0.85 on | About 0.2 s of dark after the key. Penumbra and Amnesia start at once. **Start weak at 0.12 s, with the beam on the barrel** |
| a01, 4.4 | ease-out with 3% overshoot one way, smoothstep the other | They do not meet when the wish changes. One spring for both; the small overshoot belongs to the thing in the hand, not to the hand |
| a01, H06 | the effect of drinking at the end | Phasmophobia had to move an effect from the end to the start. **By gulps** is fairer and shows the fear bar falling |
| a01, 4.2 | light left, things right | Confirmed: Phasmophobia 0.17.0.0 |
| a01, H04 | at least 0.17 s between two changes of the beam | Confirmed by the three flashes rule. But the **flicker** breaks the same rule, and it is always there |
| a02, 5 | shader, not SubViewport; 0.9; 75 at rest; 48 for the phone | Confirmed by the author of the engine feature, by Unreal's docs and by the sum in 5.2 |
| a06, G09 | about 50 degrees for hands | Not possible with the real arm. 60 to 65 at best (5.3) |
| `02_ps1_visuals.md` | default angle 75 | Say "75 vertical, 107.5 across". It is a very wide lens; most of the "stretched hands" starts there |

---

## 9. Order of work

| Step | What | Cost | The owner sees |
|---|---|---|---|
| 1 | The mirror of the phone's grip, one flashlight, brake 0.17 s (all a01) + **flicker at most 2 a second** | S | F is a click; the phone on the left is a phone |
| 2 | One spring per hand, start at the edge, the thing in the palm, turning on the way, beam on the barrel | M | a hand brings the lamp and takes it away |
| 3 | Own angle and wall depth in the shader; phone without the world zoom | M | no stretched hands, nothing in the wall, the room stays still behind the phone |
| 4 | Two-layer lag, steps, breath, wall pose, trembling by fear | S to M | hands are alive in every second, also when nothing happens |
| 5 | Rituals: water, bar, battery, lighter with a cupped hand | M | small things to do when afraid |
| 6 | Weight: canister, wheel, battery | M | the farm's work feels like work |

If only one thing can be done after step 1, take step 4: it is on the screen all the time, the rituals for seconds.

### How to check without taste

1. `tools/capture_hand_film.gd`: the palm and the thing never more than 1 cm apart; the lamp is seen for at least 15 of 18 frames of the draw.
2. Key to result for every fast verb: at most 0.2 s, measured in a test.
3. Ten presses of F in a second: at most 3 dark-to-light changes, the last wish holds.
4. Any second of the flicker: at most 3 dips (a test over 60 s of `_flicker`).
5. Turn at 360 degrees a second at 30, 60 and 144 frames: hand and thing lag the same distance, within 1 cm.
6. Phasmophobia's bug list as cases: drop in the middle of a ritual, switch in the middle of a ritual, drop the light to take another, pick up while the phone is out, hold E while walking away.
7. The owner plays chapter 1 twice. In the second run he is asked one question: "Did you ever wait for a hand?"

---

## 10. Open questions for the owner

1. **Speed against show.** I propose: fast things never wait, slow things are a small show and can be broken off. Phasmophobia paid for this lesson in 2026. Agreed?
2. **Fear in the hands.** Trembling hands and a palm on the wall, on top of the bar. The bar stays. Yes?
3. **Running with the lighter costs double gas.** A small new rule. Yes or no?
4. **Keys ring in the hand when you run**, silent in the pocket. A small new rule. Yes or no?

---

## 11. What I could not check

- **GDC videos** (Destiny, Overwatch, Medal of Honor, Valve's doors): I read reports and slides, not the talks. Frame counts by professional animators for "take out" are therefore missing; the numbers above come from game code.
- **Pages that did not open or came cut:** GameSpot, Kotaku, CG Cookie, IMFDB, Edge on PressReader, Epic store (403); Unity on "In the Valley of Gods", S&box docs, Wolfire (404); TechRadar, PC Gamer on Phasmophobia, GamesRadar on Firewatch (cut off).
- **What Phasmophobia's players wrote** about the animations: only the studio's own words, no reviews read.
- **SOMA, Outlast, The Outlast Trials, R.E.P.O., Tarkov, Lethal Company:** no first-hand source on hands. Judging them needs somebody to film them.
- **Limit for photosensitivity:** I counted dips, not brightness on the screen. The dips are 75% of the lamp's light; whether the lit spot is big enough for the rule depends on the scene.
- **Whether the arm reaches 0.58 m** for each of the four heroes, standing and crouched.
- **All [try] numbers.**

---

## Sources

| No. | Source | Date |
|---|---|---|
| S1 | Kinetic Games, Player Character Update 0.17.0.0: https://www.kineticgames.co.uk/news/phasmophobia-player-character-update-01700 | 5 May 2026 |
| S2 | Kinetic Games, v0.17.1.0 patch notes: https://kineticgames.co.uk/news/phasmophobia-v01710-patch-notes | 11 May 2026 |
| S3 | The same notes, mirror with the date: https://patched.gg/games/phasmophobia/phasmophobia-v01710-patch-notes ; Shacknews on the apology: https://www.shacknews.com/article/149107/phasmophobia-player-character-update-apology-patch | May 2026 |
| S4 | Kinetic Games, Quality of Life Update preview: https://kineticgames.co.uk/news/phasmophobia-quality-of-life-update-preview | July 2026 |
| S5 | v0.18.0.0 notes, mirror: https://patchbot.io/games/phasmophobia/articles/879-v01800-13-willow-street-rework-quality-of-life-1 | 21 July 2026 |
| S6 | Kinetic Games, v0.21.0.0: https://www.kineticgames.co.uk/news/phasmophobia-v02100-december-update-patch-notes | December 2026 |
| S7 | Doom source, `p_pspr.c`: https://raw.githubusercontent.com/id-Software/DOOM/master/linuxdoom-1.10/p_pspr.c | 1993/1997 |
| S8 | Doom source, `doomdef.h` (35 tics): https://raw.githubusercontent.com/id-Software/DOOM/master/linuxdoom-1.10/doomdef.h | 1993/1997 |
| S9 | Quake III source, `bg_pmove.c`: https://raw.githubusercontent.com/id-Software/Quake-III-Arena/master/code/game/bg_pmove.c | 1999/2005 |
| S10 | Penumbra: Overture source, `PlayerHands.cpp` (GPL 3: ideas only, copy no code): https://raw.githubusercontent.com/FrictionalGames/PenumbraOverture/master/PlayerHands.cpp | 2007/2010 |
| S11 | Amnesia: The Dark Descent source, `LuxPlayerHands.cpp`: https://raw.githubusercontent.com/FrictionalGames/AmnesiaTheDarkDescent/master/amnesia/src/game/LuxPlayerHands.cpp | 2010/2020 |
| S12 | Valve, Team Fortress 2 update: https://store.steampowered.com/oldnews/19733 | 17 Dec 2015 |
| S13 | Counter-Strike 2 `weapons.vdata`, SteamDB mirror (first part of the file): https://raw.githubusercontent.com/SteamDatabase/GameTracking-CS2/master/game/csgo/pak01_dir/scripts/weapons.vdata | read Dec 2026 |
| S14 | Microsoft, Halo 2 first person animations: https://learn.microsoft.com/en-us/halo-master-chief-collection/h2/art/animation/animationsfpanims | Nov 2022 |
| S15 | Amnesia source, `LuxPlayerHelpers.cpp`: https://raw.githubusercontent.com/FrictionalGames/AmnesiaTheDarkDescent/master/amnesia/src/game/LuxPlayerHelpers.cpp | 2010/2020 |
| S16 | Amnesia source, `LuxHandObject_LightSource.cpp`: https://raw.githubusercontent.com/FrictionalGames/AmnesiaTheDarkDescent/master/amnesia/src/game/LuxHandObject_LightSource.cpp | 2010/2020 |
| S17 | E. Williams, Combat Canceled: https://www.gamedeveloper.com/game-platforms/combat-canceled-i-god-of-war-i-action-game-design | 15 Feb 2008 |
| S18 | Valve, Source SDK 2013, `baseviewmodel_shared.cpp`: https://raw.githubusercontent.com/ValveSoftware/source-sdk-2013/master/src/game/shared/baseviewmodel_shared.cpp | read Dec 2026 |
| S19 | S. Reitich, First-person animation: https://sreitich.github.io/fpp-animation | no date |
| S20 | MoCap Online, First-person animation guide (vendor blog): https://mocaponline.com/blogs/mocap-news/first-person-animation-guide | 17 Mar 2026 |
| S21 | Minecraft Wiki, Food: https://minecraft.wiki/w/Food | read Dec 2026 |
| S22 | W3C, WCAG 2.2, 2.3.1: https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html | read Dec 2026 |
| S23 | DICE, Creating First Person Movement for Mirror's Edge, slides: https://www.slideshare.net/slideshow/creating-first-person-movement-for-mirrors-edge-3151885/3151885 | 2009 |
| S24 | Inven Global on Overwatch's first-person talk: https://www.invenglobal.com/articles/1187/how-overwatchs-first-person-animation-breathed-life-into-heroes | 2017 |
| S25 | T. Senior, PC Gamer, Why I love watching my hands (first part only): https://www.pcgamer.com/au/why-i-love-watching-my-hands-in-first-person-games | 25 Jan 2017 |
| S26 | PlayStation Blog, Resident Evil Requiem interview: https://blog.playstation.com/?p=414601 | 29 Jan 2026 |
| S27 | Paste / AV Club, Firewatch interview: https://www.avclub.com/firewatch-interview | 2016 |
| S28 | UploadVR on Valve's doors: https://uploadvr.com/valve-vr-game-doors/ | 2020 |
| S29 | FlashlightFix, a mod for Lethal Company: https://thunderstore.io/c/lethal-company/p/ShaosilGaming/FlashlightFix/ | read Dec 2026 |
| S30 | D. Holden, Spring-It-On: https://theorangeduck.com/page/spring-roll-call | 2021 |
| S31 | Godot 4.7, Camera3D: https://docs.godotengine.org/en/4.7/classes/class_camera3d.html | read Dec 2026 |
| S32 | Godot pull request 93142: https://github.com/godotengine/godot/pull/93142 | merged 22 May 2025 |
| S33 | Godot 4.7, BaseMaterial3D: https://docs.godotengine.org/en/4.7/classes/class_basematerial3d.html (4.5 page also read) | read Dec 2026 |
| S34 | Godot 4.4, BaseMaterial3D (flags missing): https://docs.godotengine.org/en/4.4/classes/class_basematerial3d.html | read Dec 2026 |
| S35 | Godot, spatial shaders (the "stable" page, now 4.8): https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/spatial_shader.html | read Dec 2026 |
| S36 | Godot 4.7 source, `scene_forward_clustered.glsl`: https://raw.githubusercontent.com/godotengine/godot/4.7-stable/servers/rendering/renderer_rd/shaders/forward_clustered/scene_forward_clustered.glsl | 4.7 |
| S37 | Godot 4.7 source, `material.cpp`: https://raw.githubusercontent.com/godotengine/godot/4.7-stable/scene/resources/material.cpp | 4.7 |
| S38 | Unreal Engine, First Person Rendering: https://dev.epicgames.com/documentation/en-us/unreal-engine/first-person-rendering | read Dec 2026 |
| S39 | Godot 4.7, Tween: https://docs.godotengine.org/en/4.7/classes/class_tween.html | read Dec 2026 |
| S40 | Godot 4.7, AnimationNodeOneShot: https://docs.godotengine.org/en/4.7/classes/class_animationnodeoneshot.html | read Dec 2026 |
| S41 | Godot 4.7, TwoBoneIK3D: https://docs.godotengine.org/en/4.7/classes/class_twoboneik3d.html | read Dec 2026 |
| S42 | Godot blog, Inverse kinematics returns to 4.6: https://godotengine.org/article/inverse-kinematics-returns-to-godot-4-6/ | 16 Dec 2025 |
| S43 | Godot 4.7, LimitAngularVelocityModifier3D: https://docs.godotengine.org/en/4.7/classes/class_limitangularvelocitymodifier3d.html | read Dec 2026 |
| S44 | Godot 4.7, SpringBoneSimulator3D: https://docs.godotengine.org/en/4.7/classes/class_springbonesimulator3d.html | read Dec 2026 |
| S45 | Godot 4.7, advanced physics interpolation: https://docs.godotengine.org/en/4.7/tutorials/physics/interpolation/advanced_physics_interpolation.html | read Dec 2026 |

Second-hand only [2nd]: Alien: Isolation's tracker (search excerpts of https://techradar.com/news/gaming/the-technology-of-fear-how-alien-isolation-will-scare-you-back-to-the-1970s-1267946 and https://www.gamespot.com/articles/baked-in-the-past-the-lo-fi-sci-fi-of-alien-isolation/1100-6418409/); Amnesia: Rebirth's matches (excerpt of https://gamespot.com/articles/amensia-rebirth-gameplay-video-teases-the-terrors-players-will-face/1100-6482896/); The Bunker's lamp (excerpts of the Epic store article and Wikipedia).
