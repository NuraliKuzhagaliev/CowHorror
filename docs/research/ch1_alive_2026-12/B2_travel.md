# B2. When the road itself is the game

> **Кратко (RU).**
> 1. Поездка интересна не от событий вокруг, а когда у неё есть маленькое умение, которое можно сделать хорошо или плохо, и кто-то на это отвечает. У нас на велике всего этого нет: обогнать нельзя, упасть нельзя, махнуть рукой нельзя.
> 2. Основа: рывок на педалях (Shift), отдых за чужой спиной и право ехать впереди Армана. Без этого остальные идеи останутся декорацией.
> 3. Парк: поливальная машина с радугой, «смотри, без рук!», камера срывается с багажника Армана и её надо поймать на ходу, гонка до конца дорожки, где проигравший первым идёт по мосту.
> 4. Ночь: попросить дальнобойщика посигналить, и его фары на секунду показывают разбитый мост. На вопрос Армана отвечают рулём: слева «верю», справа «врёшь».
> 5. Степь до саранчи: ехать тихо, чтобы сверчки не смолкали (это правило будущей охоты в кукурузе), и звонком предупреждать о ямах. Звонок, на который Арман отвечал всю дорогу, у дерева остаётся без ответа.
> 6. Разговоры должны уметь прерваться и продолжиться. Сейчас новый разговор просто стирает старый. Всё работает и в одиночку: роль друга берёт Арман.

Date 2026-12-30. Built on `A1_now.md`, `a07`, `r12`, `coop_toys_travel.md`; I repeat only what I correct.
Marks: **[opened]** I opened the page (a small model reads it to me, so wording is mostly mine); **[snippet]** seen only in search results; **[code]** read in the repository; **[guess]** mine. **[OWNER]** needs a yes. Nothing was run.

## 1. What our bike can do today [code]

| Fact | Where | Meaning |
|---|---|---|
| Players' top speed on the story rides is 6.0 x 1.08 = 6.48 m/s; Arman may go 8.5 | `riverside_road.gd:412`, `ride_lead.gd:13` | he cannot be passed |
| 12 m ahead of the last rider you are slowed, at 30 m stopped | `ride_lead.gd:34-35` | leading is punished |
| A crash into a wall needs 9.0 m/s | `vehicle.gd:27` | **on these rides nobody can crash into anything**, only into each other |
| Shift does nothing on a bike. S already brakes, and Space brakes too | `vehicle.gd:663-665` | two free keys: Shift and Space |
| Waving is refused in the saddle | `hand_signals.gd:47` | friends cannot greet each other where they spend the most time |
| One-handed balance (lean, steer against it, foot down for 0.9 s) works | `bike_balance.gd` | a finished skill nobody meets |
| The path is 3 m wide with 55 torn patches. It climbs 1.6 m in the first 120 m or so, then falls for about 120 m | `docs/ASSETS_riverside.md:255`, `riverside_kit.gd:22` | **the map already has a hill**. The slope is under 2 %, so the slope rules hardly change the speed |
| A new talk erases the running one | `conversation.gd:36` | no conversation can be interrupted and picked up |
| Every peer drives its own city cars | `city_traffic.gd:4` | a car that matters needs a start signal from the host |

Correction to the brief: of the 470 m on the steppe only the **first 174 m, about 27 s**, lie before the locusts (`locust_swarm.gd:16`, start at x = -300). The rest is a good designed silence. Put nothing there.

## 2. What other games do

**Verbs**
- *Wheel World*: boost is earned only by drafting, near misses and getting air [opened, W1]. Riding close to others and to danger is the fuel. Ringing the bell at a passing cyclist starts a race [snippet].
- *GTA V*: sprint on a bicycle is its own key on PC; on PlayStation one taps X again and again [opened, a third-party key list, W2]. *San Andreas* has a hop that goes higher the longer the key is held [snippet].
- *Season*: pedalling sits on the triggers, and they resist more or less with speed and slope [opened, W3]. A keyboard cannot do that. Breath, chain and view can.
- *Lonely Mountains: Downhill*: harder side trails are shorter, and after a crash one restarts almost at once. A critic praised that there is no music, only the lonely biker's sounds [opened, W4].

