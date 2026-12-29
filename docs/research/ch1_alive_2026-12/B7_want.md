# B7. Why people press Play, stay, and tell friends

> **Кратко (RU).**
> 1. Скучное начало редко возвращают, его тихо бросают. В The Quarry 65 % тех, кто не дошёл до конца, потерялись до конца первой главы. Отзывы об этом пишут уже потом, и друзья их читают.
> 2. Самая близкая к нашей езде игра, Paratopic: 16 из 60 плохих отзывов называют поездки за рулём. Хвалят её за внезапные склейки и чувство «что-то не так».
> 3. Из начала вырезают ожидание, а не людей. Dying Light 2 в июне 2026 сократила пролог вместе со сценами любимого героя и получила волну злых отзывов.
> 4. Наше меню сейчас: чёрный фон, красное слово и до девяти кнопок. Лобби: таблица, в которой друзья даже не слышат друг друга. Самое дешёвое большое улучшение главы лежит до её начала.
> 5. Главная идея: меню и лобби это само место под мостом. Друзья приезжают туда на великах, болтают, пинают банку, Арман снимает каждого, пока ждут остальных. Тогда знакомство уже прошло, и после «Старт» все сразу едут.
> 6. В конце: 5 вариантов обещания, первые 60 секунд и 10 минут, 10 проверок с числами (7 для бота, 3 для четырёх друзей).

Date 2026-12-30. Builds on `A1_now`, `R05`, `R11`, `04_steam_business`; what they already say is not repeated.

**Marks.** Sources with a number were opened, but pages reach me through a small summarising model. **[API]** Steam's public review service, the newest 60-100 reviews of one kind; the quotes were picked out by that same model, so check one against Steam before printing it. **[code]** our repository. **[calc]** my arithmetic. **[idea]** my reasoning.

---

## 1. When do people leave?

**They leave early and silently.** Share of players with each achievement, read today:

| The Quarry (slow teen horror) [S1] | % | Lost since the step before |
|---|---|---|
| Finished the prologue | 73.9 | 26.1 |
| Finished chapter 1 | 61.0 | 12.9 |
| Finished chapter 10 | 40.1 | 20.9 over **nine** chapters |

Of everybody lost on the way, **65 % were lost before the end of chapter 1** [calc]. Emissary Zero, our nearest relative by form: started 98.6, out of the basement 90.4, first person met 79.7, gates 63.5 [S2]. (I did not find out whether Steam counts people who never launched the game, so read the shape, not the exact number.) The author of a co-op Backrooms game says 29 % never finish his first level; he made it easier afterwards [S3].

**A bad opening costs the recommendation more than the refund.** Of 25 Quarry reviews about pace, boredom or scenes one cannot skip, only one was refunded, and people complained about the first hours after 4 to 15 hours of play [S4, API]. This completes `R05`: refunds come between hour one and two (bugs, chores). The dull start shows up elsewhere: in people who stop without a word, and in the sentence "it gets good after an hour", which kills an invitation [idea].

**What I could not find:** a public minute-by-minute curve for a PC story game, the share of refunds in the first 30 minutes, or data on how long groups of friends play in one sitting. Google's "first ten minutes" study is about phone games, and the page did not open. Do not quote such numbers.

