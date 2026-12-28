# A07. Chapter 1 minute by minute: from the black screen to the fence of the farm

> **Кратко (RU).**
> 1. Глава идёт примерно 11,5 минут в одиночку и 13,5 вчетвером. Около 60 % времени в соло (54 % вчетвером) игрок только держит W, слушает или ждёт; вместе с погоней, где тоже достаточно держать W, выходит примерно 75 %.
> 2. Самая большая яма сразу после лучшей сцены: от падения моста до шипов около 2,5 минуты, где нельзя ничего сделать и ничего не угрожает. Вторая яма: от оплаты до моста около 80 секунд, из них своё действие одно.
> 3. После кассы у игрока нет ни одного настоящего выбора до самой фермы (7,5–8 минут), только мелочи: собака, вопросы кассиру, заглянуть в туалет. Погоня и поле честные, но кто просто держит W, того корова не тронет: кульминация без решений.
> 4. Зацепки есть, но они прячутся: объявление о корове 0417 слышит только тот, кто наклонился к газете (в самой газете значки вместо букв), клешни в туалете видны 4,6 секунды в щель, фото Армана от 15 августа («Дерево», «Огни в кукурузе») лежат глубоко в меню камеры.
> 5. Мелочи, которые ломают настроение: тёмный гул играет и на закате; герой говорит «даже сверчков не слышно», а фон со сверчками, видимо, играет; после ночи надпись «Evening»; на камере 16.08, а Арман говорит 18 августа; «полгорода гуляет», а набережная пустая.
> 6. План: ничего в сюжете не менять, а убрать ожидания (около минуты), дать каждой поездке одно действие и одно событие на 20–30 секунд, а погоне один навык. Что требует слова владельца, помечено **[OWNER]**.

Date 2026-12-28. Code read: `main` = `67033c4` (the worktree `p23-station` is at the same commit). Nothing was run: **every time below is computed** from speeds,
distances, waits and line lengths in the code, not measured with a stopwatch. Paths are from the root of the repository.

How the seconds were computed
- Bikes: `RIDE_SPEED 6.0 x FRIEND_LEAD 1.08 = 6.48 m/s` (`riverside_story.gd:15`, `vehicle_rules.gd:8`). Walk 3.74, pushing a bike 0.8 of that = 2.99 m/s (`bike_push.gd:18`).
- Lines: letters / letters per second + 0.9 + 0.013 per letter + 0.25 gap (`speech_voice.gd:57`, `conversation.gd:95-97`), English text. Russian is 5-10 % shorter in time.
- Routes: lengths of the route arrays in the code and of the markers inside the map files (`env_riverside_seg01/02`, `env_steppe_loc03`, `env_farm`).
- Guesses: how long people shop (75 s alone, 120 s in four), how long they need to get on a bike, the load of the steppe level (3 s). These are marked (g).

---

## 1. The timeline as it is now

Kind: **P** = only watch, listen or wait. **R** = hold W along a route (nothing to do, nothing to decide). **A** = the player does something. **C** = chase.

