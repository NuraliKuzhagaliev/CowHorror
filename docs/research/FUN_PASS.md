# FUN_PASS: making the calm parts worth playing (all four chapters)

> **Кратко (RU).**
> 1. Проблема: до дерева игрокам нечего делать. Парк проезжается за 60–90 с: три фразы Армана и парочка на скамейке. Езда по степи и 40 с, пока Арман идёт к дереву, проходят в тишине. С Арманом нельзя говорить, камеры нет.
> 2. Главная идея: всё, что происходит в спокойной части, должно потом вернуться страшным. Свист Армана, его камера, звонок велика, петарды из магазина, собака на заправке. Тогда спокойная часть — не пустая дорога, а зарядка ружья, которое выстрелит.
> 3. Три системы на всю игру: (а) «посмотри и скажи» — реплики персонажей о предметах (как в Firewatch); (б) живая болтовня четырёх героев по точкам маршрута, со своими характерами; (в) свист и звонок как кнопки-«игрушки», на которые потом отвечает монстр.
> 4. Глава 1 получает новый поминутный план: сбор под мостом с мелкими делами, пока Арман опаздывает; Арман снимает поездку на камеру; гонка до моста; объявления «пропала корова» три раза; магазин с выбором; собака; потеря связи после моста; два свиста у дерева.
> 5. Главы 2–4: распорядок фермера, который ломается; магнитола в пикапе; просмотр записи всей командой в милиции; связь появляется на миг — звонок маме; в финале — ролик из снятых игроками кадров.
> 6. Список из 24 пунктов с ценой и пересечениями. Многое касается сессий ride, stress-shop, props-art и monsters: их надо влить до начала работы.
> 7. В конце — 6 вопросов к владельцу: что меняет сценарий и требует его «да».

Date: 2026-12-21. Inputs: the code scan `fun_pass_notes/chapters_now.md`, the research notes `fun_pass_notes/calm_opening.md` and
`fun_pass_notes/coop_toys_travel.md` (every fact there has a URL and a confidence mark), and `GENRE_ANALYSIS.md`. Facts below carry a link;
the design itself is analysis. Nothing here is built yet; no game code was changed.

---

## 1. Diagnosis: where the game is empty now

Timed at the real bike speed in code (6.5 m/s cap, `levels/riverside_road/riverside_road.gd:302`):

| Stretch | Length now | What happens | Verdict |
|---|---|---|---|
| Ch1 park ride (seg01) | ~60-90 s | 3 Arman lines, the bench couple | Too short to matter, too empty to enjoy |
| Ride to the petrol station (seg02) | ~35 s | 1 line, one far sound | Fine as a transition |
| Station | up to 40 s shop + 25 s toilet wait | 3 cashier lines; shop with money is on an unmerged branch | Waiting, not playing |
| Bridge walk | 75-90 s | collapse set-piece, one line | Good set-piece, silent people |
| Steppe ride + Arman's walk to the tree | 25 s + ~40 s | nothing | The longest dead spot before the big scare |
| On foot to the corn | 100-150 m | cow camlocks, herd | OK, already tense |

What players **cannot** do: talk to Arman, film anything (no camcorder in the Ch1 kit, `game/flow/chapters.gd:22`), use any toy
except the bike bell and the flashlight, or affect anything that comes later.

