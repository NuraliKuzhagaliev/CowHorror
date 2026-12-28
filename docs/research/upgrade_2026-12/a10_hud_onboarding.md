# A10. Teaching, goals, HUD, menus, settings, solo and co-op comfort

**Коротко по-русски (6 строк)**
1. Игра почти не учит играть: ни одна надпись не говорит про F (фонарик), Shift, Space, L, X, «съесть левой кнопкой», как ехать и как слезть с велика. Тестерам это объясняли текстовым файлом и голосом.
2. Клавиш слишком много: 15 букв, не считая WASD. Предлагаю 7 букв: одна кнопка на весь свет (F), одна на вещи и цель (Tab), одна на голос (V), правая кнопка «рассмотреть».
3. Интерфейс ломает страх: в главном превращении коровы на экране пустая рамка «—», «[I] Backpack 0/6», «Checkpoint» и «Objective updated. Press [Tab]». Их надо убрать из сцен и погонь.
4. Меню, пауза и лобби выглядят как стандартный движок. В паузе у обычного игрока есть «Multiplayer (test tools)» со старым сараем, а настройка микрофона спрятана только там.
5. Найдены ошибки (по коду, игру я не запускал): в «Управлении» кнопка «Назад» уходит за нижний край экрана; «Сбросить» отключает «съесть/бросить» до перезапуска; Esc не закрывает паузу; в одиночной игре пауза не останавливает монстров; в одиночку всегда играешь за Тимура.
6. План: сначала 2–3 дня мелких исправлений, потом «учитель» (подсказка клавиши один раз, только в нужный момент, никогда в погоне), новое управление, потом меню и лобби как место из игры.

## 0. How this was checked

- Read on `main` at `67033c4`. Every line number below is from that code. Godot was **not** started, nobody played for this note.
- **[code]** = read in the code. **[count]** = my arithmetic from the code. **[pic]** = seen on an existing screenshot (some are from builds older than v23). **[guess]** = my opinion.
- Outside benchmark: Microsoft's Xbox Accessibility Guidelines, [101 text size](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101) and [104 subtitles](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/104). The [Game Accessibility Guidelines](https://gameaccessibilityguidelines.com/include-interactive-tutorials/) advise teaching inside play, a little at a time.

Older documents that are out of date here:

| Document | Says | Code now |
|---|---|---|
| `docs/MOVEMENT_CONTROLS.md` 11 | microphone list, gate slider with level meter, volume per player, speaker icon by the name | none of these is in the settings menu; no talking icon |
| `docs/MOVEMENT_CONTROLS.md` 12.2 | full gamepad layout | differs from `core/control_bindings.gd:24-36`, several actions have no button |
| `docs/research/GENRE_ANALYSIS.md:166` | "4-slot hotbar" | one hand box and a backpack |
| `docs/GDD.md` 12, hint ladder 3 / 6 / 10 min | works everywhere | needs nodes of group `puzzles`; chapters 1 and 2 have none |

## 1. The first minutes as a new player lives them

Times are **[count]**: typing speed from `speech_voice.gd`, distances from the route points, 6 m/s ride. English text.

| Time | What happens | What the game tells about controls | What is missing |
|---|---|---|---|
| menu | dark blue screen, red word, 7 to 9 grey buttons | nothing | language, brightness, sound check, hero choice |
| 0:00 | title card 4.5 s | the goal card "Objective updated / Follow Arman." runs its 5 s **under the title card** | the first goal is not seen |
| 0:05 | Arman films the crew: about 23 s of speech alone, about 42 s with four | nothing (you may look round) | "mouse: look" would fit here |
| 0:30-0:50 | "Alright, hop on!" | prompt `[E] Ride  (T: walk it)` when you look at a bike | **no goal line at all** (phase GATHER has none); a walker is never told WASD |
| +70 s | ride along the river, 419 m | **nothing**: not W, not A/D, not R for the bell | |
| +36 s | night ride, 218 m | nothing about light | F is never named |
| station | you must get off | **nothing** says E gets you off | player rides against the shop |
| shop | first taken thing opens before the eyes: "Turn it with the mouse" | good | that LMB eats, that the backpack is on I is only a 14 px line |
| about 4-6 min | **first scare**: the cashier at the door | | |
| bridge | bikes are walked, the bridge falls, run | nothing about Shift | the first moment when running saves your life |
| thorns | three clear "Hold:" prompts | **good example** | |
| tree | camera taken | one line, 109 letters, four keys, 2.5 s | nobody can read it |
| phone | "[Q] Take out the phone" | good | |

