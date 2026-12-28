# R05. What players really write: 5,475 Steam reviews of 20 games

> **Кратко (RU).**
> 1. Скачано 5 475 свежих отзывов по 20 играм (3 740 английских, 1 735 русских). Около 500 английских и 130 русских отрицательных я прочитал сам. У 150 отрицательных отзывов на сюжетные хорроры стоит отметка «деньги возвращены», все они прочитаны.
> 2. За что возвращают деньги (127 отзывов, где названа причина): баг не дал пройти дальше 34 %, нудные дела и скука 24 %, не страшно, только громкие скримеры 9 %, слабая история или конец 9 %, управление и меню 6 %, далёкие сохранения 6 %, мало за свою цену 6 %, непонятно, что делать 4 %.
> 3. За что советуют: атмосфера, настоящий страх, обычная жизненная ситуация, друг рядом и смех. Короткая длина сама по себе не минус: о ней пишут одинаково часто в хороших и плохих отзывах. Ругают растянутость.
> 4. Ближайший к нам кооператив, Fears to Fathom: Scratch Creek, собрал всего 75 % (остальные пять эпизодов 86–92 %). Причины: баги (56 % плохих отзывов), погони методом тыка, далёкие чекпоинты, пропадающий фонарик. Хвалят там друга, переписку по телефону и игру про корову в телефоне.
> 5. Русскоязычные хвалят то же самое: атмосферу и «хоррор на вечер с другом». Ругают баги (36 %), сюжет (23 %), скуку (20 %), цену (18 %), повтор куска заново (15 %).
> 6. Для нас главное: ни одного тупика, чекпоинты вокруг погонь, фонарик никогда не пропадает, меньше пустой езды, подсказка с местом через минуту, настоящий конец после главы 2.

Date: 2026-12-28. Game code and documents were only read; Godot was not started.

**How sure each thing is**
- **[count]** counted by a script over the downloaded reviews. Shares, not opinions.
- **[hand]** I read every review of the group and gave it one main reason myself. Another reader would move some of them.
- **[read]** I saw it in several reviews, not counted.
- **[code]**, **[bible]**, **[a01]**... read in our code, in `STORY_BIBLE.md`, or in the neighbour note with that number in this folder.
- **[guess]** my own reasoning.

---

## 1. How it was done, and what went wrong

**The address in the task is dead.** `store.steampowered.com/appreviews/<appid>` answers with an empty redirect to the front page. Valve marks it as deprecated and names
`IUserReviewsService/GetAppReviews` as the replacement. It is public, needs no key, has the same filters, and has one new field that is very useful here: **`refunded`**.
I used that one.

**Number of requests, honestly.** My first loop sent 40 requests to the dead address before I looked at the answers, plus 2 more to find the reason: 42 empty redirects.
The working download took 58 requests, one at a time, 3 seconds apart. So 100 calls in all, more than the "about 60" of the task. Data size: 4.8 MB in
`D:/CowHorror-scratch/reviews/raw`. The raw files hold public Steam ids of the authors; I used none of them.

**What was taken.** For each game the 100 newest negative and 100 newest positive English reviews (fewer where fewer exist), and the 100 newest Russian ones for 18 games.
All kinds of purchase. Newest review: 27 December 2026.

**The counter.** A list of about 40 themes as word patterns, English and Russian. One review can count for several themes. I looked at up to 9 random hits for 11 themes: mostly 6 to 8 were right.
**"Monster unfair" was right only about 2 times in 9 for the story games, so I do not use that number for them.**

**Four traps in these numbers**
1. Bad reviews are 2 to 3 times longer than good ones, so they mention more of everything. For the main table I compare only reviews of 80 to 500 characters (mean length 237 against 215).
2. Every game weighs the same, whatever it sold. Error is about ±4 to 5 points for a group, about ±11 for one game.
3. Shares for single games and for Scratch Creek count only reviews with at least 25 characters (85 bad and 74 good ones for Scratch Creek); numbers written "15 of 100" count all.
4. "Mentions" is not "complains". Atmosphere in a bad review is usually praise with a "but".

I also read about 200 English and 55 Russian positive reviews. Most reviews were cut at 330 to 650 characters while reading.

