# D5. Everybody counts: a first half that keeps the bill

> **Кратко (RU).**
> 1. Идея: в этом мире **все считают**. Арман считает, кто кому должен, кассир считает товар, фермер считает людей. Весёлый счёт первой половины возвращается ночью чужой рукой.
> 2. Главная механика: **споры с Арманом**. Он предлагает, ты звонишь в звонок («спорим»). Проиграл: ты ему должен. Чёрточки маркером видны на пластыре на твоём руле. У дерева он тратит этот долг: «Ты мне должен. Так что за мной никто не идёт».
> 3. Каждый спор учит охоте: катиться молча, ехать с закрытыми глазами на слух, гасить свет.
> 4. Магазин: каждому выбивают чек с номером. Те же номера потом висят у них бирками на запястье. На прилавке уже наколоты четыре старых чека.
> 5. После моста кассир кричит с того берега: «...НАЛЕВО!». Кто подошёл к краю, слышит всё: «НЕ НАЛЕВО!». А табличка показывает налево. Это закрывает самую скучную яму.
> 6. Каждый вечер другой: 5 споров из 9, другой товар кончился, другому пришла тайная СМС Армана. Игра помнит прошлые вечера. Маршрут и сложность не меняются. Всё вместе около 37 ч, первый набор 19,5 ч.

Date 2026-12-30. A design, nothing built or run. Code facts were read today or come from `A1`-`A3`. Hours are guesses. **[OWNER]** = needs a yes.

## 1. The concept

**Three people keep count tonight.** Arman counts favours, because he likes them. The cashier counts goods, because it is his job. The farmer counts heads, because his herd is gone. The marks are the same: a stroke, a number, a pointing finger. The player meets the first as a joke, the second as a nuisance, the third with a tag on the wrist.

Most of the third count already exists: mugs with names on plaster in Arman's hand, tags 0408-0411, a board where 0404-0407 are struck out and 0412 is Arman's nail (`herd_board.gd`), five chalk strokes per round on the barn wall that nobody can explain, the farmer who points "one, two, three, four". **What is missing is the friendly first half of all of it.** Borrowed: name strips on the bikes and the dark station (`B5`), the dog dare (`B4`), "the loser goes first" (`B2`), a till receipt (`a03`). New: a tab that carries over and is *spent* at the tree, numbers that return on the wrist, the shout, the memory of evenings.

What it gives the dull minutes:
- **Want:** I want him to owe *me*.
- **Do:** each stretch of road is a wager one can win or lose in 5-10 seconds.
- **Fear:** what I did is written down, and somebody will read it.

### Ten obvious ideas, and what became of them

| Idea | Verdict |
|---|---|
| Branching endings | Out. Too dear, and the story stays |
| A friendship meter for Arman | Out. A bar kills the feeling it measures |
| Collectibles; random encounters | Out. Eyes on the ground; scenery with dice |
| Errands for townspeople; goods as perks | Out. Chores; levelling |
| A race | Kept as one card of nine |
| Lore notes | Only four slips of paper, and they answer later |
| Karma for stealing | Out. Kept: somebody comes after you, in both cases |
| A new map every time | Out. People and stakes change, the road does not |

## 2. Timeline (solo; four players about 50 s more)

| Time | What | The player |
|---|---|---|
| 0:00 | Black, beep, "You recording?" No title card | |
| 0:06 | The pier. Chalk. "Count off, so I don't lose anybody" | **holds E, draws a stroke**; Arman introduces him while he does |
| 0:22 | Arman draws the fifth stroke across. The plan is spoken while everybody walks. A phone buzzes | feet free; reads the secret text, or not |
| 0:36 | Bikes. A strip of plaster with your name on the bar. Cousin's story, first third | rides, may pass |
| 0:52 | **Bet 1** at the crest: nobody pedals | rings, picks a speed, lets go |
| 1:06 | The couple. Rest: only river and wheels | rolls past quietly |
| 1:16 | **Bet 2**: eyes shut | holds a key, rides by ear |
| 1:30 | Cut in mid-word, 21:40 | |
| 1:36 | Lit houses over the road. You ring. **A window goes dark** | rings again, of course |
| 1:50 | The broken bridge is seen. Tape, money | |
| 1:58 | **Bet 3**: lights off to the next lamp | F, rides blind for 5 s |
| 2:10 | Shop. Four old slips on a spike. One thing is sold out tonight | shops, reads, argues |
| 3:15 | Caught, till, **receipts** | pays, or keeps quiet about something |
| 3:45 | "One minute. Time me." | starts the phone's stopwatch, peeps |
| 4:10 | Scream, empty room, all of it said while walking out | looks |
| 4:28 | He squares the tab on your strip: pop, squeak. **Bet 4**: past the dog | sneaks |
| 4:45 | **The cashier comes out after you** | runs, or turns round |
| 4:58 | Fence: two pairs of hands | holds E |
| 5:10 | "Losers first." Bridge, fall | pushes, runs |
| 5:38 | Silence. A torch on the other bank counts you. **"...LEFT!"** | goes back to the edge to hear, or not |
| 6:05 | Bikes at once. The sign: left. "He *said* left" | rides, argues |
| 6:20 | A lit house. You ring. **It does not go dark** | rings again |
| 6:35 | Cut; the title stands here | |
| 6:43 | Steppe. **Bet 5**: which one is the lie? The stroke stays half drawn | answers |
| 7:05 | Fence groans. Locusts, until about 7:22 | |

