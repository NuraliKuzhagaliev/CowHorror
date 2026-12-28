# A09. Sound as feedback and mood (audit of chapters 1 and 2)

**Кратко (RU)**
1. База хорошая: голос коровы по дистанции, велосипед из слоёв, шины громкости, зажигалка, бумага. Но многое сделано и не подключено к картам.
2. Все шаги во всех местах звучат как бетон: готовы 7 поверхностей по 6 вариантов, но ни один пол на трёх картах не говорит, из чего он.
3. Лучшая сцена, кукуруза, звучит не по сценарию: в «тишине» между волнами корова ревёт без остановки, свой шелест стеблей не играет вообще, а её шорох тише фона.
4. Предметы появляются «из ниоткуда» и на слух: достать и убрать беззвучно, поднять что угодно (батончик или колесо) это один щелчок кнопки, еда и вода тоже щелчок.
5. Мир немой: Арман, собака, стадо и кассир ходят без шагов, велик Армана и все машины на дорогах без звука. В доме и в подвале слышен ветер в поле.
6. Сначала 3–4 дня подключения готового, потом 25 новых звуков (около 5 100 кредитов ElevenLabs без пересъёмок), потом музыка. Никто ничего не слушал: нужен владелец и «пульт звуков».

---

## 0. How this was made, and what it is worth

- Code read on `main`, commit `67033c4` (this worktree is on the same commit). When a document and the code differ, the code is used.
- All 324 sound files were measured with a small numpy script (one light ffmpeg process at a time for `.ogg`): length, loudest 400 ms (K-weighted, LUFS), start, moment of the loudest part.
- "At the ear" numbers use the formula of `CowVoice.speaker_gain` (`game/audio/cow_voice.gd`): inverse distance, the cap of the speaker, the fade to its reach. They are **calculated**, not recorded from the engine.
- "Laptop speaker" numbers cut everything under 220 Hz with a steep filter. The 220 Hz is my **assumption** about a small speaker.
- **Nobody heard anything**, neither I nor (as far as the documents say) the owner, apart from three test calls of the cow. The game was not started.
- Marks: **[V]** verified in code or measured, **[C]** calculated, **[G]** a guess that needs an ear.

## 1. The main picture

The sound work so far went into **files**. What is weak is the **wiring**: many good sounds never play, or play where they should not. So the first gains are cheap.

| Good sound that exists | Why no player hears it |
|---|---|
| Steps on wood, metal, gravel, grass, hay, water (36 files) | no floor of the current maps has the `surface` mark [V] |
| `amb_corn_ride` (stalks brushing the rider) | the only switch, `is_leading_through_corn()`, returns `false` on both maps that have it, and the riverside map has no such function [V] |
| `fl_click`, `cam_on`, `cam_motor`, `cam_nv_on`, `cam_nv_off`, `bike_creak_1..4`, `jack`, `ratchet`, `item_take`, `water_splash`, `crop_rush` | no line of the current chapters plays them [V] |
| `ambience_hall` (room tone) | only for levels with `ambience_hall = true`; the farm does not say it [V] |

## 2. Problems, ranked by how much they hurt the feeling

### 2.1 Breaks the feeling

**S1. Every step in the game is concrete.** [V]
`FootstepEmitter._surface` (`game/player/footstep_emitter.gd:127-131`) reads the floor's `surface` mark and falls back to concrete. A search of `game`, `levels`, `tools` and `assets` finds the mark only in a test level, the sandbox and old chapters. Riverside, steppe and farm have none. Dry grass, field soil, hay, shop tiles, house boards, the hangar's steel catwalk and the mud tunnels all sound the same. The farmer has the same fault: always gravel (`game/farmstead/farm_voice.gd:200`).
It is also a rule of the game that nobody can learn: steel should be 1.5 times louder for monsters, hay 0.6 (`SURFACE_FACTOR`), but with no marks this never happens.
*Fix.* One table "mesh or material name -> surface", applied when a level is built. The artist's names are clear already:

