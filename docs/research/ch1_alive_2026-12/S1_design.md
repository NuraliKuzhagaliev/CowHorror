# S1. The design of the first half: "You're It"

2026-12-30. One design made out of D1-D7, the A and B notes and the four judges. Plan only: nothing in the game was changed, nothing was run.
Facts about today's game come from A1 (measured) and from reading the code. Hours are estimates of AI work (error about a quarter either way).
Everything marked *(guess)* must be tried. **[OWNER]** = touches a decision of the owner or adds to his story: ask first (section 9).

## Кратко (RU)
1. **Главная идея: вся первая половина это одна игра в салки на велосипедах.** На руле у того, кто водит, гремит эмалированная кружка Армана. Весело до заправки, а потом ночь отбирает игру по одному правилу: темнота, звук, ответ друга, сам Арман.
2. **Сначала убираем ожидание (7 ч).** Сейчас 37 % времени игрок стоит и слушает, 37 % держит W. Ноги свободны сразу, план говорится на ходу, забор открываем сами, после моста нет 92 пустых секунд.
3. **Пять больших вещей:** никто не ждёт; Кружка; сигнал «два звонка = я здесь»; два огня после моста (дальний отвечает, ближний дом гаснет); «Во вторник я...», оборванное саранчой. Рука Армана на мосту идёт первым дополнением.
4. **Всё, что игрок делает ради смеха, через десять минут он делает, чтобы выжить.** Кружка учит слушать и ехать тихо, звонки учат ждать ответа, и однажды ответа нет. Мокрая кружка ARMAN на ферме оказывается той самой.
5. **Ядро 35 часов: замер, шесть пакетов, каждый можно сыграть отдельно, и проверка.** Кружка сначала проверяется грубо за 2 часа: нет улыбки, значит, запасной план на те же часы. По времени глава не длиннее (около 7:28), только плотнее.
6. **От тебя нужны 7 ответов (раздел 9).** Мой совет везде «да». Важнее всего: можно ли показать далёкий огонь фермера до саранчи.

---

## 1. The one idea

**The first half is one game of tag: whoever has Arman's clanking enamel mug on the handlebar is It. Then the night takes the game away from the friends rule by rule, until somebody else is It.**

In the documents the monster is already called "It". The players say the word laughing for five minutes before it means her. (Russian has the same turn: «водит».)

**The promise to the player:** *you ride out laughing and come back quiet.* Everything you do for fun before the locusts, you do again ten minutes later for your life:

| For fun | For your life |
|---|---|
| listen where the clank is | listen where she is |
| ride slowly so the Cup does not clank | walk slowly in the corn (the same 3.2 m/s) |
| ring twice, a friend answers | ring twice, nobody answers |
| blink at a light, it blinks back | ride to that light |

**Mood rule.** The Cup is funny until the petrol station. After the toilet it fails once ("...Not now."), comes back once as warmth, and from the locusts on it is only a sound of dread.

## 2. What is wrong today

1. **The player is a passenger with a W key.** Of 448 s solo, 168 s are standing and listening, 165 s are holding W, 115 s are the player's own action, and 85 of those are in the shop.
2. **Nothing can be done well or badly.** A bot that only holds W sees the same chapter as a person.
3. **Nothing comes back.** What the player does before the locusts changes nothing after them.
4. **Six holes, about 280 s:** after the bridge 92 s, river ride 54 s, after the toilet 47 s, night ride 36 s, lens and plan 26 s (four players about 50 s), paid until the scream 25 s.
5. **Arman is a yellow back and a list of orders.** He nags every 11 s, tells the plan in one speech of 300 letters, and is hardly a friend when he disappears.

## 3. The big things

### 3.1 Nobody waits any more (7 h, first)

**Idea.** The same story beats, but every one happens while the player's hands or feet are busy.

