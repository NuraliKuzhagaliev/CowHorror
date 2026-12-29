# D1. "Nobody wants the Cup": one toy for the whole first half

> **Кратко (RU).**
> 1. Одна игрушка вместо десяти событий: мятая эмалированная **кружка Армана на верёвке**, «Кубок». У кого она гремит за великом, тот водит. Догони и повесь на другого. Салки идут от первой секунды до саранчи.
> 2. Кружка учит всем законам охоты в кукурузе, и никто этого не замечает: быстро едешь, гремишь; тихо едешь, молчит; погасил свет и замер, тебя нельзя тронуть (правило «Пугало»).
> 3. Вторая жизнь кружки на ферме **уже построена**: в мешке фермера звякает эмаль, а последняя кружка в сарае подписана ARMAN и мокрая. Сейчас это просто реквизит, а станет ударом.
> 4. На мосту Арман повисает над рекой на одной руке, и его вытаскивает игрок. В подвале бойни он висит на цепи **за одно запястье**: та же картина, но спасать поздно.
> 5. После моста вместо 92 секунд пустоты: спуск без тормозов с криком, потом «постучи и беги» в дом у дороги. Дом не открывает. Он гасит свет. А на ферме свет горит, и это должно насторожить.
> 6. До саранчи около 7:20, как сейчас. Всё работает в одиночку: соперник тогда Арман. Первая очередь около 25 часов из 30, нужны ответы владельца по пунктам **[OWNER]**.

2026-12-30. Built on A1-A3, B1-B7, the story bible and a look into the code. Nothing was run. All times and hours are estimates.
Credit: jump slam = B3; lorry = B2; "react by name" = B4.

## 1. Ten obvious ideas, and what happened to them

| Obvious idea | Verdict |
|---|---|
| Race to a pillar | Out. One winner, over in ten seconds, forgotten |
| Trick score, wheelies | Out. Another game; breaks the PS1 quiet |
| A football under the bridge | Out as a ball. Its *kick* lives on in the Cup |
| No-hands show for the lens | Out here (B2, B3 have it). A pose, not a wish |
| Water truck | Out. Funny once, no second life |
| Firecrackers | Out. Taken off sale by the owner |
| Spray cans | Out. Needs a drawing tool |
| Friend on the rack | Out. Cost L (A2) |
| Bell hidden in a friend's bag | Out. A second noise toy |
| Tin can to kick | **Kept and changed**: the can becomes Arman's mug, on a string, with an owner and a name |

Their common fault: each is an event. We need something the player **wants** for seven minutes. Tag gives that without quest text: *get rid of it*.

## 2. The concept

**The Cup** is Arman's white enamel mug, blue rim, one big dent, a strip of plaster with ARMAN in marker, on 1.2 m of cord. It is August 2006, the football summer is just over: "This is the Cup. Nobody wants the Cup." It drags behind your bike: *clank, tik-tik, CLANK*. While it is on you, **you are It**. Ride up to someone, left mouse button, your arm goes out, it hangs on *his* rack.

Two house rules, said once by Arman:

- **"Cup's on you, you're It. Hang it on somebody."**
- **"Scarecrow. Stop, lights off, mouth shut. It can't touch you."** "For how long?" **"Till It gets bored."**

The second is exactly the rule that saves them when the cow stands over them in the corn (dark, still, quiet = safe).

**Why a mug.** I checked the farm. The farmer's sack clinks on every second step, and the sound file is called `enamel_clink` (`sack_walk.gd`). In the barn stands a row of enamel mugs with names in Arman's handwriting; the last says ARMAN and is wet (`farm_sack.gd`). Two finished payoffs lack a beginning; the Cup is it. Whoever carried it all evening knows that sound before anybody knows what is in the sack.

**What the hand learns**

| Toy | In the corn / on the farm (already built) |
|---|---|
| The Cup clanks above 3.2 m/s, only ticks below it, on soft pedals (Ctrl) | `FieldHunt.QUIET` is 3.2 m/s |
| Look back (right mouse; today only cars have it, bikes need it: S) | the road chase |
| Shift: stand on the pedals, breath runs out | the last rush |
| Scarecrow | act 3, "she stands over them" |
| The clank stops, and *then* you worry | act 1, her roar breaks off |
| A clang calls the cashier out | bottles thrown for the farmer |

