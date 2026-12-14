# NEW_STORY_DIFF: the 4-chapter story (2026-12-14) against the built 5-chapter graybox

> **Кратко (RU).**
> 1. Новый сюжет из 4 глав (АЗС и кукурузное поле, ферма с ремонтом машины и погоней, село и полицейский пост, лес и вышка лесника) заменяет старые 5 глав; документ сверяет каждую сцену старого и нового сюжета.
> 2. Остаются: корова Зорька как главный монстр, фермер Кремень (монстр главы 2), ферма «Рассвет», полицейский пост, машина, чекпоинты, система катсцен, смерть и спектатор, Арман как друг с видеокамерой (имя сохранено).
> 3. Уходят: лагерь в степи, костёр, курган, Суходол, улики E1-E7 и концовки A/B/C; их место занимают видеозаписи с оценкой качества и две концовки (военные поверили / все погибли).
> 4. Новое: видеокамера и галерея записей, бензин и ремонт УАЗа, дробовик, рации, синхронное включение щитков, свет вышки как безопасная зона, перманентная смерть в главе 4.
> 5. Все решения там, где черновик молчит, помечены [D]; пять дорогих вопросов вынесены в конец с ответом по умолчанию.

Sources read for this document: `docs/story/STORY_DRAFT_2026-12-14.md` (whole), `docs/GDD.md`, `docs/CHAPTERS_SPEC.md`,
`docs/chapters/ch1..ch5_mechanics.md`, `docs/PROJECT_CONTEXT.md`, `docs/MECHANICS_AUDIT.md`, `docs/CUTSCENES.md`,
`docs/CHARACTER_INTERACTION.md`, `docs/ASSETS_riverside.md`, `docs/MOVEMENT_CONTROLS.md`, and the code named in each row.
Note: the draft points to `docs/story/STORY_DIFF.md`; that file does not exist. This document replaces it.

Companion documents: `NEW_STORY_SPEC.md` (chapters, maps, beats), `NEW_MECHANICS.md` (every rule and interaction),
`NEW_STORY_PLAN.md` (work packages for parallel builders).

---

## 1. Names, people and places (2006, Kazakhstan)

The four player characters stay: **Timur, Alina, Danil, Kira** (`PlayerRegistry.CHARACTERS`). Their GDD 7.1 looks and voices stay.

| Role | Name | Why |
|---|---|---|
| NPC friend with the camera | **Arman** (20), Danil's cousin, unchanged | [D] The model `assets/models/characters/arman.glb`, `ArmanNpc` (`play`, `die`) and his ride logic (`ScriptedMover`, `Ch1Rules.arman_route()`) already exist; the outline's NPC is the same role (organiser, loud, disappears behind a tree). |
| The city they leave | unnamed river city ("the city") | [D] The artist's riverside stretch (`docs/ASSETS_riverside.md`) shows 9-22 storey blocks, a bridge, graffiti "НЕ ХОДИ ЗА РЕКУ" / "ЗОРЬКА" / "РАССВЕТ". Naming a real city invites fact errors; the graffiti already ties the city to the story. |
| Abandoned petrol station | **"АЗС № 7"** on the old district road | [D] Soviet-era numbered stations were the norm; no brand (GDD 6.4 forbids real brands). |
| The farm | former collective farm **"Rassvet"** of **Grigory Kremen** | Kept from GDD 6.2 (lore, graffiti on the riverside map). |
| The old car | **the farm's UAZ-469** ("бобик"), on blocks in the machinery shed | [D] The standard 4-seat off-road car of every 2006 Kazakh farm; justifies "first off-road, then road". Placeholder model stays `assets/models/vehicles/car.glb` (`Vehicle.create(Kind.CAR)`, 4 seats). |
| The shotgun | Kremen's double-barrel 12-gauge (no make named) | [D] A double-barrel hunting gun is what a farmer owns; 2 shells per load keeps reloads tense. |
| The village | **Karaagash** (Қарағаш, "elm") | [D] Common Kazakh place name type; fits a steppe village at the edge of a pine forest. Replaces Sukhodol. |
| Police at the post | **Senior Sergeant Ruslan Bekov** (40s) and **Junior Sergeant Daulet Sadykov** (24) | [D] Bekov is reused from GDD 7.2 (district officer); in the new story he is alive until chapter 3. Sadykov is new so the attack kills two people, as the outline says ("kills the police"). |
| Police car | **VAZ-2121 "Niva"**, white-blue | [D] The usual rural patrol car of the period; a second car shape next to the UAZ. Placeholder: `car.glb`. |
| The forest | **Karaagash pine forest** (a "бор") with a forestry fire-lookout station | [D] Steppe pine forests with fire towers are real in north and east Kazakhstan. |
| The tower worker | **Nikolai Stepanovich Gorbunov, "Stepanych"** (58), fire-watch operator of the forestry (лесхоз) | [D] Older Russian-speaking forestry staff were typical in 2006 north Kazakhstan; friendly, practical, sceptical. |
| The dead ranger at a panel | **Stepanych himself** | [D] The outline says he leaves for the panel and "does not come back", then "one player finds a dead ranger by a panel". One NPC keeps the cast small and pays off his absence. Open question 5 offers the other reading. |
| The military on the radio | duty officer, call sign **"Kordon"** | [D] A generic unit call sign; no real unit or base is named. |
| Language of the police in RU text | «полиция» | [D] The existing strings use it; older villagers may say «милиция» as flavour in barks. Not verified which word rural people used in 2006. |