| Today | New |
|---|---|
| black and title 9 s | 4 s of black: a mug clatters on concrete, the camera beeps. "You recording?" The title card moves to the cut at 21:40 |
| feet locked during the introductions, 300-letter plan | feet free from the first picture. Arman films while people walk about. The plan comes in three pieces: at the bikes, on the ride, after the station |
| "Don't fall behind!" every 11 s | gone. He slows down and looks back. Once per ride at most a joke |
| "Wrong way, city's behind us." repeated | said once, after that he only whistles |
| Arman drags the fence 8 s | **the team does it:** hold E at the fence, 3 s alone, 1.5 s for two. The plate CLOSED rings on the wire. Arman wedges it open: "Leave it. For the way back." (Two minutes later there is no way back.) |
| look at the fall 7.6 s, talk, filming: 28 s | look 4 s, three seconds of only water, then feet free. He films while they walk up |
| push the bikes up 13 s, stand at the sign 13 s | push 8 s, then **roll down the hill without pedalling**. The sign is said while rolling past it |
| fade "Evening" 8 s | hard cut in the middle of a sound, "23:26" in the corner, wheels already turning |

- **What can go wrong:** a line is cut off because somebody rides fast. Rule: lines hang on metres, not on "the last talk is over"; a line that is late by more than 15 m is dropped, never queued.
- **Solo / four:** alone the fence takes 3 s with one shoulder. In four, two lift, one gets the bikes through, one plays with the plate. Introductions for four overlap with walking, so they cost about 20 s and not 50.
- **Late payoff:** the wedged fence, and "keep the river on our left" is still said once.
- **Network:** no new kind of message. The fence is one host value 0 to 1.
- **Files:** `riverside_story.gd` (constants INSIDE_SECONDS, HURRY_EVERY, CALL_EVERY, LOOK_LIMIT, LEAVE_SECONDS, GAP_LOOK, GAP_SECONDS; phases TO_BRIDGE, CROSSING, SIGN, SKIP), `bridge_intro.gd` (`_holds`), `bridge_gate.gd`, `levels/riverside_road/riverside_road.gd` (`let_them_ride`, `cut_to_steppe`, the title), `ride_lead.gd`, tests `test_bridge_intro`, `test_riverside_story`, `test_idle_rider`.
- **Hours:** talk and timing 4, fence 1.5, roll and cut 1.5.

### 3.2 The Cup: tag on wheels (13.5 h, with a gate after 2 h) **[OWNER]**

**What it is.** Arman's enamel mug on a short cord, dented. It already exists as code (`FarmThings.mug`), and so do three clinks (`enamel_clink`). Whoever has it on the handlebar is It.

**The rules, as he says them:**
- "This is the Cup. Nobody wants the Cup."
- "Cup's on you, you're It. Hang it on somebody."
- "And whoever has it at the village **goes in first**."

The last one is the stake. It costs nothing in points and everything later: at the tree it is Arman who has the Cup.

**What the hands do.**

| Key | What happens |
|---|---|
| Shift | stand on the pedals: 8 m/s instead of about 6 for 6 s, then breath returns in 8 s. The view rocks, the chain rattles |
| right mouse | look back over the shoulder (the action `look_back` exists, for cars only today) |
| left mouse, nearer than 2.2 m | one hand leaves the bar and hangs the Cup on the neighbour. The bike wobbles (the finished one-hand pose of the torch) |
| ride slower than 3.2 m/s | the Cup only ticks. Faster: it clanks, heard about 25 m away |

After a hang the one who hung it is safe for 3 s. A miss costs a wobble. Nobody ever loses health, money or time.

**The three rounds.**
1. **River, 0:44 to 1:06.** Over the crest with the poplars; the lower left bank is a shortcut. It rests near the couple on the bench: Arman puts his palm over the Cup. "Shh. Date night."
2. **The cut.** "Not far at all! Once we pass the highway turnoff, it's like ten minutes to the—" **CLANK.** Black. The owner's cut sentence stays word for word; now somebody has hung the Cup on you in the middle of it. If you already have it, he flicks it.
3. **Night, 1:33 to 2:05.** No rule changes, only the light: "At night you can't see It. You *hear* It." You are It, you know where they are only by their bells and tyres, and they hear you.