## 3. Timeline (solo; four players about +60 s)

| Time | What happens | The player |
|---|---|---|
| 0:00 | Black. Something enamel bounces, rolls, echoes. Beep. "You recording?" | listens |
| 0:04 | Picture: the mug rolls to a stop **at your shoe**. Feet free | kicks it |
| 0:04-0:26 | Cup football between the painted piers; the lens chases and introduces each hero. "Freeze! Nearest is It!" | kicks, dodges, waves |
| 0:26-0:38 | He ties it to the loser's rack and tells the plan meanwhile | gets on |
| 0:38-0:47 | Truce. Village talk, part 1. Arman can be overtaken | rides ahead |
| 0:47-1:07 | **Round 1**, over the crest and down the left bank | hunts or flees |
| 1:07-1:19 | "Shh. Lovers. Scarecrow." All stand behind the poplars | does not move |
| 1:19-1:31 | "RIDE!" Out of breath: sky, mum, midnight | gets breath back |
| 1:31-1:42 | Arman is It, asks for trust, reaches out: "...ten minutes to the-" **CLANK** | too late |
| 1:43 | Black. The same clank, slower, no birds. 21:40. The Cup is on *you* | |
| 1:43-1:55 | A lorry from behind: horn, wind, its light sweeps the broken bridge | pumps a fist (H) |
| 1:55-2:15 | **Round 2, lights out**: only the Cup can be heard. It rings, all must ring back | rides blind |
| 2:15-2:21 | The money goes into the Cup: now it rattles with coins | |
| 2:21-3:40 | Shop. "Catch!" Noise brings the cashier sooner | throws, catches, chooses |
| 3:40-4:08 | Caught or honest; coins poured on the counter | pays |
| 4:08-4:33 | Arman in the toilet. Empty Cup, lit yard, dog, vending wall as goal | plays, or peeps |
| 4:33-4:48 | BANG of a goal, and into it the scream. Look in | runs |
| 4:48-5:08 | Somebody hangs the Cup on Arman. "Not now." It just clanks | feels it |
| 5:08-5:16 | Fence: all pull. He takes the Cup: "I'll go last" | holds E |
| 5:16-5:38 | Bridge. Slam your wheel on the deck: BOOM | behaves, or not |
| 5:38-5:56 | It falls. **Arman hangs by one hand. You have his wrist** | pulls |
| 5:56-6:16 | Three short lines while mounting, then downhill, no brakes, all screaming | holds H |
| 6:16-6:22 | "Village, left", said on the roll | |
| 6:22-6:45 | **The lit house.** Knock and run. The lights go out | knocks |
| 6:45-6:52 | Cut, "Evening" | |
| 6:52-7:12 | Steppe. Moo, talk. Behind you the Cup, tik, tik... and then no tik | looks back |
| 7:12 | CLANK on your own rack. "HA!" Laughter | |
| 7:19 | The fence groans. Locusts | |

Longest time without a demand: about 12 s, in the truces, on purpose: sun, river, chains, breath.

## 4. The ideas

### Before the ride

**D1-01. The mug on the pipe (menu, lobby).** The menu shows the underpass at sunset. The mug hangs by its cord from the heating pipe, turns in the wind and ticks. Click it: it swings and clangs with a long echo. In the lobby "Ready" is a kick: everybody hears one clang per friend, four clangs and the picture goes black *on the last echo*, which is the first sound of the chapter. After chapter 2 only the cord hangs there. No drone before the night. *1 h small version.* **[OWNER: menu that remembers]**