**Friction and character**
- *Pacific Drive*: the team asked for things that are entertaining to do *from the driver's seat*, because other games automate them [opened, W5]. Quirks tie controls together, for example steering dims the headlights; combinations that block play are switched off [opened, W6].
- *Death Stranding*: weight and its placing change how one moves, and the way is a small puzzle. The same writer complains that it often becomes "turning off your brain" [opened, W7].
- *Easy Delivery Co.*: calm night driving, radio, snow piles that can flip the truck, a load that may fall out [opened, W8]. One clumsy load gives a quiet road a stake.
- *Jalopy*, the warning: a site that sums up Steam reviews counts "short, repetitive, and unfinished" 94 times, "charming and relaxing" 64 times [opened, W9]. Charm does not carry an empty road.

**Together**
- *Sea of Thieves*: no fixed roles, just walk up to a thing and use it [opened, W10]. The helmsman cannot see everything, so others must call directions [opened, W11].
- *PEAK*: a friend above can pull you up; a crouching friend is a step [opened, W12]. *Knights and Bikes*: healing is a high five [opened, W13]; getting on the bike makes a faint horse whinny [opened, W14].
- *Journey*: coming close charges the other's scarf; you can help, never hinder [opened, W15].
- *Over the Hill*: "just to reach a place at all, not how quickly" is the challenge; friends winch each other out [opened, W16]. *RV There Yet?* sells the winch, proximity chat, hats, grilling and smoking on one list [opened, W17].
- *Big Walk*: many puzzles block speech, so groups invent signals [opened, W18].
- *A Short Hike*: small games stand off the path to break up the hiking [opened, W19].

**Pattern.** A minute of travel holds when it has: (a) a body skill of 2-4 s, (b) somebody close enough to matter, (c) one object that can go wrong, (d) a signal that is answered, (e) a way to be ahead or behind.

## 3. Talk on a ride

**What others do**
- *God of War* (2018): more than 750 lines for the boat. Stories are built from many short clips. Leave the boat and a short ending plays, shorter than the exit animation; come back and Mimir goes on [opened, W20].
- *Ragnarök*: the game works out the time until the next possible interruption and takes a story that fits: "this will fit in 20 seconds" [opened, W21].
- *Firewatch*: the system grew from interrupt-heavy barks to longer conversations [opened, listing only, W22]; the player can interrupt at any time.
- *Twelve Minutes*: priority lists became unworkable. Better: each speaker knows that they were interrupted; polite ones wait, aggressive ones do not [opened, W23].
- *Red Dead Redemption 2*: after a crash the talk stops, then goes on with a linking line [snippet].

**Rules for us** [guess, built on the above]
1. **Fit.** `SpeechVoice.seconds()` knows the length of a line, metres left / 6.5 gives the time. Do not start a line that does not fit before the next event. The cousin's line (205 letters) takes about 9 s, or 56 m. Split it into three.
2. **Interrupt and return.** Three levels: *shout* (cuts at once: truck, strap, "Hole!"), *remark* (waits for the end of the line; `put_in` does that already), *story* (can be cut). A cut story keeps its place. When 1.5 s are calm, one of four short links comes ("So. The doors.") and the cut line is said again from its last sentence. After two cuts it is dropped, except for the hook of the village.
3. **React first.** What a player just did beats the script: foot down, overtaking, a bell, the wrong side. Two short lines for each, never the same one twice.
4. **Eyes.** Our speech is *read*. While hands are busy: at most 40 letters a line. Long lines only on a straight stretch with nothing to do.
5. **Distance.** Nobody within 15 m of the speaker: the story waits.
6. **No waiting.** No ride may stop because a talk is not over.
7. **Talk fills at most half of a ride.** The other half belongs to wheels, wind and friends.

## 4. How dense

Developer number: something every 10 s was not wanted, every three minutes was too long (Connell, open world) [opened, W24]. I found **no** source for a guided 60-second co-op ride. My rule, to be tested [guess]:

- A **demand** on the hands every 10-15 s (65-100 m), answered within 1 s.
- One **peak** per ride. Two peaks kill each other.
- One **rest** of 6-8 s with nothing, right before the peak or the cut.
- An event nobody can affect counts as zero. That is why a07's "event every 20-30 s" is not enough (A1, section 6).

| Ride | Time | Demands | Peak |
|---|---|---|---|
| Park, 323 m | 54 s | 4-5 | the camera slips |
| Night, 218 m | 36 s | 2-3 | the lorry |
| Steppe to the locusts, 174 m | 27 s | 2 | the locusts themselves |

## 5. The twelve ideas

