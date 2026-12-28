# A02. Phone, camcorder and two-hand combinations (audit, 2026-12-28)

**Кратко (RU)**
1. Телефон слева «искажается» из-за ошибки в одном числе: для левой руки не отзеркален большой палец. Рука заходит сверху, рукав закрывает пол-экрана, палец лежит на кнопках. Правка быстрая.
2. Вторая причина: по Q весь мир «наезжает» в 1,72 раза, причём раньше, чем телефон появился. Мир зумить не нужно: свой угол обзора нужен только руке и телефону, в Godot 4.7.2 это делается в нашем же шейдере.
3. Ещё четыре причины: при страхе корпус дрожит вокруг неподвижной картинки экрана, вокруг телефона облако точек, рука и кнопки засвечены добела, буквы растянуты в 1,75 раза. Дрожание вершин PS1 и «плывущие» текстуры не виноваты: ближе 2 м они выключены.
4. Когда ведёшь велик или сидишь в пикапе, Q приближает картинку и забирает мышь и цифры, а телефона нет. F светит без фонарика. На мосту в главе 1 в это попадёт каждый.
5. Правило на всю игру: ЛЕВАЯ рука держит свет и телефон, ПРАВАЯ держит вещи и камеру и открывает двери. Захваты для этого уже готовы.
6. Порядок: день быстрых правок, потом свой угол обзора для рук, потом общая машина рук (см. a01), потом мелочи: палец жмёт кнопки, рука держит осматриваемую вещь.

---

## 0. How this was checked

| Mark | Meaning |
|---|---|
| **[film]** | I looked at existing pictures: `D:/CowHorror-scratch/film/*.jpg` (28.12, 15 cells a second, hero 0) and `D:/CowHorror-scratch/cap_items/*.jpg` (25.12) |
| **[code]** | Read in the code at commit 67033c4. Not seen running |
| **[calc]** | Worked out from the constants |
| **[engine]** | Read in the engine's own source, tag 4.7.2-stable |
| **[guess]** | Judgement |

I did not start Godot. `a01_hands_state.md` covers the draw and the stow; where we meet, I say so. The finding about the left thumb (section 1, cause 1) is from a01; I checked the numbers and the films myself.

---

## 1. Why the phone "gets distorted": every suspect

| Suspect | Verdict | Why |
|---|---|---|
| Left grip not mirrored | **Guilty, the main one** | cause 1 |
| `READING_FOV` 48 | **Guilty** | cause 2 |
| Hand switching sides | **Guilty** | cause 3 |
| Fear and other camera shake | **Guilty** [calc] | cause 4 |
| Light on the hand, dotted aura | **Guilty** | cause 5 |
| Screen drawn as an overlay | **Partly**: uneven scale, a pop at the end, comes off the phone on a bike | cause 6 |
| Half-resolution picture (640x360) | **Partly**: the 160 rows of the phone get 93 pixels until the sharp overlay takes over | cause 6 |
| Near plane (0.03 m) | **Not for the phone**: its nearest point is 0.166 m away. It does cut the camcorder for a moment | section 2 |
| PS1 vertex snapping | **Not guilty**: starts at 2.5 m (1 m at "Strong"), held things are nearer than 0.7 m | `psx_material.gd:23-40`, `psx_lit.gdshader:42` |
| PS1 affine warp | **Not guilty**: starts at 2 m (1.2 m at "Strong") | `psx_lit.gdshader:65` |
| Physics interpolation | **Not guilty**: off for the head, the light in the hand and items | `player.gd:165`, `character_animator.gd:208`, `world_item.gd:69`. But the lift moves on 60 Hz ticks, see P16 |

### Cause 1. The left hand holds the phone from above [film] [code]

- The phone goes to the LEFT hand as soon as an item is in the right one (`held_hands.gd:59-64`). A flashlight that was picked up into the hand is such an item.
- `item_grip.gd:209` takes the table's `along` as it is for both hands. The other directions are mirrored, this one is not.
- The baked numbers in `grip_book.tres` show it:

| Grip | Thumb, right hand | Thumb, left hand |
|---|---|---|
| flashlight | 0.51, -0.13, -0.85 | **-0.51**, -0.13, -0.85 (mirrored) |
| lighter | 0.14, 0.84, 0.52 | **-0.14**, 0.84, 0.52 (mirrored) |
| phone | 0.42, 0.91, 0 | **+0.42**, 0.91, 0 (**not** mirrored) |