| Map | Floors found in the model | Surface |
|---|---|---|
| seg01, seg02 | `env_seg0x_ground_grass`, `_ground_sand`, `_road`, `_walkpath`, `_bikepath`, `azs_shop_floor`, `bridge2_deck`, `env_seg02_road_old` | grass, sand, asphalt, tiles, rubber path, shop tiles, concrete, gravel |
| loc03 | `env_loc03_ground_00..05` (asphalt + grass + sand in one mesh), `env_loc03_road_farm` | needs a lookup by material |
| farm | `env_farm_ground` (soil, stubble, grass, gravel, mud in one mesh), `farm_hayloft`, `farm_hangar_catwalk`, `farm_underground` (concrete, wet brick, earth, mud) | needs a lookup by material |

For mixed meshes: at load, write each triangle's material into a 1 m grid once, then steps and bikes read the grid. Cost **M** (chapter 1's riverside part alone is **S**). The bikes need the same table: `Vehicle.surface_probe` is set for the truck only, so bikes always think they are on a road, and `SteppeChase._is_in_corn` (`steppe_chase.gd:331`) can never be true.

**S2. The corn chase has no silence.** [V in code, not heard]
Story bible 5.6: between waves 5–8 seconds of silence, "only the rustling is heard". What the code does while she is low in the corn (`FieldHunt.State.STALK`, 17 m from the track):

| Sound | Meant | Real | Why |
|---|---|---|---|
| Roars | none | a roar, 0.3–1.6 s pause, a roar... | she is driven at about 6.5 m/s, so `N1Zorka._think` sets `CHASE` (`n1_zorka.gd:179`), so `CowVoice` is in the HUNT layer (`cow_voice.gd:39, 162`) |
| Gallop | none | about -14 LUFS, 15 dB over the night bed [C] | `Zorka._update_hooves` follows pace only |
| Chase breathing, chase music | none | both on | same state; she is nearer than 30 m |
| Her rustle | the star of the scene | about -40 LUFS, **11 dB under** the bed [C] | `RUSTLE_DB = -10` (`field_ride.gd:28`), speaker full at 4 m only |
| Your own stalks | loud, all the time | never plays | S9 |

The roar is also the only fair warning before a strike, and it comes from the same three files as the roars that never stop. A new player cannot learn it.
*Fix.* `FieldRide` tells the voice "low" or "up". Low: no voice, no gallop, no chase loop, music down to a pulse, bed down 7 dB, rustle up to about 6 dB over the bed. Up: everything at once. Cost **S**. This gives the best scene of chapter 1 its breath in, breath out.

**S3. The warning comes too late inside the file.** [V, measured]

| File, used as a warning | 10 dB under its peak at | Loudest at | The game's fair time |
|---|---|---|---|
| `cow_roar_1` | 0.70 s | 1.40 s | she may take a rider 1.0 s after the roar starts (`field_hunt.gd:37`) |
| `cow_roar_2` | 0.08 s | 0.24 s | good |
| `cow_roar_3` | **1.58 s** | 2.36 s | still about 20 dB down when she may strike |
| `cow_alert_1` | 0.16 s | 1.92 s | good |
| `cow_alert_2` | **1.52 s** | 2.72 s | bellow before a charge: `WINDUP_SECONDS = 0.8` (`zorka.gd:34`) |

So about one warning in three is silent when it matters. Players will call the deaths unfair and be right.
*Fix.* Cut the quiet heads (free, local) and make one set `cow_warn` that hits full level within 0.1 s and is used **only** as a warning. Add a test: every warning file reaches -10 dB within 0.15 s. Cost **S**.

**S4. Things appear from nowhere and go nowhere, for the ear too.** [V]
This is the owner's own example. The sound of a hand is missing exactly where the picture jumps:

| Moment | Now |
|---|---|
| F, flashlight | one click from a menu-sound pack, played flat, **owner only** (`flashlight.gd:137, 152`); a friend's light goes on in silence. About -34 LUFS, 4 dB **under** the night bed [C] |
| Out of the backpack, back into it | nothing (`inventory.gd:546-556`) |
| Pick up anything | the same menu click (`world_item.gd:388`): a chocolate bar, a car battery and a wheel are equal |
| Drop, throw | nothing at the hand; only the landing has a sound (good) |
| Q, phone up and down | the same menu click |

*Fix.* One "hand sounds" layer with a fixed order, driven by the hand animation, not by the key:

| Time | Layer | Example, flashlight on | Off |
|---|---|---|---|
| 0.00 s | cloth: the arm goes | jacket rustle, 0.2 s | click |
| 0.12 s | grab | plastic knock on the strap | cloth |
| 0.30 s | the thing itself | click | the thing slides into the pocket |
| 0.45 s | tail | loose battery tick | - |

