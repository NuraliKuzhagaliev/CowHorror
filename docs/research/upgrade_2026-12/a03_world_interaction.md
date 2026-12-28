# A03. Interaction with every object of the world (chapters 1 and 2)

**Коротко по-русски**

1. Главная беда одна и та же везде: предмет отвечает мгновенно, а рука приходит потом. Батончик исчезает с полки в тот же кадр, рука тянется к пустому месту, а вещь прилетает снизу, от бедра.
2. Самые важные моменты истории сделаны «выключением картинки»: брезент просто пропадает, деталь пикапа просто появляется, камера Армана после E остаётся лежать в траве, ключ с пояса фермера снимается указательным пальцем под щелчок выключателя.
3. Спрятаться и сесть на велик — это телепорт за один кадр с резким поворотом взгляда. Готовые анимации посадки на велик и входа в шкаф уже лежат в моделях Алины, Данила, Киры и Армана, но игра их ни разу не включает.
4. Ремонт, засовы и решётка: держим E 3–12 секунд, ничего не движется и ничего не слышно, хотя фермер этот «шум» слышит. С аккумулятором и колесом в руках рук в анимации нет вообще.
5. На ферме открываются 60 дверок и ящиков, вещи лежат в 6. Остальные пустые, и игра об этом молчит. На заправке морозильник, автоматы, касса и половина товаров мёртвые, хотя ящик кассы и крышка морозильника уже сделаны в карте отдельными деталями.
6. Предлагаю один «договор взаимодействия» из пяти частей, общий код для всех предметов и автоматический тест, который обходит обе главы и не пропускает предмет без руки, движения и звука. Образец уже есть в игре: посадка в пикап и обычные двери в доме.

---

## 0. What was read, what was not

- Read in the main tree at commit `67033c4` (same as this worktree). Every file:line below was opened and checked there.
- Method: reading code, reading node names inside the `.glb` maps, and measuring the sound files (length and loudest moment) with ffmpeg.
- **Not done:** the game was not started, no screenshot was taken, nobody listened to a sound. Everything about how a picture looks is derived from the code. Marked "(derived)" where it matters.
- No web research here; other notes of this folder do that.

### Two corrections to older documents

| Older text | What the code does now |
|---|---|
| `CHARACTER_AUDIT.md`: hands reach, take, open doors, both rigs | True for room doors. Not true for furniture, shop goods, the key at the belt, bolts and truck parts: they get a pointing finger, or no hand |
| `STORY_BIBLE.md` 5.5: "one picks the camera up" | Nobody picks it up: it stays in the grass until the tape is over (section 3, no. 5) |

---

## 1. How touching works today

| Step | Where | Fact |
|---|---|---|
| Aim | `game/player/player.tscn:81-86` | One thin ray, 2.2 m. No help for small things (keys are 11 x 4 x 7 cm) |
| Focus | `game/player/interactor.gd:150-166` | Lights the meshes **under** the touched body. Items: a soft rim. Room door: the whole leaf goes yellow. Furniture, pads, bolts, hiding places: nothing, because their body has no mesh under it (`openables.gd:149-157`, `repair_point.gd:41-54`, `hide_spot.gd:139-140`) |
| Prompt | `ui/hud/hud.gd:156` | `"[E] " + words`. Tap and hold look the same. The letter E is written into the code: wrong after rebinding and on a gamepad |
| Press | `interactor.gd:65-74` | The hand starts at once on the own machine; a guest's request goes to the host and back |
| Which hand move | `interactor.gd:78-86` | Only three answers: a `WorldItem` is "take", a `Door` is "door", **everything else is "interact" = a pointing finger** (`pose_planner.gd:250-254`) |
| Hand arrives | `pose_planner.gd:276` | 0.22 s after the press (door: 0.17 s) |
| Object answers | each object | At once, except room doors, which wait 0.16 s for the hand (`door.gd:11, 157`) |
| Hold | `interactable.gd:52-74` | Host counts; letting go or looking away drains three times as fast as it filled. The hand circles by 1.2 cm (`pose_planner.gd:219, 266-272`) |
| Both arms full | `interaction_driver.gd:272-276` | Hugging the battery or the wheel returns -1: "done without a hand" |
| Camera | whole project | No interaction moves the camera. `shake()` is used only by scares, falls, bumps and the live wire |