### Which actions are taught at all **[code]**

| Action | Key | Taught in chapters 1-2? |
|---|---|---|
| use | E | yes, prompt |
| walk the bike | T | yes, in the prompt |
| phone | Q | yes, at the tree |
| backpack | I | a 14 px line, always on screen |
| goals | Tab | yes, on every card |
| camcorder, night vision, give | Z, N, G | one unreadable line |
| shake the torch | R | yes, 2.5 s, when the beam sinks |
| hold breath | Space | yes, inside a hiding place |
| radio | B | only on the phone's home screen |
| talk | V | grey text in the corner, co-op only |
| crouch | Ctrl / C | key named only at the tunnel mouth (`F2_MSG_CROUCH`); the fence hole says "crouch" **without the key** (`strings.csv:266`) |
| headlights | L | "L: headlights", key typed by hand |
| **light** | **F** | **never** |
| **run** | **Shift** | **never** |
| **jump, eat, throw, look closer, lighter, bell, horn, look back, get off** | Space, LMB, X, L, R, H, RMB, E | **never** (the lighter's key is only inside the opened backpack) |

The old hints "W: pedal" exist (`N1_HINT_RIDE_W`, `C1_HINT_RIDE_W`) but only the retired levels call them. The file given to testers (`builds/КАК_ИГРАТЬ.txt`) explains installing, not playing.

## 2. Too many keys

`project.godot` holds 38 actions, the code adds more (`backpack`, `inspect`, `lighter`, `camcorder`, `throw_item`, `slot_previous`). **13 of the 38 are read by nobody**: `use_item`, `slot_1` to `slot_4`, `slot_prev`, five `vehicle_*`, `spectate_next`, `spectate_prev`. A player must remember 15 letters beside WASD: E F L Q I X G Z N R T V B H C, and Tab, Shift, Ctrl, Space, Esc, two mouse buttons and the wheel.

### Proposed scheme: 7 letters

| Key | Rule in one sentence | Takes over |
|---|---|---|
| **E** | touch the world: tap = do it, hold = work at it. On a bike: tap = ride, hold = walk it | T |
| **LMB** | use what is in the hand (eat, drink, throw, OK on phone and camera) | |
| **RMB** | look: at the thing in the hand, nearer through the camera, back over the shoulder in the car | X |
| **F** | light: torch, else phone lamp; in the raised camera night vision; at the wheel headlights. **Hold F = lighter** | L, N, L (car) |
| **Q** | phone | |
| **Z** | Arman's camera | |
| **V** | talk; **with the phone in the hand the same key talks into the radio** | B |
| **R** | noise: shake the torch, bike bell, car horn | H |
| **G** | put down or give | |
| **Tab** | my things: hold = a glance at the goal, tap = the open backpack with the notebook page | I |
| Shift, Ctrl, Space, Esc | run, crouch, jump or hold breath, pause | C stays as a second crouch key |

- **Risk:** tap and hold on F needs a short wait (about 0.2 s) before the torch reacts. The owner already dislikes how F feels, so: light goes on at key **down**; if F is still down after 0.4 s the hand changes to the lighter.
- Keep the old keys as extra bindings for one playtest, so that friends are not lost.
- This changes habits of the owner's friends: **ask the owner first**.

## 3. Goals, hints, being lost

What works: `HudNotice` never repeats a card within 60 s, waits during scenes, drops overtaken goals. Refusals say why ("Check Arman's camera first!", "It will not start: a rear wheel is missing"). Arman nags in the shop every 40 s. `TeamPatience` brings an idle player after 45 s.

What does not:

1. **First goal is hidden.** `chapter_director.gd:95` sets "Follow Arman." together with the title card. When the ride really begins, `riverside_story.gd:163` sets the **same** key, and `HudNotice.watch_objective` ignores an unchanged key. So the card never comes at the right moment.
2. **The card talks like software and says itself twice**: "Objective updated. Press [Tab] to see it." and under it the goal itself.
3. **It comes in the worst moments.** `steppe_story.gd:797`: the cow has just grown claws, and the screen shows "Checkpoint", then "Objective updated... Get away along the road", then a "Hint" card when she jumps over (`steppe_chase.gd:478`).
4. **Stuck help is either late or absent.** Farm: 600 s (`step_hints.gd:9`; ten minutes was the owner's request, `docs/PICKUP_TRUCK.md:45`). Phase MEETING: none. Chapter 1: none except nagging, because the old ladder finds no puzzles.
5. The switch "Hints: Off" stops only the Tab reminder (`goal_hint.gd`) and the dead ladder; farm hints still come (`hud.gd:104`).

### Proposed goal language

- Goal line: handwritten font (Caveat is already in `assets/fonts`), upper left, no box, 4 s, pencil scratch. No word "objective".
- Danger (chase, hunt, reveal, being carried): **no cards at all**. The goal waits in the notebook. The hero shouts instead (those lines already exist: "The bikes!", "Right!").
- "Checkpoint": a small tape icon in the corner for 1.5 s instead of the word in the middle. The friend standing up again is the real message in co-op.

### Proposed help for a lost team (three steps, quiet first)

| After no progress | Chapter 1 | Farm |
|---|---|---|
| 60-90 s | Arman or a hero says an existing line; a lamp near the goal flickers | a sound at the next place: loose tarp flaps, chain rattles, the cellar door creaks |
| 3-4 min | a second sign: dog runs there and back, bike lamp points there | light in the window of the right building for 5 s |
| 10 min | plain words (as now) | plain words (as now) |

The ten minutes for plain words stay as the owner asked; only the wordless steps are new. New spoken lines need the owner's yes.

## 4. Teaching plan: learn by playing

One small part of code, call it `KeyChip`: a key cap with one word ("F light") near the lower middle.

Rules:
1. Shown only when the action is **useful now** and the player **has not done it yet** (kept per player in `user://`, so a second run is clean).
2. Waits 2-4 s first: who already knows never sees it.
3. Goes away at the moment the key is pressed, with a soft tick.
4. One at a time, at most three times per action, never in a chase, a hunt or a scene.
5. Key names come from `ControlBindings.label_of`, pad names on a pad.
6. Off with "Hints: Off".

| Place | Chip | When exactly | Diegetic support |
|---|---|---|---|
| Arman films you | Mouse: look | no mouse move for 3 s | his camera waits for your face |
| "Hop on!" | W A S D: walk | no step for 3 s after the feet are free | bikes stand ahead, his lamp is on |
| in the saddle | W: pedal, A D: steer | bike stands for 2 s | Arman rolls off |
| by the bench | R: bell | Arman rings his own bell first | the couple looks up |
| night, dark | F: light | 4 s without a light in the dark on foot | |
| station | E: get off | bike slower than 1 m/s near the parking | Arman leans his bike on the rack |
| second thing taken | Tab: backpack | thing goes into the bag | zip sound |
| snack in the hand, fear above 30 | LMB: eat, it calms | first time only | printed label: "for the nerves" |
| bridge falls | Shift: run | with the shout, **before** the fall begins | Arman runs |
| thorns | hold E | already good | |
| camera taken | Z: raise | alone; the rest is shown **inside** the viewfinder | REC lamp |
| fence hole | Ctrl: crouch | key added to the existing line | a scrap of cloth hangs low |
| first wardrobe | E: hide, then Space: hold breath | farmer farther than 15 m | steps pass by |
| co-op, first night ride | V: talk | nobody has talked yet | friend's phone hisses |

**Hide lesson.** The walk of the man with the sack (chapter 2) is the only calm look at the farmer. It should teach "his lamp comes, get out of sight" before he can catch anybody. The scene is 45 s long already; a chip and a good hiding corner at the garage door are enough. No story change.

## 5. HUD: what is on the screen

| Element | Now | Should be |
|---|---|---|
| hand box "—" | 300 x 38 px, always there, even empty and over black (`hotbar.gd:12,46`) | gone; the name of a new thing shows for 2 s |
| "[I] Backpack 0/6" | 14 px, always (`hud.gd:169`) | only when something goes in or the bag is full |
| dot | always, also over black and in the reveal | only when something can be used, or a very weak one |
| prompt | "[E] " typed by hand (`hud.gd:156`), no outline, no word for hold | key cap + verb + **thing**: "E  Take: water", "Hold E  Jack up the car" |
| hold progress | default grey Godot bar called HoldRing (`hud.tscn:82`); in the car a real ring | one ring round the key cap everywhere |
| messages | one slot, 2.5 s for any length (`hud.gd:8,220`) | time by length (1.2 s + letters / 15), short queue |
| subtitles | 16, the smallest speech in the game | 22, two lines, grow upwards |
| fear bar | stays (owner) | stays; word "Fear" only the first time; see 6 |
| corner text | "Host, players: 3 \| hold V to talk" always in co-op (`main.gd:188`) | small microphone icon when somebody talks; the rest on F3 |
| FPS | debug builds only | fine |

Why black is not black: the opening and the time skips draw their black sheet inside the small 3D viewport (`riverside_road.gd:390`), the HUD lies above it. Only `cutscene_player.gd:595` and `kill_scene.gd:602` lower the HUD; `BridgeIntro`, the time skips and `CowReveal` do not. **Fix:** `HudCurtain.lower(self)` in those three places (the tool exists).

**Reading time [count]**, at 15 letters a second against 2.5 s on screen:

| Message | Letters (EN) | Needs |
|---|---|---|
| camera taken (4 keys) | 109 | 7.3 s |
| friend caged | 87 | 5.8 s |
| phone keys | 79 | 5.3 s |
| one hand on the bars | 75 | 5.0 s |
| main gate | 72 | 4.8 s |
| leave the bike | 61 | 4.1 s |

**Text size.** The window scales by fractions (`screen_mode.gd:67`), so 16 is 24 px at 1080p. That passes the 18 px PC minimum of guideline 101 and fails its 26 px for a TV. The problem is order: speech is the story and it is smaller than "Checkpoint" (24). Guideline 104 asks for about 40 letters a line and two lines; `S1_PLAN` has 253 letters, about three lines of 95. At size 1.8 the same line needs about 190 px downwards from y = 576 of 720 and runs over the hand box and off the screen **[count]**.

## 6. Fear and snacks: a rule nobody explains

The bar appears at 60 after the tape. Nothing says that 100 for 4 s kills, that dark raises it, or that water takes off 40. The snacks were bought ten minutes earlier, without knowing why. Death says only "Your heart gave out."

- Printed labels say it in the world: water "breathe, drink", VOLT "for steady hands", bar "keeps you going".
- In the shop one existing kind of line, "we take only what we need", could name nerves: **owner's yes needed**.
- First time above 70 with a snack in the bag: the chip "LMB: drink, it calms".
- Eating shows the bar going down for 2 s, that is the lesson.

## 7. Menus, lobby, pause, death

**Main menu [code, pic].** Default Godot look (no theme on `MainMenu`), one flat colour, no picture, no ambience. "Play solo" is the first button even with a save, and starts over **without a question**: the first checkpoint about half a minute later writes over the old run. "Continue" is shown on the very first launch. Leftovers of old versions: "Best escape" (`main_menu.gd:56`), "Endings found 1 / 2".

Proposed: the picture is a real place, the bikes under the bridge at sunset with wind and far traffic; after chapter 1 is done, the same place at night with one bike missing. Words: **Continue, New game, Play together, Settings, Quit**; chapters and credits second level. "Join by address" and the code field live inside "Play together".

**Lobby.** Four text lines and four name buttons. No Steam names ("Danil - ready": which friend is it?), no faces, no reason why Start is grey, no microphone test. Proposed: the four heroes stand by their bikes, a click takes one, the Steam name floats above; the lamp of the bike goes on when ready.

**Hero in solo.** `main.gd:156,347` always spawn character 0. The script has lines for Danil, Kira and Alina alone (`S1_MEET_S_*`) that a solo player never hears. Same lobby screen, one player.

**Pause.** Esc opens it and does not close it; Esc does not go back from Settings either. In solo the world goes on (nothing in the code uses `paused`). "Multiplayer (test tools)" is offered to everybody (`pause_menu.gd:35`): "Barn slice (East Wing)" really takes a player to a retired level (`main.gd:122`). Use `DevMode.is_enabled()`, as F4 and F6 do.

**Death.** Alone: a fade and you stand at the checkpoint, no word why (`death_director.gd:275-284`). In the chase a card says "She caught up with you. Again.", also the first time. Proposed: one short line on black for 2 s, by cause, that teaches: "She hears you when you stop." / "He saw your light." New texts: owner reads them.

**Watching.** "Watching Kira [LMB / RMB] switch" as plain text, mouse only. Proposed: name small below, a thin worn frame, and "you get up at: the next part in the truck", so that the dead know what they wait for.

## 8. Settings

There is: volumes, sensitivity, FOV 60-100, invert, crouch, bob, shake, subtitles and size, hints, PS1 effects, language, screen. Good base. Missing or wrong:

| Setting | State | Do |
|---|---|---|
| brightness | none | gamma in `psx_post.gdshader`, with a calibration picture on first launch ("the cow must be barely visible") |
| microphone | mode only in the test tools (`dev_menu.gd:30`); no device, level or gate | own block with a live meter; "Monsters hear my voice" beside it |
| reduced effects | shake obeys; **haze, double vision and red pulse do not** (`stress_fx.gd:152`), nor do flashes | slider "Fear effects" 0-100 % and "Reduce flashes"; the Clean preset sets both |
| graphics | slider "0 low / 1 medium / 2 high" | three words |
| sliders | no numbers | value at the right |
| order | 21 rows in one list | tabs: Sound, Voice, Picture, Comfort, Controls |
| Controls screen | 20 rows without scrolling: needs about 852 px of 720, "Back" begins at y = 739 **[count]** | put it in a `ScrollContainer` like the settings |
| Reset | `InputMap.load_from_project_settings()` also deletes `throw_item` and `slot_previous`, which only `inventory.gd:589` adds when a body is made | declare both in `project.godot` |
| own keys | prompts stay `[E]`, `[Z]`, `T`, `L`; T, B, R (bell), H, headlights cannot be changed and are not checked for clashes | one text helper `{key:action}` for all strings |
| gun words | "Aim / viewfinder", "Shake the flashlight / reload" | "Look closer / zoom", "Shake the flashlight" |

**First launch, one page, 20 seconds:** language, brightness picture, subtitle size with a live example, microphone (off / hold / open, meter), headphones icon. Everything can be skipped with one button.

**Gamepad [code].** Left stick, look, E, F, jump work. The right trigger is tied to `use_item`, which nobody reads, so a pad player cannot eat, throw or open the camera's files. No button for: walk the bike, talk, radio, look closer, bell, headlights, hold breath, switching when dead. Prompts always show keyboard keys. Either finish it (2 days, much easier after section 2) or write "keyboard and mouse" on the store page.

## 9. Problems, ranked by the harm to the feeling

| Id | Problem | Where | Severity | Cost |
|---|---|---|---|---|
| H01 | The game never teaches light, run, eat, ride | `localization/*`, `hud.gd` | breaks the feeling | M |
| H02 | HUD junk over black, over the reveal and always | `hotbar.gd:46`, `hud.gd:169`, `riverside_road.gd:390` | breaks the feeling | S |
| H03 | "Checkpoint / Objective updated / Hint" in the reveal and the chase | `steppe_story.gd:797`, `hud_notice.gd:152`, `checkpoint_service.gd:113` | breaks the feeling | S |
| H04 | Prompts do not say "hold" and do not name the thing | `hud.gd:156`, `n2.csv:7`, `world_item.gd:412` | breaks the feeling | S |
| H05 | Main menu and pause look like the engine; new game wipes the save | `main_menu.gd:34-110` | breaks the feeling | M |
| H06 | Test tools for every player | `pause_menu.gd:35`, `main.gd:122` | breaks the feeling | S |
| H07 | Too many keys | `control_bindings.gd:17`, `project.godot` | clearly noticeable | M |
| H08 | Fear and snacks are never explained | `stress_fx.gd:185`, `shop_service.gd:91` | clearly noticeable | S |
| H09 | Messages gone before they are read | `hud.gd:8,220`, `tape.csv:70` | clearly noticeable | S |
| H10 | First goal hidden, none at the bikes | `chapter_director.gd:95`, `riverside_story.gd:163` | clearly noticeable | S |
| H11 | Speech is the smallest text, long lines, grows off the screen | `speech_label.gd:6`, `hud.tscn:94-98` | clearly noticeable | S |
| H12 | Help for the lost: 10 minutes or never | `step_hints.gd:9`, `hint_director.gd:82` | clearly noticeable | M |
| H13 | On a bike no word; one tap of E throws you off, also in the chase | `vehicle.gd:396-399` | clearly noticeable | S |
| H14 | Solo death without a reason | `death_director.gd:275-284` | clearly noticeable | S |
| H15 | Controls screen: "Back" is off the screen | `controls_menu.gd:19-40` | clearly noticeable | S |
| H16 | "Reset to defaults" switches off eating and throwing | `control_bindings.gd:107`, `inventory.gd:589` | clearly noticeable | S |
| H17 | Solo has no real pause; Esc does not close menus | `pause_menu.gd:73-111`, `player.gd:184` | clearly noticeable | S |
| H18 | Voice cannot be set up, nobody sees who talks | `dev_menu.gd:30`, `main.gd:188` | clearly noticeable | M |
| H19 | No brightness | `psx_post.gdshader` | clearly noticeable | S |
| H20 | Fear picture and flashes cannot be reduced | `stress_fx.gd:152` | clearly noticeable | S |
| H21 | Solo is always Timur | `main.gd:156,347` | clearly noticeable | S |
| H22 | Lobby: no names, faces, reasons | `lobby.gd:13-28,95` | clearly noticeable | M |
| H23 | Gamepad half works | `control_bindings.gd:24-36` | clearly noticeable | M |
| H24 | Own keys are not shown and not all can be changed | `hud.gd:156`, `control_bindings.gd:10,93` | polish | S |
| H25 | Notebook is a grey developer panel | `hud.tscn:126`, `notebook_panel.gd` | polish | M |
| H26 | Settings: one long list, no numbers | `settings_menu.gd:11-31` | polish | S |
| H27 | Watching the living is bare | `hud.gd:77`, `spectator.gd:13` | polish | S |
| H28 | Old names and leftovers | `flow.csv:45,80`, `main_menu.gd:56`, `strings.csv:180-181` | polish | S |

On H13: the pieces are read in the code (`can_exit` is always true for a bike); I did not see it happen in a chase.
On H28: the title card says "The Station", the story bible says "Начало"; the first checkpoint is called "Night, under the bridge" though it is sunset.

## 10. What is good and must stay

- Three "Hold:" prompts at the flat tyres: safe, clear, in a row. The model for all others.
- The phone, the camera's flip screen, the diary: the best interface of the game, things and not windows.
- A thing taken for the first time comes before the eyes and goes away at the first step.
- No stamina bar: the picture darkens and the breath is heard.
- The fear bar is hidden until fear is real.
- Black loading with breath and corn, the word only after 4 s.
- "I am stuck", the checkpoint list with readable names, late joining, bringing idle players along.
- Both languages everywhere, changed at once; own font with Cyrillic.
- Refusals that say what to do next.

## 11. Order of work

**Wave 1, small and quick (2-3 days):** H02, H03, H04, H06, H09, H10, H11, H13, H15, H16, H17, H21. After this the game stops looking broken.
**Wave 2 (3-4 days):** `KeyChip` (H01) together with the new keys (H07), fear lesson (H08), wordless help (H12), death lines (H14), brightness, fear effects, microphone (H18-H20).
**Wave 3 (4-6 days, needs art):** main menu as a place, lobby with heroes, notebook in the backpack (H05, H22, H25), gamepad decision (H23), leftovers.

How we know that it works:
- A person who never saw the game reaches the shop, uses a light, eats and runs, **without a word from us**. Watch two such people.
- Screenshot of the opening, both time skips and the cow's reveal: no HUD.
- All menus at 1280x720 and 1920x1080 in both languages: every button is inside the screen (a GUT test can measure the rectangles).
- Change E to another key: no text shows "[E]" any more (a GUT test over the CSV files can look for typed key names).
- Reset the controls in the menu, start, eat a bar.

## 12. Questions for the owner

1. New keys (section 2): yes, or keep some of the old ones?
2. Wordless help after 1-4 minutes, plain words still after ten: good?
3. Name on the first screen: is "COWHORROR" the final name? Which name has chapter 1: "The Station" or "The Beginning"?
4. Short death lines and one shop line about nerves: may I write them for you to read?
5. Gamepad at release: finish it, or keyboard and mouse only?
6. Optional: the fear bar stays; may the word "Fear" disappear after the first time?

## 13. Not checked

- Nothing was run: the size of the Controls screen, long subtitles, the loss of the throw action and the hidden first goal are from the code and arithmetic.
- What is behind the lobby panel (the test room is loaded there, without a camera) I could not see.
- Russian texts that may not fit their buttons; reading on a Steam Deck or a TV.
- Voice chat, Steam invitations and the lobby with real people.
- How the chips feel: only a playtest can say whether they are too many.