---

## 2. The games

Price = normal US price without the winter sale. "Refunded" = share of the sampled negative reviews with the refund flag.

| Game | Price | English, positive | Russian, positive | Minutes played at review, bad / good (median) | Refunded | What bad reviews name most |
|---|---|---|---|---|---|---|
| FtF Home Alone | free | 88.1% of 5,907 | 92.0% | 28 / 38 | - | bugs, length, restart |
| FtF Norwood Hitchhike | 4.99 | 85.8% of 1,852 | 89.5% | 71 / 85 | 23% | bugs, price, **saves (21%)**, driving |
| FtF Carson House | 4.99 | 91.8% of 1,578 | 94.2% | 92 / 125 | 16% | bugs, boredom, restart |
| FtF Ironbark Lookout | 9.99 | 91.8% of 3,252 | 94.4% | 137 / 181 | 16% | bugs, price, story, toilet and eating chores |
| FtF Woodbury Getaway | 9.99 | 86.2% of 1,875 | 87.5% | 122 / 191 | 11% | **bugs (40%)**, restart (28%) |
| **FtF Scratch Creek (co-op)** | 7.99 | **74.8% of 4,739** | **74.9%** | 162 / 191 | 18% | **bugs (56%)**, story, restart (25%), driving |
| Closing Shift | 5.99 | 90.0% of 2,078 | 87.7% | 124 / 191 | 24% | **chores (28%)**, bugs, jumpscares |
| Parasocial | 7.99 | 94.4% of 892 | 92.4% | 102 / 146 | 20% | story, bugs, controls |
| Night Security | 7.99 | 89.3% of 449 | not taken | 80 / 99 | 29% | **price (34%)**, story, boredom |
| The Kidnap | 9.99 | 85.3% of 231 | not taken | 106 / 132 | 21% | **story (58%)**, price, ending |
| Employee of The Month | 9.99 | 93.6% of 141 | 97% of 35 | 40 / 328 | 2 of 9 | only 9 bad reviews exist |
| Mouthwashing | 12.99 | 95.4% of 28,561 | 91.6% | 154 / 197 | 9% | story, characters, short for the price |
| Devour | 9.99 | 90.0% of 27,377 | 87.3% | 210 / 519 | 14% | the same task on every map |
| Pacify | 4.99 | 86.5% of 14,723 | 81.4% | 82 / 291 | 27% | bugs, fetch quests, no guidance |
| Labyrinthine | 9.99 | 84.9% of 9,691 | 81.1% | 204 / 785 | 21% | dull after chapter 2, monsters camp |
| Escape the Backrooms | 9.99 | 87.7% of 59,008 | 89.2% | 1,320 / 897 | 1% | suspected AI content, last update, bugs |
| R.E.P.O. | 9.99 | 96.7% of 183,083 | 94.4% | 861 / 946 | 6% | monsters without a counter, alone |
| Lethal Company | 9.99 | 97.3% of 346,572 | 95.2% | 1,030 / 1,395 | 6% | no updates, cheaters, bugs |
| Phasmophobia | 19.99 | 94.3% of 444,428 | 93.3% | 2,885 / 1,849 | 1% | last update, stutter |
| Content Warning | 7.99 | 93.9% of 75,796 | 93.4% | 213 / 424 | 10% | little content, lost camera bug |

Shares count all kinds of purchase, so they differ a little from the store page.

**Read this first: Scratch Creek is the nearest thing to our game.** Released 10 June 2026, two players, online co-op only, story, phones, proximity voice, a drive, a strange
house, a chase at the end [read on the store page]. The same developer's solo episodes hold 86 to 92 percent. The co-op one holds 75, in English and in Russian alike.
Co-op itself is not the reason: 43% of its good reviews praise playing with a friend. What broke it is in section 5.

---

## 3. Why people gave the money back

### 3.1 The 150 refunded negative reviews of story horrors [hand]

23 give no reason or are jokes. Of the other 127, the main reason:

| Main reason | Reviews | Share |
|---|---|---|
| A bug, soft lock or crash stopped them | 43 | **34%** |
| Chores, boredom, only walking | 31 | **24%** |
| Not scary, only loud jumpscares | 11 | 9% |
| Story, ending or logic | 11 | 9% |
| Controls, no menu, no settings | 8 | 6% |
| Far checkpoints, repeating after death | 7 | 6% |
| Too little for the price | 7 | 6% |
| Did not know what to do | 5 | 4% |
| Online only, bad connection | 2 | 2% |
| Look, stiff animation, eyes hurt | 2 | 2% |

- For Scratch Creek 11 of 18 refunds are bugs. For Closing Shift 9 of 24 are bugs and 6 are coffee making.
- For Norwood 6 of 23 are the saves: one death costs 20 to 30 minutes of carrying luggage again.
- **Graphics almost never cause a refund.** Neither does the PS1 look. One reviewer of Employee of The Month refunded because the huge pixels hurt the eyes.

### 3.2 When it happens [count]

167 sampled reviews of story horrors carry the refund flag (17 of them are positive). Minutes at the moment of the review:

| up to 30 | 31 to 60 | 61 to 120 | over 120 | median |
|---|---|---|---|---|
| 22 | 34 | **79** | 32 | **78 min** |

For the co-op games the median is 41 minutes. Steam gives the money back within 14 days if the game was played less than two hours.
So a story horror is not judged in the first ten minutes. It is judged **between the first and the second hour**, when the first bug, the first long repeat or the third dull task comes.
For us that is the farm.

### 3.3 "They made it long so that I cannot refund"

About a dozen reviews in both languages, on Ironbark, Woodbury, Scratch Creek and Mouthwashing, accuse the game of padding itself past two hours. Fishing in Woodbury is the example
people name. **Lesson: never stretch our game to a number of minutes.**

---

## 4. What is said in bad and good reviews

### 4.1 Same length of text, English [count]

Story horrors: 434 bad, 442 good. Co-op games: 312 bad, 187 good.

| Theme | Story bad | Story good | Difference | Co-op bad | Co-op good |
|---|---|---|---|---|---|
| Bugs of any kind | 31% | 6% | **+25** | 16% | 5% |
| of these: progress blocked, had to restart | 15% | 2% | **+13** | 3% | 0% |
| Price, "not worth" | 19% | 7% | +12 | 13% | 5% |
| Boring, slow | 15% | 4% | +12 | 14% | 5% |
| Chores, repetition, padding | 15% | 3% | +12 | 10% | 5% |
| Controls and interaction | 9% | 3% | +6 | 4% | 2% |
| Driving | 7% | 2% | +5 | 1% | 1% |
| Checkpoints and saves | 6% | 1% | +5 | 0% | 0% |
| Not scary | 8% | 4% | +4 | 5% | 2% |
| Settings, menu, pause | 5% | 1% | +4 | 3% | 1% |
| Unclear goal | 6% | 3% | +3 | 5% | 1% |
| Network, lobby | 1% | 0% | +1 | 7% | 3% |
| Performance | 2% | 0% | +2 | 4% | 2% |
| Animation, models | 2% | 0% | +2 | 2% | 0% |
| Jumpscares (any opinion) | 9% | 9% | 0 | 3% | 5% |
| Story, writing (any opinion) | 24% | 24% | 0 | 3% | 3% |
| Ending (any opinion) | 7% | 7% | 0 | 2% | 1% |
| Sound, music | 5% | 5% | 0 | 2% | 2% |
| **Short, length** | **14%** | **16%** | **-2** | 4% | 2% |
| Look, style | 5% | 8% | -3 | 2% | 5% |
| Funny | 2% | 6% | -4 | 3% | **10%** |
| Scary (praise) | 12% | 22% | **-9** | 9% | **19%** |
| Atmosphere, tension | 13% | 29% | **-16** | 2% | 5% |
| Friends, co-op | 5% | 7% | -2 | 25% | **47%** |
| Realistic, everyday, "could happen" | 2% | 7% | -5 | 1% | 1% |