So the base is good (IK hands, grips, host rules, everybody sees the gesture). What is missing is the **shared timing** between hand, object and sound.

---

## 2. Every kind of thing a player can touch

Marks: **A** anticipation, **C** contact, **R** response of the object, **S** sound, **F** aftermath. `+` good, `~` half, `-` missing.

### 2.1 Chapter 1, town and petrol station

| Thing | Prompt, kind | Hand | Object | Sound | Refusal | Others see | A C R S F |
|---|---|---|---|---|---|---|---|
| Bike, get on | "Ride (T: walk it)", tap | finger, then on the bars in 0.3 s | rider teleports to the saddle, look snaps to the bike's way (`player.gd:376-410`, `vehicle.gd:534`) | none | has text | body jumps, 0.3 s blend | - - - - ~ |
| Bike, get off | E, tap | none | teleport beside it (`player.gd:390-399`) | none | - | jump | - - - - ~ |
| Bike, walk it | T, or E in a walk zone | both hands on the bars, good | the **bike** jumps to the player's side from up to 2.2 m (`bike_push.gd:130-152`) | none at the grab | has text | same | - ~ - - + |
| Newspaper | "Read", tap, local | finger | stays on the table while it is "in the hands"; a flat page rises on screen in 0.32 s, closes in one frame (`paper_reader.gd:188-195`) | unfold, turn, put: good | has text | reader stands with empty hands | ~ - ~ + ~ |
| Shop door | opens by itself at 1.5 m, or E | E: handle, good | by itself: straight-line swing, stops dead (`door.gd:163`); plate swings, nice | wooden door for a glass door | locked: "Needs a key" (it is the cashier) | same | ~ + ~ - + |
| Fridge doors, 8 | "Open", tap | pull handle, good | good swing | wooden creak for a glass fridge | - | same | ~ + + - ~ |
| Goods for sale, 7 boxes | "Take ...", tap | **finger**, not a grip | a piece vanishes in one frame, and not the one looked at but the first in the list (`shop_ledger.gd:108`) | light switch click | good texts | same | ~ - - - ~ |
| Other goods, 6 boxes | none | - | - | - | silent: same look as those for sale | - | - - - - - |
| Ice cream freezer lid, 4 vending machines, pumps | none | - | lid is a ready moving part (`open_lid_azs_freezer_n70`), never used | - | silent | - | - - - - - |
| Till | menu opens by itself near the counter | none | a window with buttons; no goods on the counter, no money; the drawer `open_drawer_azs_cash_s20` is placed (`cashier_npc.gd:284-286`) and never opens | one "click" (`cashier_npc.gd:178`) | good texts | nothing | - - - - - |
| Cashier | "Talk", tap | finger pointed at him | he answers with his hands | voice blips | silent while he is busy (`cashier_npc.gd:156-163`) | yes | ~ - + + ~ |
| STAFF ONLY gate | none | - | swings only for him; its wall stays shut even while it is open (`cashier_scare.gd:103-116`) | none | invisible wall | same | - - ~ - ~ |
| Toilet door | "Open", tap | good | good | good | "Needs a key" while somebody is inside | same | ~ + + + + |
| Dog, bowl | "Feed the dog", hold 1.5 s | circles in the air, tin still in the hand | lying dog is swapped for a standing one in one frame, food appears in one frame (`stray_dog.gd:249-270`) | UI "click" at low pitch | good text | same | ~ - - - + |
| Bridge fence section | Arman does it | his hand is on it, good | constant speed for 2.6 s (`bridge_gate.gd:157-159`) | rattle, clank | - | same | + + ~ + + |