Longest stretch without a demand: about 14 s, on purpose, after the couple.

## 3. The ideas

All work alone, with Arman as the other side; *Solo* is written only where it differs.

### D5-01. The tab (whole evening) [OWNER: about 20 short lines]
Arman offers, at most five times an evening: "Bet you can't." **Your bell is the handshake.** No ring in 3 s: "Chicken," and nothing happens.
- You win: he owes you. At the next stop he pulls the cap off a marker with his teeth (*pop*) and squeaks a stroke on **the strip on your handlebar**.
- You lose: the stroke goes on **his** strip, with your letter.

No number on the screen. The tab is a thing on a bike, in front of your eyes on every ride. It is settled in only three places: the bridge (07), the thorns and the tree (13).
*Payoff:* his bike stays at the thorns with the strip on it: K, K, D. In the barn the mug carries your name **and your strokes**, exactly as many as tonight. Only five people knew that count.

### D5-02. Bet: nobody pedals (crest, 105-195 m)
"From the top nobody pedals. Farthest wins. And don't wake the lovebirds." From the painted line W must be let go. Hit the crest fast, stay off the grass, do not brake. Chains fall silent, the freewheels tick. If someone cheats and pedals at the bench, the couple's heads come up.
*Payoff:* in the corn, letting go of W is the fastest way to be quiet (the limit is 3.2 m/s). These hands already know how far a bike rolls.
*Solo:* against Arman, who starts badly because he films. *Check first:* the slope is only about 2 %, so rolling must be tuned here.

### D5-03. Bet: eyes shut (river, 230-290 m)
"Shut your eyes and follow my wheel. Five seconds. I'll see on the tape if you peek." Hold a key: lids close from above and below. Not black: **orange, with the shadows of the poplars passing over it**. Every sound comes nearer: his tick ahead and a little left, the river on the right, gravel when you leave the path. You steer by ear. Opening the eyes loses; so does the grass.
*Payoff:* the key stays for the whole game. When she stands over the group in act three and the head comes down, shut lids halve the fear, and you hear the breath go from friend to friend. And closed eyes keep their sight in the dark when a friend's torch comes on (the game already takes night eyes away in a third of a second).
*Solo:* the best version.

### D5-04. Bet: first light owes me (night road, between two lamps)
"All lights off till that lamp. First light owes me." F kills everything in the saddle, as now. Five seconds of black; only his voice: "Kira, that's my wheel. That is my *wheel*."
*Payoff:* the scene at the mosaic bus stop is already built. Its order becomes **"Same bet. First light owes me."** The team goes dark laughing. Then the lamp dies that nobody touched. "...Who lost?" "Nobody."

### D5-05. The bike keeps it (park to farm) [OWNER: bikes stay whole; this only rattles]
Falls in the park become possible and cost no health and no repair. But the first real crash bends a mudguard: *clack, clack, clack*, once per turn of the wheel, all night. Everybody knows who is coming. A roll of tape silences it: E for three seconds. At the thorns the team has tape anyway. A second roll (100) buys silence already at the station, so the shop gets its first **choice with a reason the player can hear**.
*Payoff:* after the swarm no insect is left, and the clack is the loudest thing on the steppe. Unfixed in the corn, it never kills: it only adds to the hunt's existing noise score (`_score`), so she bends over *that* player longest.

### D5-06. The houses hear us (night road, 0-110 m) [OWNER: hints that people here know something]
Left, over the highway, about five lit windows. Ring, crash or shout: 0.8 s later the nearest one goes dark. Ring again: the next. Players will turn off the whole village. "They hate us." In the shop one may ask: "Why'd they all switch off?" The cashier does not look up: **"Because you rang."**
*Payoff:* in the corn the players hear something, put out their lights and hold still, and they are the window. No animal, no cow; the dull reason is noise at night.
*Check:* whether single windows of the artist's houses can be switched; else own small panes.

### D5-07. Losers first (bridge)
At the hole in the fence he reads his strip: "Kira owes most. Losers first. Winners at the back, like kings." Nobody is forced.
*Twist:* the pier goes when the first is near the far edge. **The winner is last, on the part that falls.** Winning was the bad place. "I hate your bets!"
*Solo:* if you lost you lead; if he lost, he goes ahead, pushing his bike and talking too much, and you have the breaking deck behind you.