What this says:
1. **Technical trouble decides a bad review, feeling decides a good one.** Bugs have the largest gap, atmosphere the largest gap the other way.
2. **Being short is not a fault.** People write about the length equally often when they are happy. Being *slow* is a fault.
3. **Jumpscares are neutral as a word.** Good reviews praise that there were few and that they came unexpectedly. Bad reviews hate the volume and that there was nothing else.
4. **Walking speed and performance are small themes in story horrors** (3% and 2% of bad reviews). When walking is named, it is about long empty walks and a sprint that fails in the chase.
5. **Bad gait is rarely the reason for a bad review** (2%). Reviewers who name it say characters float, slide as if on rails, or walk through doors. It costs respect, not refunds. Our owner's wish for a good gait is right for pride and for clips, but it does not come before dead ends.

### 4.2 Things in the hands [read]

I searched all 3,740 English reviews for the flashlight: 19 hits, 15 of them bad. **Ten, all from Fears to Fathom, say the flashlight vanished, was lost after a death or a cut, or stopped answering to F.**
Two of the ten still recommend the game. Similar trouble named in single reviews:
- a bottle stuck in the hand for 20 minutes (Scratch Creek); a cup replaced by an ice scoop (Closing Shift);
- an item can only be thrown, never put down (Ironbark, two reviews);
- "hands are full" while holding a small thing, but not with a flashlight (Woodbury); one item at a time (Devour, two reviews, one good and one bad);
- no way to see what is already in the cup (Closing Shift, Russian review).

The owner's complaint about F is exactly this kind of thing. Players of the nearest rival put it into their reviews.

### 4.3 Microphone [read]

36 English reviews name the mic or proximity voice, 17 good and 19 bad.
- Loved: holding your breath and really keeping quiet in the closet (Norwood); two friends trying not to laugh while hiding (Scratch Creek, English and Russian reviews).
- Hated: being caught while silent; the game hearing its own loudspeakers; no warning that the mic is used; an achievement that needs a mic.

---

## 5. Scratch Creek: what broke the co-op episode

100 newest bad and 100 newest good English reviews, 100 newest Russian.

| What | Evidence | Do we have the same danger? |
|---|---|---|
| Soft locks: guest book, bathroom queue, suitcase through the floor, NPC in the doorway | 56% of bad reviews name bugs, 25% a restart | We have limits on most waits [code]. Nobody has tested wrong order on purpose |
| The car: slides, hangs on trees and invisible walls | 17 of 100 bad reviews | Bikes and the pickup |
| Last chase at 3 a.m.: hide in the right place or die, again and again | 15 of 100 bad against 3 of 100 good | Corn field, farmer, tunnels |
| Few checkpoints, about 20 to 60 minutes lost | [read] about ten reviews | One gap: from the cow on the road to the farm |
| Flashlight gone after death or in a wall | 3 bad, 2 good | Our things stay where the farmer caught you [bible] |
| One friend has nothing to do while the other acts | [read] | Toilet, till, tape, caged and dead players |
| Loud caught sound, "headphones exploded" | [read] four reviews | Not checked by ear |
| The story stops, nothing is explained, part two costs money | [read] | After the farm our game falls into raw drafts |
| Only online, no solo, long wait for a partner | [read] six reviews | No: solo is the same game. **We should say it loudly** |

What people **love** in it: the friend (43% of good reviews); the phone game about clicking a cow (8 of 100 good reviews and even 4 of the bad ones); texting each other when apart
(6 good, 1 bad); two roles with different scenes, so people play it twice; laughing while hiding. Its roughness is forgiven when it is funny and does not stop the game.

---

## 6. Employee of The Month, Mouthwashing, Chilla's Art: why they are liked

- **Employee of The Month** (93.6%, only 141 English reviews): the only story game here where **humour is the first theme** of good reviews (31%). People name funny descriptions on almost every item, that nearly everything can be touched, several endings, and a "soul" in it. Bad ones: the same grab animation again and again, no five quiet minutes before the first scare, too dark dream rooms.
- **Mouthwashing** (95.4%): story and characters carry it (37% and 14% of good reviews). The bad ones say: long corridors, not a game, too much hype, 13 dollars for 2.5 hours.
- **Closing Shift**: the same coffee loop is the main praise and the main complaint. It works for people who feel watched while they work. It fails where the work goes on and nothing changes.
- **Parasocial** (94.4%): tight story, believable threat, short.
- **Night Security, The Kidnap**: weakest story and highest price for the length. "Price" and "story" lead their bad reviews.