If F is pressed again before the end, the layer plays the short way back from where the hand is, and never two at once. 3D, everybody hears it within 8 m. Six weight and material classes (wrapper, can or bottle, plastic, light metal, heavy, keys) cover all items through one new field in `ItemData`. Cost **M**, together with the hand animation work.

**S5. The people and animals around you are ghosts.** [V]
No step sounds for Arman, the cashier, the dog or the herd: only players, the farmer and the cow have any. Arman walks beside the player for most of chapter 1, and he rides a `HeroBike` (`road_friend.gd:114-119`) that has no ride sound at all, while your own bike has five layers. The herd bursts apart without one hoof (`herd_scatter.gd` has only two body hits). When Arman goes into the fog behind the tree, he makes no sound that could fade away and stop: the best cheap scare of the scene is not used.
*Fix.* A `StepSounds` helper that takes the stride from the distance walked and uses `FootstepBank` + S1; `VehicleRideSound` on Arman's bike (it already works from its own movement when the parent has no `speed`); a hoof loop per group for the herd. Cost **S–M**.

**S6. They say "not even insects", and the night goes on as before.** [V]
`localization/ch1_script.csv:101`: "...we haven't heard a single car since the bridge? Not even insects." At that moment (`steppe_story.gd:492`) nothing changes in the sound: the bed `amb_night_field` (ordered with "sparse lonely crickets"; I could not confirm crickets in its spectrum) and the gusts keep their level, the drone too. And no car was ever heard before the bridge either (S7). The game has no silence at all: `RiversideAmbience` has no quiet mode, `MusicDirector` by its own words "never stops", and `quiet_scene` is used only on the farm.
*Fix.* `RiversideAmbience.hush(level, seconds)`: from the thick fog on, over 20 s, insects out, wind down to a dead, close air; your own bike gets drier and louder. After a while the line comes, and it is true. The same hush for the walk behind the tree, the tape, the meeting with the sack. Cost **S** plus one bed.

**S7. Cars pass without a sound.** [V]
`CityTraffic` (`game/riverside/city_traffic.gd`) moves solid cars with headlights in the evening town and on the night highway about 20 m from the shop. The file has no audio. They also brake for a player in silence.
*Fix.* Tyre and engine loop on the nearest 3 cars, pitch and level by speed and side, a skid and an angry horn when a car stops for a player. Cost **S–M**. It makes the first ten minutes alive, and makes the silence after the bridge mean something.

**S8. There is no inside.** [V]
`RiversideAmbience.targets()` (`riverside_ambience.gd:51`) knows night, corn and speed. It does not know a roof. In the shop, the farmhouse, the slaughterhouse basement and the tunnels the player hears open-field wind in dry corn at full level. On top, `farmstead.gd:157` puts **one hall reverb on every effect of the whole map**, so the yard and the corn ring like a barn. The farm level is loaded in the middle of the corn ride without a visible cut, so the reverb switches on during the chase.
*Fix.* `Storm._look_round` already asks "is there a roof over the camera" (`storm.gd:256-264`). Use the same ray plus a few boxes: outside, room, big barn, underground. Each has its bed, a low-pass and level for the outside bed, and a reverb amount. Cost **M**.

### 2.2 Clearly noticeable

