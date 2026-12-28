# R11. Why people keep playing: questions, tension, attachment, sharing

> **Кратко (RU).**
> 1. Люди играют дальше, когда у них в голове есть вопрос, на который почти знаешь ответ, и когда ответы приходят регулярно. У нас вопросы хорошие, но половина спрятана (фото Армана, папка PRIVATE, бирка 0417) или осталась без ответа (кто положил шипы, почему он свистит).
> 2. Цифры Steam (28.12.2026): похожие короткие хорроры проходят до конца 35–74 % игроков. В Emissary Zero, самой похожей на нас, около трети дошедших до ворот не открывают следующий сейф с паролем, зато из открывших до конца доходят 85 %. Опасное место у нас такое же: поиск деталей и ключ на поясе.
> 3. То, что лежит на пути, видит большинство (записка в Iron Lung 63 %), то, что спрятано, почти никто (12 % собрали последнюю карточку в Mouthwashing). Значит, главные ответы нельзя держать только в дневнике.
> 4. Обе главы короче двух часов, поэтому вернуть деньги может любой, даже после финала. Решает последнее чувство: конец второй главы должен закрыть средние вопросы и открыть один новый. Сейчас после него игра уходит в черновики.
> 5. Главные идеи: свист как одна нить через обе главы, папка PRIVATE открывается кодом 0417, фото огней в кукурузе в первую минуту, шипение рации Армана на пустой ферме, каждая деталь пикапа даёт один ответ, в самом конце свистит уже корова.
> 6. В разделе 7 метод «карта крючков» и готовая карта глав 1–2. Всё, что меняет сюжет, помечено **[OWNER]**: нужно «да» владельца.

Date: 2026-12-28. Outside research plus reading of our own files. Nothing was run, nothing in the game was changed.

**Marks.** **[read]** I opened the page (it reaches me as a summary made by a small model, so wording is mine). **[snippet]** I saw it only in search results or in somebody's retelling. **[code]** read in our repository. **[calc]** I computed it. **[idea]** my own reasoning.

**Built on:** `GENRE_ANALYSIS.md`, `FUN_PASS.md`, `03_horror_design.md`, and the notes of this series `A07` (chapter 1 by the minute), `A08` (chapter 2 as a loop), `A11` (monsters), `A12` (ledger), `R01`-`R04`. I do not repeat them; where I disagree I say so in section 9.

---

## 1. Curiosity: what is known and what is only a slogan

### 1.1 The gap must be small

- Curiosity is the itch of noticing a hole in what you know (Loewenstein 1994; later work with Golman defines the hole as *a question you are aware of*) [snippet: S1, S2]. Two things follow. You are not curious about something you know nothing about. And you are most curious when you already hold some of the pieces. I could not open the original papers; the second point comes from summaries, so treat it as medium.
- People *pay* for answers. In the experiments of Kang and others (2009), curious people spent scarce tokens or waiting time to learn the answer, and they remembered surprising answers better one to two weeks later [read: S3].
- Outer Wilds is the best-known game built on curiosity alone. Its makers say the big questions were easy to raise. The **small** moments of curiosity were the hard part and took a huge amount of playtesting. They also threw away an opening in which something crashed into the village: the player did not know the village yet, so nothing felt strange [read: S4].

**For us.** Show normal first, then the change (our sunset does this). Do not worry about the big question: "what happened in the village" is there at 0:18. Work on the small ones, every one to three minutes.

### 1.2 The "unfinished task" effect is half a myth

It is often said that people remember unfinished things better (Zeigarnik), so a cliffhanger "sticks". A meta-analysis of 2025 found **no** general memory advantage for unfinished tasks. What did hold up is the wish to **go back** to an interrupted task when it is offered (Ovsiankina effect) [read, abstract: S5]; about two thirds do so [snippet].

**For us.** A cliffhanger does not work by itself. It works when the way back is right in front of the player: the "Continue" button must say what they were in the middle of.

### 1.3 Mystery boxes need contents

- The top complaint about two hits of the last two years is a story that asks and does not answer (`R03`, sections 3.1 and 3.3).
- Tiny Bunny collected five episodes over four and a half years. Recent reviews are 94 % positive, but English reviews over all time stand at 82 % of 1,077, and the most helpful English review attacks the last episode for having no coherent vision [read: S6, S7]. The developers themselves admitted that the finale fell short [snippet: S8].
- **We own three boxes with nothing in them** [code]:
  - the folder **PRIVATE** on Arman's camera is `LOCKED` (`assets/items/camcorder/files.json:47-49`), and I found no code that opens it;
  - **six newspapers** say "Not a word of it can be made out" (`localization/n2.csv:201`), a placeholder until the lore is ready;
  - **tag 0417** is named three times in chapter 1 and never seen again (`A07`, section 5).

### 1.4 Suspense is not surprise

Economists Ely, Frankel and Kamenica (2015) give a definition one can work with: **suspense** is high when what you will believe in the next moment can still go several ways; **surprise** is how far your belief has just jumped [read, abstract: S9]. In a radio interview they add that a mystery novel does best with a small number of big turns, around three, and that surprises used too often lose their force. They say themselves that this number is not from the paper [read: S10].

**For us.**
- *Count the big turns.* Chapter 1 has the bridge, the scream, the change of the cow, the leap over the team. Chapter 2 has the capture of everybody, the missing key, the stall with the cow eating the farmer. That is **enough**. Do not add twists; add suspense before the ones we have.
- *The test for a danger scene:* can the player name two things that may happen in the next ten seconds? On the bridge, yes. In the road chase, no: whoever rides at full speed is safe, and after ten seconds knows it (`A07`, D4).