Size: **S** = numbers and lines in existing scripts. **M** = a new small system with a network message and tests. New spoken words always need the owner.

### 1. Stand on the pedals (everywhere) - M - the base of everything
Hold **Shift**: the view rises 8 cm and rocks, the chain grinds, breath gets loud. 6.5 goes to 8.3 m/s for about 3 s. No bar on the screen: the breath is the bar. It comes back in 6 s, twice as fast **1.5-4 m behind another rider**, where the wind noise drops. So one *hears* the slipstream.
Arman's lead must give way in the park: he may be passed, "far ahead" begins at 25 m instead of 12, and he does not nag for the first 30 s. The picture changes too: no yellow back in the middle all the time.
*Solo:* one drafts Arman, and he drafts back. *Later:* the same burst in the chase. **Risk:** the chase and the hunt are tuned for 6.48; switch the burst per phase and test them again.

### 2. The water truck (park, 60-110 m) - M - **[OWNER]**
On hot evenings a street-watering truck rolls along the avenue. First a hiss from behind, then the low sun makes a **rainbow** in its fan of water, and the fan sweeps over the path. Three answers: burst out in front, brake and let it pass, or ride through. Wet: drops on the view for 4 s, dark clothes, shoes that squeak and leave prints in the shop, and one line of the cashier: "You're dripping on my floor."
*Good or bad:* dry or soaked, and everybody sees who. *Solo:* Arman gets soaked while showing how it is done; the lens is wet on his clip.
Why it earns its place: it is the only thing in the park that comes *at* you, and it quietly rehearses the locust wall (something wide crosses the way; you wait or run). The tanker is in the traffic fleet, the spray is particles. **Check first:** I did not measure how far the lane is from the path. Too far: lawn sprinklers.

### 3. "Look, no hands!" (park, from the crest at about 120 m) - S/M
Arman sits up, arms wide: "Best hill in town!" Hold **H**: a short press waves with one hand (so waving works in the saddle at last), a long one takes both hands off. The view opens, the wind grows, the freewheel sings. Now `BikeBalance` runs: small corrections with A and D. Five seconds is a triumph. Losing it is a wobble and a foot on the ground, never a fall.
Arman films over his shoulder (`BY_THE_RIVER` exists). At the tree the tape opens with **four seconds of this**: arms wide, sunset **[OWNER]**, as a07 proposed with the faces. *Solo:* he films only you, so the clip hurts more. *Teaches:* riding with a torch in one hand.

### 4. The strap (park, about 230 m) - M - the peak - **[OWNER]**
The script plants it already: "your camera's about to bounce off the back of your bike!" / "I tied it down tight! I'm a pro." Today nothing follows. Now the strap whips loose and the camcorder hangs from the rack and knocks: tock, tock. Ride up to 1.2 m beside his back wheel and press **E**. You have about 7 s.
- **Caught:** the hand closes on it. For five seconds *you* film while riding one-handed. Arman: "...I'm a pro."
- **Missed:** it skids along the path and spins. Somebody picks it up. A thin scratch stays in the corner of **every** later recording, also the last one.
The host takes the first hand. *Solo:* only you can do it, which makes it better. *Later:* at the tree you lift the same camera from the grass; your hand knows it. Script today: "whole with him, cracked at the tree". A scratch does not break that.

### 5. Last one to the fence (park, last 70 m) - S/M - **[OWNER]**
Arman waits until all are within 8 m, says "Three, two" and goes on two. The burst and his slipstream decide; he can be beaten by a good rider. The picture cuts in the middle of his word, as now: his boast, or his excuse.
**The stake is the bridge:** "You lost. You go first." It costs nothing and gives the bridge a social dread six minutes early. *Solo:* you against him; if he loses he does go first, pushing his bike and talking too much. The race itself is old (FUN_PASS); the stake is new.

### 6. The bell says something (all rides) - S
Arman rings *ding, ding-ding*. Ring the same back and he adds a beat, three rounds at most. The world answers: an echo under the bridge, the couple turn their heads, a dog behind the houses barks.
- Steppe, before the locusts: he rings, you answer, out of habit.
- **Repair at the thorns:** ring, and out of the fog he hums a little louder. After the humming breaks off, ring again: **nothing.** No line is needed.
- In the hunt it is a mistake that can be heard 25 m away (`BELL_RADIUS`).
This gives Arman his own sound and leaves the whistle to the farmer alone, as `r11` asked. The cow bell that answers from the fog (r12, number 23) should then come once, *after* his death, with one beat too many **[OWNER]**. *Solo:* full strength.