**Benchmarks that exist** (developers' own reports, 2022): median demo 14 minutes; by sales tier 7, 18, 38, 65 minutes. One developer raised his median from 15 to 42 minutes by balancing and by making "easy" the default [S5]. So first minutes *can* be repaired by tuning, without new content.

---

## 2. What players write about dull openings

**Paratopic** (PS1 look, night drives; most of these reviews were written after 35 to 65 minutes) is the warning closest to our rides. 499 negative English reviews exist; of the newest 60, **16 name the driving** and 8 were refunded for any reason [S6, API]:
- "driving down an empty road for minutes at a time, three times per playthrough" (171 min played)
- "Extremely padded walking and driving scenes full of nothing" (58 min, refunded)
- "driving really slowly in a straight line while absolutely nothing happens" (54 min)

Its fans praise the hard cuts between scenes, and driving that "can become surprisingly tense simply because the audiovisual design suggests that something is wrong". Even one of them says the car parts "went on a bit long" [S7, API].

**Others**

| Game | Words | What was really missing |
|---|---|---|
| The Quarry [S4] | "very little happens for a good chunk of the start"; "slow walking segments that can't be skipped" | pace the player controls |
| Still Wakes the Deep [S8] | "All you do the entire game is just hold W to get from one loading screen to the next" | something to do besides W |
| Firewatch [S9] | "walking from one place to another feels nothing in this game" | an answer from the world |
| Scratch Creek [S10] | "you can spend the first hour packing the car and talking while driving" (refunded); "whenever one player is doing something, the other has literally nothing to do" | a job for everybody |
| Silent Hill: Townfall, press preview, Sept 2026 [S11] | "feels a bit aimless": slow streets, locked doors, sprint not yet unlocked | permission to be curious |

**Counter-example.** A buyer who refunded Norwood Hitchhike still wrote: "The opening driving sections were great" [S12, API]. A ride is not the fault. An *empty* one is.

**Five complaints, checked against us** (facts from `A1`):
1. *Hold W.* We have it: 37 % of the time.
2. *Nothing answers.* We have it: the bell, the couple, the cars.
3. *Curiosity punished.* We have it: "don't fall behind" every 11 seconds.
4. *One acts, the others stand.* We have it: till, toilet, fence.
5. *No idea what this game will be.* We have it: nothing before 7:10 shows the game's real skill (go quiet together, lights out, listen).

---

## 3. Who repaired an opening, and how

| Game | What happened | Result | Lesson |
|---|---|---|---|
| **Dying Light 2**, June 2026 [S13, S14] | prologue cut to be "shorter and more dynamic", because new players wanted open world and co-op sooner; scenes of a well-liked character went with it | a surge of negative reviews; the studio promised more refinement | Cut **waiting**, never **people**. For us: never cut Arman, cut standing beside him |
| **Everybody's Gone to the Rapture**, 2015 [S15] | the run button existed, but the game did not show it; reviews punished the walking speed | studio: "we've paid for it in the reviews" | A verb nobody is shown does not exist. Ours: bell, soft pedalling, torch in one hand, H |
| **Backrooms: Escape Together** [S3] | first level made easier after reading reviews | no before/after number given | Read where people stop, then tune |
| **Outer Wilds** (`R11`, S4) | threw away an opening in which something crashed into the village | players had not yet known what was normal | Do not fix our start with a scare |

**Honest gap:** I found no horror game that repaired a *boring* opening by patch and published numbers. The Quarry's fast-forward and run fixes could not be confirmed.

**Half-Life's train ride** takes about ten minutes, and one may walk about inside it. PC Gamer defends it, yet notes that many people took it for a pure cutscene and never tried to move [S16]. Same lesson as Rapture: freedom has to be *felt in the first ten seconds of the ride* [idea].

---

## 4. The menu and the lobby are the real first scene

### 4.1 What others do

- **PEAK: the lobby is an airport one can play in.** Lift doors open on it. There are a passport to dress your scout, a mirror, a kiosk that starts the run and shows your boarding pass, a kiosk that opens Steam's friends list, a photo booth (3 seconds, four pictures, a screenshot saved), a climbing wall for practice, conveyor belts, a basketball hoop with confetti. Apart from weight, no status effect works there. Your Steam status reads "In the Airport" [S17]. So it does four jobs: *wait, dress up, practise the one skill, joke* [idea]. I found no interview in which the makers explain it.
- **Phasmophobia** overhauled its lobby, a warehouse: shop, cabinets for things found, and **ten photos from your last game** on show [S18]. The lobby remembers.
- **Lethal Company:** the ship is the place where one spends the earnings: terminal, silly accessories such as a shower or a toilet [S19].
- **Inscryption:** at the start "New Game" cannot be chosen, only "Continue"; the missing button is found inside the game [S20]. One grey button says that something is wrong. It costs almost nothing.
- **Alan Wake, Silent Hill, R.E.P.O.:** I could not open a source that describes their menus, so I claim nothing.

### 4.2 What we have [code]

- `ui/menus/main_menu.gd`: an opaque dark rectangle, the title in red, up to nine buttons in one column. Behind it a 3D level is already loaded, hidden.
- The music director starts its dark drone together with the program (`core/main.gd:99`), so the first sound of a "peaceful" game is dread.
- `ui/lobby/lobby.gd`: four text lines, "Ready", "Start", an invite list.
- **Friends cannot hear each other there:** "Voices come from the characters, so there is none before the game starts" (`core/main.gd:205`).
- The Steam status text is "CowHorror: in a lobby" (`steam_service.gd:121`) and uses only the key `status`. Valve says that one is shown in the "view game info" window; the line in the friends list needs `steam_display` with uploaded texts [S21]. So friends probably never see it.
- After "Start", four players then watch the lens go round for about 30 seconds and hear the plan with locked feet, about 50 seconds in all (`A1`, H5).

`UPGRADE_PLAN.md` gives menu and lobby one sentence, in stage 8. **That is too late and too small.** For a co-op game this is the first scene, and it is seen every evening.

### 4.3 Proposal W1: "Under the bridge, waiting for the others" [OWNER: where the greeting is said]

**One place for menu, lobby and first scene:** the painted underpass at sunset, already the liveliest spot of the first half (`A1`, section 4).

**Menu.** Arman's camcorder stands on a crate, its little screen turned to you. The buttons are on that screen: RIDE ALONE, RIDE WITH FRIENDS, CONTINUE, then a small gear for the rest. Behind it, out of focus: river, birds, five bikes leaning on the wall. Water, a far train, no drone. Pressing RIDE is the camera's click and beep: *the same beep that opens the chapter*, so there is no card and no black. Chapter 1 loads behind the picture.

**The menu remembers your own profile:**

| Where you stopped | What you see |
|---|---|
| never played | sunset, five bikes |
| station, bridge | night; the camera's clock says 21:40; one lamp hums |
| after the tree | the same bridge, dark; four bikes; the camcorder's glass is cracked |
| after the farm | dawn, nobody; a yellow windbreaker over the rail |

No cow in any of them. This is Inscryption's grey button in our language: whoever has played gets a lump in the throat, whoever has not sees a nice evening. The last two rows can spoil Arman's death for a friend looking over your shoulder; keep them wordless. **[OWNER]**

**Lobby.** The same place, now one can walk. Each friend **rolls in on their own bike and rings**. Voice works. Everybody has something in reach, and each thing secretly teaches a later verb:

| Toy | Teaches |
|---|---|
| a flattened can to kick between two pillars | aim, throwing |
| the bell; the echo under the bridge answers | sound carries |
| a line painted on the ground: who can ride it slowest | balance, soft pedalling (the corn) |
| hands: point, wave | signs when nobody may talk |
| Arman's lens | being filmed; it comes back on the tape |

**The trick that shortens the chapter.** Arman films and introduces each friend *when they arrive*, while the team is waiting anyway. When the last one is there and the host says go, the introduction is already over, and the plan is spoken while they walk to their bikes. That removes up to 30 seconds for four players and turns a table with "Ready" into the first memory. A late friend simply rolls in. Solo: Arman introduces you in 9 seconds, as today.

**Size.** Small version (S-M): picture behind the panel, no drone, voice on, a figure on a bike for each friend, "Ready" is the bell. Full version (L): real bodies in the level before the start. Risks: guests must load chapter 1 before they are visible; the menu must not heat a weak laptop (cap it at 30 fps); the bot and the tests start from today's lobby.

**W2. Steam status as an invitation (S; texts uploaded in Steamworks by the owner).** "Under the bridge, waiting for 2 more", "21:40, petrol station", "23:26, no signal". Never a spoiler.

**W3. The promise in the menu (S).** One line under RIDE WITH FRIENDS: "One evening. 1-4 players. Alone works too." It answers what a group asks before it starts. Name the minutes only after real people were timed.

---

## 5. Why small horror games spread

- **Numbers:** February 2025 to February 2026: about 13.5 billion views of horror on YouTube Shorts from only 6,800 hours of clips, against 11.5 billion on long videos from 3.3 million hours [S22]. The report credits jump scares, clippable reactions and chaotic moments. It does not study short story horror separately, and I found nobody who does.
- **On Twitch, group games lead** (R.E.P.O. 64 million viewer hours, Phasmophobia 33) [S22].
- **Friends are the reason to recommend.** In about 100 good reviews of Emissary Zero roughly 37 mention playing with others, 20 the fear, 6 the story [S23, API, rough count]. "At the beginning it's scary, at the end turns into a funny game."
- **Trailer.** Valve: "you may have less than 10 seconds", possibly without sound [S24]. The Backrooms game showed play, place and enemy in its first 5 seconds: first person, running, a look over the shoulder, the monster [S3].

**For us** [idea]. We own that shot and can do it better: *hands on a handlebar, a friend's bell, a look back, lamps going out one after another towards you.* A few seconds, no cow needed, understood without sound. The capsule: four small bicycle lights on an embankment, a fifth one standing apart.

**A clip needs a before.** Four faces laughing at sunset, a cut, the same four in the dark with their lights out. The first half is worth filming only if it *produces faces*: so Arman's lens must catch what players really did (the can, the fall, the wave), and the tape at the tree must show exactly that. This is our strongest reason to tell a friend: **the game filmed *us*.**

---

## 6. The promise in one sentence

A promise must be true by minute 7 and must say what one *does*.

1. **"Four friends, five bicycles, one camcorder. Ride out laughing, come back quiet."**
2. "You came to film a legend. It is your own evening that ends up on the tape."
3. "When the street lamps go out behind you, switch off your light and stop talking."
4. "A summer night in 2006, a road through the steppe, and something that hears your bell."
5. "Co-op horror for one evening: ride together, go dark together, and do not be the last one."

My choice: **1** for the store and trailer (tone, number of players, image), **3** as the inner rule for design: every toy of the first half has to prepare it. Number 2 may be used only if the tape really shows the players' own moments, number 4 only if the bell really draws something. "Five bicycles" gives nothing away; it only makes people count.

---

## 7. What the start must contain

### First 60 seconds after RIDE

| Second | Must happen |
|---|---|
| 0-1 | click, beep, picture. No card, no logo |
| by 5 | the player's own hands or bike are in view, a friend or Arman within 3 m |
| by 10 | the first key gets a *visible* answer from a person |
| by 25 | feet free. The plan is spoken on the move |
| by 40 | on the bike, and a second verb has been used (bell, and somebody answers) |
| by 60 | one small thing went right or wrong **because of the player**, and somebody says so |
| never | dread music, "wrong way", two subtitles at once |

### First 10 minutes

| By minute | The player has |
|---|---|
| 1 | been noticed |
| 2 | done something better or worse than a friend, on the bike |
| 3 | seen one thing that does not fit and wondered aloud (the wrecked bridge, *visible* when it is spoken of; the empty lit shop) |
| 4 | made a choice whose reason they understood |
| 5 | laughed, or cursed a friend |
| 6 | been in danger, with a way to do it badly (the bridge) |
| 7:10 | met the locusts, already able to brake, go dark and stop talking |
| 9 | lost Arman, and *missed* him: he had answered them at least five times |
| 10 | seen themselves on the tape |

Rule over both tables: **from black to the end of the locusts no more than 7:30.** Every addition pays with a removed wait. The surest candidates are the 92 seconds after the bridge and the lens round.

---

## 8. Ten checks

Targets are mine, to be tuned; "now" comes from `A1`.

**With the bot, any night**

| # | Check | Now | Target |
|---|---|---|---|
| 1 | **Passenger test.** Bot P only holds W and presses E when forced. Bot Q plays with everything. Compare at the locusts: lines heard, clips on the reel, things in the bag, who did what | not measured; by `A1` nearly the same evening | at least 8 differences that somebody mentions or the tape shows |
| 2 | Seconds from RIDE to the first answered key; to free feet | about 10; 35 (four: about 50 or more) | 10; 25 |
| 3 | Longest stretch without a demand, choice or answer | 92 s | 25 s; after the bridge 30 s |
| 4 | Share of own action from black to the end of the locusts | 26 % | 45 %, less than half of it in the shop |
| 5 | Black to the end of the locusts | 7:28 solo, about 8:45 four | 7:30; 8:15 |
| 6 | **Contact sheet.** One picture every 2 s of both rides. Count the longest row in which nothing new is nearer than 5 m | about 54 s | 12 s |
| 7 | **Door to saddle.** Program start to riding: clicks and seconds; the same for a guest from "accept invitation". Also: overlapping subtitles, scolding in the first 30 s of riding | not measured; overlap at the bench yes, scolding yes | 2 clicks, no loading screen after RIDE; 0; 0 |

**With four friends, one evening, last** (the owner's order; voices recorded only if all agree, deleted afterwards)

| # | Check | Target |
|---|---|---|
| 8 | **The silence meter.** From RIDE to the locusts: longest time nobody in the group speaks, and the number of laughs or shouts | longest 20 s; at least 6 |
| 9 | **The honest exit.** At the cut to 21:40 say: "We can stop here and play something else." Then do nothing | all four want to go on, and nobody has picked up a phone before |
| 10 | **The next day.** Each friend, separately, one question: "What was it about?" | 3 of 4 name something *they* did before the locusts; 2 of 4 have told someone who was not there |

Check 1 is the most valuable: it turns `A1`'s diagnosis (passenger or player) into a number, needs no people, and can run again after every change. The bot already logs story phases; checks 3 and 4 also need a mark "own action" for each input that changed something.

**Later, free of charge:** achievements "first ride", "over the bridge" and "the swarm" in addition to `R11` E13. After release they draw *our* table from section 1.

---

## 9. Order I advise

1. **Drone off before the night, scolding off, voice on in the lobby.** The first two are small; the voice needs a new path, because today it lives in the characters.
2. **Bot checks 1 to 6 before anything is built,** so that "alive" gets a starting number.
3. **W1 small version,** together with the greeting during the wait.
4. The first half itself (ideas of the neighbour notes), each accepted by checks 1 and 3.
5. **W1 full version, W2, the remembering menu.**

**Where I disagree with older notes.** `UPGRADE_PLAN` puts menu and lobby into stage 8 under reliability: they belong to stage 6. `R05` says a story horror is not judged in the first ten minutes: true for refunds and reviews, not for those who silently stop (section 1).

**For the owner:** (a) may the greeting move into the lobby? (b) may the menu change after the tree and the farm? (c) which sentence of section 6?

---

## 10. Weak points of this note

- Review samples are small (the newest 60-100 of each kind) and were read by a model, not by me word for word. Trust the direction, not the last digit. Achievement pages do not explain *why* people stop, and The Quarry is a much longer and dearer game than ours.
- Nothing was run or heard. Sizes S, M, L are relative guesses, not hours.
- Not opened (blocked or cut off): GamesRadar on menus, PC Gamer's Big Walk interview, the GDC paper on PEAK, Kotaku on Inscryption, Google's ten-minute study.

## 11. Sources (opened 2026-12-30)

- S1 https://steamcommunity.com/stats/1577120/achievements?l=english
- S2 https://steamcommunity.com/stats/3176060/achievements?l=english
- S3 https://howtomarketagame.com/2024/05/15/success-by-making-a-game-using-youtube-trending-content/ (2024)
- S4, S6-S10, S12, S23: `https://api.steampowered.com/IUserReviewsService/GetAppReviews/v1/?input_json={"appid":N,"filter":1,"languages":["english"],"review_type":T,"purchase_type":1,"num_per_page":60}` (T: 2 negative, 1 positive; 80 for S10, 100 for S8 and S23). N: S4 1577120; S6 897030 negative; S7 897030 positive; S8 1622910; S9 383870; S10 4121170; S12 1763050; S23 3176060 positive; all others negative
- S5 https://howtomarketagame.com/2022/10/26/what-is-a-good-median-play-time-for-a-demo-benchmark/ (opened as howtomarketagame.com/?p=2590; 2022)
- S11 https://techradar.com/gaming/playstation/my-first-90-minutes-wandering-through-silent-hill-townfalls-90s-scottish-town-were-atmospheric-and-aimless (5 Sept 2026)
- S13 https://thethumbwars.com/?p=9414 (June 2026)
- S14 https://ixbt.games/en/news/2026/06/11/u-dying-light-2-vsplesk-otricatelnyx-obzorov-v-steam-igroki-nedovolny-iiunskim-obnovleniem.html
- S15 https://gameinformer.com/b/news/archive/2015/08/11/the-chinese-room-explains-how-a-simple-ui-change-can-mess-up-reviews.aspx (2015)
- S16 https://www.pcgamer.com/great-moments-in-pc-gaming-the-opening-train-ride-of-half-life (2020)
- S17 https://peak.wiki.gg/wiki/Airport (community wiki)
- S18 https://kineticgames.co.uk/news/phasmophobia-apocalypse
- S19 https://en.wikipedia.org/wiki/Lethal_Company
- S20 https://en.wikipedia.org/wiki/Inscryption
- S21 https://partner.steamgames.com/doc/api/ISteamFriends#SetRichPresence and https://partner.steamgames.com/doc/features/enhancedrichpresence
- S22 https://gamesight.io/research/horror-gaming-creator-ecosystem/ (2026)
- S24 https://partner.steamgames.com/doc/store/trailer
