# A1. The first half as it is now, and why it is dull

> **Кратко (RU).**
> 1. От чёрного экрана до конца саранчи в соло около 7:30. Примерно 37 % времени игрок стоит и слушает, 37 % держит W по заданной дороге, 26 % делает что-то сам, и почти всё это магазин.
> 2. Все большие улучшения («живая» работа) попали либо внутрь заправки, либо после 7-й минуты. Из шести идей для набережной не сделана ни одна. Дорога по парку сейчас та же, что 25 декабря, только небо красивее.
> 3. После кассы и до конца саранчи, 3,5 минуты, нет ни одного решения. Худшая яма, около 95 секунд, идёт сразу после падения моста.
> 4. Велосипед не игра: обогнать Армана нельзя, отстать нельзя, упасть почти не на чем. Скорость и линия ни на что не влияют.
> 5. Единственный выбор (на что потратить 500) слепой: шкала страха, от которой помогает еда, появляется только у дерева. А «кража» срабатывает всегда, украсть или честно заплатить заранее нельзя.
> 6. Диагноз: это экскурсия за жёлтой спиной Армана. Не хватает не событий «на фоне», а того, чтобы игрок что-то умел, чем-то рисковал и чтобы друзья это запоминали.

Date 2026-12-30, code at `dfe6c7c8`. Nothing was run by me. How sure the numbers are:
- **M** = measured: the QA bot's `timeline.csv` and `STORY` logs of 29 December (`D:/CowHorror-scratch/qa_solo/station2_wf_*`, `qa_solo/steppe_only_wf_*`, `verify/bwalk`, `verify/bahead`). Solo; the bot does not dawdle.
- **C** = computed from code (line length / letters per second, distances). **G** = guess (how long a human shops, loading).
- Sound was judged from code only. Nobody has listened for this note.

## 1. Timeline (solo; four players where it differs)

Paths: `game/story/road/riverside_story.gd` = RS, `game/story/steppe/steppe_story.gd` = SS.

| Start | s | Beat | Can press | What answers | Decides | Wonders |
|---|---|---|---|---|---|---|
| 0:00 | 9 M | Title card 4.5 s, black, camera beep, "You recording?" | nothing | | | Who films? (good) |
| 0:09 | 9, or 15 without a wave. **Four: about 30 C** | Arman's lens goes to each hero | look, wave (H) | he asks once if nobody waves; the wave is remembered at the tree | wave or not | Who am I? |
| 0:24 | 11 C | The plan, one line of 300 letters | look; **feet locked** until it ends (`bridge_intro.gd`) | nothing | | What happened in the village? (the hook) |
| 0:35 | 4 M | Get on the bike | E | he rides off | | |
| **0:39** | **54 M** | **River ride**, 323 m | W, steer, brake, bell (R), lamp | bell: a sound, nobody reacts. Stop: "don't fall behind" every 11 s. Turn back: "Wrong way" | nothing | What are those two on the bench up to? |
| 1:33 | 2 M | Beep, cut in mid-word, 21:40 | | | | |
| **1:35** | **36 M** | **Night ride**; "is that the bridge?", tape, money | W | nothing | nothing | How do we get across? |
| 2:11 | 75 G (bot 17-27 M) | **Shop**, nobody at the till | take goods, notice on the door, note, counter bell, freezer, machines, tap, pumps | **everything answers**: the best minute for hands | how to spend 500 | Where is he? What is cow 0417? |
| 3:26 | 18 M | Cashier catches them, talk, walks to the till | look | | nothing: caught whatever they do | What is wrong with him? |
| 3:44 | 10 G | Pay | E, menu | he rings up each thing | put something back | |
| **3:54** | **26 M** | Arman's question, walks to the toilet, 4.6 s inside, scream | cashier's three lines, peep through the crack | cashier talks when the story's talk is over; limbs seen by a peeper | peep or not (nobody says one can) | What is in there? |
| 4:20 | 5 M | Look in | walk, look | empty room | | Did he imagine it? |
| **4:25** | **42 M** | Four lines standing 10 s, he walks out, ride back, he drags the fence 8 s | W; feed the dog if food was bought | dog eats, then follows | feed the dog | |
| 5:07 | 21 M | **Bridge**: push the bike, creak, fall, run | W, sprint | deck, sound, dust | almost nothing | Will I fall? |
| 5:28 | 28 M | Eyes are turned to the falling span 7.6 s, silence, 4 lines, he films the gap 4.5 s | look | | | How do we get home? |
| 5:56 | 13 M | Push the bikes down | W | | | |
| 6:09 | 13 M | Talk standing at the old sign | look; bikes blocked till the last word | | "left" is the only way | |
| 6:22 | 16 M | Old road, 75 m | W | | | |
| 6:38 | 8 C/G | Fade, "Evening", load, seated | nothing | | | |
| **6:46** | **24 M** | Steppe road; moo at 2 s, talk, crickets swell | W | singers fall silent near you (`night_insects.gd`) | | Is that the cow? |
| 7:10 | 16 C, about the same M | **LOCUSTS**: fence groans, burst, bikes braked by the game, 9 s of swarm, last board falls | look, cower | world, camera, insects on the handlebar | | What were they running from? (excellent) |
| 7:26 | | Ride on: silence, bus stop, "kill your lights" | | | first real group act | |