### 2.2 Chapter 1, steppe

| Thing | Prompt, kind | Hand | Object | Sound | Refusal | Others see | A C R S F |
|---|---|---|---|---|---|---|---|
| Tyres: tape, lighter, pump | "Hold: ...", 3 x 2 s | empty hand circles where the ray hits; no roll, no lighter in it | patch appears in one frame; a flame hangs by itself; the **pump works by itself** beside the wheel (`hero_bike.gd:131-143`) | best of all holds: a sound per step | good text | same | + - ~ + + |
| Arman's camcorder | "Watch the recording", tap | bends down, comes back empty | **stays in the grass**; only the prompt goes (`steppe_story.gd:708-717`, `road_clues.gd:73-79`); up to 25 s later the tape fills the screen | none | - | same | ~ - - - - |
| Backpack, piece of jacket, blood | none | - | - | - | silent | - | - - - - - |

### 2.3 Every item that can be carried (`WorldItem`)

| Action | Hand | Object | Sound | Others see | A C R S F |
|---|---|---|---|---|---|
| Pick up into a free hand | right or left hand goes out, 0.22 s | gone from its place at 0 s, starts again at the hip and flies up to the hand (`world_item.gd:385-401, 118`, `held_pose.gd:16`) | light switch, -10 dB (`world_item.gd:388`) | same | ~ - - - ~ |
| First one of a kind | same | jumps in front of the eyes for the look-over at once (`item_inspect.gd:203-212`) | same | same | ~ - - - + |
| Pick up with the hand full | left hand closes on air | simply disappears (into the backpack) | same | same | ~ - - - - |
| Put down (G) | no gesture (`inventory.gd:387-398`) | turned to the world's axes in one frame, falls without spin (`world_item.gd:417-420`) | landing sounds, good | guests see 20 steps a second, not smoothed (`world_item.gd:182-183, 449-452`) | - - ~ + + |
| Throw | good swing, right release | same missing spin | good | same | + + ~ + + |
| Carry the battery or wheel together | **no hands at all** (`player_sync.gd:135-141`) | floats at 0.9 m half way between two people up to 3 m apart (`world_item.gd:528-534`); the battery is 29 cm long | none | same | ~ - - - ~ |
| Eat, drink | none | vanishes at the click (`shop_service.gd:70`) | UI "click", only for oneself (`shop_service.gd:90`) | vanishes | - - - - ~ |

### 2.4 Chapter 2, the farm