---

## 2. Fear: how much, and in what shape

- **There is a sweet spot.** In a Danish haunted house with 110 visitors, enjoyment rose with fear and then fell again. It was highest when the heart rate moved a little up and down, not when it stayed far from normal [read, abstract: S11]. One house, a small sample, not a game: medium confidence.
- **Build-up needs release.** Constant attack makes people numb, and build-up without a payoff makes them calm (Bycer) [read: S12].
- **The safe room makes the next scare.** Retelling of the making of Amnesia: The Bunker: players run back, shut the door, breathe out for the first time, and that relief is what makes the next scare land [read: S13]. The generator there is a clock you can hear.
- **Dread beats shock, say the makers.** Darkwood's authors call overused jump scares shallow. Their dread came from an accident they kept: things move or sound, and you cannot see what moved them [read: S14]. I found **no** controlled study that compares dread and jump scares for enjoyment in games. So "dread is better" is the judgement of craftsmen, not a measured fact. It agrees with the owner's rule of few jump scares.
- **Let players frighten themselves.** Grip of Frictional: a noise in the trees is enough if the player already knows what it could be. But an empty place gets tiresome after a while [read: S15].

**For us** [code, through A08 and A11]. On the farm the calm phase is an empty function, and in the field the fear bar is full from beginning to end. By the haunted-house curve we stand on the wrong side of the hill in both places. And the LOOK phase (empty farm, 3-10 minutes or more) is on the other wrong side: nothing at all.

---

## 3. Horror theory from Frictional, applied to our farm

### 3.1 Four layers [read: S16]

For each scene Grip asks four things, one after another:
1. **Gameplay** that makes sense in this world, is short, feels like an achievement, and is understood by the player.
2. **Narrative goal**: the player acts *because of the story*. A mystery, a place one wants to leave, or a conflict between people.
3. **Narrative background**: pieces of story lie *inside* the work, not beside it.
4. **Mental model**: what the player imagines all the time ("he may be behind the hay").

His worked example is a locked door with a hidden key. Layer by layer it becomes a man behind the door whom you may not trust.

**Our five truck parts have only layer 1 and a bit of 4.** "Find the belt" is a shopping list. Layer 3 is a diary of 28 torn halves that lies *beside* the work. Lesson E07 gives every part one answer.

### 3.2 System, Story, Mental model [read: S17]

A designer makes a sweet rabbit to be protected. The player finds out that it also stops bullets. From then on it is a shield. So: when a system says something else than the story, the system wins in the player's head, and the story feeling is gone.

**Three of our rabbits:**
| Thing | Story says | System says |
|---|---|---|
| The cow in the chase | nobody can escape her | hold W and nothing happens |
| The fed dog | a friend | a follower; nothing more can be done with it |
| Arman | our friend | a marker that rides six metres ahead |

### 3.3 Planning [read: S18]

Grip looked back at why Amnesia felt more like a game than SOMA, although SOMA had more to do. His answer: in Amnesia one could **plan** (light, sanity, several puzzles open at once). Planning needs a steady world, readable situations, real choices, and failures one can understand.

**For us.** `A08` 3.3 shows that nobody can plan on the farm, because the farmer is sent to the players every 14-20 seconds and his round is random. This is the theory behind repairing it.

### 3.4 What The Bunker changed [read: S19]

After Rebirth the studio found its games had become predictable, and players had too little influence. In The Bunker the story was cut down to one word, "Escape!", and important moments are tied to systems, so that they happen whatever the player does.