**Sum of 448 s:** standing/listening/black **about 168 s (37 %)**, W along a given way **about 165 s (37 %)**, own action **about 115 s (26 %)**, of which 85 s is shop and till.
Outside the shop that is about **30 s in seven and a half minutes**. Four players: roughly 8:45 (C/G), about 20 s more lens at the start and longer shopping.

### What changed since a07 (28 December)
- The time from black to the steppe is the same (a07: 6:59, now 6:46). **The dead minutes before the bridge were not shortened.**
- The bridge got more spectacular and more passive: 28 s standing after it instead of 17.
- The steppe ride grew from 74 s to **117 s M**, and it got good: swarm, dark, dying lamps. All of it lies after 7:10.

## 2. Stretches over 20 s without a decision, a skill or a surprise

| # | From-to | Length | Only relief |
|---|---|---|---|
| H1 | **bridge down 5:37 → fence groans 7:08** | **about 92 s** | a far moo at 6:48. Six passive beats in a row right after the peak |
| H2 | river ride 0:39 → 1:33 | 54 s | two lovers at the edge of the view, talking under another subtitle |
| H3 | "nothing in here" 4:25 → first creak, about 5:12 | 47 s | the dog, only for those who bought food |
| H4 | night ride 1:35 → 2:11 | 36 s | one line about the bridge |
| H5 | lens and plan 0:09 → 0:35 (four: about 50 s) | 26 s | the wave |
| H6 | paid 3:54 → scream 4:19 | 25 s | cashier's lines, crack of the door |

Together about **280 of 448 seconds**. Worst case on top: a team that walked out to the bikes after paying and does not come back at the scream still waits up to **70 s** (`RS CALL_EVERY`, `LOOK_LIMIT`; a07 reported it).

## 3. What of a07 and r12 is built

**a07, beat sheet up to the locusts**