**D1-02. Cup football.** Walking into the mug pushes it; left button is a real kick with a swing of the leg. It rings on concrete, booms on the hollow pipe. Hit the painted cow (IT'S REAL): "Eighteen points!" "For what?" "For respect." The introductions keep their words but come *while* you play, and Arman runs backwards with the lens. "Freeze!" and the nearest one is It, so in the last seconds everybody kicks it at somebody else. If nobody touches it, Arman kicks it to the one who stands stillest. *2.5 h.* Replaces 26 s (four players: 50 s) of locked feet.

### Park

**D1-03. The Cup on the rack: tag on wheels (the core).** The bearer has more breath (Shift lasts 5 s, others 3) and is loud. Reach: 2.2 m, half a circle behind the prey; the host allows 3.5 m because friends are drawn up to 1.2 m behind their place (A2). After a hit: clank, wobble, 3 s in which it cannot be hung back. Arman calls it: "Danil's It!" Cord and mug are looks only, worked out on every machine; only "who has it" travels. Speech lowers the clank. **The bored are let off:** 20 s with it and no try, and Arman rides up: "Give it here, you're embarrassing the Cup." *5 h.*
Breath also cures the blind shop (A1): a player who has just panted understands what a bar is for.

**D1-04. Arman cheats.** Without him solo is empty, so he plays for real. As prey he swerves between path and grass, looks over his shoulder and is slowed by his own talking. As hunter he drops behind you: the clank grows, his front wheel shows at the edge of the view, "Nice evening, huh?" He has three dirty tricks, each once: "Your back tyre's flat!", a fake truce, braking so that you roll past him. He may be overtaken and nobody is told to hurry; `RideLead` sleeps while a round runs. *Later:* the very same picture, a noise that grows behind your back, is the cow. *3.5 h.*

**D1-05. The low line.** From the crest (95-125 m) the left bank drops 1.9 m to a flat strip with poplars. It can be ridden today. Add a kicker of planks and one tyre track that says "someone does this". Who jumps gains about 10 m on whoever stays on the path; who lands crooked or clips a poplar flies off, slides, and lies laughing for 1.2 s. Bikes take no damage before the night, otherwise a seventh fall wrecks one (A2). Arman films the worst fall; it is on the tape at the tree. *Later:* steering between obstacles at speed is the cow's claws. Test first: whether a bike takes off at all. *2.5 h.*

**D1-06. Scarecrow for the lovers.** 16 m before the bench Arman brakes: "Shh, shh. Lovers. *Scarecrow.*" Everybody stops behind the poplars. Whoever stands still hears the last three lines in full silence: "Nobody noticed last time." "...Tonight half the town is out here." "All right. When it gets dark, then." Every word is the owner's; now the player *earns* them. If somebody rolls or rings, the mug ticks, **both heads turn at once, and they smile and say nothing**, until the team is gone. "RIDE!"
*Later:* the head of the cow comes down to their faces, somebody's bike ticks. The whisper there: "Scarecrow." **[OWNER: this one word; Arman's two rule lines]** *2 h.*

**D1-07. The cut is a hit.** The owner's line stays: "Not far at all! Once we pass the highway turnoff, it's like ten minutes to the-". But now he says it *while drawing level with you*, one hand off the bar. "-to the" CLANK. Black. 0.6 s. The same clank again, slow, alone, on cold asphalt: night. The title card can stand here instead of before the first picture. **[OWNER: title]** In four: whoever leads. *1 h.*

### Night

**D1-08. Round 2: lights out.** "It's better at night. At night you can't see It. You *hear* It." Lamps off (F) between the pools of light, and the bearer finds nobody. So he may ring (R), and all must ring back: that is the law. Bells answer out of the black. Riding softly makes the Cup tick instead of clank: the sneak attack, found by players themselves.
*Later:* after the tree somebody rings out of habit. The others answer. His bell does not. In the corn the bell is a mistake 25 m wide. *2.5 h.*