| Solo | Four | Beat | s solo / four | Kind | What the player sees, hears, does | The question in their head |
|---|---|---|---|---|---|---|
| 0:00 | 0:00 | Card "Chapter 1" | 4.5 | P | Black (`chapter_director.gd:17`) | |
| 0:04 | 0:04 | Camera clicks on in the dark, 2 lines, picture | 4.8 | P | Very good first second | Who films? |
| 0:09 | 0:09 | Arman films each of them | 9 / **30** | P | Feet locked, one may look round | Who am I? |
| 0:18 | 0:39 | The plan: the empty village | 11 | P | One line of 261 letters | **What happened in the village?** (the main hook) |
| 0:29 | 0:50 | Get on the bikes | 10 / 16 (g) | A | First key press at 0:30 / 0:51 | |
| 0:39 | 1:06 | Sunset ride, 327 m | **57 / 62** | R | River, traffic, the couple, two talks; cut in mid-word | Why does nobody in town talk about it? |
| 1:36 | 2:08 | Beep, black, 21:40 | 1.6 | P | Excellent cut | |
| 1:38 | 2:10 | Night ride, 218 m | 36 | R | Broken bridge at 9 s, "tape, money" at 24 s, dog | How do we get across? |
| 2:14 | 2:46 | Shop | 75 / 120 (g) | A | **The only real choice of the chapter**: how to spend 500-1100 | Where is the man? |
| 3:29 | 4:46 | Cashier catches them | 18 | P | Black figure 0.7 s, reveal 3.9 s, talk 6 s, he walks 7.7 s | What is wrong with him? |
| 3:47 | 5:04 | Pay | 10 / 20 | A | Till menu | |
| 3:57 | 5:24 | Arman asks, walks, toilet, scream | **27** | P | 13.5 s talk, 7 s walking, 4.6 s behind the door, scream | What is in there? |
| 4:24 | 5:51 | Go to him, look in | 7 | A | Empty room, window ajar | Did he imagine it? |
| 4:31 | 5:58 | "There's nothing in here" | 11 | P | 4 lines standing | |
| 4:42 | 6:09 | He walks to his bike, ride back 89 m | 27 | R | Dog, if food was bought | |
| 5:09 | 6:36 | He drags the fence aside | 8 | P | | |
| 5:17 | 6:44 | Bridge: walk, fall, run | 32 / 37 | A | **Best set piece of the first half** | Will I fall? |
| 5:49 | 7:21 | Breath, he films the gap | 17 | P | 3 lines + 4.5 s of filming | How do we get home? |
| 6:06 | 7:39 | Push the bikes down, 50 m | 17 | R | | |
| 6:23 | 7:56 | Talk at the blue sign | 14 / 17 | P | Standing | |
| 6:37 | 8:13 | Get on, 75 m, fade, "Evening", load | 22 (g) | R | | |
| 6:59 | 8:35 | Steppe road, 467 m | **74** | R | Moo at 2 s, talk to 12-21 s, "quiet" at 32-44 s, then **26 s of nothing** | Is that the missing cow? |
| 8:13 | 9:49 | Thorns, he leaves | 9 | P | | |
| 8:22 | 9:58 | Mend: tape, lighter, pump | 10 / 14 | A | 3 x 2 s hold E, fog closes with each step | Why is he so long? |
| 8:32 | 10:12 | "Done!", silence, scream | 12 | P | Excellent | **What happened to him?** |
| 8:44 | 10:24 | To the tree, remains, camera, gather | 15 / 24 | A | | |
| 8:59 | 10:48 | The tape | ~26 | P | Ride, tree, whistle, fall | **Who whistled?** |
| 9:25 | 11:14 | Fear bar, phone, no signal | 13 | A | One key | |
| 9:38 | 11:27 | Back to the bikes | 6 / 12 | A | | |
| 9:44 | 11:39 | She grows | 5.4 | P | Excellent | |
| 9:49 | 11:44 | Mount, road, leap, herd, turn | 32 / 34 | C | Hold W; she cannot catch full speed | |
| 10:21 | 12:18 | Corn and field, 469 m | **72** | C | 5-6 waves; hold W, steer a little | Is that a light? |
| **11:33** | **13:30** | The fence of the farm | | | | |

Sum: solo P 26 %, R 34 %, A 26 %, C 15 %. Four players P 25 %, R 29 %, A 32 %, C 13 %.
The tree comes at 8:40 / 10:20: inside the 10-12 minutes FUN_PASS wanted. **The length is right. The density is not.**
First thing that can kill you on purpose: 9:50 solo, 11:45 in four.

---

## 2. Stretches over 45 seconds with nothing to do or decide