---

## 7. Russian-speaking players

1,735 reviews, 324 of them bad (125 story, 199 co-op). Of the story ones, those with 20 characters or more: 100 bad, 587 good. [count]

| Theme | Story bad | Story good | Co-op bad | Co-op good |
|---|---|---|---|---|
| Bugs, crashes, got stuck | **36%** | 6% | 11% | 4% |
| Story | 23% | 19% | 1% | 2% |
| Boring, dull routine | 20% | 6% | **22%** | 4% |
| Price | 18% | 6% | 17% | 3% |
| Characters, dialogue | 17% | 7% | 3% | 1% |
| Do it all again, no saves | **15%** | 4% | 1% | 1% |
| Look | 14% | 10% | 10% | 3% |
| Jumpscares | 13% | 9% | 4% | 2% |
| Atmosphere, cosy, tension | 14% | **29%** | 5% | 6% |
| Scary (praise) | 15% | 18% | 11% | 16% |
| With friends | 10% | 9% | 15% | **29%** |
| Funny, a laugh | 2% | 9% | 6% | **15%** |
| Network, lobby, VPN | 3% | 1% | 12% | 1% |
| Russian language | 2% | 3% | 0% | 0% |

These are not length-matched, so read the order, not the gaps.

What I take from reading them:
1. The picture is almost the same as in English. Atmosphere first, then a friend and a laugh. The usual praise is "a horror for one evening".
2. They are a bit harder on **boredom** and use one word for it, "stuffy" (душно): long, forced, no freedom.
3. They notice the refund trick too (Woodbury fishing, Mouthwashing length).
4. A missing or poor Russian translation is named rarely, 2 to 3%. Good Russian is praised once or twice. It is expected, not a reason to buy.
5. Scratch Creek has 3,296 Russian reviews against 4,739 English ones. For Ironbark it is 1,309 against 3,252. **The co-op episode has a much larger Russian share than the solo ones.** For a cheap co-op story horror Russian is the second market, not a side one.
6. I found no review that asks for a steppe, a post-Soviet town or the 2000s. That setting is unproven, neither wanted nor refused. [count, searched by words]

---

## 8. The two lists

### Ten things that make people recommend a short story horror

| # | What | Evidence |
|---|---|---|
| 1 | The feeling that something is wrong, long before anything happens | 29% of good story reviews; largest positive gap |
| 2 | Real fear from few, unexpected scares | 22% against 12% |
| 3 | An ordinary situation that could happen to me | 7% against 2% |
| 4 | A simple story I can retell in two sentences | 24% of good ones; it leads for Mouthwashing, Kidnap, Parasocial |
| 5 | My friend was there and we screamed and laughed | 47% of good co-op reviews, 43% for Scratch Creek |
| 6 | One evening, complete, not stretched | length is named in 16% of good ones, mostly kindly |
| 7 | A toy or a side job with charm: cow clicker, texting, cameras, taking notes as a barista | 8 and 6 of 100 for Scratch Creek; others [read] |
| 8 | A picture with a style of its own (VHS, PS1) | 8% against 5% |
| 9 | Humour: item texts, silly friends, odd people | 6% against 2%; 31% for Employee of The Month |
| 10 | A reason for a second evening: another role, another ending | 5% against 3% |

### Ten things that make people refund or warn others

| # | What | Evidence |
|---|---|---|
| 1 | The game cannot be continued: soft lock, crash, lost item | 34% of refunds |
| 2 | Chores and walking with no tension | 24% of refunds |
| 3 | Nothing scary, only loud noises | 9% of refunds |
| 4 | A story without sense, an ending that just stops | 9% of refunds |
| 5 | No exit button, no pause, keys cannot be changed, settings forgotten | 6% of refunds |
| 6 | Dying sends you far back; the chase is learned by dying | 6% of refunds; 15% of bad Scratch Creek reviews |
| 7 | Too little for the price | 6% of refunds, 19% of bad reviews |
| 8 | "What do I do now?" | 4% of refunds, 6 to 8% of bad reviews |
| 9 | Online trouble, no partner, no solo | 2% of refunds; 7% of bad co-op reviews |
| 10 | Too dark, too loud, eyes hurt, stiff bodies | 2% of refunds, small but steady |