- On screen: the sleeve fills the left half of the picture, one finger lies across the keys (`f_then_q.jpg` row 4, `bottle_f_q.jpg` row 5). In the right hand the same phone looks fine (`q_once.jpg`).
- **Why nobody caught it:** the capture tool `tools/maps/handheld_view.gd` and the QA run `phone_look` only ever took the phone out with an EMPTY right hand.

### Cause 2. The world swells before the phone is there [film] [code] [calc]

- `camera_feel.gd:70` takes the view from 75 to 48 degrees. Everything gets **1.72 times bigger** in 0.28 s. A player who set 100 degrees gets 2.7 times.
- The clock of the zoom starts at the key press (`pocket_light.gd:72`). The phone must first wait for the flashlight to go down (0.25 s), be built anew (`character_animator.gd:444-448`) and come up (0.25 s).

| Time after Q | View | Phone |
|---|---|---|
| 0 | 75 | flashlight starts to go down |
| 0.28 s | 48, done | not in the picture yet (`f_then_q.jpg` row 3: the pillar grows, no phone) |
| 0.50 s | 48 | arrives |

- What the other hand holds swells too and slides over the lower edge: the flashlight's palm goes from 81% to 140% of the way from the middle to the bottom.
- The zoom was a way to read the phone without a second view for the hands. Section 4 gives the hands their own view, so the world can stay still.

### Cause 3. The flashlight jumps to the other hand [film] [code]

- With the flashlight held and lit, Q shows for 0.25 s **two flashlights**: one stays in the right hand, its copy drops out of the left (`f_then_q.jpg` row 3, cell 2). a01, H01 has the full story.
- The beam dies at the key press (`pocket_light.gd:159-160`) and does not come back when the phone goes away.

### Cause 4. In fear the phone shakes round its own screen [code] [calc]

- `StressFx` moves the camera sideways at random every frame (`stress_fx.gd:177-178`). It runs late on purpose (`process_priority = 100`, `:58`).
- `PhoneScreen` works out where the sharp screen goes BEFORE that (`phone_screen.gd:112-114, 123-133`, normal priority). So the body of the phone moves and its screen does not.
- The phone is only 17 cm from the eye, so millimetres are a lot:

| Fear | Shake | Phone body against its screen, 1080p |
|---|---|---|
| 45 | 1.4 mm | up to 10 px |
| **60 (after Arman's tape)** | 4.7 mm | **up to 34 px, new every frame** |
| 85 | 10.6 mm | up to 76 px |

- That is exactly the moment when the story says "check your phones" (`steppe_story.gd:760-767`).
- The same for every held thing, not only the phone: hands are fixed to the camera WITHOUT its shake (`player.gd:328-330` returns `global_transform`; the shake is in `h_offset` / `v_offset`). A strong hit (0.9) throws a held bottle by up to 155 px while the world 5 m away moves 14.
- Not filmed yet. The order of the calls is clear; the look has to be confirmed.

### Cause 5. Burnt white, with a cloud of dots [film]

- `PhoneLook` has a lamp 7 cm before the screen (`phone_look.gd:23-25, 44-50`). Fingers and keys are pure white in every picture, by day too (`cap_items/main/004_home.jpg`).
- The lamp on the back is switched on at every Q (`pocket_light.gd:163`, last argument `true`), at sunset too. Its glow is a 9 cm card with a dither pattern (`torch_halo.gdshader`), seen round the case as a cloud of grey dots about 340 px wide at 720p.

### Cause 6. The letters [film] [calc]

- The screen of the phone is 128 x 160. Before the face its glass is 25.9% of the picture's height:

| Window | Pixels for 160 rows | Scale |
|---|---|---|
| 720p | 186 | 1.17 |
| 1080p | 280 | **1.75** |
| 1440p | 373 | 2.33 |
| 4K | 559 | 3.50 |

- "Nearest" at 1.75 makes some strokes 1 pixel wide and some 2. The letters look bent (`p53_phone_home_own.jpg`).
- On the way up the screen is drawn in the small picture (0.58 pixel per row): noise. Then at `lift >= 1` the sharp one pops in (`phone_screen.gd:112`).

---

## 2. The camcorder

| What | Mark | Finding |
|---|---|---|
| The way up as one number, reversible | [film] | **The best movement in the game.** Keep it |
| The wrist at the face | [film] | The hand ends in a torn edge with spikes; no forearm, no sleeve (`film/camera.jpg` row 3 cells 3-5, `c1_cam_100_own.jpg`, `c2_cam_100_own.jpg`). **Likely** cause: the ball that hides the own neck (`character_animator.gd:27, 658-659`, radius 0.20 m). My estimate puts the wrist 0.195 m from its middle. Test: film once with radius 0 |
| The body cut by the near plane | [film] [calc] | A straight vertical cut with fingers floating behind it (`film/camera.jpg` row 4). The film stage has no `TapeLog`, so the view does not narrow there. In the real game it is about 0.1 s near the right edge |
| Start from the strap | [code] | It hangs at the hip (`held_hands.gd:20`) but starts from the pocket point (`world_item.gd:118`): a jump of about 19 cm in one frame. Seen by friends and by whoever looks down |
| What the hand held | [code] | Sinks alone without a hand: `HeldHands` knows only one item (`character_animator.gd:434-441`) |
| Zoom of the world | [code] | 75 to 38.6 degrees. Here it is **right**: the picture of the lens takes over |
| Walking a bike, passenger in the pickup | [code] | Z plays the sound and the camera **disappears from its strap**; nothing comes up. `hands_free()` is false (`character_animator.gd:231-232`), so `_draw` stays 0 and `lift` waits for ever (`camera_strap.gd:266`) |
| X while it is up | [code] | `ItemInspect` takes the held item = the camcorder and puts a second one into the middle of its own picture (`item_inspect.gd:184-187, 229-233`) |

---

## 3. Every combination: today and how it should be

L = left hand, R = right hand.

| Combination | Today | Should be |
|---|---|---|
| **Flashlight + phone** | flashlight held: two flashlights, phone in L with the sleeve over the screen, beam off for good. Flashlight in the backpack: phone in R, looks fine. Two different looks for one key | L puts the flashlight away, L brings the phone. The phone's own lamp is the light meanwhile. Phone away: the flashlight comes back, lit if it was lit |
| **Item + phone** | L with the broken grip; the item swells and slides down | L with a mirrored grip; R lowers the item by about 10 cm, size unchanged |
| **Item + flashlight** | item R, flashlight L; without an item the flashlight is in R, so it teleports when an item comes | flashlight always L |
| **Lighter + anything** | same as the flashlight | always L |
| **Camera + flashlight** | the flashlight teleports from R to L in one tick, then fine; the beam stays | always L: nothing to jump |
| **Camera + phone** | one waits for the other, about 1 s with no sign | same logic + a small cloth sound at once |
| **Camera + item** | the item sinks alone | R stows the item, then takes the camera; brings the item back after |
| **Heavy + light or phone** | light off, message "Both hands are full." Good. The light does not come back | same + the light comes back when the thing is put down |
| **Heavy + camera** | refused with words. Good | same |
| **Heavy + E** | done without a hand (`interaction_driver.gd:258-260`) | a nudge with the thing or an elbow [later] |
| **Riding a bike + light** | R leaves the bar smoothly, the bike wobbles. Good | same with L |
| **Riding a bike + phone** | works. Looking more than 50 degrees aside or 35 down, the sharp screen leaves the phone: the hand is held back (`character_animator.gd:240-248`), the overlay is not (`phone_screen.gd:123-133`). Nothing stops reading at full speed | the phone comes down by itself above about 3 m/s |
| **Riding a bike + camera** | "You cannot film while driving." Good | same |
| **Walking a bike + F** | **a beam with no flashlight** | R keeps the bar, L has the light |
| **Walking a bike + Q** | **the view zooms, mouse and digits are taken, no phone** | same as above |
| **Walking a bike + Z** | the camera vanishes | short refusal |
| **Pickup, driver** | F, Q as above; L is the headlights. Z refused | short refusal for F, Q |
| **Pickup, passenger** | F, Q as above; Z makes the camera vanish | light, phone and camera all work: a passenger has free hands |
| **Phone + E** | with an item in R, L is pulled away for the door: the phone drops, the zoom stays, the keys are still the phone's | R does it with the item in its fingers; the phone stays |
| **Phone + first pick-up** | the inspection opens on top of the phone; both listen to the mouse (`item_inspect.gd:229-233` does not ask) | no inspection while the phone is out |
| **Phone + till menu, paper, note** | Q still works behind them: the view zooms, the arrows go to both | Q is refused |
| **Phone + subtitles** | the subtitle box and the hand slot lie on the keypad (`main/006_snake.jpg`) | phone 3-4 cm higher, the slot hides, subtitles below |

---

## 4. The rule of the hands

**One sentence:** the left hand lights and phones, the right hand takes, holds and films.

| Hand | Holds | Does |
|---|---|---|
| **LEFT** | flashlight, lighter, phone; one at a time | leaves the bar of a bike |
| **RIGHT** | the thing from the backpack, the camcorder | doors, buttons, pick-ups, throws, also with a thing in it |
| **BOTH** | a heavy thing; the wheel | nothing else |

Why this one:
- It is the only split that needs no new grips: `flashlight/l` (three makes), `lighter/l`, `phone/l`, `camcorder/r` are all baked. Only `phone/l` has to be baked again.
- The owner's rules come for free: one light at a time; phone and camera never together.
- The light never moves when a door is opened.
- It agrees with a01, section 4.2. One difference: a01 counts walking a bike as "both hands". I would let the LEFT hand go from the bar there. The bridge is walked with bikes in the dark, and today the beam works there.

**Price, say it to the owner:** reading the phone puts the flashlight out for that time. I think it helps the horror: strong light or information, not both. If he wants both, the cheap way is a clip on the backpack strap: the flashlight goes on shining from the chest while the phone is out.

---

## 5. How to draw things in the hand properly (Godot 4.7.2)

### 5.1 What the engine offers [engine]

| Option | Where | What it does |
|---|---|---|
| `use_fov_override` + `fov_override` | `BaseMaterial3D` | own angle of view for this material. It is only a few lines of generated shader: two numbers of `PROJECTION_MATRIX` are replaced, not in the shadow pass (`material.cpp:1442-1452`) |
| `use_z_clip_scale` + `z_clip_scale` | `BaseMaterial3D` | draws the thing nearer in depth, so walls do not cut it. Light and shadows stay right; the docs warn about SSAO and SSR (I found neither in the current levels) |
| `Z_CLIP_SCALE` | any spatial shader, `vertex()` | the same, for our own shaders |
| `PROJECTION_MATRIX` | any spatial shader, `vertex()`, can be written | the way to an own angle in our own shaders |

**Do they work with `psx_lit.gdshader`, which writes `POSITION` itself? Yes, both:**
- `Z_CLIP_SCALE` is applied after the position, also when `POSITION` is overridden (`scene_forward_clustered.glsl:523-527` and `:701-705`).
- For the angle the engine's own line does not help us, because our shader computes the position. But it computes it with `PROJECTION_MATRIX` (`psx_lit.gdshader:39`). Change the matrix BEFORE that line and it works.

**What `z_clip_scale` does not do:** it does not save from the near plane. What is nearer than 0.03 m is still cut. The own angle solves that: things can be held further away and still look big.

### 5.2 The recipe (not run yet)

```glsl
// first lines of vertex(), before "vec4 clip = ..."
if (held_on && !IN_SHADOW_PASS) {
	float aspect = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0];
	float f = sign(PROJECTION_MATRIX[1][1]) / tan(radians(held_angle) * 0.5);
	PROJECTION_MATRIX[0][0] = f / aspect;
	PROJECTION_MATRIX[1][1] = f;
	Z_CLIP_SCALE = 0.9;
}
```

| Part | How |
|---|---|
| Who gets it | the viewer's own arms and what they hold. Never friends, never the world copy of the same item: `PsxMaterial` shares materials between copies (`psx_material.gd:94-96`), so the switch must be an `instance uniform`, as `psx_hide_sphere` is today |
| Shaders | `psx_lit` (own-body variant, made in code by `OwnBodyLook`), `lcd`, `torch_halo`. Plain materials (lens, lamp, glass) use the built-in switches |
| Angle at rest | **75, whatever the player set.** Then no hold point has to be tuned again, and hands look the same at 60 and at 100 degrees |
| Angle for the phone | goes to about 48 for the LEFT arm and the phone only. The world stays |
| `Z_CLIP_SCALE` | 0.9 puts everything held before anything further than 0.30 m, which is the radius of the body [calc]. Walking a bike the eye is 20 cm further forward: 0.7 (0.10 m) |
| Arms apart from the trunk | the body is one mesh; `mat_hand` is a surface of its own, the sleeve is not. Make a mask from the bone weights (arm left, arm right) once per model into a custom vertex channel. **The same mask keeps the neck ball off the arms**: it repairs the torn wrist |
| Reaching for the world | on a door, a handlebar, a button the arm must meet a real point: blend the angle back to the world's as the gesture's weight grows |
| Shake | place hands from `camera.get_camera_transform()` (it includes the shake), not `global_transform`. The world shakes, the hands stay in the picture |
| Sharp phone screen | do not ask the camera any more. The corners are fixed before the eye, so: `x / (-z * tan * aspect)`, `y / (-z * tan)` with the hand's angle |
| Whole pixels | choose the phone's angle so that the glass is 160 x 1, 2 or 3 pixels: 720p x1 = 54.8 degrees, 1080p x2 = 42.5, 1440p x2 = 54.8 [calc] |
| Culling | the engine drops things outside the CAMERA's view. When the camera narrows (zoom, `LookLock` 20 degrees), give held things a big `custom_aabb` |
| Story cameras | skip it when the camera sees layer 21, as the ball does (`own_body_look.gd:18`) |
| Risk | in Forward+ a pixel looks up its lamps by its place on the screen (`:1542`). A thing drawn elsewhere than it stands could miss a small lamp. Our lamps for the hand surround the camera, so I expect nothing; look at it on film |
| First-use hitch | new shader variants: draw them once behind the loading screen |

### 5.3 Other ways, and why not

| Way | Good | Bad |
|---|---|---|
| **Own angle in the shader** (above) | no second picture, right light and shadows, half a day for the shader | a mask for the arms |
| Second `SubViewport` with its own camera, laid over the first | full freedom, hands could be sharper | the lamps are worked out twice, the PS1 post effect must be joined again, sharp hands in a rough world. Cost on weak laptops not measured |
| World zoom (today) | nothing to build | cause 2 |
| Move the near plane | one number | does not touch the real problems |

---

## 6. Other things looked at close

| Thing | Now | Verdict and wish |
|---|---|---|
| **Newspapers, diary** (`paper_reader.gd`) | 2D page, rises in 0.32 s, turns, torn halves fly in and are taped, closes at a step or a hunter | **Good.** Wish: two thumbs at the edges |
| **Item inspection** (`item_inspect.gd`) | appears at once in the air, no hand, disappears at once. Size is right only at 75 degrees (`:163`). Big things are held up to 0.95 m away and stick into the shelf they came from | needs the hand and the way (P11) |
| **Notebook** (`notebook_panel.gd`) | a panel with text while Tab is held | works; not a thing in the world. Low priority |
| **Till** (`shop_menu.gd`) | a window with lines and a "Pay" button; no gesture, no money, nothing on the counter | the first place where the team does something together; P17 |
| **Files on the camcorder** (`camera_menu.gd`) | the flip screen big and flat, 320x240, own pixels | good |

---

## 7. Problems, worst first

| Id | Problem | Where | Severity | Cost |
|---|---|---|---|---|
| **P01** | Phone in the left hand: sleeve over half the screen, finger on the keys | `item_grip.gd:209`; `grip_book.tres` `phone/l`; `phone_pose.gd:9` | breaks | S |
| **P02** | Q makes the whole world swell 1.72 times, before the phone is there | `camera_feel.gd:70`; `pocket_light.gd:72`; `character_animator.gd:444-448` | breaks | M |
| **P03** | Q, F, Z work without hands: walking a bike, in the pickup | `character_animator.gd:231-232, 443`; `pocket_light.gd:104-110, 146`; `flashlight.gd:132`; `camera_strap.gd:142-157, 266` | breaks | S |
| **P04** | Flashlight and phone: the flashlight changes hands, doubles, and the light never comes back | `held_hands.gd:59-64`; `pocket_light.gd:159-160` | breaks | M |
| **P05** | In fear the phone's body shakes round its still screen; hits throw everything held | `stress_fx.gd:58, 177-178`; `phone_screen.gd:112-114, 123-133`; `player.gd:328-330` | breaks | S |
| **P06** | The wrist is torn when the camcorder is at the face | `character_animator.gd:27, 658-659`; `own_body_look.gd:18` | noticeable | S |
| **P07** | Fingers and keys burnt white; a cloud of dots round the phone, lamp on in daylight | `phone_look.gd:21-25, 44-50, 91-105`; `pocket_light.gd:163`; `torch_halo.gdshader` | noticeable | S |
| **P08** | Subtitles and the hand slot lie on the keypad, the bottom row of keys is cut off | `phone_pose.gd:9`; `hotbar.gd:69` | noticeable | S |
| **P09** | Uneven letters; noise on the way up, then a pop | `phone_screen.gd:77, 112`; `phone_pose.gd:9-12` | noticeable | S |
| **P10** | Changing things: the old one sinks without a hand, the camera starts 19 cm beside its strap | `character_animator.gd:434-441`; `world_item.gd:104-118` | noticeable | M |
| **P11** | Inspection: pops up in the air without a hand, opens over the phone and the camera, sticks into shelves | `item_inspect.gd:115-141, 144-158, 163, 229-233` | noticeable | M |
| **P12** | E with the phone and an item: the phone is pulled away, the zoom stays | `interaction_driver.gd:272-281`; `character_animator.gd:443` | noticeable | S |
| **P13** | Q works behind the till menu, papers and notes | `pocket_light.gd:79-84` | noticeable | S |
| **P14** | On a bike the bright screen comes off the phone; reading at full speed | `character_animator.gd:240-248`; `phone_screen.gd:123-133` | noticeable | S |
| **P15** | The phone is a picture nailed to the eyes: no sway, the thumb never presses, a key goes in by 0.9 mm | `phone_pose.gd:17-24`; `phone_look.gd:26, 132-144` | polish | M |
| **P16** | On 120-144 Hz screens the hand moves in 60 Hz steps while the view is smooth | `player_sync.gd:66-70`; `character_animator.gd:448` | polish | S |
| **P17** | Till: no hand, no money, nothing on the counter | `shop_menu.gd:67-110` | polish | M |
| **P18** | The near plane cuts the camcorder for about 0.1 s | `player.tscn:67`; `camcorder_pose.gd:13-16` | polish | S |

---

## 8. Order of work

| Step | What | Cost | What the owner sees |
|---|---|---|---|
| **1. First aid** | P01 (mirror, bake, a test for every left grip), P03 + P13 (one question `can_use_hand(side)` for all keys), P05, P07, P08; P02 half-way: the zoom waits until the phone is half up | about a day | the phone is readable in both hands; no more zoom without a phone |
| **2. Own view for the hands** | section 5: include, mask, own angle, whole pixels. Closes P02, P06, P09, P18 | M | Q lifts a phone, the world stays still |
| **3. The rule of the hands** | together with a01's machine: P04, P10, P12, P14, P16 | M | one key, one movement, always the same hand |
| **4. Life** | P11, P15, P17 | M | the hand holds what is looked at; the thumb presses; money on the counter |

**New film cases** for `tools/capture_hand_film.gd`: phone at fear 60; phone while walking a bike; phone and camera as a passenger; phone + door with an item; phone on a bike looking aside; camera with the neck ball off; first pick-up; view set to 60 and 100. All four heroes for the phone in the left hand (hero 0 has a sleeve only on the left arm).

**Done when:**
1. The world's view never changes on Q.
2. The left phone picture is the mirror of the right one.
3. The sharp screen and the glass are never more than 1 px apart, at fear 85 too.
4. No light without a lamp, no zoom without a phone, in any state of section 3.
5. The glass is a whole number of pixels per phone pixel at 720p, 1080p, 1440p.

---

## 9. What works well and must stay

- The camcorder's way up and its flip screen with the live picture.
- The phone itself: menus, SMS, snake, radio; a real thing of 2006. In the right hand it already looks right.
- The sharp screen over the glass: the right idea, readable at any quality.
- Walking slowly while reading, with the feet free: tension for nothing.
- "Camera first down, then the phone": the logic of the exchange.
- Heavy things: clear refusal with words.
- The hand that leaves the bar on a bike.
- Friends see the phone further from the face (`PhonePose.SEEN`), so it reads from outside.
- PS1 wobble switched off close to the eye.
- Papers and the diary.

---

## 10. Questions for the owner

1. Light and phone always in the LEFT hand, things and camera in the RIGHT. Yes?
2. The flashlight goes out while the phone is before the face and comes back by itself. Yes? Or should it shine on from a clip on the strap?
3. Walking a bike: may the left hand let go to hold the light? (I would say yes: the bridge is dark.)
4. May a passenger in the pickup film and use the phone? (I would say yes.)

---

## 11. Not checked

- Nothing was run by me. P03, P05, P10, P12, P13, P14, P16 are read from the code, not seen.
- P06: the ball as the cause is an estimate, not proved.
- The shader of section 5 was not compiled. The engine's side was read in the source, Forward+ only.
- How the left phone looks on heroes 1-3.
- Cost of the second-viewport way.
- Chapters 3 and 4 and the old video phone.
- Sounds: not heard.