### 7. Hop and line (park, night) - M
Tap **Space** to hop 0.3 m; S stays the brake. The 55 torn patches rattle and cost a little speed: hop, weave or shake. Kerbs and a garden hose make the clean line worth finding. A hop at a bad moment gives a wobble. **Trap:** people will try to hop the thorns, so the thorns must lie 5-6 m deep, and a failed hop deserves its own line. *Solo:* a rhythm game against yourself; Arman notices a clean run.

### 8. Answer with the handlebar (night, 100-150 m) - S
"Hands up who thinks there's something out there. No, wait, hold your bars! Left side: you believe me. Right side: I'm full of it." Four seconds, everybody steers. He counts aloud and turns the lens on whoever is alone. No menu, no button, everybody sees it.
Remembered once: on the way back from the tree somebody says "You were on the left" or "You said he was full of it" **[OWNER]**. *Solo:* two short replies, both warm. *Teaches:* choosing a side of the way quickly.

### 9. Horn, please (night, 40-75 m) - M
Headlights swell from behind, a lorry comes. Arman pumps his fist in the air, as children do everywhere. **H** beside the lorry: you do it too. The driver answers with a huge two-tone horn, wind shoves the bikes a hand's width, and **his headlights sweep over the wrecked bridge for 1.5 s.** "Is that the bridge?" finally has a picture (A1 found that no bridge can be made out). Then his red lights go away and it is quiet.
*Later:* "we haven't heard a single car since the bridge" gets its meaning: that horn was the last grown-up of the night. Nobody waves: he passes without a horn, but the light still comes, so nothing important is lost. *Solo:* same. Needs a host-timed lorry and engine sound; cars are silent today.

### 10. A hand on the back (steppe start, also the old road after the bridge) - M
Come within 1.2 m beside a friend or Arman and hold **E**: your palm lies on their back, you pedal for both. They roll on at 7 m/s and get their breath back, yours goes. No physics link, just help with speed while both are near.
Arman is spent after the bridge: "Push me, I'm carrying the cinema." *Solo:* he does it for you once, unasked: a yellow sleeve from the left and the road goes easier. It is the only touch between you before he dies, and it fills a part of the 92 dead seconds of A1 (H1).

### 11. Ride softly, they'll keep singing (steppe, 20-80 m) - S
Crickets already fall silent round a rider. Make it a game with a rule: hold **Ctrl** (soft pedals exist, 2.8 m/s) and the choir closes over you, louder and nearer. Arman whispers: "Slow. Slower. Hear that?" Only in that softness the far moo comes, from a clear direction. Whoever races through gets it later and plainer, so the plant is never missed.
It teaches, as beauty, the **exact law of the hunt** (quiet riding is safe). And when the locusts have taken every voice, the player knows what is missing. Limit: about 25 m, else it drags. *Solo:* the best version.

### 12. "Hole!" (steppe, 80-140 m) - M
The embankment has broken edges and holes. Only the leader's lamp shows them, 10-12 m ahead; those behind see a back. So the leader calls: bell, voice or a swerve. A hole taken straight gives a hard clank, a wobble, speed gone. The lead changes by itself: whoever bursts to the front has the job.
*Solo:* Arman leads and calls two; then "Your turn, my lamp's dying." You lead; ring or swerve in time, or he hits it and swears happily. The next thing in the lamp is no hole: the fence begins to groan.

**In reserve:** crossing the highway to the station on foot-brake and nerve (cars brake already; it needs horns and engine sound); a tin can kicked from bike to bike.

## 6. One way to string them