| Id | What the player notices | Cause and place | Fix | Cost |
|---|---|---|---|---|
| **S9** | Riding 500 m through corn, no stalk touches you | `is_leading_through_corn()` returns `false` (`steppe_road.gd:72`, `farmstead.gd:170`) [V] | ask `FieldRide.is_on` and the corn depth; add single slaps of leaves | S |
| **S10** | 12 seconds of forcing a bolt, 7 s of mounting a wheel: silence. Then the farmer is there | `RepairPoint` tells the monsters every tick, and the player only if `step_sound` is set (`repair_point.gd:98-104`). It is set for tyres and fuel only. Wheel: heard by monsters 20 m away (`farmstead_rules.gd:20`) | a sound per step in the rhythm of the noise ticks; `jack` and `ratchet` files exist. **Rule: what a monster hears, the player hears** | S |
| **S11** | Eating, drinking and smoking are a menu click | `shop_service.gd:90`, owner only | wrapper + bite, can + gulps, water, lighter + breath out; friends hear it | S |
| **S12** | On a laptop the scariest low sounds are gone | measured, section 6: heart -30 dB, farmer's drone -19, truck engine -24, stomps -8 to -16, cow growls -13 to -18 | add a layer at 250–900 Hz to each; do not raise the bass | M |
| **S13** | The truck, reward of all chapter 2, sounds like a toy | the engine is a 0.44 s loop of a racing car (`lib/engine_car.ogg`); no idle, no real start, no stall; the horn is a pitched metal hit (`vehicle.gd:1604`); each part ends in the same `hit_metal` (`farm_pickup.gd:169`) | own set: 2 failed starts, the start that catches, idle, drive, stall, horn | M |
| **S14** | Speech is a flat buzz in the middle of the head | a 55 ms blip every 2nd letter: Arman's sound fills **94 %** of the time, 17 a second [C] (`speech_typer.gd:8`, `speech_voice.gd:10`); one blip per person; played flat (`speech_label.gd:45`) | sound on vowels only (about 6–8 a second), 4 vowel shapes per person, the voice rises on "?" and falls on ".", played from the speaker's head | S |
| **S15** | Music is not there | drone -45 LUFS, 16 dB under the bed; full chase music about 5 dB under the bed and far under the cow [C]; one chase tune for the cow and for the farmer; no end, no relief | section 5 | M–L, owner |
| **S16** | Your own body is almost silent | own walking step on concrete about -41 LUFS, 11 dB under the night bed [C]; no cloth, no jump, no climb, no crouch | S1 first (grass is 6 dB louder), then +4 dB and the owner's ear: he called the **old** steps too loud | S, owner |
| **S17** | The shop is a cardboard box | the glass door and the fridge play a wooden house door (`door.gd:297-303`); no bell, no fridge hum, payment is one click | bell, glass door, fridge seal, compressor hum, till and coins; the bell also tells who came in | S |
| **S18** | The drawer knocks after it has stopped | the move takes 0.42 s (`openables.gd:17`), the knock in `drawer_1` comes at 0.88 s, in `drawer_2` at 1.28 s [V] | cut the heads, split "slide" and "stop" | S |
| **S19** | The same gust again and again | on the road by the station `DreadDirector` may play the wind only, every 35–80 s, and `wind_gust` has **one** file; `corn_stalker` too; the herd uses 1 moo of 5 (`herd_cow.gd:43`) | 4 takes each, or start inside a long file at a random place | S |
| **S20** | The farmer comes near and the night does not react | the bed sinks for the cow only (`riverside_ambience.gd:104`); at 10 m his walking steps are about 5 dB under the bed [C] | hush for him too; steps + lantern chain above the bed at 12 m | S |
| **S21** | The bike sounds the same on asphalt, sand, soil and corn; getting on, the stand and parking are silent | one tyre loop (`vehicle_ride_sound.gd:14`); no sound in the seat code | tyre loop per surface (S1), use the four `bike_creak` files for mounting and pushing | S |
| **S22** | Places have no life of their own: no station hum, no loose tin, no drip | only flickering lamps, live wires, crows and the storm make sound by themselves | section 4: 2–4 fixed sources and 4–8 single sounds per place | M |
| **S23** | Fear is a bar and a low thump | no breath when afraid, hiding or holding the breath (panting just stops, `breathing.gd`) | shaky breath from 50, a held breath with a small inhale, ringing ears after a scream | S |

### 2.3 Polish

| Id | What | Where | Fix | Cost |
|---|---|---|---|---|
| **S24** | A farmer behind a wall sounds as clear as in the same room | no speaker looks at walls | a ray every 0.2 s for the farmer and the cow: low-pass and -6 dB behind a wall. Rules stay the same | M |
| **S25** | Hand sounds are not levelled: lowering the camera is about 12 dB louder than raising it; the lighter's strike about 18 dB louder than the flashlight's click; `volume_db` in code hardly matters near the ear because the +3 dB cap wins | `camera_strap.gd:242`, `item_sounds.gd` | one level per class, `max_db` 0, play from the hand and not from the feet | S |
| **S26** | One click for every button; checkpoint, new goal, backpack: nothing | `core/main.gd:68` | 5 quiet sounds of one family (paper and pencil, to fit the notebook) | S |
| **S27** | 89 of 324 files have no row in `SOURCES.csv`, among them the bridge crash, thunder, camera beep, all phone and lighter sounds | `assets/audio/SOURCES.csv` | ask the friend who made the maps how these were made; this blocks a paid release, not the feeling | S, owner |