**D1-09. The lorry sees everybody.** (B2's lorry with a job inside the game.) A growl behind, the road turns white, five long shadows jump out in front of the riders, and everyone who hid in the dark is caught standing there. Fist up (H, now allowed in the saddle): a horn like a ship, a shove of wind. For 1.5 s its light lies on the bridge: half of it is missing. Now "Is that the bridge?" has a picture. It is the last car of the night. The host starts it. *2.5 h.*

### Petrol station

**D1-10. The money is in the Cup.** "This is all the money we've got between us": Arman pours it in. Whoever wears the Cup carries the purse; you hear where the money walks. Friends must ask him: "Buy me a bar." "Say please." (Idle for 20 s: Arman takes it. Purse unchanged: 500 + 200.)
**"Catch!"**: things from the shelf can be thrown across the aisle. The other looks at it with free hands: a slap on the palm. If not: a crash. Noise is what calls the cashier: quiet teams get about 100 s to read and look, a loud one sees him after 30. And the counter bell, which today rings for nobody, **brings him at once**. Three ways to meet him: caught at the door (as written), caught by your noise, or honest: Cup on the counter, ring. Then his first line differs: "Huh. You rang. Nobody rings." **[OWNER: one line, and that honest teams are not shouted at]**
*Later:* noise that pulls a man out of a back room is the farmer's whole rule. *3.5 h.*

**D1-11. Goal!** While Arman is inside: "One minute. Nobody touches the Cup." 26 m of lit concrete, the row of vending machines is the goal, BANG, all their lamps dip. If the dog was fed, it steals the mug, trots off and must be bribed or begged. Some play, someone peeps through the crack. The scream comes 1 s after a goal, or after 21 s, so **the laugh is still in the mouth**. The mug rolls on alone, in a circle, and comes to rest. *2 h (dog +1).*

**D1-12. "Not now."** They ride to the fence. Somebody will hang the Cup on him: the game taught them to. No "HEY!", no hunt. It clanks behind him, he looks straight ahead. "...Not now." The toy fails for the first time, and everybody understands that he was not joking. Ring beside him: after three seconds he rings back, tired. **[OWNER: two words]** *0.75 h. The best value of the list.*

### Bridge

**D1-13. All pull; do not slam.** The fence: everybody grips the wire, holds E, it screams along the concrete, the plate CLOSED falls. Alone, Arman pulls with you. Then he keeps the Cup, or asks for it, and ties it to his belt: "I'll go last. I'm It anyway." On the deck the jump key slams the front wheel (B3): BOOM, dust, a groan that travels ahead under your feet. Near the end a slam is what starts the fall; otherwise it falls as today. "WHO was JUMPING?!" *1.5 h.*

**D1-14. His wrist. The peak.** **[OWNER]** He *is* last. The narrow edge drops piece by piece behind his heels, he jumps, lands on his belly, slides back. One yellow sleeve on the concrete. The mug swings below him over the river: *ting... ting.* Prompt: hold E. Your hand closes round his wrist, the view is pulled down half a metre, your arms shake. Then, **right behind his face, the whole span breaks and folds into the water.** Today that fall is grey smoke 50 m away behind two bikes (A1); here it fills the picture.
"Don't let go." "I've got you." A second player takes your jacket: it goes faster. Four seconds, and he lies beside you, laughing too loudly.
Nobody comes within 6 s: he crawls up alone. "No, no. Don't everybody rush." He never falls; no timer can kill him. The host remembers the name of the hand.
*Later:* in the basement he hangs **by one wrist**, on a chain (built, E included: he is cold). Nobody mentions the bridge. The player will.
*Risk:* needs a new pose and climb for Arman, and the order of the collapse changes a little. *4 h.*

### After the bridge

**D1-15. No brakes.** Bikes at once. The hill falls from 3.4 to 0.1 m in 47 m, and today one pushes down it. Now: "NO BRAKES!" Hold H: hands up and a typed scream that grows with speed, WAAAAAA, letters shaking; five of them stack up on the screen. The talk at the sign shrinks to a shout on the roll: "Village, left! That's the one!" The gap is filmed by him over his shoulder while the others mount. *1.5 h.*

**D1-16. Knock and run.** **[OWNER]** The house with lit windows, 9 m from the road (A3, spot 15), now mute. Arman: "Cup rules. I'm It, I pick. You. Knock on that gate." The chosen one gets off, crosses the grass, holds E on the sheet-iron gate: *boom, boom, boom.* Everybody else is already pedalling. Run!
No dog, no "Who's there?". **Upstairs, the light goes out. Then the one below. Then the lamp in the yard.** No door opens. "...They're home." "So why'd they turn it off?" Arman, half a joke: "...Scarecrow."
Somebody out here plays by the same rule, and not for fun. No cow, no word about her.
*Later:* in the corn, "There's lights - a farm!" At the hole in the fence one new line: **"Every house out here goes dark when you knock. Why's his still on?"** The rescue turns into a question.
If nobody goes: Arman knocks. Move the cut some 40 m on, or start the roll-out earlier. *2.5 h.*

### Steppe

**D1-17. The tik that stops.** Arman has the Cup and falls back. The moo, the talk about the flyer, crickets, and behind you *tik... tik...*, quite harmless. In the middle of "Probably just a stray herd" it stops. He has taken it in his hand, light off, soft pedals. Whoever looks back (right mouse) sees an empty road. Four seconds. **CLANK**, on your own rack. "HA! Never stop listening!" Everybody laughs, and into the laugh the fence groans.
*Later:* act 1 of the corn is exactly this silence, without the "HA!". **[OWNER: one line]** *1.5 h.*

**D1-18. "Take it off."** Dead silence after the locusts. No insect, no wind. Only: clank. Clank. Clank. On *your* bike. "Take it off. *Take it OFF.*" Left button: the hand reaches back and closes round it. Nothing left to hear. (Eight seconds, then Arman does it.)
At the thorns: "Give it here. No tagging a man who's peeing." It goes on his belt, and into the fog with his steps, tik, tik. On the tape it ticks until the whistle. Among his things lies the cut cord. No cup, and nobody mentions it.
Then what is **already built**: the sack that clinks, the last mug in the row, wet, now with a dent you know. Add the dent, the cord, the same sound. *2 h.* **[OWNER: one line at the thorns; the cord; and that a sharp ear may guess at the sack what the story tells only in the basement]**
*Second step, 2 h:* the ARMAN mug can be taken from the barn. Thrown, it is the best noise on the farm and never breaks. The farmer goes to it, picks it up, wipes it, **and carries it back to its place in the row**. A tool that hurts to use.

## 5. What to cut

| Cut | Saves |
|---|---|
| Title card and black before the first picture (title moves to the first cut) | 4 s |
| Plan told to locked feet | 11 s (four players: more) |
| "Don't fall behind", "Wrong way" while a round runs | nagging |
| Four lines standing by the toilet: said while walking | 10 s |
| Watching him drag the fence | 8 s |
| Eyes turned back, silence, four lines, filming the gap | about 28 s, becomes 18 s of wrist and fall |
| Pushing bikes down the hill | 13 s |
| Standing talk at the sign | 10 s |

Do **not** cut: the couple, the cousin's story (split it in three), the silence after the locusts, the 6-8 s of nothing on each ride.
Do **not** add on top: a race, a shot list, a water truck, a bell roll-call. One toy with many lives beats six. Compatible: B1's "two truths and a lie" (told in the second truce), B3's nicknames, B4's boredom log.

## 6. Order and risks

**First package (about 25 h):** 03, 04, 02, 06, 07, 12, 14, 16, 17, 18. Already a whole story.
**Second (about 9 h):** 13, 15, 10, 08. **Third:** 01, 05, 09, 11, mug as a decoy.
Try first: a grey box on a cord, only idea 03 against a simple Arman. If hanging it on him does not make the owner grin within two minutes, choose another concept.

- **Lag** between two bikes: wide reach, attacker's view counts, never a penalty.
- **Clank fatigue:** at least 8 clank sounds, silent in truces. Needs the owner's ear.
- **Tuning:** Shift only in the first half; the chase and the hunt are built for 6.48 m/s.
- **Arms in the saddle:** Timur has no bike clips (A2), so check every reach on two bodies.
- **False lesson:** Scarecrow must not work in the last rush. "Till It gets bored" says so, and the game already shouts there.
- **Late joiner:** gets "who has the Cup" with the state. If the bearer leaves, it falls to Arman.
- **Quiet players:** nothing can be failed. A bot that only holds W must reach the locusts.

**Five questions for the owner:** (1) May the whole evening have this one game and its few lines? (2) May Arman hang from the bridge and be pulled up? (3) May the lit house go dark? (4) May the known mug of ARMAN be the one in the barn? (5) May an honest team be spared the shout?