**Arman as an opponent (solo this is the whole game).** As prey he brakes late, weaves and goes down the bank. As hunter he sprints for 6 s and gives up: "Legs. My legs." He keeps the Cup 20 s at most. One dirty trick, once: "Dude, your back tyre's flat!" Whoever looks back gets the Cup. (At the thorns, when it is true: "...Told you your tyre was flat.")

**What can go wrong.**
- *A player ignores it.* No sprint and no click for 20 s: "Fine. I'm faster anyway." He takes it, races ahead of himself, and the ride goes on.
- *Lag.* The attacker's own picture counts; the host accepts up to 3.5 m. At 100 ms and 8 m/s the error is about a metre *(guess, two copies must show it)*.
- *One player is always It.* After 25 s Arman lets himself be caught.
- *It is simply not fun.* That is what the gate is for (section 8).

**Four players.** The Cup goes round among people; Arman joins only when it has been on one bike for 15 s. Everybody hears where it is, so voice chat fills by itself.

**The afterlife of the Cup.** Told in full in section 6. In short: fails at the fence, returns once on the old road, "Take it off." in the silence after the swarm, ticks away into the fog on his belt, and stands wet and dented at the farm.

- **Network:** the host holds one state (who, since when). One reliable message per change, the whole state for a late joiner. Clanks are made by every machine from the bike's speed. If the bearer leaves, the Cup is Arman's.
- **Files:** new `cup.gd` (rules, host), `cup_look.gd` (the mug on the bar), `arman_rider.gd` (how he plays), all in `game/story/road/` *(proposed names)*. Changed: `vehicle.gd` (Shift, `look_back` for bikes), `ride_lead.gd` (longer leash while a round runs), `riverside_story.gd`, `steppe_story.gd`, `arman_goodbye.gd`, `farm_things.gd` (a dent, a cord), `farm_sack.gd`. Test `test_cup.gd`.
- **Hours:** grey box 2, bike and rules 5.5, Arman 2.5, look and sound 1.5, payoffs 2.

### 3.3 Two means "I'm here" (2.5 h)

**What happens.** On the river Arman rings his bell twice: "Two rings means 'I'm here'. Go." The player rings (R), he answers twice. Every time, for the whole evening, at most once in 6 s.

| Place | You | He |
|---|---|---|
| river | ring | rings twice, at once, visible |
| night road | ring into the black | two rings from 40 m ahead. That is where the road goes |
| toilet door | E: knock knock | knock knock. Again: "Occupied! Jesus." The third time: **one** knock, then the scream |
| the tree | ring the bell of the bike you repair | the humming stops, two knocks on bark, the humming goes on |
| the tree, after the humming is cut | ring | nothing. No line, no music |

- **What can go wrong:** nobody rings. Then he does: two rings out of the dark, "...Ring back, dude." At the toilet he knocks from inside ("Still there?"); the scream comes after 14 s in any case. Players who ring all the time get one answer in 6 s.
- **Solo / four:** the same. In four it becomes their own signal in the corn, where no line will explain it; a bell there is also loud.
- **Late payoff:** the silence at the tree is the strongest one in the chapter and costs an hour. Nothing else in the game ever uses the two knocks: not the house, not the cow, not the farmer.
- **Network:** the bell is host-confirmed today (`_sound_signal`, `NoiseSystem.noise_made`), so the host only listens and answers with one sound event.
- **Files:** `riverside_story.gd`, `toilet_scare.gd`, `tree_hum.gd`, a small "[E] Ring" on the handlebar of a parked bike. The knock on bark is a new sound that must be made.
- **Hours:** river and night 0.75, door 0.75, tree 1.

### 3.4 Two lights after the bridge (6.5 h) **[OWNER]**

This fills the worst hole of the chapter (92 s) with one question: *who is out there?*