| Idea | State |
|---|---|
| Wave into the lens, a key at 0:11 | **Built**, with a payoff at the tree ("He asked us to wave") |
| Notice of cow 0417 readable, read aloud; cashier answers about it | **Built**, good |
| Shop: bell on the counter | **Built**; rings for nobody |
| Real silence, lamps dying, bus stop used | **Built**, all after the locusts |
| Plan said while he walks to the bike, feet free | No |
| No scolding in the first 30 s | No, still every 11 s |
| Team silent while the couple talks | No: only within 16 m of the bench. The picture shows both subtitles stacked |
| Arman answers the bell; people on the promenade; race at the end | No, no, no |
| No horror drone at sunset | No: `music_director.gd` starts it with the game, nothing on this map mutes it |
| Dog line as a job for the wait | No: still said after the toilet |
| Longer toilet beat, a noise before the scream, short fallback | No (door ajar and limbs exist) |
| "Nothing in here" said while walking | No |
| Fence pulled together | No |
| "Two-meter drop" triggered by the first player | No: still by Arman's position |
| Filming overlaps the talk, sign talk on the way, bikes free at once | No |
| Hard second cut "23:20" instead of "Evening" | No (the phone's clock already says 23:26 there) |

**r12, candidates 1-25**
- **City path (1-5, 8): 0 of 6 found.** Cars have no sound at all (`city_traffic.gd` has no audio), no answer to the bell, no walkers, no windows lighting up, couple do not turn their heads, no birds.
- Under the bridge (6, 7): wave yes; ball and can to kick no.
- **Station (9-18):** built: dog gets up and eats in bites, shop bell, cashier rings goods up, freezer, machines, tap. Half: the dog can be petted only when fed and awake; the cashier does not follow a thief with his eyes. Not found: moths, door that opens for nobody.
- Road (19-25): lamps, bus stop, real silence built. No line tied to the farm sign, no bell answered from the fog, no bird bursting up.
- People (38-40): of the gestures only the wave exists, and **not in the saddle** (`HandSignals.may_wave`), where they spend most of this half. No sitting down. I found no code that turns the friends to whoever speaks.

**Pattern:** what got built is *objects that answer a hand* and *set pieces after the bridge*. What did not get built is *people, riding, and answers to what a player does*.

## 4. What the eye has to do (about 40 pictures looked at, single frames and contact sheets)

- **River ride** (`station2/014-017`): one composition for 54 s. A yellow back in the exact middle, a red path to one vanishing point, fence right, grey blocks left. Nothing crosses the path, nothing is nearer than 5 m, nobody walks. The sky is beautiful, and is all there is to look at. The 25 December build (`bot1/007_ride`) has the same frame with a paler sky.
- **The couple** (`cap_town/d_couple`): charming close up. From the saddle they are a dark shape at the right edge, gone in two seconds.
- **Under the bridge** (`d_mural`, `013_phase_R_RIDE`): the liveliest place of the half: a SUMMER mural, painted pillars, a pipe full of graffiti, **a cow painted on the pillar beside Arman**. The player stands with locked feet facing away from most of it and rides off. Nobody mentions any of it.
- **Night ride** (`019-023`): a huge moon and one more yellow back. "Is that the bridge? Half of it's wrecked" is said while **no bridge can be made out** in the frames.
- **Shop** (`025-041`): dense, close, things in the hand: the picture finally asks for something. The dog line ("bowl's bone dry") comes when the player is already in the shop's doorway: the queue of talk lags behind the ride.
- **Toilet** (`053_hall_wait`): a thin red limb in the crack, only a few pixels, only for whoever happens to stand right.
- **Bridge falls** (`bridge4/sheet`, `070-080`): the player looks back over about 50 m of dark deck at grey puffs on the horizon, partly behind Arman and two bikes. A 42 m span goes into a river, and one sees smoke.
- **Old road** (`094_to_skip`): a **house with one lit window** on the right. The only sign of life beyond the bridge, and the game says nothing.
- **Locusts** (`swarm/012-029`): the first frame since the shop where the picture *changes by itself* and comes at you.

## 5. Why it is dull: an honest diagnosis

**Verbs.** One verb, W. The bike has real rules (slopes, one-handed balance with the torch, soft pedalling, hard collisions between riders), but the story switches them off: `RideLead` lets Arman ride 8.5 m/s against the player's 6.5, so he can never be passed; whoever gets 12 m ahead of the last one is slowed, at 30 m stopped. No line is better than another, nothing lies on the path, falling happens only by accident. The torch-in-hand balance, the one skill that exists, is never needed or shown.

**Stakes.** Nothing can be lost before the bridge, and at the bridge only by walking off its edge: the deck comes down when somebody is near its end, "the collapse itself kills nobody", and the narrow edge waits until the last one is over. A player who hesitates finds that out. The shop looks like a moral choice but is none: tape is compulsory, the till is shut until they go for the door, being caught is automatic, unpaid goods return to their shelf. The game accuses them of something it made them do.

**The one choice is blind.** Four of seven goods are about fear, stamina or breath. The fear bar first appears after the tape at the tree. A new player buys "a bar" and "kurt" without knowing any reason, so it is shopping, not planning. Except for the dog food, nothing bought matters before the thorns.

**Curiosity.** The hook (a village everybody left in one night) is told in the first half minute and then *not fed* until the cashier. Between 1:30 and 7:10 there are three good questions (cashier, 0417, limbs), all inside one building. On the roads nothing invites a look, and curiosity is punished: stop and you are nagged, turn back and it is the "wrong way". The good oddities (painted cow, lit house) are mute.

**Relationships.** Arman dies at 9 minutes, and the player has done nothing *with* him. He talks, leads, waits, nags, screams, films. He cannot be spoken to, does not answer a bell, has no opinion about what was bought, and remembers one thing: whether they waved. That one thing is already the most moving detail of the tree scene, which shows how cheap and strong this is. The four heroes have lines but no joint act: nobody needs anybody until the lights go out at the bus stop. Solo is worse: a lecture from one voice.

**Surprise.** After the first beep only the cut in mid-word, until 3:26. Then the cashier, the scream and the bridge come within two minutes, and then again nothing for 92 s. Every surprise is announced, happens to somebody else, or happens far off. The locusts work because they come *at you*, *unannounced*, *without a menace to name*, and leave a question.

**Mastery.** No player is better at anything at 7:00 than at 0:35. The chase and the corn later ask for steering, soft pedalling, lights out and listening. The first half could teach all four as play and teaches none, so the hunt starts with a player who only knows W.

**Reward.** Nothing is found, won, kept or laughed at. No detour pays.

**Space.** Corridors: path, path, shop, bridge, road, road. The only place with more than one direction is the station yard, and there it works. The start under the bridge is a playground on which nobody may play.

**Rhythm.** Beats run in single file: line, then walk, then line, then ride. Waiting for `talk.is_over()` stands before nearly every step (leaving the toilet, the gap, the sign, the bikes). The owner likes silence before terror, but this is not silence: it is talk with nothing to do.

**In one sentence:** the first half is a guided tour behind a yellow back; the player is a passenger with a W key, and the game neither needs, tests, notices nor remembers them.

## 6. Where a07, r12 and the brief were too kind or wrong
- a07 says "the length is right, the density is not" and prescribes *an event every 20-30 s*. Not enough: the couple, the cars and the moo **are** events and change nothing. What is missing is a **demand** on the player and an **answer** to them. More scenery would make a prettier tour.
- r12's rule (own business, notices me, remembers) is right, but it was applied to things, not to Arman and not to riding.
- The brief calls the shop "the only real choice". It is a menu with a blind choice.
- The bridge from the gate to the sign: 55-63 s M for a solo bot, 21 s of it walk and run; two copies took 72-104 s.

## 7. Tests for every idea (for the next notes)
1. What does the player's **hand** do in it, and can it be done well or badly?
2. What is different ten minutes later because of it? (Best place: the tape, the tree, the hunt.)
3. Does it still work alone, with no voice chat?
4. Does it **replace** waiting instead of adding time? Target: H1 below 30 s, nothing else above 25 s, black to locusts not longer than 7:30.
5. Does it teach something the hunt will need?
6. Does it keep the calm? One loud thing before the station at most, nothing of the cow.

**Ready and unused, cheap to build on:** one-handed balance; bike bell with a noise radius; rider bumps; soft pedalling; throwing; the wave and Arman's lens; his film clips of the river; the phone (texts are fixed in advance; I found no code by which a friend or mother writes *during* the evening); the painted cow; the pipe of graffiti; the lit house; the dog that can run beside a bike and cross the bridge; traffic that already brakes for people.

## 8. Not sure
- Shopping time of people is a guess; only a bot was measured, and it was solo. The bridge code was changed later that same day: `verify/bwalk` and `bahead` are newer than `station2`.
- How loud the drone is at sunset, whether the couple's small line is read at all, whether the bridge fall *sounds* big enough to make up for its picture: needs the owner's eyes and ears.
- "Not found" means a search of the code found nothing, not a proof that it is absent.