---

## 9. Lessons for our game

Cost: **S** one or two files, **M** several files plus tests or captures, **L** a new system. The order is my suggested order.

### L01. No dead ends: a test that plays the story wrong on purpose
- **Now.** Good base: story things that fall out of the world come home (`world_item.gd:32, 189`), most waits have a limit (`riverside_story.gd:35, 52, 160`), the pause menu has "I'm stuck", and there is a bot in `tests/bot`. I did not find a test that does the steps in the wrong order. I did not read every test (the folder has 504 entries).
- **Do.** One table with every story step of both chapters: what ends it, and what ends it if that never comes. Then a bot run for each: throw the needed thing far away, die in the middle, disconnect in the middle, run ahead of Arman, stand in the doorway, press everything twice. "I'm stuck" pressed twice starts the current step again.
- **Player.** Never has to press Alt+F4. **Cost M. Risk:** the second press could be used to skip a puzzle; let it restart, not finish.

### L02. The light is never lost
- **Now.** Two flashlight models swap places on every F [a01]. When the farmer catches you, your things stay where he caught you, and before the basement everybody loses everything [bible]. That is the most typical complaint about Scratch Creek and Carson House.
- **Do.** One flashlight, F clicks its button, it stays in the hand [a01]. After a cage, a dream or a respawn the first message is that the phone still shines on F. A dropped flashlight stays switched on and shines for its team, so it is found by its own light.
- **Cost M. Risk:** a shining torch on the ground eats battery; stop the drain while it lies.

### L03. Checkpoints before and inside every chase
- **Now.** `cp1_5` cow on the road, then nothing until `cp2_0` at the farm: the road, the herd and 500 m of corn [bible].
- **Do.** One at the turn into the corn, one at about 250 m. Rule for the whole game: after a team death you are playing again in 30 seconds, and nobody repeats a talk.
- **Cost S. Risk:** a checkpoint while she is close can kill again at once; start 10 seconds before the next wave.

### L04. A chase is read, not learned by dying
- **Do.** (a) The first strike of each kind misses closely. (b) The way out is always the brightest or the only moving thing: the farm lights over the corn, a lamp at the grate. (c) After a death one line says why. (d) Before the farmer's third catch of the same player he is told that the next one kills; now it is shown nowhere [a08].
- **Cost M. Risk:** too kind for good players; make only the first of each kind kind.

### L05. Cut empty minutes, never add any
- **Now.** From the end of the bridge to the mended tyres about 153 seconds pass where the player only listens and holds W [a07]. This is what people call a walking simulator.
- **Do.** Shorten the steppe ride, put one sight or sound every 20 to 30 seconds. Set no target length. If both chapters take 60 minutes, sell 60 good minutes.
- **Cost M. Risk:** cutting the quiet that makes the scare work. Keep the silent stretch before the thorns, cut the one before it.

### L06. A chore once, with something wrong in it
- **Do.** Each of the five truck parts gets one small wrong thing while the hands are busy: the light in the yard goes out while the belt is on, someone breathes behind the wheel. No part has to be done twice after a death (true today, one checkpoint per part). The second dream of the same player is much shorter than the first: one capture now costs a lone player 2 to 3.5 minutes [a08].
- **Cost M. Risk:** too many events take the quiet away; one per part is enough. Shorter dreams need the owner's word.

### L07. Say where, after a minute
- **Now.** The card after 120 seconds only says which key shows the goal (`goal_hint.gd`). A hint with a place comes after 600 seconds on the farm [a08].
- **Do.** 60 s: a hero says a kind of place. 150 s: a building. 240 s: the exact spot. Off with the hints setting. In a team the one who stands farthest away says it, so they talk.
- **Cost S. Risk:** talking over tension; stay silent while a monster hunts.

### L08. Scares are sharp, not painful
- **Now.** There is a hard limiter on the master bus (`audio_mix.gd:77`). Nobody has listened to scares against the quiet bed.
- **Do.** Measure the farmer's shout, the cow's face, the finale and the caught sound against the ambience of that place and give all of them one ceiling. More fear from the half second of silence before than from volume. Add a setting "Sudden loud sounds: normal / softer".
- **Cost S plus the owner's ear. Risk:** too soft scares; the owner decides on headphones.