**(a) The light that answers (3 h).** The span is down, no way back, no signal. On top of the hill, far over the steppe, one small warm light.
- Player line: "Hey. Somebody's up."
- Arman: "Village's empty, huh? Somebody forgot to tell them."
- The player blinks the bike lamp (L) or a torch (F). 1.2 s of nothing. **The light goes down and up, once.**
- Cheering, in voice chat too *(guess: the best shared moment before the locusts)*. Then, after 3 s, by itself, it blinks again, slowly: once for every rider. Alone: two. Four players: five.
- Arman: "One each. See? Manners."
- Then he says nothing for a breath. "...Huh." He has seen this light before (3.5).

It is friendly, and nothing in the picture says otherwise. Later it is the worst thing they did: they told the farmer that they are coming and how many. In the barn a mug with a name stands there for each of them (that is so today; now there is a reason).

**(b) The house that goes dark (3.5 h).** At the end of the old road, 9 m to the right, stands the village house with lit windows that is on the map already, behind a gate of sheet iron.
- Arman: "Cup rules. It knocks." Whoever has the Cup, or anybody, presses E. The iron booms.
- 2 s of nothing. Upstairs the light goes out. 1.2 s. Downstairs. 1.5 s. The lamp in the yard. Then, close behind the gate, a bolt slides **shut**.
- "...They're home." "So why'd they turn it off?"
- The next blink of the eye is the cut: 23:26.

**The pair is the point.** The near house is afraid and refuses. The far light is kind and answers. The players choose the kind one, and that is the trap. One new line at the farm's fence closes it: "Every house out here goes dark when you knock. Why's his still on?"

- **What can go wrong:** nobody blinks for 8 s: Arman does it with his camera lamp. Nobody knocks for 6 s, or they ride past: the windows go out one after another as they pass. A hill or fog hides the light: it is drawn over the fog like `FarmAhead`, and the view must be checked by screenshot before anything is built (package 0).
- **Solo / four:** solo two blinks, four five. At the gate one knocks, three stand in the road and watch the windows.
- **Network:** the host counts the riders and sends one message with the start; every machine plays the blinks. The windows are one message each.
- **Files:** new `far_light.gd`, `dark_house.gd` *(proposed names)*, using `LanternGlow.round_glow` with the lantern's own colour, `MeshCut.take` for the panes (`village_n_window_lit`, `village_s_window_lit`), sounds `bolt_scrape`, `lamp_out`. Changed: `riverside_story.gd`, `riverside_road.gd` (the cut about 40 m further on), one line in `farmstead_story.gd`.

### 3.5 Tuesday (3.5 h) **[OWNER]**

**The question of the chapter:** what does Arman not tell them? Three beats, no more.

1. **The cut confession.** Steppe, after the moo and "Relax, it's just a cow." He rides beside you, not in front. "Okay. My turn. Don't laugh. On Tuesday I—" The fence groans. He never finishes: the locusts come.
2. **He takes it back.** In the dead silence after them somebody asks: "What were you going to say?" "...Later. In the village."
3. **The camera finishes the sentence.** After the last tape the camera falls back into its list, and the folder **15.08** opens by itself. 15 August 2006 was the Tuesday. Two photos that are in the game today: 22:58 "The tree. Everybody says it happens near the tree." and 23:26 "Lights in the corn. There is no village here."

Three lines at most: "That's Tuesday." / "That's the light. That's *our* light." / "He was here. Alone."

It explains his "...Huh." on the hill, and the cut to the steppe showed the same time, 23:26. Nobody says that; whoever sees it owns it.

- **What can go wrong:** fast riders reach the fence before he speaks. The confession hangs on metres, latest 25 m before the groan. If nobody asks in the silence, he says nothing and beat 2 is left out.
- **Solo / four:** the asker is whoever stands nearest; solo it is the player's hero.
- **Network:** `TapeCircle` already sends every key of the shared camera; the host presses "back" and "open" itself.
- **Files:** `steppe_story.gd`, the talks of chapter 1, `ch1_script.csv`, `tape_circle.gd`, `camera_files.json` (only read).
- **Hours:** ride and lines 1.5, folder 2.