## 3. Tables

### 3.1 What the player does

"Layers": **c** cloth, **h** handling, **k** contact, **t** tail.

| Action | Sound now | Takes | Layers | Surfaces | Who hears it, how far | Verdict |
|---|---|---|---|---|---|---|
| Walk, run, crouch | `step_concrete` | 6 | k | 1 of 7 | all, 12 / 15 / 8 m | wrong surface (S1), quiet (S16) |
| Jump, climb, crouch down | none (a landing from 0.45 m has) | - | - | - | - | missing |
| Out of breath | 2 loops, boy or girl | 4 | - | - | owner only | good; friends should hear it at 5 m |
| Flashlight on, off | menu `switch` | 3 | k | - | owner only | S4 |
| Flashlight sinks, shake, dies | `fl_zap`, `fl_shake`, `fl_die` | 1, 3, 1 | h | - | all, 9 m | good |
| Lighter | open, strike, whoosh, hiss, close, drop | 1–2 | h k t | - | all, 5–10 m | good, a little loud |
| Phone out, away | menu `switch` | 3 | k | - | owner only | S4 |
| Phone keys, calls, SMS, radio | own sounds | 1 each | k | - | owner only | good; friends should hear a ring |
| Camera up, down | `cam_open`, `cam_off`, `cam_close` | 1 | h | - | all, 8 m | levels (S25) |
| Camera: record, night, zoom | code beeps; plain click; none | 1 | - | - | flat | `cam_nv_on/off` wait unused |
| Take out, put away | none | 0 | - | - | - | S4 |
| Pick up | menu `switch` | 3 | k | - | all, 12 m | S4 |
| Drop, throw | landing: wood, metal or keys | 3–4 | k | - | all, 25 m | landing good, hand missing |
| Eat, drink, smoke | menu `click` | 3 | - | - | owner only | S11 |
| Read papers | 5 rustles | 5 | h | - | owner only | very good |
| Doors | open, creak, close, slam, locked, unlock | 1–2 | k | wood only | all, 35 m | S17 |
| Drawers, cupboards | 2 + 2 | 2 | h k | - | all, 16 m | late (S18) |
| Hide | wardrobe: its doors; under a table: none | 2 | - | - | all | no cloth, no breath |
| Get on, off, park a bike | none | 0 | - | - | - | S21 |
| Ride | tyres, freewheel, chain, rattle, brake | 1–3 | k t | 1 | all, 45 m | very good base |
| Bike bell | 1 | 1 | k | - | all, 40 m | good |
| Mend a tyre | tape, lighter, pump | 1 each | h | - | all, 12 m | good |
| Truck: put in a part | silent; at the end `hit_metal` | 3 | - | - | all, 20 m | S10, S13 |
| Truck: fuel | `glug` in rhythm | 1 | h | - | all, 12 m | good |
| Truck: start, horn | `crank`, `cough`; pitched metal | 1 | - | - | all, 40–70 m | S13 |
| Cage bolt, grate | silent; at the end a slam | 1 | - | - | all, 40 m | S10 |
| Pay | till `click` | 3 | k | - | all, 15 m | S17 |
| Feed the dog | menu `click`, low | 3 | - | - | all, 12 m | needs tin, eating |
| Get hurt | `hurt`, same for all four heroes | 4 | - | - | all, 30 m | acceptable |

### 3.2 What the world does

| Thing | Sound now | Missing |
|---|---|---|
| Arman | blips, one scream, cries | steps, cloth, his bike |
| Cashier | door slam, blips, till | steps, coat, keys |
| Dog | 2 whines | claws on asphalt, panting, one bark, eating |
| Couple on the bench | blips | enough |
| Herd | 1 moo, 2 body hits | hooves, panic |
| Cars | **nothing** | S7 |
| Cow | voice by distance, bell, hooves, thunder of the long legs | hush in the corn (S2) |
| Farmer | whistle, cough, breath, stomps, lantern, roars | level near (S20), laptop (S12) |
| Broken lamps | buzz that follows the light | steady lamps are mute |
| River at night, bridge | creak, crash, breaking strips | water below, wind on the edge |
| Live wire, crows, gates, storm | present | good |

## 4. Ambience by place