### D5-08. Keep the receipt (shop) [OWNER: may the numbers match the farmer's tags?]
On the counter a spike with four yellow slips. E pulls one near: 0404 "rope, water". 0405 "batteries". 0406 "1 juice, paid in coins". 0407 blurred: "1 tape". After the payment the printer chatters and he tears off one for each: "One each. I count everything." **Timur 0408, Alina 0409, Danil 0410, Kira 0411, Arman 0412.** The slip goes into the backpack.
*Payoff:* on the farm the hero wakes and looks at the tag on the wrist: 0410. If the slip is in the bag: "...That's my receipt." On the board: VET, POSTMAN, ASEL, NO NAME. The coins were Asel's. Nobody ever says whether the cashier knows.
*Solo:* 0408, then 0412. "What happened to nine, ten and eleven?" "Nothing yet."

### D5-09. "That all?" and the man who comes out (station, 4:45) [OWNER: a real theft; the cashier leaves his shop]
Being caught with the tape stays. But at the till he asks once: "That all?" Whoever still has something in the bag may put it down or say nothing. Then the shelf is counted, and **he always comes out**, along one path, in one of two moods:
- *Somebody lied:* the door bangs, a torch jumps: "HEY! ONE SHORT!" Arman: "Go go go!" Bikes, a stuck fence, two pairs of hands. If he reaches you he takes it back out of your bag, panting: "Count better." Nothing worse.
- *All honest:* he walks, one arm out, not calling. Worse, somehow. "You forgot this." A bottle of water. "On the house." He sees the open fence and stops smiling.

Both end with him behind them on the near, solid part of the deck, shouting that it is closed.
*Payoff:* 10 and 11. Either way one thing is free, so neither side is the stupid one.