**For us.** Our farm already has that one word. The important moments (the man with the sack, Arman's body) can still be **missed** (`A08`, C2-12, C2-13).

### 3.5 Flow

Clear goals, feedback, and a fitting challenge are the usual flow list (GameFlow, 2005: eight elements, first tried on strategy games) [snippet: S20]. I found nothing that tests it on horror. My advice [idea]: use it as a checklist for **work** (repair, search, till), never for **fear**. Being unsure is a defect in a repair and the whole point in a corn field.

---

## 4. Do people finish? Numbers from Steam

Steam shows for every game what share of its players unlocked each achievement. I read these pages on 2026-12-28. What exactly counts as a "player" there I did not check, so compare the games with each other and do not take a number as absolute.

| Game | Type | Finished | Source |
|---|---|---|---|
| The Exit 8 | solo, under 1 h | **73.8 %** | [S21] |
| Fears to Fathom: Scratch Creek | co-op for two | **72.4 %** | [S22] |
| Buckshot Roulette | 15-20 min | 62.5 % | [S23] |
| Fears to Fathom: Ironbark Lookout | solo episode | 55.1 % | [S24] |
| Iron Lung | about 1 h | 43.5 % | [S25] |
| Fears to Fathom: Home Alone | free | 38.4 % | [S26] |
| **Emissary Zero** | co-op story horror 1-4, one developer | **35.6 %** | [S27] |
| It Takes Two | co-op story, long | 30.3 % (its "You did it!") | [S28] |
| *100 story games together* | study of October 2026 | *median 33.3 %; survival horror 42 %* | [S29] |

What it says:
- **Short and paid gets finished.** The free one gets finished less: nobody lost anything by leaving.
- **Two people who bought a co-op story together do finish it.** Good news for our kind of game.
- **The middle kills, not the end.** Emissary Zero: out of the basement 90.4 %, talk to the stranger 79.7 %, gates 63.5 %, **safe with a password 41.7 %**, laboratory 36.7 %, end 35.6 %. A third of those who opened the gates never opened the safe. Of those who opened the safe, 85 % finished [calc]. I do not know whether that safe can be skipped, so the reason is a guess: people did not know what to look for. Our search for parts and our belt key are the same kind of place.

### What people do on the way

| Thing | Share | Compare |
|---|---|---|
| Iron Lung: read what the last person left (on the way) | 63.0 % | finished: 43.5 % |
| Home Alone: read the chats (on the way) | 66.8 % | finished: 38.4 % |
| Ironbark: tip the waitress (a small kindness, offered) | 48.7 % | finished: 55.1 % |
| Scratch Creek: write a text to the other player | 79.6 % | finished: 72.4 % |
| Firewatch: adopt the turtle | 25.3 % | optional |
| Mouthwashing: the five employee cards | 66.8, 36.1, 22.6, 13.8, 12.2 % | hidden better and better |
| Scratch Creek: overhear all the staff talk | 9.0 % | off the path |

Sources: [S22, S24-S26, S30, S31].

**Two rules from this table** [idea, on good numbers]:
1. A text **on the way** is read by more people than finish the game. A **hidden collection** is seen by one in eight. So a main answer may never live only in the torn diary.
2. A small kindness that is **offered** gets done by nearly everybody. Feeding our dog costs 200 of 500 coins and needs a can of food. Stroking it should cost nothing.

---

## 5. Money side: first ten minutes, refund, demo

- **Refund rule:** asked for within 14 days, less than 2 hours played [read: S32]. Our two chapters together are about **42-72 minutes** solo and **34-59** with four [calc from A07 and A08; chapter 2 there is a guess]. So *everybody* can finish and still ask the money back. The rule is not a clock to survive, it is a question about the **last feeling**.
- **How many do it:** survey of almost 150 developers, February 2025: median 9.5 %, average 10.8 %. Games played under 2 hours on average: 12.6 %. Games under $5: 8 %. Bugs at launch push it up; one game fell from 25 % to 13.3 % within a year of fixes [read: S33]. A short cheap game is **not** doomed.
- **The famous sad case,** Summer of '58 (65-90 minutes): the author said about 30 % over all his games. An analyst could not check it and pointed at something else: the game breaks off with "TO BE CONTINUED" [read: S34]. That is exactly what an unfinished ending would do to us.
- **First hour:** a study of 212 reviews and six professionals: being *intrigued* matters as much as having fun; people leave over confusion and over scenes they cannot skip; give direction first and room to discover later [read: S35]. Small and from 2014, but it fits.
- **Demo:** the median demo is played **14 minutes** (130 demos); linear games also 14; most players never see the end of a demo made for 30 minutes [read: S36]. We Harvest Shadows, horror inside a job, had a median of 67 minutes, stopped before the story was told, ended on a cliffhanger, and streamers brought most of its 220,000 wishlists [read: S37]. For story games in general, a demo that stays up after release made no measurable difference to followers (10.62 against 10.57 a day) [read: S38].

Chapter 1 up to the end of the tape takes 9:25 solo and 11:14 with four (`A07`). That is just inside those 14 minutes.

---

## 6. Attachment, sharing, laughing, home

### 6.1 Arman

- What makes a companion loved: **a head and goals of their own**, a past, a relation that changes over time. Usefulness in a fight matters less. What makes one hated: standing in the way, needing constant care (Emmerich, as told by The Ringer) [read: S39].
- Ellie in The Last of Us: now and then she hands you something, throws a bottle at whoever attacks you, says certain lines only when you are close, stays near, and is *kept a bit clumsy on purpose* [read: S40].
- A survey of 213 players found **seven** different kinds of attachment, from admiring skill to plain worry about somebody's well-being [snippet: S41].

**Arman today** [code]. He leads, waits, jokes, films. Good. But nobody can talk to him (`A12`, L19), and the one thing he *wants* is invisible. The pieces are all there:

| Already in the game | Where |
|---|---|
| "I saw lights in the steppe again. Tomorrow I film them!" sent 17.08 at 23:31 | `phone.csv:75`, `phone_book.gd:78` |
| Photo of **15.08**, 22:58: "The tree. Everybody says it happens near the tree." | `camera_files.json`, IMG_0024 |
| Photo of 15.08, 23:26: "Lights in the corn. There is no village here." | IMG_0025 |
| Photo of 12.08: "Nobody believes me about the steppe yet." | IMG_0019 |
| Timur is surprised by the wrecked bridge. **Arman is not**: he says at once that they will carry the bikes | `chapter_one_talks.gd:33` |
| Photo taken a minute before the scream: "They have no idea I am filming." | IMG_0035 |

He had been there, by night, three days before. He brought his friends without telling them. **This is the best secret of chapter 1, it is already made, and no character ever notices it.**

### 6.2 The dog

Evidence is thin but points one way. In a very small, badly described survey, eight of ten said they feel something when the dog is hurt [read: S42, weak]. Makers of animal games build in answers to what the player does, a bit of disobedience, and a constant presence [read: S43]. Our dog follows, runs off and whines at the corn. That moment is good. It needs one free touch before it.

### 6.3 Laughing

- Horror and comedy are neighbours: both show something that does not fit, and the difference is whether it threatens (Carroll) [snippet: S44].
- The makers of the co-op horror Cursed Companions use laughter to break tension and then build it again. They do not write jokes, they give players **things to be silly with** [read: S45].
- The nearest relative of our setting, *Fuck You Witch* (2024), is praised above all for its humour [read: S46, S47].

**For us:** chapter 1 has jokes, chapter 2 has almost none (14 lines in all, `A12` L08). Order for a joke [idea]: before danger or right after it, never during, and **never about the cow**. She must stay the one thing nobody laughs at.

### 6.4 Sharing

I found **no hard numbers** on which moments get clipped, only opinions of guide sites. Two hints from research: horror tends to feel *less* scary to viewers than to players, because the streamer jokes over it [snippet: S48], and "relief from tension" goes together with more hours watched on Twitch [snippet: S49]. So viewers come for people, not for our monster. A good clip is: something you understand **without sound and without knowing the game** in five seconds, plus a friend's reaction. The bridge, the cow under the lamp, the gate and the finale pass. The tape, the key and the diary do not.

### 6.5 Fear of the known: does our setting help?

| Game | What it uses | English reviews on 2026-12-28 |
|---|---|---|
| Fuck You Witch (March 2024, "Beshbarmak games") | yurts in the Qazaq steppe, a post-Soviet flat, cooking beshbarmak, saddling a horse; about 2 h | 92 % of 406 (all languages) [S46] |
| Militsioner, demo (Oct 2026; game in 2027) | a giant policeman watches a provincial town | 97 % of 618 (demo) [S50] |
| Pathologic 3 (Jan 2026) | a town in the eastern steppe | 85 % of 1,196 [S51] |
| Tiny Bunny (final Dec 2025) | winter village by the forest, 1990s childhood | 82 % of 1,077 [S6] |
| ATOM RPG (2018) | Soviet wasteland | 83 % of 3,500 [S52] |

Correction to the task list: **It Steals is not set in a post-Soviet place.** It is a maze by Zeekerss, the author of Lethal Company; its page names no country [read: S53].

What can be said honestly:
- The setting is **no obstacle** abroad. It does **not sell by itself** either: I found no data that it does, and in the first page of English reviews of *Fuck You Witch* only one mentions Kazakhstan, as a joke [read: S47].
- What foreign players of Tiny Bunny did praise were small **explanations of Soviet things** and the original voices [read: S7].
- Press love for Militsioner is about **one image**: an ordinary town, and a man far too big for it. Previews mention his moods and a banana as a bribe [read: S54, S55]. Our farmer is the same picture: a 3.2 m man bending his head in his own kitchen. That is our poster for the farm.
- Some Ukrainian writers criticise games that polish up the Soviet past [snippet: S56]. For us the answer is simple: this is **Kazakhstan in 2006**, seen by teenagers, not nostalgia.

### 6.6 Achievements and replay

- A new game may have up to 100 achievements; Valve advises saving them at checkpoints [read: S57]. The project has four, and **none belongs to chapters 1 and 2** (`core/achievements.gd:6-9`: the old barn, first escape, two endings of the drafts).
- Section 4 shows what they are worth to us: a free funnel that tells where people stop.
- Replay: The Bunker shuffles items and codes so that nobody runs a learned route [read: S13]. For a 60-minute story I would not count on many second runs [idea]. What can bring a group back is *seeing what they missed*.

---

## 7. The method: a hook map

A table of the questions **in the player's head**, laid along the time line. It takes one hour per chapter and no code.

### 7.1 Three sizes of question

| Size | Lives | How many at once | Ours |
|---|---|---|---|
| **Big** | the whole game | one | What happened in the village? |
| **Middle** | one chapter, closed at its end | two or three | Who whistled? What does Arman hide? What is 0417? |
| **Small** | one to three minutes | one | Will the bridge hold? Is he still in the yard? |

### 7.2 Rules

1. **No closed door without another one open.** Every answer raises the next question in the same scene.
2. **At most three minutes** without a new question or an answer. On a ride at most 90 seconds (the rule of `FUN_PASS`).
3. **Two hints and one answer.** The answer is on the way everybody goes, and it is *seen or heard*. Reading only adds to it (section 4).
4. **Normal first, then the change** (Outer Wilds).
5. **An answer should be useful.** The best answer is a rule one can use a minute later.
6. **Two outcomes.** Before every danger the player can name two things that may happen.
7. **About three big turns per chapter.** We have them.
8. **The end** closes the middle questions, leaves the big one, and opens exactly one new one.
9. **No empty boxes.** A question whose answer we do not know ourselves is taken out until we do.
10. **Solo test.** Does a lone player get it? **Friends test.** Do all four get it, or only the one who stood there?

### 7.3 How to fill it in

Columns: time | place | question raised | seen, heard, done or read? | answered where | next question | solo? | all four?
Then colour it: green = raised and answered, yellow = optional (many will miss it), red = never answered, white gap = more than three minutes with nothing.

### 7.4 How to check it

- **Now, without people:** times from the QA run or from `A07`/`A08`; the phase log proposed in `A08` section 2.
- **Later, at a normal evening with friends** (the owner's rule: tests with people last): stop at five places and ask one thing: *"What do you want to know right now?"* Places: beep and 21:40; after the bridge; after the tape; when the first part is in; at the end. If nobody names the question we planned, the hint cannot be seen. No other survey is needed.

---

## 8. The map of chapters 1 and 2

Times: solo, from `A07`; chapter 2 by phase from `A08`. **Bold** in the last column is new.

### 8.1 Chapter 1

| Time | Place | Question now | State now | With the changes |
|---|---|---|---|---|
| 0:18 | Under the bridge | BIG: what happened in the village? | told, 261 letters in one line | the same, plus **a picture: Arman turns his screen round, a photo of lights in the corn. "There's no village there. So who's that?" (E02)** |
| 0:39-1:36 | Sunset | why does nobody talk about it? | told | the same |
| 1:47 | Bridge seen | how do we get across? | answered at 5:17 | **Arman is not surprised. One friend: "You knew?" (E03)** |
| 2:14 | Shop | what is tag 0417? | *optional*, only if one looks at the paper | **the notice can be read (5 words) and lies beside the till, on everybody's way** |
| 3:29 | Cashier | what does he know? | *optional* question to him | the same |
| 4:15 | Toilet | what was in there? | answered at 9:44 by her claws. Good | the same |
| 5:17 | Bridge | will it hold? | the best small question of the first half | the same |
| 5:49 | After it | how do we get home? | half answered by "another road" | the same |
| **5:49-7:01** | way down, sign, fade | nothing new | **white gap of 72 s** | shorter waits as in `A07` |
| 7:01 | Steppe | a cow, here? | becomes 0417 only in company | the same |
| **7:01-8:13** | ride in the fog | nothing new | **second white gap of 72 s** | lamps go out behind them, the bell is answered (`A07`) |
| 8:13 | Thorns | who lays thorns across a road? | **never asked, never answered** | **one line here; the answer stands in the hangar (E08)** |
| 8:32 | Scream | what happened to him? | leads to the tape | the same |
| 9:00 | Tape | WHO WHISTLED? | answered in chapter 2. Very good | the same. This is where the demo ends (E14) |
| 9:20 | After it | is he alive? | nobody says it | **one line of hope: "He was still shouting when they dragged him." [OWNER]** |
| 9:44 | Cow | what *is* she? | open to chapter 3. Good | the same |
| 11:20 | Field | lights: are we saved? | answered at the farm: no | **these are the lights in Arman's photo. First answer to minute one** |

**Reading it.** After the tree the chapter is strong: five questions in three minutes. Before the toilet, for four minutes, the main way raises only practical questions; everything strange is optional. The owner wants a calm beginning with no trace of the cow before the bridge. A photo of **lights** keeps to that rule.

### 8.2 Chapter 2

| Phase | Question now | State now | With the changes |
|---|---|---|---|
| Arrive | will she come through the fence? | answered by the bell in the corn | the same |
| **Look, 3-10+ min** | is anybody here? | **the longest white gap of the game** | **after about a minute every phone hisses: somebody holds the button of Arman's radio. Breath. Click. Is he alive? Who has his phone? (E06)** |
| Meeting | the same whistle! So it was *him* | the best answer of the chapter, but can be missed | must be seen (`A05`, `A08`). New question: **why does he whistle?** |
| Search | where are the parts? | a shopping list | **each part gives one answer (E07, table below)** |
| Cowshed | is Arman alive? | one line, only on E | on sight, for everybody (`A08`, C2-12). New question: what tore him, if *he* carried him here? |
| Capture | what does he want of us? | nobody asks | four cages stand ready. Diary 12 already says that they always come for the lost one. **So Arman was the bait. One line [OWNER]** |
| Basement, key | how do I get the ring? | told after 10 minutes | shown at once (`A08`, section 5) |
| Escape | will it start? | works | the same |
| Finale | who gets to us first? | works | **he runs *without whistling*. Who has understood the rule knows two seconds earlier what comes (E04)** |
| **Last picture** | none, black, then the raw drafts | **red** | **out of the dark behind the truck: his whistle. Lower, wrong. From her (E05)** |

### 8.3 One part, one answer (E07)

| Part | Place | Question | What is *seen* there, no reading |
|---|---|---|---|
| Petrol | garage | why is this truck broken? | the belt is not worn out, it is **cut**. He took it apart so that nobody can leave |
| Jack | slaughterhouse | what is behind the steel door? | something scrapes, a bowl is pushed out under the door |
| Wheel | hayloft | where is *she*? | the loft window looks over the corn. A line of moving stalks walks round the farm. His whistle breaks off in the yard, and **the line stops** |
| Battery | cellar | how long has this been going on? | rows of jars, ear tags on nails, one nail empty: 0417 |
| Belt | cowshed | where is Arman? what is 0417? | Arman; and a stall whose doorway has been **sawn wider**, plate 0417. Diary 6 says it in words |
| Keys | bedroom upstairs | why does he whistle? | bed, lamp in the window, the open diary at the page about whistling |

The order is free, so each answer has to make sense by itself. All places exist. New are small props, plates and one moving line in the corn.

---

## 9. Lessons

Cost: **S** under a day, **M** one to three days, **L** a week or more of Claude's work.

**E01. Keep a hook map for every chapter. (S)** Put section 7 and 8 into `docs/story/HOOK_MAP.md`, next to the story bible. A new scene is accepted only with its row: question, answer, next question.

**E02. A picture of the secret in the first minute. (S-M) [OWNER]** During `S1_PLAN` Arman turns the little screen to the friends: the existing `IMG_0025.png`. It cuts the longest line of the intro in two and gives the players something to look at while they cannot walk. The answer comes eleven minutes later in the field. The dates must be put right first (`A07`, M8: 16 and 18 August).

**E03. Arman hides something, and 0417 opens it. (M) [OWNER]** Three steps.
1. Near the bridge one friend says two words: "You knew?" He changes the subject.
2. The folder PRIVATE asks for **four digits**. The number stands on the notice, the cashier reacts to it, it is on the wall in the cowshed: 0417.
3. Inside: three pictures from the night of 2 August, when his first files are dated: the lantern in the corn, the wide stall, *a big man looking into the lens*.

So three loose ends close each other. It is a bonus: nobody has to do it. `game/puzzles/code_lock_ui.gd` exists as a base. One camera per team, so it works alone and in four; the pictures are shown to everybody who stands near.

**E04. The whistle as one thread through both chapters. (S-M, ear) [OWNER for the rule]** Tape, yard, hayloft, diary, finale. The rule is already in the diary: when he stops whistling, her steps stop. Make it true in sound (`A08`, section 9): the tune breaks off, the bell in the corn stops too. In the finale he runs without a tune, and the bell has long been silent. That is already how it sounds [code: no whistle in `cow_farmer_beats.gd`], only nobody has been taught to hear it.
*Here I disagree with `FUN_PASS` 1*, which wanted Arman to whistle the same tune on the sunset ride. If a friend whistles it too, the whistle no longer means "the farmer", and the rule becomes unreadable. Keep it for one man.

**E05. The last picture of chapter 2. (S-M) [OWNER]** After the engine catches, she stands upright over his lantern and looks after us. Black. Engine and rain. Then his tune from far behind, too low, with a gap in the wrong place. The diary has promised it: she said his name "with the wrong mouth". Then the end card, not the raw drafts (`A12`, L01). In chapter 3 a whistle is then no longer safe to trust. The false whistle must not be heard anywhere *before* this moment, or fair warnings become worthless.

**E06. A radio in the empty farm. (S-M) [OWNER]** In LOOK, after 60-90 seconds without news: the walkie-talkie sound that everybody knows, breath, a click. A friend: "That's Arman's channel." Once more when the garage is near. It gives hope, a direction and unease, without any enemy. The phone itself lies on the farmer's table, its button wedged down. `A11` has a sister idea (the phone of a friend he has taken); use only one of them, or the second time it is a trick.

**E07. One part, one answer. (M) [OWNER for details]** The table in 8.3.

**E08. The hangar: a row of bicycles. (S-M) [OWNER]** The largest building is empty of parts, so a new team learns there that searching does not pay (`A08`, section 4). Put eight or nine bicycles there, small and big, dusty, all with flat tyres, and a bundle of the same thorn branches. Nobody says a word. It answers "who lays thorns?", raises "how many were there?", and it is the kind of place people photograph. Four bike models exist (`assets/vehicles/models/veh_bike_hero_*.glb`); recoloured, rusty, without lamps, drawn as one group.

**E09. The page of questions at the end. (S-M)** After chapter 2 the summary shows six questions. What the team has found is filled in, the rest stays blank with a place: "Who laid the thorns? ... somewhere you walked past". A nearly closed gap is the strongest. Not during play: Grip warns that lists turn a mystery into collecting [S16].

**E10. "Whose steps?" (S)** Last ten seconds of a dream: through the dream come real steps to the cage. A friend or him? The sleeper cannot tell. Two outcomes, so real suspense, in a place where one now only waits. Same rule for the chases: every wave needs a way to go wrong (`A07`, `A11` M1).

**E11. A measured wave of fear. (M, with `A11` M11)** Goal for chapter 2, to be tuned: the bar goes over 60 and back under 30 four to six times; never over 70 for longer than 90 seconds; after each peak at least 60 seconds in which he is heard, but far away. Write the bar into the phase log, look at the curve, repair the flat pieces.

**E12. A free kindness on the way. (S)** E on the sleeping dog without food: the hand strokes it, one ear moves, one tail beat. Feeding stays as it is. Same for Arman: once he offers *you* something (holds out a stick of gum under the bridge, E to take). At the tree the empty packet lies beside his jacket. [OWNER for the gum]

**E13. Ten or twelve achievements that are also our eyes. (S; ids in Steamworks: owner)** Six on the main way: over the bridge, the tape, at the farm, first part, key taken, out of the gate. Six for character: fed the dog, freed a friend, looked through the crack, opened PRIVATE, hid while he stood in front, called mum. All possible alone, none for dying, titles without spoilers. After a week the page shows where people stop, as with Emissary Zero.

**E14. The demo ends on the whistle. (M) [OWNER]** Whole chapter 1 up to the tape: picture tears, whistle, black, "Who whistled?" That is 9:25 solo, 11:14 in four, inside the usual 14 minutes. `R03` (L16) proposes the toilet door at 4:24. I think that is too early: until then neither the bridge nor the disappearance has been seen. Its advantage is less work and no spoiler of the tree. The owner should choose. June instead of October: `R03`.

**E15. One true line about the thing in the hand. (S) [OWNER reads]** `ItemInspect` lets one turn a thing round. Add one dry line in the hero's words to 12-15 things: the bat lantern, kvass, a push-button phone with 47 tenge on it, kurt ("Salt cheese balls. Grandma says it cures everything."). Foreigners learn something, locals smile. Exact, 2006, Kazakh; no hammer-and-sickle postcard.

**E16. Three breaths on the farm. (S) [OWNER: lines]** After a friend is freed, after the first part, after the key is stolen: one short joke or curse of relief, by whoever is there. Not while he hunts, not about her.

**E17. "Continue" says what you were doing. (S)** The last still of the camera, one line: "Farm. The belt is still missing. He has the key." Because the pull to go back is real, but it needs a handle (1.2).

**E18. Take out empty questions. (S)** Until the lore is written: leave only the newspaper by the till, with five readable words, and hide the other five. "Evening" becomes a time of day like the first cut (`A07`, M7).

**E19. Readable without sound. (S)** For the six big moments one picture each, taken from a friend's eyes: does a stranger understand it in five seconds? If not, change light or place. Before release: check that no music in the game can cost a streamer his video, including the phone's radio, and say on the store page that videos are welcome.

### Order I would take

1. **E18, E04, E05 (with `A12` L01), E17.** Mostly sound and text. They repair the thread and the end, which is what a buyer remembers.
2. **E06, E02, E12, E16.** Fill the two holes at the start of both chapters, bind people to Arman and the dog.
3. **E07 with E08**, together with the repairs of the farmer from `A08`. The search gets a meaning.
4. **E11, E10, E13.** Measure the wave, then tune.
5. **E03, E09, E14, E15, E19.** Reward for curious people, demo, shop page.

---

## 10. Where sources and notes disagree

- **Fear and fun.** The haunted-house study says "moderate is best" [S11]. Makers of famous horror want people deeply uncomfortable. No contradiction for us: strong peaks, short.
- **Peak and end.** The popular rule that only the peak and the end are remembered was tested in casual games (2016): clear for remembered *difficulty*, mixed for *fun* [snippet: S58]. So I do not rest E05 on it, but on the refund case and on the finale of Tiny Bunny.
- **Choice.** An experiment with text stories (2012) found that immediately acknowledging a choice mostly felt as free as a real branch [snippet: S59]. Good for our straight story. But both *No, I'm not a Human* and others are attacked for choices without results (`R03`). So: acknowledge often, promise nothing.
- **Demo end:** toilet (`R03`) or whistle (here). Open.
- **Whistle:** Arman's tune (`FUN_PASS`) or only the farmer's (here). I advise the second.
- **Tag 0417:** in her ear at the change (`A07`), in the herd (`R03`), on a stall (here). They go together: ear and stall. The stall is the answer, because at the change everybody is running.
- **"Two thirds of players finish" is not a law.** Tracker sites show higher numbers than Steam, because hunters of achievements register there (Mouthwashing: about 82 % on such a site [snippet: S60]).

## 11. Questions for the owner

1. May Arman have been there before, alone, and hide it? (E02, E03. The photos already say so.)
2. May PRIVATE be opened with 0417, and what is inside?
3. May the cow whistle with his tune at the very end of chapter 2? (E05)
4. A sign of life from Arman's radio on the empty farm? (E06)
5. The thorns are the farmer's, and the hangar shows how often it worked? (E08)
6. Demo: up to the toilet or up to the whistle?
7. *Optional, about a decision of yours:* the newspapers stay unreadable until the lore is there. As long as that is so, may five of the six disappear? A paper nobody can read teaches people not to look.

## 12. What I could not find or open

- Loewenstein 1994, Golman and Loewenstein, the full suspense paper, the CHI papers and the DiGRA papers: only abstracts, summaries or retellings (PDFs without readable text, 403, access walls).
- TechPowerUp with Frictional's own text on The Bunker (403); the PlayStation Blog version and an article in SuperJump were used instead.
- No telemetry about who reads notes in games. Section 4 replaces it with achievement shares.
- No numbers on what makes people clip or share a horror scene.
- No interview in which the makers of Tiny Bunny or *No, I'm not a Human* explain why foreigners like the setting.
- No measured play time of our own chapters. No new sound was heard, no scene was run.
- Mouthwashing hides its finishing achievement on Steam, so its row is missing in section 4.

## 13. Sources

All opened on 2026-12-28 unless marked [snippet].

- S1 [snippet] Golman, Loewenstein: information gaps, https://www.cmu.edu/dietrich/sds/docs/golman/Information%20Gaps--Golman%20and%20Loewenstein.pdf
- S2 [snippet] PBS NOVA, How to stimulate curiosity, https://www.pbs.org/wgbh/nova/article/how-to-stimulate-curiosity/ (403 when opened)
- S3 Kang et al. 2009, record with abstract, https://authors.library.caltech.edu/records/9f1n0-x0z52
- S4 Game Developer on Outer Wilds, https://www.gamedeveloper.com/design/live-die-repeat-how-i-outer-wilds-i-piques-curiosity-in-an-ambivalent-solar-system
- S5 Ghibellini, Meier 2025, https://ideas.repec.org/a/pal/palcom/v12y2025i1d10.1057_s41599-025-05000-w.html
- S6 Tiny Bunny on Steam, https://store.steampowered.com/app/1421250/Tiny_Bunny/?l=english
- S7 Tiny Bunny, top English reviews, https://steamcommunity.com/app/1421250/reviews/?browsefilter=toprated&l=english&filterLanguage=english
- S8 [snippet] Tiny Bunny announcements, https://steamcommunity.com/app/1421250/announcements/?l=russian
- S9 Ely, Frankel, Kamenica 2015, https://econpapers.repec.org/RePEc:ucp:jpolec:doi:10.1086/677350
- S10 Freakonomics Radio, How to create suspense, https://freakonomics.com/podcast/how-to-create-suspense/
- S11 Andersen et al. 2020, https://interactingminds.au.dk/news/enkelt/artikel/playing-with-fear-a-field-study-in-recreational-horror
- S12 Bycer, https://www.gamedeveloper.com/design/the-balancing-act-of-tension-in-horror-game-design
- S13 SuperJump, The making of Amnesia: The Bunker, https://superjumpmagazine.com/the-making-of-amnesia-the-bunker
- S14 Game Developer on Darkwood, https://www.gamedeveloper.com/design/how-i-darkwood-i-s-visibility-mechanics-create-a-new-kind-of-horror
- S15 Game Developer, four ways to design for horror, https://www.gamedeveloper.com/design/four-ways-to-design-for-horror-from-i-amnesia-i-dev-frictional-games
- S16 Grip, 4-Layers (2014), https://www.gamedeveloper.com/design/4-layers-a-narrative-design-approach
- S17 Grip, SSM framework (2017), https://www.gamedeveloper.com/design/the-ssm-framework-of-game-design
- S18 Grip, Planning, https://www.gamedeveloper.com/design/planning---the-core-reason-why-gameplay-feels-good
- S19 PlayStation Blog on The Bunker (2023), https://blog.playstation.com/2023/06/01/amnesia-the-bunker-launches-june-6/
- S20 [snippet] GameFlow, https://ntnu.no/wiki/download/attachments/112986425/GameFlow.pdf?api=v2
- S21 https://steamcommunity.com/stats/2653790/achievements?l=english (The Exit 8)
- S22 https://steamcommunity.com/stats/4121170/achievements?l=english (Scratch Creek)
- S23 https://steamcommunity.com/stats/2835570/achievements?l=english (Buckshot Roulette)
- S24 https://steamcommunity.com/stats/2506160/achievements?l=english (Ironbark Lookout)
- S25 https://steamcommunity.com/stats/1846170/achievements?l=english (Iron Lung)
- S26 https://steamcommunity.com/stats/1671340/achievements?l=english (Home Alone)
- S27 https://steamcommunity.com/stats/3176060/achievements?l=english (Emissary Zero)
- S28 https://steamcommunity.com/stats/1426210/achievements?l=english (It Takes Two)
- S29 Press release of RageQuit.gg, 20 Oct 2026, https://natlawreview.com/press-releases/most-steam-players-never-finish-story-games-new-study-finds
- S30 https://steamcommunity.com/stats/383870/achievements?l=english (Firewatch)
- S31 https://steamcommunity.com/stats/2475490/achievements?l=english (Mouthwashing)
- S32 Steam refunds, https://store.steampowered.com/steam_refunds?l=english
- S33 GameDiscoverCo, Feb 2025, https://newsletter.gamediscover.co/p/steam-refunds-how-many-should-you
- S34 Game Developer, refunds and short games, https://www.gamedeveloper.com/business/analysis-what-s-with-steam-refunds-and-short-games-
- S35 Slides of The First Hour Experience (2014), https://speakerdeck.com/tomzimmermann/the-first-hour-experience-how-the-initial-play-can-engage-or-lose-new-players
- S36 Zukowski, demo benchmark (2022), https://howtomarketagame.com/2022/10/26/what-is-a-good-median-play-time-for-a-demo-benchmark/
- S37 Zukowski, We Harvest Shadows (2024), https://howtomarketagame.com/2024/11/18/how-we-harvest-shadows-220000-wishlists-in-3-months/
- S38 Zukowski, demo after launch (Feb 2026), https://howtomarketagame.com/2026/02/02/should-you-keep-your-demo-up-post-launch/
- S39 The Ringer on companions (2020), https://www.theringer.com/2020/06/30/video-games/last-of-us-part-ii-ai-sidekicks-non-player-characters
- S40 Kill Screen on Ellie, https://www.killscreen.com/how-ellies-pathfinding-made-you-love-her/
- S41 [snippet] Bopp et al. 2019, https://aaltodoc.aalto.fi/items/6cef35fe-1653-4627-912d-79a8947070fe (access wall)
- S42 All bark and no bite (2015), https://www.gamedeveloper.com/design/all-bark-and-no-bite-
- S43 Pixel pets, https://gamedeveloper.com/design/pixel-pets-how-game-developers-bring-animals-to-life
- S44 [snippet] On Carroll, Horror and Humor, https://www.newstatesman.com/ideas/2020/07/horror-and-comedy-screaming-and-laughing
- S45 Cursed Companions, https://gamedeveloper.com/design/how-we-developed-the-co-op-horror-game-cursed-companions
- S46 Fuck You Witch on Steam, https://store.steampowered.com/app/2736020/Fuck_You_Witch/?l=english
- S47 Its top reviews, https://steamcommunity.com/app/2736020/reviews/?browsefilter=toprated&l=english
- S48 [snippet] Chaiyanan, Teeravarunyou, commentary and horror playthroughs, https://soad.kmutt.ac.th/wp-content/uploads/2025/02/INTC06.pdf
- S49 [snippet] Why do people watch others play video games (2017), https://www.doi.org/10.1016/J.CHB.2016.10.019
- S50 Militsioner demo, https://store.steampowered.com/app/4627010/Militsioner_Demo/?l=english
- S51 Pathologic 3, https://store.steampowered.com/app/3199650/Pathologic_3/?l=english
- S52 ATOM RPG, https://store.steampowered.com/app/552620/ATOM_RPG_Postapocalyptic_indie_game/?l=english
- S53 It Steals, https://store.steampowered.com/app/1349060/It_Steals/?l=english
- S54 GameSpew preview of Militsioner (Aug 2025), https://www.gamespew.com/2025/08/militsioner-preview/
- S55 Kill Screen on the Militsioner demo, https://www.killscreen.com/tallboys-puts-a-big-boy-on-stage/
- S56 [snippet] Mezha, on the post-Soviet setting, https://mezha.ua/en/blogs/post-sovyetskiy-seting-v-ukrajinskih-igrah-305602/
- S57 Steamworks, achievements, https://partner.steamgames.com/doc/features/achievements
- S58 [snippet] Gutwin et al. 2016, https://dx.doi.org/10.1145/2858036.2858419
- S59 [snippet] Fendt et al. 2012, https://www.cs.uky.edu/~sgware/reading/papers/fendt2012achieving.pdf
- S60 [snippet] Exophase, Mouthwashing, https://www.exophase.com/game/mouthwashing-steam/achievements/
- Also read, not numbered: Birdwell, The Cabal (Half-Life), https://www.gamedeveloper.com/design/the-cabal-valve-s-design-process-for-creating-i-half-life-i- : events hang on distance travelled, not on time; the world must answer every action; warn first, then a death is the player's own fault; a log of positions and deaths showed where it was boring. Worch and Smith, What Happened Here (GDC 2010), https://www.gdcvault.com/play/1012647 : a place asks "what happened here?" and the player puts the answer together (the idea behind E07 and E08).