### 3.6 First extra: his wrist (6.5 h) **[OWNER]**

**What happens.** The span goes, all run, Arman is last. He falls on his belly over the edge: head, shoulders and one yellow arm. Behind his face the road folds into the river. "HAND! GIVE ME YOUR HAND!"
- Hold E for 4 s. The view is pulled down, the sleeve stretches, the seam tears a little. A second player makes it 2 s.
- He sits on the road, breathes. "...Okay. I owe you my life. And one Fanta."
- **He can never die.** Nobody in 6 s: he climbs out alone. "No, no. Don't everybody rush."
- **Payoff:** in the basement he hangs by one wrist on a chain. The same wrist. Nobody mentions it.

Files: `bridge_collapse.gd`, `road_friend.gd` (the clip `climb_ledge` exists on him), sounds `jacket_catch`, `jacket_stretch`, `jacket_tear` exist. Network: a host value 0 to 1 and who holds. It is not in the core only because the bridge works today and the ride does not. It is the first thing to add, and it enters the core if the Cup fails.

## 4. Small things that support them

In the core (their hours are inside section 3):

| # | Thing | Where |
|---|---|---|
| 1 | **The cut is a hit.** Black falls exactly on the CLANK | 1:32 |
| 2 | **"...Not now."** After the scream you hang the Cup on him as always. He takes it off and gives it back. The first rule that breaks | 4:35 |
| 3 | **The tick that stops.** Old road, he rides behind you, tick, tick, tick, nothing. You look back: empty road. CLANK from the other side. "HA! Never stop listening!" For ten seconds he is himself again. It is also the best advice of the game | 6:10 |
| 4 | **"Told you your tyre was flat."** | thorns |
| 5 | **Right ear.** After the tape the whistle comes once more, not from the camera but from the world, on the right, far. One time, no line | tree |

Extras, each on its own:

| # | Thing | Hours |
|---|---|---|
| 6 | **The water.** After the fall three seconds become a place: planks turn in the current, a bicycle bell from below rings once as the last beam settles | 3.5 |
| 7 | **Scarecrow for the lovers.** At the bench: lights off, roll past without a sound. Success: they never notice. Failure: Karina waves. The same act is the bus stop later | 2 |
| 8 | **"First light owes me."** At the bus stop somebody says "Same bet. First light owes me." Afterwards "...Who lost?" "Nobody." | 1.5 |
| 9 | **Lamps for the first rider.** The park lamps wake one by one before whoever leads, not before Arman | 2 |
| 10 | **The last light behind.** From the hill the sign of the station goes out letter by letter | 2 |
| 11 | **"Time me."** Arman starts the timer of the camera on the downhill; his record of last week stands in the camera | 1.5 |
| 12 | **Under the window.** Whoever looks behind the toilet sees the scratches start at two metres. "I was standing right under it." | 3 |
| 13 | **"How many of you?"** The cashier asks before he opens the till and chalks the number. Only the number; no plot about him **[OWNER]** | 2.5 |
| 14 | **Falls that cost nothing.** Skid with the brake, grass felt in the bar, a tumble with a thud and laughter, no damage to rider or bike | 3 |
| 15 | **Four heroes, four mouths.** Two short lines per hero when the Cup is hung on them or taken off. The four stop being one person | 1 |

## 5. Beat sheet

Times are targets *(guess until measured)*. "Four" = minute at which the same beat starts with four players.