| Place | Now | Bed it should have | Fixed sources | Single sounds, every 20–60 s | Silence |
|---|---|---|---|---|---|
| Under the bridge, sunset | river evening, drone | the same + concrete echo on steps and speech | water on stones, cars on the bridge above | a car over a joint, swallows, far children | the first 2 s of black: only the tape hum |
| Bike path, town | river evening, silent cars | the same | passing cars, sprinkler, a window with a TV | a dog behind a fence, far train | at the bench, by the script |
| Station yard, night | night field + the same gust | thinner night, insects near the lamps | sign and lamp hum, ice box, pump display | far truck, far dog, tin sign | none: this is the last safe place |
| Shop | the same field wind | room tone, fridge, wall clock | fridge, lamp ballast, a low radio | compressor stops with a shake | **the compressor stops just before the cashier appears** |
| Broken bridge | night field | river far below, open wind | water, hanging steel bar | small stones fall | 1 s before the span goes |
| Steppe road | night field | wind over grass, insects | wires, guardrail ticking | the one far moo | **from the fog on: dead air** (S6) |
| The tree | the same | dead air | a branch creaks, cloth in thorns | Arman's steps go away and stop | before the cut-off scream |
| Corn | the same, no stalks | none; your own stalks and breath | - | her rustle, moving | between the waves (S2) |
| Farm yard | the same + hall reverb | low wind, corn at the edge | loose tin, chain on the gate, generator hum | crow, wood crack, her bell behind the fence | when his whistle breaks off |
| Farmhouse | field wind inside | old house: wind at the windows | clock, fridge, stove | a board above you, mouse in the wall | when he stands still behind the door |
| Barns, slaughterhouse | the same | big, dry, dark room | flies, hanging hooks, a drip | rope, bird in the roof | at Arman's body: flies stop |
| Basement, tunnels | **field wind under the earth** | deep earth tone, your own breath | drips, a pipe | earth falls, his nails far off | after a crawl, wait and listen |
| Dreams | own beds, own steps | good | good | good | good |

**Where silence is a mistake:** hands (S4), long holds (S10), Arman and his bike (S5), cars (S7), food (S11), the shop (S17), getting on a bike (S21).
**Where sound is a mistake:** the corn between waves (S2), "not even insects" (S6), indoors and below ground (S8), the drone that never ends (S15).

## 5. Music

| When | Now [V] | Proposal |
|---|---|---|
| Menu | the cave drone | the farmer's tune, slow, on one instrument |
| Sunset ride | the same drone, not audible | nothing, or a song from a phone or a car: 2006, our own tune |
| Station | the same | a low radio in the shop; it dies before the cashier |
| Steppe, tree | the same | none at all |
| Cow appears | none of its own | one long rising tone, cut on the first roar |
| Chase | one CC0 loop within 30 m, fades in over 2–3 s | two layers: pulse (she is low), full (she is up); a last hit and a quiet tail when it is over |
| Farm, searching | drone | a very thin layer that grows with each part in the truck |
| Farmer hunts | the **cow's** chase music | his own: the whistled tune, broken and low |
| Truck breaks the gate | none | the only "we did it" music in the game, 20 s, cut dead by the storm |

The farmer's tune is the thread: Arman's tape has it, the farm has it, the menu can have it. The story bible still has the tune as an open question (section 11), so this **needs the owner**.

## 6. Numbers

**At the ear against the night bed** (bed: mean -29.4 LUFS on its bus) [C]

| Sound | At the ear | Over the bed |
|---|---|---|
| Flashlight click | -33.7 | **-4 dB** |
| Own step, concrete, walk / run | -40.8 / -36.6 | **-11 / -7** |
| Own step on grass, if it were used | -34.7 | -5 |
| Eat or drink | -36.4 | -7 |
| Pick up, 1 m | -24.4 | +5 |
| Lighter strike / hiss | -15.9 / -23.2 | +13 / +6 |
| Camera up / down | -30.7 / -19.0 | -1 / +10 |
| Cow low in the corn: rustle at 17 m | -40.0 | **-11** |
| Cow low in the corn: gallop at 17 m | -14.4 | **+15** |
| Farmer's steps, 10 m, walking | -34.8 | -5 |
| Music: calm drone / full chase | -45.4 / -34.2 | -16 / -5 |

Loudest 400 ms of each file (the mean for the music) against the mean of the bed. A short step is easier to notice than such a number says, so the ear decides.