| Thing | Prompt, kind | Hand | Object | Sound | Refusal | Others see | A C R S F |
|---|---|---|---|---|---|---|---|
| Room doors | "Open/Close", tap | **the best in the game**: lever, grip, rides along | waits for the hand, slow then free, soft stop; run into it to slam | good, but the shutting thud comes about 0.36 s too early (section 4) | locked: lever and rattle, leaf does not move; blocked by a body: silence (`door.gd:206-208`) | same | + + + ~ + |
| Basement and shelter doors | same | same | - | rattle | "Locked. **Needs a key.**" There is no key: only the story opens them | same | ~ + - + - |
| Furniture: 33 doors, 22 drawers, 5 lids | "Open/Close", tap | **finger**, although the parts have modelled handles | eased, 0.42-0.6 s, starts before the hand is there | knock comes 0.2-0.8 s after the part has stopped (section 4); the same sound for steel, wood, fridge, freezer | 54 of 60 are empty, nothing is said | same | - - ~ - ~ |
| Hiding places, 24 above and 7 below | "Hide", tap | finger | **one-frame teleport and a turn of the view** (`hide_controller.gd:137-144`); 27 have nothing that moves | only the 4 wardrobes: their doors | good text | body jumps in | - - - - ~ |
| Tarp | "Lift the tarp", hold 1.5 s | circles | **vanishes** (`farm_pickup.gd:195`); the bonnet then opens by itself, silently (`farm_pickup.gd:212`, `truck_body.gd:256`) | "rummage", once, at the end | - | same | ~ - - ~ - |
| Fuel | hold 4 s | left hand circles, the can hangs in the right one | can is gone, nothing pours | silence, then "hit_metal" | "You do not have what it takes" | same | ~ - - - - |
| Jack up, wheel on, jack down | hold 4, 7, 3 s | jack: circles. Wheel: **no hand** | nothing for the whole hold; then the part is there. The body begins to rise only **after** the hold is over and takes about 1.5 s for it (`truck_body.gd:42-45, 247`) | silence, then "hit_metal" | texts say what is first: good | same | ~ - - - ~ |
| Battery | hold 4 s | **no hand** | jumps from the arms into the engine bay | same | same | same | ~ - - - ~ |
| Belt, keys | hold 4 s, 1 s | circles | appears | same | same | same | ~ - - - ~ |
| Keys on the wall | "Pick up" | take | lie on a brown box of 16 x 2 x 14 cm made by code (`farmstead.gd:252-261`), while the artist's nail `farm_house_key_nail` is in the map | item | - | - | ~ - - - ~ |
| Arman's body | "Look at him", tap | finger | one line, once for the whole team; after that E does **nothing** and the prompt stays (`farmstead_story.gd:407-411`) | none | silent | - | ~ - - - - |
| Diary, torn halves | "Pick up", tap | finger (they are no `WorldItem`) | gone, page flies into its place in the book: very good | good paper sounds | - | sheet vanishes | ~ - ~ + + |
| Cage bolt outside | "Open the cage", hold 3 s | circles anywhere on the door (the pad is 1.0 x 1.6 m, `farm_cages.gd:89-90`) | no bolt moves; then a straight-line swing | silent hold, then unlock and a wooden creak for a steel cage | - | same | ~ - - ~ ~ |
| Cage bolt inside | "Work the bolt loose", hold 12 s | same | nothing for 12 s | **silent for the player, 12 m loud for the farmer** (`farm_cages.gd:88`, `repair_point.gd:98-104`) | text on waking: good | same | ~ - - - ~ |
| Sleeping friend | "Shake them awake", hold 12 s | circles over the body | the body does not move | none | - | same; the sleeper's sky goes red: good | ~ - - - + |
| Grate | "Pull the grate off", hold 5 s | circles | nothing, then it falls over well (`farm_underground.gd:343-344`) | silent hold, then a crash | - | same | ~ - ~ ~ + |
| Key at the farmer's belt | "Pull the key off his belt", tap | **pointing finger** | ring is gone, key in the hand | light switch click (`belt_key.gd:108-119`) | prompt only when possible: good | same | ~ - - - ~ |
| Live wire | touch | - | flash, sparks, push, jolt, a little fear | good | - | same | + + + + + |
| Hole in the fence | crouch through | none | fall from the bikes: good; the bars do not move or scrape | bike pile | - | - | ~ - - ~ + |
| Pickup seats | tap | clip with the hands | walk to the door, door opens, climb in, door shuts: **the model for everything** | door sounds | "somebody is at this door": good | same | + + + + + |
| Ignition | in the seat, hold E 1.5 s, three times | **both hands stay on the wheel** | key jumps round in one frame (`truck_body.gd:305`) | crank, cough: good | good texts | same | ~ - - + + |
| Garage and main gate | ram | - | dents, bounce, sparks, chain tears: good | good | - | same | + + + + + |
| Dream goals | walk within 1.9 m | none | light goes out, world blinks: right for a dream | good | hint after 20 s | only the sleeper | + ~ + + + |

**Count:** 48 rows. All five parts are there in 3 of them (live wire, pickup seats, garage and main gate); the room doors and the dream goals come close. Missing altogether: anticipation in 12 rows, contact in 36, response in 30, sound in 29, aftermath in 10.

---