| Solo | Four | What happens | Question in the head | Feeling |
|---|---|---|---|---|
| 0:00 | 0:00 | black, a mug clatters on concrete, beep, "You recording?" | what fell? | curious |
| 0:04 | 0:04 | picture; the mug rolls against your shoe; feet free; heroes are introduced while walking | what is this thing? | at home |
| 0:20 | 0:32 | "Nobody wants the Cup." He ties it on your bike. First piece of the plan | why not? | a grin |
| 0:36 | 0:52 | in the saddle, rule and stake, two rings | how do I get rid of it? | itch |
| 0:44 | 1:00 | **round 1**: sprint, bank, crest, dirty trick | can I catch him? | play |
| 1:06 | 1:24 | the couple on the bench, a palm over the Cup | who are they? | calm on purpose, 14 s |
| 1:20 | 1:38 | side by side, "back before midnight", the cousin; "...ten minutes to the—" CLANK | he got me! | outrage |
| 1:33 | 1:52 | 21:40, black road, **round 2** by ear; the ring is answered; the bridge is seen | where are they? | playful fear |
| 2:06 | 2:28 | the shop: tape, purse, note "I count everything" | what do we buy? | greed, unease |
| 3:22 | 3:56 | caught, pay, "Go home." | what does he know? | shame |
| 3:48 | 4:22 | toilet door: knock knock, knock knock, **one** knock | why one? | giggle, then not |
| 4:12 | 4:46 | scream, he runs out, you look in: nothing | is he joking? | doubt |
| 4:24 | 5:00 | back to the bikes, "...Not now." | is he all right? | the first cold |
| 4:42 | 5:18 | the fence by hand, CLOSED rings, "For the way back." | should we? | a small crime |
| 4:52 | 5:30 | the bridge on foot, planks | will it hold? | held breath |
| 5:12 | 5:52 | it goes; run; look 4 s; 3 s of water | how do we get home? | shock, silence |
| 5:28 | 6:08 | the hill: a light; blink; it answers; "One each." | who is that? | hope |
| 5:52 | 6:34 | roll down without pedalling, the sign on the way | how fast can I let it go? | wind |
| 6:04 | 6:48 | old road, the tick stops, CLANK, "HA!" | where is he? | laughter, for the last time |
| 6:20 | 7:04 | the house: knock, three lights out, a bolt | what are they afraid of? | cold |
| 6:42 | 7:28 | cut in the middle of the bolt: 23:26, steppe, the moo at 2 s | a cow? here? | alone |
| 6:58 | 7:44 | "On Tuesday I—" | what on Tuesday? | close to him |
| 7:03 | 7:49 | the fence groans, by metres | what is that? | no more jokes |
| 7:13 | 7:59 | **the locusts** | | |
| 7:28 | 8:14 | dead silence. "Take it off." | | |

Longest time without anything asked of the player: 14 s at the couple, by intention. After the bridge at most 16 s (old road, with the tick to listen to). Limit 25 s. All of it is a target until package 7 measures it.
Length: solo as today (about 7:28), four about half a minute shorter than today (about 8:45). Denser, not longer.

**Budget of words.** While the hands play: 40 letters a line at most, one line in 6 s. Otherwise 84. Arman asks for something at most once in 25 s. No line carries information that is needed later and heard only once: groups talk over it, so the thing itself must show it.

## 6. Chains

| Chain | Plant | Use | Twist | Payoff |
|---|---|---|---|---|
| **The Cup** | rolls to your shoe 0:04 | rounds 1 and 2 | "Not now."; then "HA!" | after the swarm: "Take it off." He hooks it on his own belt: "Cup goes first. That's the rule." It **ticks away into the fog**. On the tape it ticks until the whistle. In the corn a sack clinks at every second step of the farmer. In the barn, on the crate behind the empty sack, a row of mugs with names (in the game today). The last one, ARMAN, is wet inside. New: it is dented and has a cord |
| **Quiet speed** | under 3.2 m/s the Cup only ticks | hiding with it at night | the tick that stops | the hunt by ear in the corn has the same number |
| **Two knocks** | river | night, toilet | one knock | two knocks on bark; then none |
| **The light** | far light answers | "One each." | near house goes dark | "THERE'S LIGHTS — A FARM!" (his line today); "Why's his still on?"; the lantern in the yard has the same colour; a mug for each |
| **Tuesday** | "...Huh." on the hill | "On Tuesday I—" | "...Later. In the village." | folder 15.08, 23:26: our light |
| **Goes in first** | the stake 0:36 | "Cup rules. It knocks." | he takes the Cup himself | he goes in first |
| **The hand** (extra) | the bridge | "I owe you" | | one wrist on a chain |