### L09. The boring basics
- **Do.** Esc opens and closes the pause; solo really pauses; exit to desktop from the pause; "new game" asks before it overwrites; test tools disappear for players; the letter in prompts follows the changed key. If the gamepad is only half finished, do not tick it on the store page. [a03, a10]
- **Why.** Controls, menus or missing settings are the main reason in 8 of the 127 refunds.
- **Cost M. Risk:** none for the game, only time.

### L10. Nobody waits for a friend
- **Now.** One pays, one looks into the toilet, one lifts the camera, and the others stand. A sleeper waits for rescue, a dead player watches.
- **Do.** Every single-person step gets a second job next to it: one looks through the crack while another holds the outer door that wants to shut; one holds the light for the tyre and it goes faster. The dead friend gets one small thing: a tap that makes a lamp near his killer flicker, once in 20 seconds.
- **Cost M. Risk:** the ghost lamp changes the rule that the dead only watch. **Owner's yes needed for that part.**

### L11. A toy in the phone
- **Why.** The cow clicker is the most loved small thing of the nearest rival, even in its bad reviews.
- **Now.** Our phone has Snake.
- **Do.** Shared record of the team by name, visible on every phone. Later in the night the snake is a cow that eats the other cows and grows, as in the farmer's diary. At the farm the record table shows a fifth name: Arman, with a score higher than before.
- **Cost S to M. Risk:** looks copied if it becomes a cow clicker; keep the snake rules. **Owner's yes needed** (story hint).

### L12. Silent texting at short range after the network is gone
- **Why.** Texting while apart is loved in Scratch Creek. Ours dies with the bridge, just before it would be useful.
- **Do.** Phones of that time could pass a short message over Bluetooth to a phone nearby without a network. Give ours the same: ten ready phrases, about 10 metres in the game. In hiding you write "he is behind you" instead of speaking, and the farmer hears nothing.
- **Cost M. Risk:** weakens "no network"; the short range keeps the loneliness. **Owner's yes needed.**

### L13. Planned laughs before the fear
- **Do.** Every thing one can look at closely gets one dry line, different for each hero: shop goods, the till, the cow notice, the freezer. Two or three physical jokes in the quiet half: the horn, the bell answered, a friend filmed with a stupid face that comes back on the tape.
- **Cost S for code, texts by the owner. Risk:** jokes after the tree break the fear; stop them there.

### L14. What looks usable answers
- **Now.** 60 doors and drawers open on the farm, things lie in 6, and the game does not say the rest are empty. The freezer, vending machines and most goods at the station are dead [a03].
- **Do.** Light switches, taps, the radio, the freezer lid, the till: each does one small thing with a sound. Empty furniture gets a sight inside (rags, a nest, a cow tag), not nothing.
- **Cost M. Risk:** noise for the farmer; use it: a tap or a radio becomes the way to lure him, which we lack since the flare is gone.

### L15. A real end after chapter 2
- **Now.** After the farm the game goes on into raw drafts of chapters 3 and 4 [bible, a12]. Players will meet the worst part last.
- **Do.** End the sold build at the farm gate: the cow stands up on two legs in the headlights, black, Arman's tape gives one last picture, title, team results, "to be continued" as a free update.
- **Cost M. Risk:** "cut off" reviews if it feels like half a story; answer one question fully (who whistled) and leave one open. **Owner's yes needed.**

### L16. Tell the truth on the store page
- **Do.** First lines: 1 to 4 players, **solo is the full game**, one evening, English and Russian, microphone not needed. Price about 2.99 fits what unhappy players themselves name as fair, 2 to 5 dollars. Think about chapter 1 up to the bridge as a free demo: Home Alone did this for its series.
- **Cost S (a demo M). Risk:** a demo shows bugs early. **Owner's yes needed.**