The research gives three ways the best games avoid this:
- **Talk you can steer while moving.** Oxenfree shows reply bubbles over the character while you walk; you can interrupt or stay
  silent ([Wikipedia](https://en.wikipedia.org/wiki/Oxenfree)). Firewatch lets you point at a thing and radio about it, or say nothing
  ([Wikipedia](https://en.wikipedia.org/wiki/Firewatch), [Filmstories](https://filmstories.co.uk/features/firewatchs-henry-and-tutorialising-narrative/)).
- **Ordinary routine, so its break is scary.** Night Delivery repeats the same lift rides so the change hurts
  ([PC Gamer](https://www.pcgamer.com/night-delivery-is-a-terrifying-japanese-horror-game-about-a-courier-having-a-very-bad-night));
  The Convenience Store is a job simulator with horror added
  ([PC Gamer](https://www.pcgamer.com/this-dollar2-japanese-horror-game-about-a-haunted-convenience-store-really-got-under-my-skin));
  Fears to Fathom makes ordinary chores frightening ([Dread Central](https://www.dreadcentral.com/editorials/483398/ultra-indie-spotlight-sunday-fears-to-fathom-shows-how-terrifying-the-ordinary-can-be-2/)).
- **Cheap social toys that backfire.** Lethal Company's car horn draws the Eyeless Dogs
  ([Dot Esports](https://dotesports.com/indies/news/lethal-company-car-how-to-get-and-use-the-company-cruiser)); PEAK was designed as a
  "hang out with your friends" game from the start ([PC Gamer](https://pcgamer.com/games/adventure/peak-boss-doesnt-mind-us-calling-it-friendslop-why-not-make-a-game-where-the-point-is-to-hang-out-with-your-friends),
  [80.lv](https://80.lv/articles/climbing-sim-peak-was-meant-to-be-friendslop-game-from-the-start)).

And two warnings:
- **Dead travel kills openings.** Until Dawn's first hour is called its weakest part (see `calm_opening.md`); Capcom cut a
  15-minute taxi-ride opening from Resident Evil 7 ([PC Gamer](https://www.pcgamer.com/having-your-hand-chopped-off-in-resident-evil-7-was-almost-much-much-worse));
  Paratopic is praised for hard cuts over routine stretches ([Destructoid](https://www.destructoid.com/paratopic-is-an-enigmatic-haunting-little-game/)).
  So the answer is **denser**, not **longer**.
- **Pacing frequency.** Ghost of Tsushima's director: an event every 10 s is too often, "every three minutes – that's too long"
  ([Game Informer](https://www.gameinformer.com/2021/05/20/more-than-just-dots-on-a-map-the-challenges-behind-open-world-game-creation)).
  Our working rule (analysis): **something every 30-90 s** on any traversal — a line, a prop, a sound or a toy. Build-up must be
  followed by release ([Game Developer, Bycer](https://www.gamedeveloper.com/design/the-balancing-act-of-tension-in-horror-game-design)).

## 2. The core idea: every calm thing comes back scary

The calm part is boring when it does not matter. It matters when the game **plants** things there and **pays them off** later.
Each plant is fun on its own (a joke, a toy, a race) and comes back as horror. Five threads carry the whole game:

| Thread | Planted (calm) | Paid off (fear) |
|---|---|---|
| **Arman's whistle** | He whistles a tune on the ride; players can whistle back (a key) | The same tune from the toilet, then from behind the tree; on the tape; the farmer whistles it in Ch2 (`F2_GRP_WHISTLE` already says "That whistle was on the recording") |
| **Arman's camcorder** | He films the ride for "the trip video", asks players to say something for the camera | At the tree the tape first plays **their own happy moment**, then the horror; the same camera is the evidence for the police and the military |
| **The bell** | Bike bells as a toy; Arman's joke "Moooo" about the graffiti | On the steppe a bike bell is answered by a cow bell from the dark |
| **The shop** | Shared choice: batteries, snacks or firecrackers | Batteries = light later; firecrackers = a noise decoy against the farmer and the cow |
| **The dog** | A stray dog at the station; feed it and it follows | It barks at the toilet window, refuses to step on the bridge and runs away |

This is the setup/payoff rule (Chekhov's gun). The "rule of three" for the posters below is our heuristic, not a sourced rule.

## 3. Three systems that make every chapter livelier

### 3.1 "Look and say" (Firewatch)
A `RemarkSpot` component on a prop: when a player looks at it and presses E (or just looks, for some), **their own character**
says one line, with variants per character (suffix `_TIM`, `_ALI`, `_DAN`, `_KIR` already exists in `DialogueDirector`).
Each spot fires once per player. 10-15 spots per chapter. Example props in the park: the crane over the unfinished building
("It's been 'almost done' since I was in first grade" — Danil), upturned boats, the kvass barrel, the graffiti cow.
Cost M once (component + CSV), then S per chapter. Uses `game/dialogue/*`, `BarkLimiter`.

### 3.2 Living banter (Oxenfree)
Short 3-5-line exchanges between the four heroes, triggered by route points (not only Arman's distance), following the
personalities already in `docs/GDD.md`: Timur the fixer, Alina sarcastic and clinical, Danil the nervous joker and Arman's
cousin, Kira the quiet observer with a camera. Lines are said by whoever is present (`StoryNarrator.player_line`). A new
trigger cuts the old line mid-word, like real friends. Riding away from the group fades the talk (proximity). Optional later:
two reply bubbles for the nearest player, 4 s, silence allowed (Oxenfree). Cost M. Uses `game/ch1/story_narrator.gd`,
`game/story/road/riverside_story.gd`, CSV.

### 3.3 Toys with consequences
- **Whistle key** (new action): your character whistles Arman's tune. Monsters hear it as noise. Clip-worthy, costs almost nothing.
- **Bike bell** already exists (25 m noise, `vehicle.gd`). Give it one scripted answer on the steppe.
- **Firecrackers** (shop item): throw = a bang and a flash; on the farm and the road they pull monsters to the bang.
- **Small junk** along the path (bottle, ball, dried fish): carry and throw, no purpose — PEAK players love its useless plush toy
  ([80.lv](https://80.lv/articles/climbing-sim-peak-was-meant-to-be-friendslop-game-from-the-start)).

---

## 4. Chapter 1, new beat sheet

Target: about 10-12 minutes to the tree (now ~5-6). Beats are 30-90 s apart. Lines marked "new" need the owner's OK on text.

| # | Where | Beat | What players do | Plant / payoff | Built on |
|---|---|---|---|---|---|
| 1 | Under the city bridge piers | **Arman is late** (new). 60-90 s of free hang-out before he rides in. Text from him on Kira's phone: "5 min, I'm filming something cool". | Kick a ball, skip stones at the beach stairs, look at the graffiti (RemarkSpot), ring bells, try the whistle key. Learns controls with no tutorial. | Graffiti cow legend (plant) | `riverside_story.gd` GATHER, RemarkSpot |
| 2 | Same | **Arman arrives filming** them with the camcorder: "Say hi for the trip video!" Whoever talks or waves is "on the tape". | Voice chat, wave (emote or look) | Camcorder + their faces (plant) | `road_friend.gd`, tape cutscene |
| 3 | Park, first 100 m | **Arman whistles his tune**; Danil: "Not this song again." | Whistle back | Whistle (plant) | banter, audio |
| 4 | Fishermen on the bank (new NPC pair or one) | "Fish aren't biting today. Too quiet." | RemarkSpot on the bucket | Unease seed | props-art, StoryNarrator |
| 5 | Bus stop | **Poster 1: "Пропала корова"** (missing cow, reward, phone number), ordinary | Look at it, joke | Rule of three, 1/3 | texture, RemarkSpot |
| 6 | Kvass barrel or kiosk | Optional stop: Arman asks to borrow money ("I'll pay you back in the village") — running gag | Talk to Arman (new E interaction) | Attachment to Arman | new `ArmanTalk` |
| 7 | Bench couple (exists) | Keep as is; add one player reply | — | Humour | `bench_couple.gd` |
| 8 | Last 150 m of the park | **Race to the bridge pillars** (the existing line FR_RIDE_3 "Last one buys the seeds" becomes real). Loser is named. | Race | The loser pays at the shop | `riverside_story.gd`, shop |
| 9 | Cut "Evening..." | Keep the TeamVote + fade. Narrator card (text now, voice later): "We were still laughing then." | — | Reddit framing | `MSG_MAP_CUT` |
| 10 | Seg02 ride | SMS on Kira's phone from mum: "Where are you? Call me." Battery 1 bar. | Read | Isolation (plant) | HUD message |
| 11 | Station arrival | **Poster 2**, same cow, newer date, written by hand: "Second one this week" | Look | 2/3 | texture |
| 12 | Station: the dog | The stray dog wakes up. Feed it chocolate → it follows. | Feed, pet | The dog (plant) | props-art dog model |
| 13 | Shop | **Shared choice**: batteries / snacks / firecrackers / a drink for Arman. The race loser pays for the seeds. Radio behind the counter: a 2006 pop song, then a dry local news line about cattle missing in the district, then static; the cashier switches it off. | Buy, argue over voice | Batteries, firecrackers, the drink (plants) | stress-shop branch, `cashier_npc.gd`, audio |
| 14 | Toilet | While Arman is inside, the dog growls at the toilet window; the player **closest to the door** hears **the whistle tune from inside** (Arman is not whistling). Then the scream as now. Nothing inside. Optional trace: wet straw on the floor. | Only one player heard it → must convince the others | Whistle 1st payoff; asymmetric info ([Man of Medan Shared Story](https://en.bandainamcoent.eu/news/the-dark-pictures-man-of-medan-multiplayer-walkthrough-shared-story)) | `riverside_story.gd` INSIDE, 3D sound |
| 15 | Back to the bridge | The dog stops at the FBS blocks, whines, runs back to the station. | — | Animals sense it | dog AI (simple) |
| 16 | Bridge walk | Banter during the walk (Danil scared of heights, Alina dry). After the collapse: a **release** laugh line ("I nearly…"). | Push bikes, talk | Release before the next build-up | `bridge_collapse.gd`, banter |
| 17 | After the bridge | Kira's phone: **"No network"** for the rest of the game (until Ch3, see below). | — | Isolation | HUD |
| 18 | Steppe road start | **Poster 3** on a lamp post: torn, wet, the photo scratched out | Look | 3/3 | texture |
| 19 | Steppe ride | **Deliberate silence**: wind drops, lamps fail one by one (Silent Hill 2-like long road; Firewatch's landscape turning ominous, [Game Developer](https://gamedeveloper.com/audio/slow-burn-environment-and-mood-in-i-firewatch-i-)). If anyone rings a bike bell here, **a cow bell answers once** from the dark. | Ring, or not | Bell payoff | `steppe_story.gd`, `vehicle.gd`, monsters |
| 20 | Arman goes to the tree | Instead of 40 silent seconds: he jokes over his shoulder ("Don't film this!"), then whistles his tune walking away… and **a second whistle answers from the corn**. He stops whistling. Then the existing call, tentacle, scream. | Freeze, talk | Whistle 2nd payoff | `tree_taking.gd`, audio |
| 21 | Tape cutscene | The tape plays **10 s of the happy ride from beat 2** (their wave, Arman's laugh), then the field, humming, dragging, the same whistle. If someone bought Arman the drink, he is drinking it on the tape. | Watch | Camcorder + drink payoff | `road_scenes.gd` tape |
| 22 | Cow and corn | As now. | — | — | — |

Notes:
- Beat 1 also fixes onboarding: the first minute teaches bike, bell, flashlight and voice with no tutorial text, the way
  Lethal Company's ship and friendslop games let friends mess about before the danger (analysis).
- Phones in 2006 Kazakhstan: about 36% penetration in January 2006
  ([BISNIS archive](https://webarchive.library.unt.edu/eot2008/20090506152842/http://www.bisnis.doc.gov/bisnis/bisdoc/0707ITTelecomKZ.htm),
  [Kcell](https://en.wikipedia.org/wiki/Kcell)), so one phone in the group (Kira's) is believable.
- Local texture should be exact, not stereotyped: critics praise ATOM RPG for small true everyday objects
  ([RPGWatch](https://rpgwatch.com/articles/atom-rpg-review-498.html)). Ideas: sunflower-seed husks under the bench, a kvass barrel,
  a Kcell/Beeline poster, a "Продукты" sign, a carpet on a car seat.
- **Script vs code (owner decides):** the script has a bike chase where the cow blocks the road ahead; the code breaks the bikes
  and the team walks. A short bike chase is the stronger, more clip-worthy beat (analysis); see question 1.

## 5. Chapter 2, the farm

| # | Idea | Why | Built on |
|---|---|---|---|
| 2.1 | **The farmer's routine, then its break.** First 2 parts: he follows a fixed loop with clear signs (whistle, lamp, he sits in the bedroom at set times). After the 3rd part the routine breaks: he skips the bedroom, checks the pickup, stops whistling. | Routine-then-break (Night Delivery); players plan like a heist, then panic | `farmstead_farmer.gd`, `farmstead_story.gd` (escalation already partly planned) |
| 2.2 | **His whistle is Arman's tune.** Already implied by `F2_GRP_WHISTLE`; make it the literal same melody. | Thread payoff | audio |
| 2.3 | **Radio in the farmer's house** plays an old song; turning it off makes him come to check. Turning it up hides footsteps. | A toy with a cost | house props, NoiseSystem |
| 2.4 | **Pickup cassette player and horn.** A tape found on the farm; playing it in the cab is loud and calls the farmer. The horn ends the chapter as a joke after the gate. | Pacific Drive car as a base ([Unreal](https://www.unrealengine.com/en-US/developer-interviews/pacific-drive-is-a-run-based-driving-survival-game-with-an-ever-changing-mysterious-landscape)); Lethal horn attracts monsters | pickup scene, tasks-car |
| 2.5 | **Firecrackers as decoys** (from the shop): throw one across the yard, the farmer goes there. | Shop payoff | NoiseSystem, `world_item.gd` |
| 2.6 | **Cows in the shed moo when bumped** — learn to use one as a decoy, or get caught by it. | Physics toy with a cost | `herd_cow.gd` |
| 2.7 | **Arman's things lead to his body**: his cap on a fence, his bike in the barn. The camcorder can film them. | Emotional trail, uses the camera | props, Filmable |
| 2.8 | **Dreams** (already in the script) — keep; they are the chapter's big variety beat. | Script | planned |
| 2.9 | **One silly prop** (the farmer's huge hat, a bucket) that changes nothing but looks great on the tape. | Content Warning props ([Prima](https://primagames.com/gaming/all-items-in-content-warning-game-explained)) | props-art |

## 6. Chapter 3, the village (graybox: cheapest time to add)

| # | Idea | Why | Built on |
|---|---|---|---|
| 3.1 | **One bar of network for 5 seconds** near the water tower: Kira's phone receives mum's voicemail from yesterday. | Strong quiet emotional beat; pays off the SMS | HUD, audio, `n3_rules` |
| 3.2 | **Watch party at the police post**: the team chooses 3 clips to show; the officers react to each. Arguing which clip is best is the fun. | Co-op discussion; Supermassive party play (see `coop_toys_travel.md`) | `game/evidence/*`, `ui/tape/*`, N3 POST/SHOW |
| 3.3 | **A TV in an empty house shows static, then 2 s of their Ch1 ride footage.** | Content Warning-style lost footage, uncanny payoff | TV prop, tape stills |
| 3.4 | **Leftover money**: a looted kiosk with a working till drawer; last chance to buy batteries/firecrackers with tenge left from the station. | R.E.P.O. money carries over (see `coop_toys_travel.md`) | stress-shop wallet |
| 3.5 | **Split info**: one player alone sees, through a window, where the fuel is and something else in the room; they decide what to tell. | Asymmetric info | n3 level |
| 3.6 | **Siren on the police car**: a giant horn that can pull the cow away or bring her to you. | Risk toy | N3 RUN |

## 7. Chapter 4, the forest tower

| # | Idea | Why | Built on |
|---|---|---|---|
| 4.1 | **Stepanych as a person before he dies**: coffee, a story, one joke, a photo of his dog. Players learn the fuse panels from his talk, not from a hint. | Attachment, then loss (Until Dawn) | N4 WORKER |
| 4.2 | **Radio talk is heard at the other end** — the cow hears the crackle near the receiving player. | Walkie-talkies in Lethal Company; our radios already make noise | `game/radio/*` |
| 4.3 | **The trail walk (260 m)**: the narrator's last card, the whistle once far away, the bell once — not more. | Silence before the finale | N4 TRAIL |
| 4.4 | **End reel**: the credits run over the stills the players filmed across the game, plus a card per player ("Danil: screamed 14 times, filmed the farmer twice"). | Movie Night summaries, Content Warning's footage loop; best streamable ending | `game/evidence/*`, ending scenes |

## 8. Prioritised list

Cost: S = under a day of Claude work, M = 1-3 days, L = a week or more. "Ear" = the owner must listen. "Text" = the owner
approves new lines. Overlap = a running or recent session touching the same files: wait for it to be merged first.

| P | What | Cost | Files / systems | Overlap |
|---|---|---|---|---|
| 1 | Arman's whistle tune as one motif: ride, toilet, tree (two whistles), tape, farmer | S-M, ear | audio, `riverside_story.gd`, `tree_taking.gd`, `farmstead_farmer.gd` | ride, monsters |
| 2 | Arman films the ride; the tape starts with their happy moment | M | `road_friend.gd`, `road_scenes.gd`, `game/evidence/*` | ride |
| 3 | Living banter system with the four personalities, route-triggered, cut-offs | M, text | `story_narrator.gd`, `game/dialogue/*`, CSV | ride |
| 4 | RemarkSpot "look and say" component + 10-15 spots in Ch1 | M | new `game/dialogue/remark_spot.gd`, levels | none |
| 5 | Hang-out start under the bridge while Arman is late (ball, stones, graffiti) | M | `riverside_story.gd` GATHER, props | ride, props-art |
| 6 | Shop choice with firecrackers and a drink for Arman; race loser pays | S-M | shop UI, items | stress-shop |
| 7 | Whistle key for players (noise for monsters) | S | input map, `NoiseSystem`, audio | monsters |
| 8 | Steppe: deliberate silence, lamps fail, bell answered once | S | `steppe_story.gd`, lamps, audio | monsters, cow-sounds |
| 9 | Toilet: closest player hears the tune inside; the dog growls | S | `riverside_story.gd` INSIDE | ride, props-art (dog) |
| 10 | Missing-cow posters ×3 (park, station, steppe) | S | 3 textures + RemarkSpots | props-art |
| 11 | Race to the bridge pillars | S | `riverside_story.gd` | ride |
| 12 | Kira's phone: SMS, then "No network" after the bridge | S | HUD message | ui-coop (HUD) |
| 13 | Radio news in the shop + cashier switches it off | S, ear, text | audio, `cashier_npc.gd` | stress-shop |
| 14 | Talk to Arman (E): money gag, 3-4 lines that change by phase | S-M, text | new interactable on `arman_npc.gd` | ride |
| 15 | The stray dog: feed, follow, refuse the bridge | M | dog model, simple follow | props-art (dog model) |
| 16 | Firecrackers as decoys on the farm and road | S | `world_item.gd`, NoiseSystem | monsters |
| 17 | Farmer routine, then break after the 3rd part | M | `farmstead_farmer.gd` | monsters, tasks-car |
| 18 | Farm house radio and pickup cassette/horn | S-M | farm props, pickup | tasks-car |
| 19 | Arman's things lead to his body; silly prop for the tape | S | props | props-art |
| 20 | Ch3 watch party (choose 3 clips) | M | `ui/tape/*`, N3 SHOW | none |
| 21 | Ch3 one bar of network: mum's voicemail | S, ear, text | HUD, audio | none |
| 22 | Ch3 TV with their Ch1 footage | S | TV prop | none |
| 23 | Ch4 Stepanych as a person; radio crackle heard by the cow | M | N4 WORKER, `game/radio/*` | none |
| 24 | End reel with per-player cards | M | ending scenes, `game/evidence/*` | none |

Rule for every future traversal (analysis): stopwatch it; no gap over ~90 s without a line, a prop, a sound or a toy.

## 9. Questions for the owner (needs your OK)

1. Steppe: bring back the **bike chase** from the script (the cow blocks the road ahead) instead of breaking the bikes and walking?
2. Is Arman allowed to **film the ride** with his camcorder before the tree (it is his camera in the script)?
3. Is the **whistle tune** the same for Arman, the toilet, the tree and the farmer? (The script already has the same whistle on the tape and the farmer.)
4. Add the **"Arman is late" hang-out** at the start (about 1 minute)?
5. Sell **firecrackers** in the shop (2006 kids would buy them; they become decoys)?
6. In the toilet, should only the **closest player hear the whistle** (the others don't)?

## 10. Sources

All URLs with confidence marks are in `fun_pass_notes/calm_opening.md` and `fun_pass_notes/coop_toys_travel.md`. The
current-state scan is `fun_pass_notes/chapters_now.md`. The genre study is `GENRE_ANALYSIS.md`.