### D5-10. "...LEFT!" (after the fall) [OWNER: a warning from an adult]
Three seconds of water. On the other bank a torch, and the cashier behind it. The beam goes over them one by one, and stops at the fifth. Then he shouts, in small broken letters: **"... ... LEFT!"** Arman, waving: "He says left!" He shouts it twice, six seconds apart. Whoever walks back towards the edge gets more (the couple's lines already fade by distance). About 4 m from the edge, still safe: **"DON'T ... LEFT!"**

Then the sign: VILLAGE, left. One heard it, three did not: a real quarrel in voice chat. The story goes left all the same, because the other way is blocks and darkness.
*Payoff:* after the tape one hero says, "He was yelling *don't*." If nobody went back to listen: "What was he yelling, back there?" It works in Russian too: «...НАЛЕВО!» / «НЕ НАЛЕВО!»
*Solo:* you alone know, and Arman does not believe you. It fills the 92 dead seconds with one question and costs about 25.

### D5-11. The light behind you (gap to bus stop)
What the shop saw decides the last light of the town. Lied: roof, sign, windows, three clunks over the water, black (`B5`, 15). Honest: he goes in and **leaves the sign on**. On the steppe a small green point stays behind you, the only kind thing out there. When the lamps die at the bus stop, it goes last.
*Payoff:* one line if anyone looks back: "He left it on for us." The farmer's diary knows the other sort: the light is burning, *so* they come.

### D5-12. The house that does not go dark (old road) [OWNER: a second empty house]
9 m from the road, lit on two floors. By now every hand rings at a lit window. **Nothing happens.** Again: nothing. "Maybe they're deaf." The door stands open. One rides on faster without knowing why.
*Payoff:* it answers the cousin's line, "the doors were wide open", and plants the farm's rule: out here a lit window does not mean somebody is home. The farm draws them in with exactly such lamps.
The picture must cut 5 s later than now.

### D5-13. He spends it (thorns and tree) [OWNER: three variants of his last lines]
At the thorns, if he owes you, he kneels at your wheel first, does the first three seconds of tape and wipes a stroke off with his thumb: "Don't tell them I'm nice." Then he goes, and the last sentence follows the tab:
- You owe him: **"You owe me one, Kira. So pay up: nobody follows me."**
- He owes you: **"I still owe you one. Back in a minute."**
- Even: the line as it is.

Whoever tries to follow is turned round by the fog as now, but his voice says: "Kira. We had a deal."
*Payoff:* players agreed to it themselves, with a bell, at sunset. In the basement one line: "I still owe him." / "He still owes me one."

### D5-14. "One minute. Time me." (toilet and tree)
He says "One minute" in both scenes already. Add two words and a key: E starts the stopwatch on your phone. At the toilet the scream comes at 25 seconds. While they laugh at the empty room, a pocket beeps: one minute. A nothing.
*Payoff:* at the tree: "One minute! Time me!" E, out of habit. The humming breaks off. Work goes on. Then, in the dead fog, **the pocket beeps** (the host fires it two seconds after the hum has stopped, whatever the clock says). Everybody looks up.
If nobody pressed E, the hero says: "It's been a minute."

### D5-15. "You KNEW?" (phone, one player only) [OWNER: text]
At 0:25 one random phone buzzes. Arman: *"Dont tell the others. I was out there tuesday. Alone. If I chicken out, push me."* Keys: 1 "ok", 2 "why??" (*"later"*). The others got harmless ones: "bring the pump". Tell, or keep it? After the scream he looks at exactly this player.
*Payoff:* in the camera, after the tape, the photos of 15 August come up: the tree, lights in the corn. "He was here on TUESDAY?" Then only that player sees a key: **E, "I knew."** The hero says it aloud. Or he presses nothing, and the last page tells on him: *Danil knew.*
(`B1` has four contradicting texts; I want one true secret and one confession. Build one of the two.) 15 August 2006 was a Tuesday.

### D5-16. Five strokes (pier, and every later evening) [OWNER: the game remembers]
Each draws one stroke, Arman the fifth across the four. The chalk sound exists. Solo: he draws the missing ones: "For those who couldn't come." On the host's second evening there is **an older, faded five beside it**, and its fifth stroke is rubbed away. On the third evening two. Nobody mentions them. And slip 0407 on the spike, NO NAME, lists **what this host's last team bought**.
*Payoff:* on the farmer's wall there are fives too, dozens of them.

### D5-17. The evening's deck and the last page
The host draws once: 5 bets of 9 (also: the lower line through the poplars, last one to the fence, hands off, past the couple unseen, past the dog in soft pedalling), one sold-out item, who gets the text. **No draw may change the way, the length or the difficulty.** After the farm, beside the existing results, a torn page in Arman's hand with only true things: "Kira owes me 2. Danil sounds like a kitchen. Timur put the water back. Alina knew. *I owe Kira 1.*" That line stays open.
*Payoff:* a picture to send to friends, and the reason for a second evening.

## 4. The rule that holds the chains

At most one payoff per scene speaks aloud. The rest is only there to be seen: strokes on a mug, a green point, a window. Otherwise the player hears the machine.

## 5. What to cut

| Cut | Saves |
|---|---|
| Title card at the start (moves into the cut to the steppe, replacing "Evening") | 4 s |
| Locked feet for the plan; the lens tour one after another (it runs while they draw) | 13 s solo, about 30 s in four |
| "Don't fall behind" every 11 s, "Wrong way", braking whoever leads on the river | nerves |
| Second river talk: only its last sentence stays | room for bet 2 |
| Standing for "nothing in here" | 10 s |
| Watching him drag the fence | 8 s |
| Forced look back stays, but the four lines and the filming run under the torch and the shout | about 15 s |
| Talk standing at the sign: from the saddle, rolling | 13 s |
| Horror drone at sunset | calm |
| **Not cut:** couple, notice 0417, dog, limbs, silence after the swarm | |

## 6. Order and cost

| Package | Ideas | Hours |
|---|---|---|
| **First** | 01 (4), 04 (1), 07 (1), 08 (2.5), 09 (4), 10 (2.5), 13 (2), 14 (1), 02 (1.5) | 19.5 |
| Second | 03 (3), 06 (2.5), 11 (1), 12 (1), 15 (2.5) | 10 |
| Third | 05 (2.5), 16 (2), 17 (3) | 7.5 |

All of it is about 37 h, over the 30 planned: the first two packages fit, the third is for later. The cuts of section 5 are not counted here. **If only five: 10, 01 with 13, 08, 14, 04.** 01 and 13 are worthless without each other.

*Base for everything:* one small store on the host of about 12 facts per **hero** (not per connection), saved with the checkpoints, sent to late joiners. `B3` and `B5` ask for the same store: build it once.

## 7. Doubts

- **The dead must not be a bookkeeper.** If Arman talks of debts more than about eight times, he gets tiresome. The strokes should do the talking.
- **Losing must stay funny.** No bet costs goods, health or time.
- 08 and 16 hint that cashier, farmer and earlier evenings belong together. It must never be explained; without the hint, 08 loses its sting.
- 10: an adult says "don't" and the game leaves no choice. That is honest only if the other way is visibly shut.
- 09 changes three scenes that work (till, exit, fence). It is the riskiest item for bugs with four players. Fallback: only the honest version.
- `B1`'s "two truths and a lie" is my bet 5; I add only the half-drawn stroke. It counts as text inside 01.
- Not checked: rolling distance from the crest, switchable windows, a free key for the lids, whether the cashier can walk so far, the view from the far bank to the near edge, the look of the lit house from close by.

**Test:** `B7`'s passenger bot against a playing bot. With the first package I expect at least eight differences at the locusts that a character names or a thing shows.