### L17. The microphone is a rule that is taught
- **Now.** The farmer reacts only to a full shout [a11], and nothing explains it.
- **Do.** First meeting: somebody speaks, the whistling stops, the head turns, he goes on. While hiding a small mark on the screen shows how loud you are. A voice alone never kills: it makes him come and look. Test with loudspeakers instead of headphones.
- **Cost M. Risk:** false alarms from loudspeakers; keep "Off" and "Reduced".

### L18. Ask for the language once
- **Why.** Of the English and Russian reviews taken together, 10 to 39 percent are Russian, depending on the game; for Scratch Creek it is 41 percent. Other languages were not counted.
- **Do.** At the very first start one screen: English / Русский, English marked. Default stays English as decided.
- **Cost S. Risk:** none seen. **Owner's yes needed.**

### L19. No machine-made pictures where a player looks closely
- **Why.** 29 of 100 newest bad reviews of Escape the Backrooms accuse its update of AI pictures and levels. People zoom in on sticky notes and icons.
- **Do.** Newspapers, posters, labels, notes and icons are drawn or set by hand. Our generated sound effects are declared in the Steam form (see `04_steam_business.md`).
- **Cost S. Risk:** a word like "slop" sticks even without reason.

### What I would do first
L01, L03, L02, L07, L09, L08: they remove the reasons for refunds. Then L05, L10, L14: they make it alive. Then L15 and L16 before anybody pays.

---

## 10. Corrections to older documents

| Document | Correction |
|---|---|
| `GENRE_ANALYSIS.md` 4.10 | It says no systematic sample of reviews was made. This note is that sample |
| The same, "clear PvE games score well" | True for the big ones. For **story** co-op the only example, Scratch Creek, fell to 75% because of bugs and chases |
| `FUN_PASS.md`, "denser, not longer" | Confirmed by numbers: length is neutral, padding is not |
| Task text, review address | The old address is switched off. Use `IUserReviewsService/GetAppReviews` |

---

## 11. Gaps

1. Only the newest reviews, up to 27 December 2026, during the winter sale. For the big co-op games they talk mostly about the last update. The launch weeks were not sampled.
2. The refund flag shows only people who refunded **and** wrote a review. Most who refund write nothing.
3. The hand coding was done once, by me, with no second reader. Long reviews were read cut at 330 to 650 characters.
4. Word counting misses irony and misspelled words. Employee of The Month has only 9 bad English reviews.
5. No Russian sample for Night Security and The Kidnap. Not sampled: Night Delivery, The Convenience Store, Shinkansen and other Chilla's Art games.
6. Whether anybody wants a steppe and a 2006 setting cannot be answered from reviews of other games.
7. Our own numbers (153 seconds, 2 to 3.5 minutes) are computed by the neighbour notes, not measured in play.

---

## 12. Sources

- Reviews: `https://api.steampowered.com/IUserReviewsService/GetAppReviews/v1/` with `input_json={"appid":N,"filter":1,"languages":["english"],"review_type":2,"purchase_type":1,"num_per_page":100}` (type 1 = positive, 2 = negative, 0 = all). Application ids: 1671340, 1763050, 2120900, 2506160, 2961530, 4121170, 1843090, 2314720, 2367230, 2593900, 1957230, 2475490, 1274570, 967050, 1302240, 1943950, 3241660, 1966720, 739630, 2881650. Read 2026-12-28.
- The service and the end of the old address: https://partner.steamgames.com/doc/webapi/IUserReviewsService and https://partner.steamgames.com/doc/store/getreviews
- Ids and prices: https://store.steampowered.com/api/storesearch/?term=Fears%20to%20Fathom&cc=us&l=en (and the same for the other names)
- Scratch Creek, date and modes: https://store.steampowered.com/api/appdetails?appids=4121170&cc=us&l=en
- Employee of The Month: https://store.steampowered.com/api/appdetails?appids=1957230&cc=us&l=en
- Refund rule: https://store.steampowered.com/steam_refunds/?l=english
- Bluetooth messages between phones: https://en.wikipedia.org/wiki/Bluejacking (I read the summary; it gives no range, the 10 metres are my design number)
- Scripts and data: `D:/CowHorror-scratch/reviews/tools` (`themes.py` the word lists, `hand.py` the hand coding, `match.py` the main table), `D:/CowHorror-scratch/reviews/raw`