**Budget of payoffs.** One spoken payoff per place. The tree is the danger: five chains end there. Order, with air between them: humming cut, ring without answer, his things, tape with the tick and the whistle, folder, three lines, phones, run. No line mentions the Cup at the tree. Only the ear knows.

**Nobody explains the mug.** It says *Arman was here*, and beside it lies the bloody cloth. Whose blood it is they learn in the basement, as decided. No line about the Cup in the barn: whoever has carried it for ten minutes knows it.

## 7. Cut or shortened

| Out | Saves (solo) |
|---|---|
| black and title card at the start (the title moves to 21:40) | 5 s |
| locked feet, plan in one speech | 11 s |
| the nag every 11 s, repeated "Wrong way", three calls of 15 s at the toilet (worst wait today 70 s, new 12 s) | up to 58 s |
| the second half of the river talk (S2_EYES, S2_TIED, S2_SKY, S2_EAT). Stay: the cousin, "before midnight", the cut sentence | about 15 s of reading |
| standing after the toilet | 10 s |
| Arman drags the fence | 5 s |
| look, talk and filming at the gap one after another | 12 s |
| pushing up, standing at the sign | 18 s |
| fade "Evening" | 6 s |
| on the steppe S8_HERD, S8_FOG, S8_NOT_FAR. "Not even insects" stays: it is the last line before the groan if he has not spoken yet | 8 s |
| the drone under the sunset: only river, tyres, chain, bell | |

**Not touched:** the couple's lines, the wave, notice 0417, the dog, the shop, the limbs at the window, the fall of the bridge, the bus stop, the humming, the silence after the swarm.

## 8. Build order

Each package can be played and judged alone. Stop after any of them and the chapter is better than before.

| # | Package | Hours | What the owner can feel afterwards |
|---|---|---|---|
| 0 | **Measure and look.** Today's timeline of a passive bot and a playing one; four screenshots: far light from the hill, the lit house from the road, the station from the far bank, the farm over the corn | 1.5 | nothing new, but it is known whether 3.4 can be seen at all |
| 1 | **Nobody waits** (3.1) | 7 | the same chapter without standing about |
| 2 | **Cup, grey box.** A plain cylinder, Shift, left mouse, Arman flees. **Gate:** the owner plays it for five minutes | 2 | is it fun? yes or no |
| 3 | **The Cup, complete** (3.2, small things 1-4) | 11.5 | the ride is a game; friends shout |
| 4 | **Two means "I'm here"** (3.3, small thing 5) | 2.5 | the tree hurts |
| 5 | **Two lights** (3.4) | 6.5 | after the bridge comes a question, not a road |
| 6 | **Tuesday** (3.5) | 3.5 | Arman is missed |
| 7 | **Proof** (section 11), two copies, late joiner, saved game | 0.5 + tests inside each package | |
| | **Core** | **35** | |

**The gate.** Pass = the owner grins or wants a second round within two minutes, solo. If not, one hour of tuning and one more try. Then **Plan B**, for the same 11.5 h: his wrist (6.5), Arman rides beside you and talks to you by what you do (3), lamps for the first rider (2). Mug and belt tick stay as a sound of his from the first second, so the chain to the farm still works. Stake and knocking go to "who's last".

**After the core, in this order:** his wrist 6.5; the water 3.5; falls that cost nothing 3; four mouths 1; Scarecrow 2 and "First light" 1.5; the rest of section 4. For the main menu and lobby (stage 8 of the plan): the camera lies in the grass at the steppe with the far light behind it (5), and the Cup stands on the lobby's table: E flicks it, everybody hears who (1). All extras together about 35 h.

**State that must survive** a checkpoint, a late joiner and a leaver, as flags of the host: who has the Cup, whether the light answered, whether they knocked, whether he began "On Tuesday". Without a flag the later line is simply not said. Somebody away from the keyboard: Arman never leaves the Cup on them for more than 20 s, and the existing `TeamPatience` brings them along.