## 3. The worst 20, by how much they hurt

| # | What the player sees | Why | Where | Do this | Cost |
|---|---|---|---|---|---|
| 1 | Anything I take is gone before my hand is there, then hops up from below | `_apply_held` hides the thing at 0 s and restarts it at the hip | `world_item.gd:385-401, 104-118`; `held_pose.gd:16` | Keep it where it lies until the hand arrives (0.22 s), then let it follow the palm. The start of the draw is its **place in the world**, the hip only for things out of the backpack. With a full hand: into the left hand, then over the shoulder. The look-over opens from the hand in 0.25 s | M |
| 2 | Hiding is a cut: I stand before a wardrobe, next frame I am in it and look out | Position and yaw are set at once; the 0.8 s blend only changes the height | `hide_controller.gd:137-144, 166-172`; `player.gd:620-622` | 0.8 s move of the eyes: hand to the door, step in, turn, doors close. Play `locker_enter` and `locker_exit` (already in the models) for the others. Cloth, wood and hay sounds. Give low places a low eye height: under the table and under the truck the eyes are at 1.55 m now (`farmstead.gd:287-296` never sets it) | M |
| 3 | I hold E at the truck for 4-7 s and nothing happens, then the part is there. With the battery or wheel I have no hands | Holds do not drive anything; `_free_side` gives -1; the points have no `step_sound` | `farm_pickup.gd:89-101, 164-172, 205-213`; `interaction_driver.gd:272-276` | Let `progress` move the part: battery lowers in, wheel goes on and turns, jack lifts the truck **during** the hold, can tilts and pours. Both hands on the part. The sounds `jack`, `ratchet`, `glug` are ready and unused here | L |
| 4 | "Lift the tarp": the tarp disappears. The first sight of the way out is wasted | `_tarp.visible = false` | `farm_pickup.gd:175-181, 194-196` | Pull it off along the truck during the hold (6 rows of vertices follow the hand), it falls, dust, a heap stays on the floor. Bonnet: opened by a player with E, with a sound | M |
| 5 | I press E on Arman's camera and it stays in the grass; much later a film starts | `put_away` only switches the prompt off | `steppe_story.gd:708-740`; `road_clues.gd:73-79` | The taker really lifts it (bend, both hands, cracked screen opens and flickers), the others see it and come. The tape begins on that small screen and grows to the full picture | M |
| 6 | I steal the key from the monster's belt with a pointing finger and hear a light switch | Default gesture, default sound, no camera | `belt_key.gd:108-119`; `interactor.gd:78-86` | Hold 1.2 s: hand closes on the ring, it jingles louder the faster the player moves, breath held, heartbeat, a snap, he freezes, then groans | M |
| 7 | Getting on a bike is a cut; it is the first thing I do in the game | `board` snaps place and yaw; Timur has a 0.35 s slide, Alina, Danil and Kira have none | `player.gd:376-410`; `vehicle.gd:534-535`; `interaction_driver.gd:284-328` (`rides` false for the human rig) | 0.6-0.8 s: hands to the bars, stand kicked up, leg over, eyes glide, look eases round. Clips `bike_mount` and `bike_dismount` (1.9 s) are in the models, unused; play them faster. Skip when the cow hunts | M |
| 8 | 12 seconds at the bolt in silence, then the farmer comes: I never knew I was loud | `noise_radius` without `step_sound`; no moving bolt | `farm_cages.gd:82-94`; `repair_point.gd:98-104`; `farm_underground.gd:126-137` | A bolt that wobbles and slides with `progress`, a clank for **every** noise the monsters hear. Rule: no noise for a monster without a sound for the player. Same for the grate: it bends first | M |
| 9 | I open furniture and take goods by poking them with one finger; in the shop another chocolate vanishes than the one I looked at | `gesture_of` knows only items and doors; the ledger takes the first piece | `interactor.gd:78-86`; `shop_ledger.gd:104-110`; `azs_shop.gd:128-142` | Each thing names its grip: pull, pinch, palm, take, two hands. Hand on the modelled handle. Take the piece nearest to the ray | M |
| 10 | What I drop snaps straight and falls like a brick; friends see it fall in steps | No gesture, identity basis, zero spin, 20 Hz poses set raw | `inventory.gd:387-398`; `world_item.gd:404-422, 449-452` | Short "lower and open the hand" gesture, release from the palm with its own turn and a little spin, smooth it for guests | S |
| 11 | Two of us carry a battery: it floats between us, our arms hang | The body is told it holds nothing while there is a helper | `player_sync.gd:135-141`; `world_item.gd:528-534` | One hand of each on its two sides, reach at most 1.2 m, else the helper lets go. Or drop the two-person rule for the battery and keep it for the wheel | M |
| 12 | I search a whole house: 54 of 60 doors and drawers are empty and nothing says so | 6 things for 62 places; no answer; no noise for the farmer either | `farm_supplies.gd:20-27`; `openables.gd:171-198` | Small useless things (spoons, a child's shoe, tins, photographs) in most of them, some fixed shut, a few with a small event. Quiet noise when opened, more when quick. **Owner's yes** for what lies there | M |
| 13 | Glass doors, fridges, steel cages all creak like wood; a drawer knocks half a second after it stopped | One wooden set for all doors; one-piece sounds not fitted to the movement | `door.gd:297-303`; `openables.gd:17, 193-197`; section 4 | Sets by material (wood, steel, glass, cage, cupboard, drawer, freezer), each cut into start, move, stop; stop is played by the end of the movement | S |
| 14 | "Locked. Needs a key." I look for a key that does not exist; or E on a door does nothing | One text for every reason; `_is_swing_blocked` returns silently | `door.gd:201-208`; `farmstead_kit.gd:25` | Reason per door: "Somebody is in there", "Chained from the other side", "Bolted". Leaf jerks 1.5 degrees with the rattle. Blocked: it stops against the body with a thud | S |
| 15 | At the till a window with buttons opens by itself; no money, nothing on the counter | `ShopMenu` is the whole act | `azs_shop.gd:92-105`; `cashier_npc.gd:173-178, 284-286` | E at the counter lays the goods on it, he moves them one by one with a beep, notes from the hand, the ready drawer slides out and shuts, change. Keep the list as a small receipt | M |
| 16 | The fed dog is lying, then standing; the food is suddenly in the bowl | Two models switched by `visible` | `stray_dog.gd:235-270` | It lifts its head, sniffs, gets up; tin tilts over the bowl, lumps fall. Afterwards E pets it | M |
| 17 | Mending the tyre, my empty hand rubs the air, the pump works alone | Only the state of the wheel is drawn | `bike_tyres.gd:117-156`; `hero_bike.gd:131-143` | Roll, lighter and pump handle go into the hands (IK on the handle), tape grows round the tyre with `progress`, tyre swells by the strokes | M |
| 18 | The station is a photo: freezer, machines, pumps, six kinds of goods, the staff gate do not answer | No code for them; nothing marks what is for sale | `riverside_kit.gd:58-60, 129-134`; `azs_shop.gd:19-25`; `cashier_scare.gd:103-116` | Cheap answers: freezer lid opens (part is ready), machine hums, eats a coin, drops a can once; pump handle lifts, dry; other goods can be looked at; the staff gate gets "Better not" | M |
| 19 | I cannot tell tap from hold; a short look aside loses a 7 s job; I work on with a hand although it was refused | Same prompt; drain 3x; the work gesture runs while E is down | `hud.gd:145-156`; `interactable.gd:17, 61-64`; `interactor.gd:52-62` | Ring at the crosshair, the word "Hold", a different mark for locked; long jobs keep what is done; the hand stops when refused; the bound key is shown | S |
| 20 | Three tries to start the engine with both hands on the wheel, the key jumps | Driver's pose has only wheel and pedals | `truck_body.gd:305`; `interaction_driver.gd:395-411`; `vehicle.gd:1766-1794` | Right hand to the key, turns with the crank, the cab shakes, the lamps sag, he is seen in the mirror | M |

### Next in line

| # | What | Where | Cost |
|---|---|---|---|
| 21 | Arman's body answers once for the whole team, then never; no reaction of the one who looks (breath, camera, fear) | `farmstead_story.gd:407-411` | S |
| 22 | The highlight has four different looks and is missing where it is needed most | `interactor.gd:139-175` | S |
| 23 | Food vanishes at a click with a menu sound; friends hear nothing | `shop_service.gd:57-91` | M (belongs to the hands note) |
| 24 | Paper is a flat picture without hands; closes in one frame; the sheet stays on the table meanwhile | `paper_reader.gd:158-195`; `papers.gd:44-70` | M |
| 25 | Straight-line movement that stops dead: the shop door by itself, a cage thrown open, the fence section, the slam | `door.gd:163`; `bridge_gate.gd:158` | S |
| 26 | Keys lie on a brown box beside the artist's nail | `farmstead.gd:252-261` | S |
| 27 | Small things need pixel aim | `player.tscn:81-86` | S |

---

## 4. Sound against movement (measured)

Loudest moment of each file against the time its movement ends.

| Movement | It stops at | Loudest moment in the file | Result |
|---|---|---|---|
| Drawer, 0.42 s | 0.42 s | `drawer_1` 0.88 s, `drawer_2` 1.26 s | knock 0.46-0.84 s **late** |
| Cupboard door, 0.55 s | 0.55 s | `cupboard_1` 0.88 s, `cupboard_2` 0.74 s | 0.2-0.3 s **late**; `cupboard_1` rattles on to 1.5 s |
| Room door shutting by hand | 0.16 + 0.66 = 0.82 s | `door_close` starts at 0.16 s, peak at 0.30 s = 0.46 s | thud 0.36 s **early** |
| Hand reaches a thing | 0.22 s | `switch` peak at 0.00 s | 0.22 s **early**, and it is a light switch |

Ready and unused in the current chapters: `map_v23/item_take.wav` (peak at 0.10 s), `map_v23/cabinet.wav`, `lib/door_creak_close.ogg`, `vehicles/jack.wav`, `vehicles/ratchet.wav`, `vehicles/glug.wav`. Nobody has judged them by ear for this use.

---

## 5. The interaction contract

Every object fulfils all five, or has no prompt.

| Part | Rule | Number |
|---|---|---|
| **1. Anticipation** | Before the press the player knows: what it is, tap or hold, free or locked. The hand sets off on the own machine at once, without the network | hand moves within one frame |
| **2. Contact** | The hand is on a **named point** with a fitting grip. The object does not move or vanish before that. The first sound is there at the same moment | 0.16-0.22 s; hand within 3 cm; sound within 30 ms |
| **3. Response** | Something moves along its real way, with a slow start and a soft or a hard stop. During a hold `progress` moves the object itself, and something changes at least twice a second. Never `visible = false` alone, never a teleport of the player | tap 0.35-0.8 s; nobody's eyes and no thing jumps more than 0.3 m in one tick |
| **4. Sound** | Start, way, stop as three sounds, by material. Everything a monster hears the player hears too | stop within 30 ms of the end |
| **5. Aftermath** | It stays changed (open, crumpled, empty), settles a little (2-4 degrees, dust), the camera nods, others see and hear the same. Once per thing somebody may say a word | camera 0.2-0.6 degrees, off with the shake setting |

**And the refusal.** Every E gets an answer in the hand first, in words second:

| Case | Answer |
|---|---|
| Locked | lever goes down, leaf jerks, rattle, the true reason |
| Blocked by somebody | starts, thud, comes back |
| Empty | it opens all the same; something worthless or a scrape of the hand |
| Part missing | the free hand touches the empty place, the words name the thing |
| Not now (story) | the hand stops half way, the hero says why |
| Not for you (scenery) | no prompt, or one look and one line |

---

## 6. How to build it once for all

1. **`TouchSpec`** on `Interactable` (a small resource): grip (take, pull, push, pinch, palm, two hands, work with a tool), the grip point (a node), contact time, sound set, camera nod, refusal key. `Interactor.gesture_of` reads it, the three guesses go.
2. **`contact` signal:** the host decides at once, every peer *shows* the change when the hand is there. For a guest the way of the hand hides the network delay (derived; to be measured over Steam).
3. **`progress` drives the picture:** `Interactable.progress_changed` exists on every peer already. Each long job gives a function `pose(share)`, as `Openables.Part.pose` and `_tip_grate` do today.
4. **Two heavy hands:** with a hugged thing the gesture moves the thing, and the hands go with it.
5. **Test that nobody forgets:** build both levels headless, collect all `Interactable` nodes, fail when one has no spec, no sound set, no moving part or no refusal. Second test: no player position jumps more than 0.3 m in a tick on hiding and mounting.
6. **Pictures:** `tools/capture_gestures`, `capture_doors` and `capture_hands` exist; add one strip of 8 frames for every kind and look at it before it counts as done.

### Order of work

| Step | What | Fixes | Cost |
|---|---|---|---|
| 1 | Spec, contact time, taking and dropping, grips for furniture and goods, tests | 1, 9, 10, 22 | M |
| 2 | Hiding and bikes with the clips that exist | 2, 7 | M |
| 3 | The four story moments: tarp, Arman's camera, key at the belt, ignition | 4, 5, 6, 20 | M to L |
| 4 | Long jobs that move and sound: truck, bolts, grate, tyres | 3, 8, 17 | L |
| 5 | Sound sets by material, refusals, prompt and ring | 13, 14, 19, 21, 25-27 | S to M |
| 6 | A world that answers: drawers, freezer, machines, till, dog, carrying together | 11, 12, 15, 16, 18 | L |

Steps 1 and 5 change the feeling of **every** object for the least work. Step 3 is what players will remember.

---

## 7. What works well; do not break it

- Getting into the pickup: walk, door, clip, seat, one at a time, the body on springs.
- Room doors: hand on the lever, waits for it, slow then free; slam at a run; monsters hear it.
- The host measures holds; two people are quicker; everybody sees the hand work.
- Gates under the pickup: dents, bounce, chain, sparks.
- The live wire: flash, push, jolt, fear.
- Diary halves that fly into their page; paper sounds; a step or a hunter closes the page.
- Tyres: three visible states, a sound for each, spare tape so nobody is stuck.
- Wardrobe doors close behind whoever hides.
- The ring at the farmer's belt jingles with his steps.
- The shop never loses a thing or the tape; unpaid goods go back.
- The grate tips over with weight; the plate on the shop door swings.
- Things land with their own sound, and monsters hear it.

---

## 8. Questions for the owner (optional, nothing is undone silently)

1. May most drawers hold small worthless things, and may one or two of them tell something about the farmer? (content, no change of the story)
2. The till: may the goods lie on the counter and the money pass from hand to hand, with the list kept as a receipt?
3. The vending machine: may it take 10-20 coins once, or only hum? (the purse is tight: 500 + 200)
4. The battery: is it still to be carried by two, or is it a one-person thing?

---

## 9. Not checked

- How any of it looks in motion: no run, no picture. The strongest guesses are nos. 1, 2 and 7; one minute of play will confirm them.
- Whether hands really touch the bodies of furniture for all four heroes (arm lengths).
- The delay over Steam for guests.
- How the unused sounds and clips look and sound in place: the clips were found by name and length only.
- Whether the 27 bare hiding places show a hidden friend standing in the open.
- Chapters 3 and 4 (raw drafts), and the hands and items in themselves (their own note).