---

## 2. Beat by beat: old against new

`Old` = the built graybox (`Chapters.TABLE`, `game/ch1..ch5`, `levels/ch1_steppe..farm`). `New` = the outline.
Status: **Keep** (reused as is), **Rework** (reused code, new content), **New** (to build), **Retire** (no longer in the story; files stay until the developer approves deletion, see open question 3).

| # | Old beat (chapter, code) | New beat (chapter) | Status | Notes |
|---|---|---|---|---|
| 1 | Opening card + sunset (`ch1_opening` scene) | Opening card, friends cycle out of the city (N1) | Rework | New card text (the trip is to film rumours). Same `CutscenePlayer` pattern. |
| 2 | Ride from the riverside bridge behind Arman (`Ch1Story` RIDE, `RiversideKit`, `Ch1Rules.arman_route`) | Same ride, ends at the petrol station (N1) | Keep + Rework | The riverside stretch stays the opening (artist's map). Road after it is shortened to end at the station (~950 m). Arman's ride lines are new (camera, rumours). |
| 3 | Camp, 3 branches, campfire P1 (`CampFire`) | **Petrol station stop**: Arman needs the toilet; players search the shop (N1) | Retire P1 / New | Shop search replaces the campfire as the "teach interaction" beat (containers, pick-up, throwables). |
| 4 | Meteor watch, Arman walks into the trees, "somebody lost a cow", bell (`WATCH` phase) | Arman runs out of the outhouse scared; the team checks it (nothing); he goes behind a tree (N1) | New | One cheap jump scare (a crow) allowed by GDD 2 "at most one per chapter". |
| 5 | Search: torch, cap, neat sneakers (no blood) | **Scream; bloody clothes + Arman's camera at the tree** (N1) | Rework | `StoryProp` inspect pattern reused; now the find is bloody. |
| 6 | Phone "No network", kurgan call | — | Retire | Phones stay as items (clock, glow, low-quality video, see NEW_MECHANICS M2). The kurgan is cut. |
| 7 | Ridge silhouette (`RidgeCow`) | **Last recording playback** (Arman's tape, scripted scene) (N1) | New | Shows "an unknown creature" only as a dark shape: GDD 2 rule "never show a monster in a cutscene before players met it" is kept. |
| 8 | Night ride to Sukhodol, bell follows a rider | **First bloody cow on the road, bike escape, washed-out culvert, cornfield chase to the farm** (N1) | New | First lethal threat is now in chapter 1 (old: chapter 3). Scripted pursuer like `Ch3Chase` using `ChaseRubber`. |
| 9 | Ch2 police post: tape, radio, documents, locker, hide event (`Ch2Story`, `HideEvent`) | — (police post moves to N3) | Retire | P2-P4 and the visitor are cut. The post building layout (`ch2_mechanics.md` §1) is reused in N3. |
| 10 | Ch3 Arman's phone E3, bike chase to the canal bridge (`Ch3Chase`) | — | Retire | The chase idea moves to N1 (road + corn). `ChaseRubber` and the chase rules (rearmost rider is the target, 3.8 m reach) are reused. |
| 11 | Ch3 sunflower field, machinery yard, fence P5, barn doors P6 | Cornfield (N1) | Rework | `ConcealVolume` (tall plants) reused for the corn. |
| 12 | Ch4 barn/fuses/generator/power/cellar (P7-P12) | **N2 farm: explore, the farmer hunts, find the UAZ** | Rework | Farm geometry (`FarmLayout`, `FarmYard`, `FarmBarn`, `FarmHouse`, `FarmCellar`, `GrayBuilder`) reused. Fuses, generator, hoist puzzles retired; `DateLock` (P9) reused for the distributor rotor. |
| 13 | Ch4 farmer reveal from the cellar (`farmer_reveal` timeline) | Farmer appears and hunts (N2) | Keep + Rework | Same timeline (`ch4_mechanics.md` §4.2), triggered by entering the house or a clock. `FarmFarmer` AI unchanged. |
| 14 | Ch5 battery hold-out P13, install, start (2 tries) | **Car repair as a co-op task: wheel, battery, rotor, petrol** (N2) | Rework | Battery install hold 5 s and "first start fails" (`Ch5Rules.INSTALL_HOLD`, `START_ATTEMPTS_TO_RUN`) reused; the hold-out is retired. |
| 15 | Ch5 "Ashes" P15, gate P14 | — | Retire | The UAZ rams the chained farm gate instead (NEW_MECHANICS M10.9). |
| 16 | — | **The cow kills the farmer** as the car leaves (N2) | New | In-world scripted event, players keep control. A prime filming moment. |
| 17 | Ch5 car chase with flares and throws, 4 rams (`Ch5Chase`, `CarPursuit`, `Ch5ChaseModel`) | **Car chase: off-road, then road; shotgun in the car** (N2) | Rework | `CarPursuit` (generic hook, already wired to `Vehicle.take_ram`) with the real Zorka. New: she cannot keep up on asphalt and gives up. |
| 18 | Ch5 finale: head-on hit at the canal bridge, endings A/B/C | **The car runs out of petrol in sight of a village** (N2 end) | New | Fuel is a real gauge (NEW_MECHANICS M13). |
| 19 | — | **N3 village: find petrol, cow hunting, split up, refuel** | New | Normal Zorka AI + Director in a new graybox village. |
| 20 | Ch2 police post (empty, Bekov dead) | **N3 police post by the forest: two living officers, show the video** | Rework | Reaction depends on the evidence score (believe / sceptical); later events are the same. |
| 21 | — | **Attack at the post: both cars wrecked, police killed, run into the forest** (N3 end) | New | Scripted, non-lethal to players for its first 27 s. |
| 22 | — | **N4 ranger tower: CCTV silhouette scare, Stepanych, radio, power cut** | New | |
| 23 | Generator + fuses (P10, P11) | **Three fuse panels switched at the same moment, walkie-talkies** (N4) | New | `Interactable`, `HoldLever` patterns reused; synchronisation rule is new. |
| 24 | Doom at half the team, reload | **Permanent death in N4** | Rework | `DeathDirector` gets a permanent mode (no doom, no revive). |
| 25 | Endings A "Dawn" / B "Ashes" / C "Truth" | **SIGNAL** (military convinced, stay in the light) / **STATIC** (everyone died in N4) | Rework | `Chapters.ENDING_*`, `ending_for`, `EndingScreen`, `Profile` endings x/2. |
| 26 | Evidence E1-E7 (items), ending C | **Video evidence**: clips with a quality score; feeds the police (N3) and the military (N4) | New | Evidence items and `REQUIRED_EVIDENCE` retired (see M2-M6 in NEW_MECHANICS). |

---

## 3. Systems: what survives, what is retired, what is new

| System (file, class) | Status | In the new story |
|---|---|---|
| Zorka AI (`game/monsters/zorka.gd`, `Zorka`) | **Keep** (THE monster) | N1 scripted pursuer only; N2 scripted killer + `CarPursuit` pursuer; N3 and N4 full AI. New hooks: shot stagger, fear of the tower light (NEW_MECHANICS M12, M17). |
| Farmer (`Farmer`, `FarmFarmer`) | **Keep** | N2 only (dies there). Doors, sight, lunge rules unchanged (MA-07, MA-08 fixes). |
| `MonsterDirector`, `TargetSelector`, `DifficultyTable`, `EscalationTracker` | **Keep** | Chapter numbers change: rams allowed in chapter 2 (was 5), weak barriers in chapter 3 (was 4), new scare lists. |
| Herd (`HerdCow`) | **Keep** | N2 barn: the moo now draws the farmer (he hears noise of 9 m and more). |
| Hiding (`HideSpot`, `HideController`, `HidingRules`, `ConcealVolume`, `LitArea`) | **Keep** | Every chapter; corn uses `ConcealVolume`; tower floodlights use `LitArea`. |
| Vehicles (`Vehicle`, `CarPursuit`, `Ch5ChaseModel`, `ChaseRubber`) | **Keep + extend** | Bike `BIKE_ACCELERATION` 3.2 m/s² kept. New: fuel, headlights, seat cycling, search cabin, bike surface caps, vehicle-breakable gate. |
| Checkpoints (`Checkpoint`, `CheckpointService`, `SaveData`) | **Keep** | New ids `cp1_0..cp4_2`; `LINEAR_CHAPTERS` becomes `[1, 3, 4]`; save version bump. |
| Death (`DeathDirector`, `Spectator`) | **Keep + extend** | Doom rule in N1-N3; permanent mode in N4. |
| Cutscenes (`CutscenePlayer`, `CutsceneLibrary`, `CutsceneScript`) | **Keep** | New scenes; the library gets a registration hook so each chapter owns its scenes. |
| Chapter flow (`Chapters`, `ChapterDirector`, `StartKit`, `ResourcePlanner`) | **Rework** | 4 chapters, 2 endings, kit driven by story flags (camera, shotgun, shells). |
| Items (`ItemData`, `WorldItem`, `Inventory`, `KeyItemKeeper`, `ItemKeeper`) | **Keep + extend** | New tools: camcorder, shotgun, shells, walkie; dispatch to tool handlers. |
| Story helpers (`StoryNarrator`, `StoryTimeline`, `ScriptedMover`, `PathWalker`, `StoryProp`, `Graybox`, `GrayBuilder`) | **Keep** | Used by all four new chapter scripts. |
| Riverside start (`RiversideKit`, `BridgeLed`, `LampFlicker`) | **Keep** | Opening of N1. Not modified (artist's work). |
| Barn kit from the friend | **Keep, untouched** | Not planned in any package. |
| Interaction pose layer (`game/player/pose/*`) | **Keep** | New gestures go through `PlayerSync.gesture(&"interact", point)`; no new clip names. |
| Voice (`VoiceChat`) | **Keep + extend** | Walkie-talkie routing (NEW_MECHANICS M14). |
| Notebook, hints, dialogue (`Notebook`, `HintDirector`, `DialogueDirector`) | **Keep** | |
| Old chapter content: `levels/ch1_steppe`, `ch2_police`, `ch3_hunt`, `farm` (ch4/ch5 parts), `game/ch1..ch5` story classes, `CampFire`, `RadioSet`, `DutyLocker`, `HideEvent`, `Ch3Finale`, `FarmPower`, `FarmGenerator` use, `Hoist`, `Ch5Ashes`, `Ch5Gate`, `Ch5Finale`, `Ch5Charger` | **Retire** | Unreferenced by `Chapters.TABLE`. Generic helpers inside those folders stay in use (listed above). Deletion needs the developer's OK. |
| Evidence E1-E7 items (`whistle`, `student_card`, `arman_phone`, `wristwatch`, `stethoscope`, `earring`, `police_badge`) | **Retire** | `.tres` files stay (no harm); not placed. |
| Flare pistol (`Inventory._request_fire`, `flare_pistol.tres`) | **Keep** | Found in N4 (forestry signal pistol) and given by believing police in N3. |
| Hand flares, firecrackers, bottles, alarm clock, spare batteries | **Keep** | Placed by the new `ResourcePlanner` table. |

---

## 4. Decisions where the outline is silent

Each line: the decision, then one line of reason. Numbers are repeated in NEW_STORY_SPEC / NEW_MECHANICS.

1. [D] **Deaths are possible in chapters 1-3** with checkpoints and the existing doom rule. Reason: the brief asks for checkpoint/respawn rules in 1-3, and the N1 chase needs a real threat; GDD 13.2 "chapters 1-2 have no deaths" belonged to the old calm chapters.
2. [D] **Arman's tape is clip #1** of the team's evidence (fixed quality 35). Reason: the outline makes the recording the story's first proof; a fixed score keeps it deterministic.
3. [D] **One camcorder for the team**, plus every player's phone as a weak backup camera. Reason: passing the one good camera is a co-op decision; phones keep a solo or a team without the camera holder able to film.
4. [D] **Evidence belongs to the team, not to the camera item**: clips live in the story state (`ChapterDirector` flags) and survive level changes and deaths. Reason: no softlock if the holder dies; simplest save path.
5. [D] **A team reload (doom, solo death) rewinds the tape to the checkpoint.** Reason: the world rewinds too; a clip of an event that "did not happen" would be odd.
6. [D] **The washed-out culvert** forces the turn into the corn. Reason: the outline says they turn off the road; a visible obstacle makes the route readable without a cutscene.
7. [D] **The cow stops at the corn edge** and does not follow onto the farm's open ground. Reason: the outline says they "shook off the cow for a while"; a hard stop line makes the chapter end safe and testable.
8. [D] **The UAZ is in the machinery shed, on blocks, with four missing things**: a wheel, a battery, the distributor rotor (Kremen took it), petrol. Reason: four parts give one task per player in a 4-player team and a readable checklist for solo.
9. [D] **The shotgun and 6 shells are found when the cabin is searched** during the repair, not mid-chase. Reason: a solo driver cannot search while driving; the outline's "in the car they find a shotgun" still holds.
10. [D] **The farm gate is chained; the UAZ rams it** (at 5 m/s or more). Reason: the old electric gate needed farm power, which the new chapter does not have.
11. [D] **On asphalt the cow tops out at 15 m/s** (car 19.4 m/s) and gives up at a 60 m gap. Reason: the outline's off-road-then-road shape becomes the escape rule itself.
12. [D] **The petrol is real**: 0.55 L of dregs, a UAZ-like burn of 0.25 L/km off-road and 0.18 L/km on the road, which lasts to the village; a forced stall at the village sign guarantees the beat. Reason: a gauge the players can read is better than a scripted surprise; the trigger guards the level layout.
13. [D] **Village fuel: a full 10 L canister in one of three sheds (seeded) or a siphon from a dead Moskvich (6 L) with a hose and an empty canister; the car needs 6 L.** Reason: two routes reward splitting up; both work solo.
14. [D] **Police reaction: believe at an evidence score of 220 or more.** Believing police give the flare pistol, 2 flares and 4 shells; sceptical police give nothing. The attack happens either way. Reason: the outline wants the same events; a small reward makes good filming matter.
15. [D] **During the post attack the cow ignores players for 27 s** (she can knock a player over, not kill). Reason: the outline has her busy with the police; the scene must play the same for everyone.
16. [D] **Three fuse panels for every team size**, with a 2.0 s window; each panel has a time relay (10-240 s) for solo and small teams. Reason: a fixed map is testable; the relay is the "timed sequence" the brief asks for.
17. [D] **The tower light is a hard boundary for the cow** (radius 26 m) and **power never fails again** after it is restored. Reason: the outline ends the demo in the safe zone; a second blackout would reopen a finished beat.
18. [D] **Military rule: convinced by an uploaded evidence score of 300 or more, or by any single clear clip of the cow (quality 75+).** Reason: the second condition is always reachable from inside the light (the cow circles its edge), so the demo cannot softlock.
19. [D] **Permanent death in N4 is written to the save at once** (dead characters stay dead after Continue). Reason: otherwise quitting would undo it; see open question 4.
20. [D] **Endings: SIGNAL and STATIC** replace A/B/C; the summary shows survivors, clips and the best clip score. Reason: the outline ends with the safe zone; a wipe needs its own end.
21. [D] **Target length ~80 min**: N1 14, N2 24, N3 18, N4 22 minutes. Reason: four chapters of the old density; see open question 1.
22. [D] **Chapters do not share levels**: four levels, four loads. Reason: disjoint file ownership for parallel builders and simpler saves.
23. [D] **Old lore stays as background** (Kremen fed people to his herd; Zorka changed). Reason: the outline does not contradict it, and the farm finds need a reason.

---

## 5. Open questions (expensive to get wrong; a default is chosen so work can start)

1. **Is the 4-chapter story the whole product, or a demo/prologue of a longer game?** GDD 1 says "full release, no public demo, 2-2.5 h, $2.99"; the outline says "ready demo" and "ends the current story sequence".
   *Default:* build it as the complete first act (~80 min) with the ending card "To be continued"; price and store plan unchanged until the developer decides.
2. **Name Kazakhstan openly, or keep the GDD's unnamed post-Soviet country?** Affects signs, the shop's prices (tenge), police uniforms, RU/KZ strings.
   *Default:* recognisably Kazakh (names, Karaagash, tenge in the shop, KZ-style police insignia without the state emblem), but the country is never named in text.
3. **Delete the retired chapter levels, code and tests, or keep them?** Deletion is destructive; keeping them costs nothing at runtime but old story tests (`test_story_bot.gd`, `test_ch*_playthrough.gd`) assert the old flow.
   *Default:* keep the files; the integration package moves the old story tests out of the default run only after the developer's OK, and nothing is deleted without it.
4. **Permanent death and Continue in N4:** should a player who died in N4 stay dead after Continue (default), and should a full wipe end the run with STATIC (default) instead of offering "retry chapter 4"?
   *Default:* dead stays dead (written to the save at once); wipe = STATIC ending; the chapter can be replayed from the chapter list.
5. **The dead ranger by the panel:** Stepanych himself (default) or a second ranger while Stepanych vanishes for good?
   *Default:* Stepanych. Cheap to change later (one prop and three lines).