## 9. Questions for the owner

1. **One game of tag for the whole evening,** with about ten new short lines for Arman? *Advice: yes, after you have played the grey box. It is the only idea that makes the W key a game.*
2. **May the farmer's lantern be seen, and answer, before the locusts?** Far away, friendly, nobody knows whose it is. *Advice: yes. It gives a reason to go on after the bridge, and a reason to shiver at the farm.*
3. **May the lit house go dark when they knock,** and one line be added at the farm's fence? *Advice: yes. No person is seen, no voice heard.*
4. **"On Tuesday I—", the folder of 15 August opens itself, three new lines after the tape?** *Advice: yes. The photos are in the game; today almost nobody will find them.*
5. **May the wet mug ARMAN at the farm be the Cup?** Sharp players will guess at the farm that he was there. *Advice: yes. The mug with his name is there already; now it means something.*
6. **May the plan be split into three pieces, the forced look at the bridge shortened from 7.6 to 4 s, and the cards "title" and "Evening" be moved or dropped?** *Advice: yes. This is where the boredom sits.*
7. **First extra: Arman hangs at the broken bridge and you pull him up by the wrist?** He cannot die. *Advice: yes, right after the core.*

## 10. Put aside, and why

| Idea | Why not now |
|---|---|
| Old woman at the window warns them ("Lamp. Off.") | well liked by the judges, but she tells what the house now shows, and costs 2 h more. Could be added to 3.4 later |
| "...LEFT!" shouted by Arman | good in itself, but a second game of reaction beside the Cup |
| Police patrol, hide from the headlights | 6.5 h for the same lesson as Scarecrow and the bus stop; traffic is not in sync between machines |
| Hold the toilet door, a third knock | kills the one knock |
| Secret messages per player | no sender for them exists; a second secret beside Tuesday |
| A file you can delete, menu that changes, fast-forward | games about the camera, not the ride. For the menu stage |
| Receipt numbers, plot of the cashier, betting tab, radio, rattle | more to read or to count, nothing for the hands |
| Slips of the tongue as a quiz | groups do not hear them; one "...Huh." is enough |
| Recorded laughter of the players | privacy |
| The light starts to move towards them | says "enemy" too early and spoils the rescue at the farm |
| Beetles in a jar, ice cream, finds by the road, bot partner, quotas | refused by the owner |

## 11. Checks: not boring any more

By machine, before and after:
1. **Passenger against player.** One bot holds only W, one plays. Today their logs should be nearly the same *(guess from A1; package 0 measures it)*. Target: at least 8 differences, and the passenger still reaches the locusts.
2. First free step at 5 s at the latest, first answered key at 10 s.
3. Longest gap without a demand: 25 s at most, solo and four.
4. Own action of the player: from 26 % to at least 45 % of the time.
5. Black to the end of the locusts: solo 7:30, four 8:15 at the most.
6. A picture every 2 s: never more than 12 s without something new nearer than 5 m.
7. No two lines at once, no scolding in the first 30 s, letters per line within the budget.
8. Two copies with 100 ms and 200 ms delay: the Cup is never on two bikes, a hang that looked right counts.
9. Runs in which each thing is ignored: no ring, no blink, no knock, no Cup. Late joiner and loaded game at the bridge and at the tree. 60 fps on LOW stays.

By people, at the end:
10. **Silence meter:** with friends never more than 20 s without a voice, at least six laughs before the station.
11. **Honest exit:** at 21:40 ask "go on or stop?"
12. **The next day:** "Tell me what happened." If they say *the Cup*, *the light* or *he didn't answer*, it works. If they say "we rode to a petrol station", it does not.

**What nobody knows yet:** whether the Cup is fun (package 2), whether the far light and the house are seen from the road (package 0), how the hang feels with delay (package 3), and how the new sounds sound: knock on bark, tick and clank must be judged by the owner's ear.