| # | From - to | Length | Why it is empty | File |
|---|---|---|---|---|
| D1 | Way back gone → tyres can be mended | **153 s solo, 157 s four** | Talk 12-13 s, filming 4.5 s, 50 m on foot, a talk standing 14-17 s, 75 m ride, fade + load, 74 s ride, talk 9 s. Six passive beats in a row right after the peak | `riverside_story.gd:734-767`, `:380-395`; `riverside_road.gd:215-222`; `steppe_story.gd:485-494` |
| D2 | Bill paid → first step on the bridge | **80 s**, with 7 s of own action in the middle | Every line and every walk of Arman is played one after the other, none at the same time | `riverside_story.gd:345-379`, `:890-1036` |
| D3 | Sunset ride | 57-62 s | Two talks, no verb. Bell exists but nothing answers it | `riverside_story.gd:619-623` |
| D4 | Corn and field | 72 s | Full of events but no decision: `field_hunt.gd:7-8` says itself that a rider who keeps to the track at full speed is never touched | `field_hunt.gd:7`, `steppe_chase.gd:27-30` |
| D5 | Four players: black → first key press | 51 s (30 s solo) | Feet locked through 11 lines and the plan | `bridge_intro.gd:60-70`, `:129-145` |

Inside D1 the worst piece is the end of the steppe ride: the last line ends at about 44 s, the thorns come at about 70 s. The map **already has two landmarks there that no code uses**:
the sign "farm ahead" with a flickering lamp (`marker_sign_farm_ahead`, 21 s into the ride) and the mosaic bus stop with a flickering lamp and a newspaper (`marker_busstop`, 37 s into the ride). A search
for `busstop` and `sign_farm` in `game/` and `levels/` finds nothing.

## 3. Where players wait for an NPC

| Place | Wait | Code |
|---|---|---|
| Arman talks to the cashier before he moves | 13.5 s | `chapter_one_talks.gd:44`, `riverside_story.gd:345` |
| He walks to the toilet, opens, goes in, is inside | 11.5 s | `riverside_story.gd:16,19,134-135` |
| **Nobody comes to him after the scream** (the team went out to the bikes after paying, which is natural): he calls 3 times, 15 s apart, then waits 25 s more | **up to 70 s** | `riverside_story.gd:47-52`, `:986-1007` |
| He walks out of the shop at 2.2 m/s | 11 s | `:55`, `:1030` |
| He drags the fence | 6-8 s | `bridge_gate.gd:20-24` |
| He films the gap, after three lines | 17 s | `:105`, `:739-767` |
| Sign talk: bikes are blocked until the last word | 14-17 s | `:386-391` |
| Arman must also be over the bridge before it falls, at 3.4 m/s from behind | 5-8 s | `bridge_collapse.gd:268` |
| Gather round the camera (slowest friend) | 0-25 s | `steppe_story.gd:64` |
| Somebody away from the keyboard | 45 s, active explorer 240 s | `team_patience.gd:10,12` |

## 4. Where the goal is unclear

1. **Shop with the tape in hand.** The notebook still says "Take duct tape..." (`riverside_story.gd:163`). A polite player stands at the till: nothing happens, no bell, no line (`azs_shop.gd:100` opens the menu only when the
   till is open). The only push is Arman's "We could just walk out..." once at 1.5 s, then every 40 s (`:819-822`). The story needs them to walk out; the game never lets them try to pay first, so the cashier's anger feels unfair.
2. **After paying.** Objective "Wait for Arman." Dog and cashier questions are possible now, but nobody says so: Arman's dog line comes only after the toilet (`:1035`), the cashier's answers (the best lines of the chapter) have only a small prompt.
3. **Bridge.** Fast walkers pass Arman (he goes 1.8 m/s, they 3.0): the end is reached in 16 s, he needs 26 s. Then the fall starts before he has said "Two-meter drop", and that line is skipped for good
   (`:718-724`). The set piece loses its set-up.
4. **From the fence to the thorns** the notebook has no line of its own (`OBJECTIVES`, `:162`): it keeps "Follow Arman". Acceptable, but "Get across the bridge" would help.
5. The help card comes after 120 s on one objective (`goal_hint.gd:7`): fine.

## 5. Plants and payoffs