| Park | s | What |
|---|---|---|
| 0-12 m | 0-2 | bell, answer; nobody nags |
| 12-60 | 2-9 | village talk, first part; free riding, passing allowed |
| 60-110 | 9-17 | **water truck** cuts the talk; laughing; "So. The doors." |
| 120-180 | 19-28 | **no hands** down the hill, second part of the talk |
| 180-215 | 28-33 | rest: only the couple speaks (the bench is near 195 m by a07's numbers) |
| 225-255 | 35-40 | "I'm a pro" - **the strap** |
| 255-323 | 40-50 | **race**, cut in mid-word |

This is the full load. If it feels crowded, take out the water truck or the race, never the rest. Much of the second talk (sky, midnight, "you didn't eat?") moves to the first metres of the night ride or goes.

**Night:** 0-35 m quiet talk; 40-75 the lorry and the bridge; 100-150 the vote; then turning in, with "tape" and "money" said *before* the shop's yard.
**Steppe:** 0-20 m a hand on the back; 20-80 crickets and the moo; 80-140 holes; from 140 on the insects swell. Tight at 27 s: soft riding adds about 5 s, so choose the hand **or** the holes for the first build.

## 7. Order, and how to know it works

1. Idea 1 with the looser lead, no nagging, waving in the saddle. Without it the rest is scenery.
2. Interrupt-and-return in `Conversation` (section 3). Five of the twelve need it.
3. Ideas 6, 3, 11, 8: small, they use what exists, and all pay off later.
4. Ideas 9 and 4: the two scenes people will tell friends about.
5. Then 5, 2, 12, 10, 7.

**If only five:** 1, 3, 4, 6, 9.

**Tests:** the bot logs key changes per 10 s on every ride (today close to none; goal at least 3); longest time without a demand under 15 s; the park ride not longer than now; every idea has a run where the player *ignores* it, and the story goes on; four copies agree about who caught the camera; the chase and the hunt pass with the burst switched off.

## 8. Doubts and gaps

- **Not confirmed:** talk that resumes in *Uncharted 4*'s jeep: three searches, no source. *Red Dead 2*: snippet only. Nothing usable on *Skate*, *Descenders*' makers, *Tchia*'s boat or *Bully*'s bike keys. Do not quote them as proof.
- Several interviews (Peak, Pacific Drive, Big Walk) were cut off or blocked, so I used wikis, store pages or other articles.
- Bike games for friends exist now (*Chained Bikes*, May 2026 [opened, W25]). A bike alone is no longer a novelty; *these friends* are.
- Motion sickness: rocking and wobble must obey the head-bob setting.
- Too many keys at once: teach Shift at the start, H on the hill, E at the strap, Ctrl on the steppe. One each, shown only when it is needed.
- All distances are read from code or computed. The feel needs the owner's hands, the sounds the owner's ears.

## 9. Sources (opened 2026-12-30)

W1 gamegrin.com/reviews/wheel-world-review · W2 bisecthosting.com/blog/gta-v-controls-guide-pc-playstation-xbox-keyboard-mouse-gamepad · W3 playstation.com/en-gb/games/season-a-letter-to-the-future/ · W4 en.wikipedia.org/wiki/Lonely_Mountains:_Downhill · W5 gamedeveloper.com/design/the-secret-sauce-of-pacific-drive-s-spooky-vibes-maintaining-your-car · W6 gamedeveloper.com/design/did-you-know-the-car-in-pacific-drive-has-a-soul- · W7 gamedeveloper.com/design/a-design-discussion-on-death-stranding · W8 gamegrin.com/reviews/easy-delivery-co-review · W9 vaporlens.app/app/446020/jalopy · W10 gamedeveloper.com/design/how-emotional-psychology-and-the-goonies-inspired-i-sea-of-thieves-i- · W11 gameinformer.com/b/features/archive/2017/11/17/how-rare-cast-away-its-developmental-process-for-sea-of-thieves.aspx · W12 peak.wiki.gg/wiki/How_to_play · W13 gamespew.com/2019/08/knights-and-bikes-review/ · W14 shacknews.com/article/116167/knights-and-bikes-interview-capturing-the-nature-of-childhood · W15 en.wikipedia.org/wiki/Journey_(2012_video_game) · W16 80.lv/articles/over-the-hill-creating-a-co-op-driving-adventure-game · W17 store.steampowered.com/app/3949040/RV_There_Yet/ · W18 thestar.com.my/tech/tech-news/2026/09/12/this-joyous-co-op-game-emerged-from-pandemic-lockdowns · W19 blog.playstation.com/2021/08/05/crafting-a-tiny-open-world-a-look-behind-the-scenes-at-the-creation-of-a-short-hike/ · W20 blog.playstation.com/?p=203778 (2018) · W21 press-start.com.au/?p=140538 (Nov 2022) · W22 gdcvault.com/play/1024000/Do-You-Copy-Dialog-System (2017) · W23 twelveminutesgame.com/?p=502 · W24 gameinformer.com/2021/05/20/more-than-just-dots-on-a-map-the-challenges-behind-open-world-game-creation · W25 store.steampowered.com/app/4704880