**What a laptop speaker loses** (everything under 220 Hz cut) [C]

| Sound | Loses | Sound | Loses |
|---|---|---|---|
| Heartbeat (made in code, 70 to 42 Hz) | **30 dB** | Farmer's stomps | 8–16 dB |
| Truck engine | **24 dB** | Cow growls | 13–18 dB |
| Farmer's drone `presence` | **19 dB** | Thunder of her legs | 13 dB |
| Far thunder | 17 dB | Drone music | 12 dB |
| Cow roars | 0–1 dB (good) | Night bed, steps | 0–1 dB (good) |

## 7. The 25 sounds to add or replace, by effect on the feeling

"Sec" = seconds to order. ElevenLabs costs 10 credits a second on this account (measured in `docs/AI_SOUNDS_CH1.md`; not checked again). Together about 511 s = **5 100 credits**, with retakes perhaps 8 000. Several takes in one order, cut apart afterwards.

| # | Sound | Now | Sec | One line to generate or build it |
|---|---|---|---|---|
| 1 | Steps on field soil, shop tiles, dry sand (6 takes each) | concrete | 18 | "One person in sneakers walking evenly on dry crumbly field soil / on old floor tiles in a small shop / on dry sand over asphalt, eight separate steps, close, only the steps." |
| 2 | Hand and cloth: take out, put away | none | 12 | "Close: a hand goes into the pocket of a nylon windbreaker and pulls out a small hard object, four separate times, short, dry." And the way back. |
| 3 | Flashlight click, on and off | menu click | 5 | "Close: the stiff slide switch of an old plastic flashlight, on and off, three pairs, with a tiny rattle of the battery." Try the unused `fl_click` first. |
| 4 | Pick up by class: wrapper, can or bottle, plastic, light metal, heavy, keys | menu click | 30 | "Close: a hand lifts a heavy car battery from a concrete floor, a scrape and a grunt of weight, two times." One order per class. |
| 5 | The cow low in the corn, moving loop | 3 bursts, too quiet | 20 | "A very heavy animal running low through dry corn at a steady distance, stalks parting and closing, no voice, no hooves, continuous loop." |
| 6 | Warning roar only for a strike | late roars | 6 | Cut from the present takes; else "A huge cow-like monster roars suddenly, full force from the first instant, one second, outdoors at night, short echo." |
| 7 | Cars: tyre loop, 3 pass-bys, skid, horn | none | 33 | "An old Soviet sedan passes at 60 km/h on dry asphalt, heard from the roadside, evening, single pass, no music." |
| 8 | Speech syllables: 4 vowels a hero | 1 blip | 0 | Code: a soft pulse wave through two vowel filters (a, o, e, u), 70 ms, pitch falls at a full stop and rises at a question. |
| 9 | Your own body in the corn: single slaps | none | 6 | "Dry corn leaves slap against a jacket and a bicycle, eight separate short hits, close, night." |
| 10 | Dead air in the fog (loop) | field wind | 20 | "Almost total silence in thick night fog on an open road: a dull, close, muffled air, no insects, no wind, very quiet, uneasy." |
| 11 | Room tones: house, shop, big barn, underground | field wind | 80 | "Room tone of an empty old wooden house at night, faint wind at the windows, one slow clock in another room, loop." One each. |
| 12 | Truck: two failed starts, the start that catches, idle, drive, stall, horn | racing car loop | 29 | "An old Soviet pickup truck, starter motor turning slowly, coughing and dying; then the same, catching and settling into a rough idle." |
| 13 | Work sounds: bolt being forced, wheel nuts, battery clamps, belt | silent | 21 | "A rusty iron bolt is worked loose by hand from inside a cage: squeaks, small knocks, eight separate efforts, close." |
| 14 | Eat and drink: bar, can, water, cigarette | menu click | 24 | "Close: a chocolate bar wrapper is torn, two bites and quick chewing by a hungry teenager." One each. |
| 15 | Heartbeat for small speakers | 42–70 Hz sine | 0 | Code: two knocks (lub, dub), each a 60 Hz thump **plus** a 300–700 Hz muffled click, 0.16 s apart. |
| 16 | Farmer near: steps with cloth, lantern chain, wet breath at 300–900 Hz | bass only | 12 | "A giant barefoot man in a padded jacket walks slowly on packed earth, cloth and a lantern handle creak with every step, six steps." |
| 17 | Shop: bell and glass door, fridge door, fridge hum, till and coins | wooden door | 25 | "A small brass bell over a glass shop door rings as the door opens and closes, 2006 petrol station, dry room." |
| 18 | Herd running, panic moos | 1 moo | 18 | "A dozen cows break into a panicked run on dry earth, many hooves, frightened short moos, passing close." |
| 19 | Dog: claws, panting, one bark, eating from a tin | 2 whines | 20 | "A medium stray dog trots on asphalt, claws ticking, panting calmly, close." |
| 20 | Fear breath, boy and girl: shaky in, held, let go | none | 24 | "A frightened teenage girl holds her breath in hiding: a small sharp inhale, silence, then a shaking quiet exhale, very close, no voice." |
| 21 | Farm single sounds: loose tin, gate chain, board crack, hooks | crows | 30 | "A loose sheet of roof metal lifts and drops in the wind on an abandoned farm at night, four separate times, distant." |
| 22 | Iron doors: cage, garage | wooden door | 18 | "A heavy welded iron cage door swings on dry hinges and hits its frame, three separate times, stone basement." |
| 23 | Underground single sounds: drip, falling earth, nails on clay far off | none | 16 | "Deep in a narrow earth tunnel: a slow drip, small clods of earth fall, long silence between, close and dull." |
| 24 | Night road single sounds: far truck, far dog, wire hum, and 3 more gusts | 1 gust | 20 | "Night by a lonely petrol station in the steppe: a truck passes far away on the highway, fades out; later a dog barks once." |
| 25 | Four short music hits: the body found, taken, escaped, gate broken | none | 24 | "A low bowed metal tone swells for three seconds and stops dead, no melody, horror game stinger." The last one: warm and rising. |