| Plant | Payoff | State |
|---|---|---|
| "What happened in the village" (0:18) | Chapter 3 | Long, but fine as the main question. Nothing between 1:30 and the farm feeds it except the cashier's optional line |
| Missing cow 0417, "do not approach" | None. `0417` is on no cow: the herd wears tags 1-18 (`steppe_story.gd:290`), It wears none | **Plant without payoff.** Also easily missed: said only while shopping, only when somebody stands within 1.5 m and looks at the paper (`:1040-1049`); the paper itself is printed in signs, not letters (the owner's placeholder until the lore is ready) |
| "Remember that missing cow ad?" (S8_FLYER) | | **Payoff without a plant**: said if Alina is there, whether or not anybody saw the ad (`chapter_one_talks.gd:63`); never said solo |
| Tape, soft tyre | Thorns | Works |
| Limbs in the toilet window | Her claws at the lamp | Works, for the few who looked through the crack in those 4.6 s |
| Danil "brave until the streetlights run out" | Lamps burst in the chase | Pays off by luck; nobody remarks on it |
| Whistle on the tape | Farmer, chapter 2 | Works. In chapter 1 it has no earlier plant (FUN_PASS idea 1) |
| Arman's own photos of 15 August: "The tree. Everybody says it happens near the tree", "Lights in the corn. There is no village here" (`camera_files.json`) | | **A great hook that is hidden**: Arman had been here three days earlier and did not tell. Only somebody who opens an old folder finds it |
| Bench couple's secret, "I wonder what those two are up to" | None | Loose, harmless. **[OWNER]** optional payoff: a small one in the last newspaper |
| Who laid thorns across the road? | Nobody ever asks | A free question the chapter does not use |
| Dog fed | Runs ahead, waits at the corn; ending not built | Half |

## 6. Solo against four

| | Solo | Four |
|---|---|---|
| Time | 11.5 min | 13.5 min |
| Locked at the start | 30 s | 51 s |
| Banter | Arman and one hero; 7 s on the moo | 16 s on the moo, 18 s at the thorns: long |
| Lines lost solo | the link moo = missing cow; "Good thing we grabbed that tape" | |
| Dead time | felt fully: no friends to talk to | voice chat fills it |
| After the tree | alone and silent: the strongest part of solo | waits: gather 25 s, at the bikes |
| Money | 500: tape + torch + dog food = nothing left. A real choice | 1100: less sharp |

**Conclusion: every empty stretch hurts solo twice.** Build the fixes for solo, four players get them for free.

## 7. What breaks the mood on the way

- **M1. A horror drone under the sunset.** `MusicDirector` plays "a low drone that never stops" from the first frame in every level (`music_director.gd:9`, `:95`, `core/main.gd:97`). There is no calm music at all. The peaceful half cannot feel peaceful, and the
  night has nothing left to add. (Level at calm: 0.275 linear on a bus at -5 dB. How loud it feels needs an ear.)
- **M2. "Not even insects."** (`S8_QUIET`). The night bed keeps playing on the steppe at full level (`riverside_ambience.gd:55`), and it was ordered with "sparse lonely crickets" (`docs/AI_SOUNDS_CH1.md:89`). `dread_quiet` stops only the random far sounds. So the promised silence probably is not silent. Needs an ear.
- **M3. The corn does not rustle round the rider.** The loop `amb_corn_ride` plays only where a level says `is_leading_through_corn()`; both the steppe (`steppe_road.gd:72`) and the farm (`farmstead.gd:170`) answer false. A ready sound is never heard, in the 250 m of corn it was made for.
- **M4. The couple and the team talk at the same time.** The couple starts at 18.5 s of the ride (75 m before the bench) and talks 26 s. The team is silent only within 16 m of the bench. About 19-24 of the couple's 26 seconds lie under another subtitle (`bench_couple.gd:30,36`; `riverside_story.gd:328`).
- **M5. "Tonight half the town is out here"** (BC_RAIN) on a promenade with two people. No walkers exist in the code or on the map: cars only.
- **M6. Curiosity is scolded.** Stop on the first ride: "Hey, come on, don't fall behind!" every 11 s (`:121`, `:784`). The newspaper of the town lies 44 m behind the start; at 14 m back Arman says "Wrong way" (`:150`, `paper_news_01`).
- **M7. "Evening" after the night.** First cut: hard black, beep, "21:40". Second cut: slow fade and the word "Evening" (`strings.csv:196`), when it has been night for five minutes. Two cuts, two languages, and the second is illogical. **[OWNER]** (the word is from the script)
- **M8. Three dates on one camera.** Arman says 18 August; the folders say 16.08.2006 (`camera_files.json`, `files.json`); the tape shows "JAN 01 1998, AM 2:14" (`arman_tape_view.gd:10,117`). The phone says 18.08.2006.

---

## 8. What of FUN_PASS and GENRE_ANALYSIS was done for chapter 1

| Idea | State now |
|---|---|
| 1. One whistle motif (ride, toilet, tree, tape, farmer) | Partly: tape and farmer only |
| 2. Arman films; the tape starts with their happy moment | Half. He really films under the bridge, at the station and after the bridge (very good), but the tape they all watch starts with the dark steppe ride. The sunset faces are only in the menu |
| 3. Banter of the four heroes by route | **Done** (`Conversation`, `ChapterOneTalks`) |
| 4. "Look and say" spots | Not done. Only the newspaper on the counter |
| 5. Free minute under the bridge | Not done; the owner's script chose the locked introduction |
| 6. Shop choice, purse | **Done**. Firecrackers and the race loser's bill: out |
| 7. Whistle key | Not done |
| 8. Steppe: silence, lamps fail, the bell is answered | Fog and quiet talk done. Lamps and bell not done |
| 9. Toilet: only the nearest hears or sees | Done another way: limbs seen through the crack |
| 10. Three posters of the missing cow | Not done; one unreadable newspaper instead |
| 11. Race | Not done |
| 12. Phone: messages, no network after the bridge | **Done**, richer than asked (messages, mother, busy lines) |
| 13. Radio news in the shop | Not done (the phone has a radio) |
| 14. Talk to Arman with E | Not done: he has no interaction at all |
| 15. Dog | Feeding and following done. Does not react to the toilet or the bridge |
| 16. Firecrackers as decoys | Dropped by the owner |
| Bike chase instead of walking (question 1) | **Done** |
| GENRE P12: voice Arman | Dropped: typed speech |
| GENRE P16: time of day readable on screen | Mostly done by the skies (sunset, starry night, fog) |

FUN_PASS is **outdated** on: the shop, the camera, the phone, the chase, the walk to the tree (40 silent seconds are gone: from the stop to the scream is now about 30 s and very good).
Still right: "something every 30-90 seconds on any traversal", and "denser, not longer".

---

## 9. A denser beat sheet of the same story

Rules: no new scenes, no changed events. Lines overlap walking. Every ride has one verb and an event every 20-30 s. Target: solo about 10:30, longest empty gap 30 s, share of P+R from 60 % to about 40 %.
**[OWNER]** = needs a yes (new words, or a detail of the story).

| Time (solo) | Beat | What changes | Cost |
|---|---|---|---|
| 0:00 | Card, camera clicks, picture | Same. It is a very good opening | - |
| 0:09 | He films them | While his lens is on you, one prompt: a key to wave. The first key press comes at 0:10, not at 0:30, and the wave is on the tape later. Four players: `S1_PLAN` starts while he walks to his bike (feet free 11 s earlier) | M |
| 0:25 | Get on | No "don't fall behind" for the first 30 s; put the newspaper on this side of the start | S |
| 0:35 | Sunset ride 55 s | 0 s village talk. **20-33 s only the couple** (they start at 45 m; the team waits). Ring your bell: Arman rings back. 4-6 people on the promenade (fisherman, walker, two on a bench): the couple's code already swaps bodies and heads. Last 100 m: a race to the end of the path **[OWNER: one new line]** | S + S + M + S |
| 1:32 | Beep, black, 21:40 | Same | - |
| 1:34 | Night ride | Same. The drone starts **here**, not before | S |
| 2:10 | Shop | A bell on the counter: ring it, nobody comes. Then Arman's "we could just walk out". The notice can be read by the till as well, and is said again if nobody saw it | S |
| 3:25 | Cashier | Same | - |
| 3:55 | After the till | Arman goes to the toilet while he speaks. The dog line now, as a job for the wait. Objective: "Wait for Arman. Feed the dog?" Hall lamps sag and a wet noise 3 s before the scream, inside 7 s instead of 4.6: more people look through the crack | S |
| 4:15 | Scream, look in | Nobody comes: 2 calls 6 s apart, then he goes on after 10 s (worst case 22 s, was 70) | S |
| 4:25 | To the bikes | "Nothing in here" is said **while** they walk out | S |
| 4:45 | Fence | The team can pull with him: hold E, twice as fast | S-M |
| 4:55 | Bridge | "Two-meter drop" is triggered by the first person near the edge, not by Arman | S |
| 5:25 | Breath | He films **while** they shout; the phone loses its network with a sound. Sign talk begins on the way down; bikes are free at once | S |
| 5:55 | Second cut | Hard cut with a beep and "23:20", like the first **[OWNER: instead of "Evening"]** | S |
| 6:00 | Steppe ride, start 100 m later (58 s) | 2 s moo and first two lines. **~6 s the sign with the farm**: "there's farms everywhere" (the existing line) is said here. **~22 s bus stop**: its lamp goes out as the last one passes; from here on every lamp behind them goes out, one by one, without a sound. ~30 s "not even insects": all beds and the drone fade to nothing, only chains and tyres are left. A bell in the fog is answered, once, by a cow bell far behind | S-M |
| 7:00 | Thorns, repair, scream | Same. One line: who puts thorns across a road? **[OWNER]** | S |
| 7:35 | Tree, camera | Same | - |
| 7:50 | Tape | 4 s of the sunset first (their faces, Arman's laugh), a cut, then the last clip **[OWNER]**. The frames exist already on every machine (`ArmanReel.UNDER_THE_BRIDGE`) | S |
| 8:15 | Phone, back | Same | - |
| 8:35 | She grows | A yellow tag 0417 in her ear, seen in the narrowed view **[OWNER]** | S-M |
| 8:45 | Chase down the road | One skill: a pedal burst with a cost, or a clean line past fallen branches; a reason to use the look-back key | M |
| 9:15 | Corn and field | Each wave asks for one answer (left or right by the sound), so a good rider feels good. Not deadlier: a miss costs speed. Corn rustle switched on | M |
| 10:30 | Fence | Same | - |

### Order of work (best effect for the least work)

1. **One day, only numbers and order of lines:** waits after the till, sign talk on the way, filming overlap, drop line, 11 s scolding, couple's window. About one minute of waiting gone.
2. **One day, sound:** no drone before the night, true silence in the fog, corn rustle on. Owner's ear needed.
3. **Two days, steppe ride:** sign, bus stop, lamps going out behind them, bell answer. Kills the worst hole.
4. **One day, threads:** tape starts with the sunset, notice, tag, dates, second cut. Needs the owner's yes.
5. **Three days or more:** a skill for the chase and the field; people on the promenade; the wave.
6. Stopwatch it: let the QA bot write the time of every phase, so the table in section 1 becomes measured.

## 10. Questions for the owner

1. Second cut: "23:20" on the camera instead of the word "Evening"?
2. May the tape begin with 4 seconds of their sunset faces?
3. May the cow wear the tag 0417, so that the notice in the shop means something?
4. May one line ask who laid the thorns?
5. Race on the last 100 m of the river path: yes or no?
6. Optional, a decision of yours that may cost the hook: the newspapers stay in signs until the lore is ready. Could at least the small box "LOST" on the counter paper be readable (4-5 words)?

## 11. Not checked

- Nothing was played or heard. All times are computed; shopping, mounting and loading times are guesses.
- Whether the crickets are really audible in `amb_night_field.ogg`, and how loud the drone feels at sunset.
- How the waves of the field feel; only the rules were read.
- Whether slopes slow the steppe ride (the road rises 2 m): perhaps a few seconds more.
- Network play, and how often real groups leave the shop before the scream.