Rules for each: 3 or more takes for anything heard more than five times; start within 50 ms; energy at 250–900 Hz; mono for 3D; a row in `SOURCES.csv`.

## 8. Order of work

1. **Wire what exists (3–4 days, no credits).** S1, S2, S3, S5, S6 (hush), S9, S10 (jack, ratchet), S18, S20, S21. After this step the game sounds like another game.
2. **Hands and things (with the hand animation work).** S4, S11, S17, S25. Sounds 1–4, 14, 17.
3. **Places.** S7, S8, S22, S24. Sounds 7, 10, 11, 18, 19, 21–24.
4. **Fear, threat, reward.** S12, S13, S14, S23. Sounds 5, 6, 8, 12, 13, 15, 16, 20.
5. **Music,** once the owner has chosen the tune. S15.

**How to check without ears.** Four automatic tests: every floor in the four map models has a surface; every item has "take", "put away" and "land"; every warning reaches -10 dB within 0.15 s; every class of sound lies in its band against the bed. The tool `tools/audio/cow_levels.py`, described in `docs/COW_VOICE.md`, records real levels from the engine and can be widened from the cow to everything.

**How to check with ears.** A **sound board** in the dev menu: a list of all sounds in the order above, played at the right distance over the right bed, with three buttons: good, wrong, too loud. The owner needs about 20 minutes, on headphones and once on the laptop's own speakers. The answers go to a file that Claude reads. Cost S, and it is worth doing first.

## 9. Questions for the owner (optional)

1. **Steps.** You once found them too loud. That was an old set. May your own steps become a little louder again once the surfaces are right?
2. **The farmer's tune.** May we write our own simple tune and use it for the menu, the tape, the farmer and his chase?
3. **Arman's cries.** `voice/en|ru/arman_take_run.ogg` and `arman_take_hit.ogg` are generated voices. The rule is "no recorded voice acting". Do cries count as sound effects? I think they should stay: the scene needs them.
4. **The map pack's sounds.** Who made them, and with what? (S27)

## 10. Not checked

- Nothing was heard; the levels come from a formula, not from the engine.
- Whether the crickets ordered for the night bed can be heard in it.
- Chapters 3 and 4, and voice chat with real people.
- The sound cost on a weak PC. The one-shot limit is 24 (`Sfx.MAX_ONE_SHOTS`); `ItemSounds` and `VehSfx` do not count towards it.
- How other games of the genre are mixed: this note looks at our game only. `docs/research/GENRE_ANALYSIS.md`, section 4.9, also found sound to be the weaker side.
- The present ElevenLabs balance.
