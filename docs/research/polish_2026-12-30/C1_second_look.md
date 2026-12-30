# C1. A second look at the living opening of chapter 1

> **Кратко (RU)**
> 1. Замысел лечит парк, туалет и мост. Скучным остаётся отрезок от холма до саранчи: около минуты руки только держат W. Второе пустое место: первые 28 секунд ночной дороги.
> 2. Покупки остаются слепыми: никто не объясняет, зачем вода или курт. Лечение дешёвое: показать вещь Арману, и он скажет одну фразу.
> 3. Один игрок сейчас пишет друзьям СМС, телефон говорит «отправлено», и никто никогда не отвечает. Пусть трое, кто не поехал, пишут ему весь вечер, до падения моста.
> 4. Для второго раза: огонёк мигает первым, фраза про вторник каждый раз на слово длиннее, на мосту срываетесь вы, и держит вас Арман.
> 5. Три ошибки в расписании: разговор про скотч попадает на тихую езду; в степи втроём и вчетвером слов больше, чем дороги; кто уехал вперёд, уводит за собой Армана, а он должен быть последним.
> 6. Урезать: проверку на тишину у парочки, звяканье Кружки после саранчи и на плёнке, гаснущий огонёк на остановке. Восемь добавок стоят около 24 часов, две из них меньше часа каждая.

2026-12-30. Read: `CHAPTER1_ALIVE.md` (CA), `LINES_CH1_NEW.md`, the bible's chapter 1, all notes of `ch1_alive_2026-12/`, and the code named below.
**Nothing was run or heard.** Times come from CA's own table, A1's bot measurements, or arithmetic on constants. Hours are guesses, a third either way.
"Not a duplicate" means: searched for in CA, its section 7 and the research notes. Where something is close, I say so.

---

## 1. Four walks through the chapter as designed

### (a) Alone

| Time | Hands | What is wrong |
|---|---|---|
| 0:00-0:40 | wave, half a bar, bell | fine |
| 0:40-1:25 | tag, then the quiet pass | fine if the tag is fun |
| **1:35-2:04** | **W only, about 28 s** | about 173 m of night road before the quiet stretch. "Mostly they ride as usual" (CA 3.3) means nothing to do. The answered bell is the only relief |
| 2:20-3:30 | takes goods | **The choice is still blind** (A1 said so, CA does not cure it). Four of seven goods are about fear, stamina or breath, and the fear bar first shows at the tree. A group argues about it; alone there is nobody to argue with. Arman stands three steps away and films |
| 4:00-4:50 | knocks, looks, carries on | good |
| 4:57-5:15 | pushes the bike, W | about 18 s, but the deck creaks. Leave it |
| 5:20-6:10 | hand, water, light | the best minute of the design |
| **6:15-7:20** | **W only, about 65 s** | roll, sign, tick, moo, confession. Questions for the ear and the eye, nothing for the hand except one look back. **This is the largest hole left** |

What the solo player loses: somebody to consult, a second witness, and the three friends themselves. If they text one of them, the phone says SENT (`phone_ui.gd`, `send`) and nobody ever
answers; a call rings out (`PhoneBook.reply_to`: `NO_ANSWER` for every hero). The camera's caption still says "Everybody came".

### (b) Two friends who joke all the time

- Good for them: the tag, "Occupied!", the hand, the light.
- **Nothing before the corn ever hears them.** Their voices fill the evening, and the game behaves as if they were silent. Then in the corn a loud voice draws the cow
  (`FieldRide.loudness_of`, kind VOICE), and that rule was never shown.
- Two quiet tests within a minute (the couple 1:10, the station 2:04) ask of them the one thing they will not do. They fail both, and at the bench they talk over the owner's lines.
- "On Tuesday I—" is on the screen for about 2.6 s. They will miss it. That is all right: the photo at the tree carries it.
- At the till and at the toilet one acts and the other waits. The waiting one talks, so no harm.

### (c) Four, and one always runs ahead

The design hands most things to "the first" or "the nearest", so the runner uses them up:

| Place | What happens |
|---|---|
| lamps by the river | good, made for them |
| 2:04, quiet stretch | arrives first at full speed, clanks, Arman rides off. Three others never got to try |
| shop | takes the tape to the door; anybody who does that starts the cashier (`_leaves_with_tape`). The others have seen one shelf |
| toilet | knocks three times in four seconds, alone |
| **bridge** | whoever is more than 6 m ahead pulls Arman after them (`RUN_AFTER_FROM`), so he is no longer last and nobody can hold him. The runner stands 40 m off and sees little |
| hill | blinks first; the others get the second-hand version |

And the old brake stays: from 12 m ahead of the last one a rider is slowed (`RideLead.FREE_AHEAD`). With the new sprint that will feel like a fault.

### (d) The second time

- **Better than the first time:** the trembling cursor, "...Not now", his silence on the hill.
- **Fresh:** three tricks, three places for "HA!".
- **Stale:** the hand (always his, always saved), the light (answers in the same way), Tuesday (known), the knocks, the plan, the shop.
- In short, the design varies the *jokes*. Its three *serious* moments are identical every evening, and those are the ones people would come back for.

---

## 2. Corrections to make while building (not additions)

1. **The tape talk falls into the quiet stretch.** `TURN_IN_BEFORE` starts "my back tire's feeling soft" and the money lines 62 m before the end. By the constants of `SpeechVoice` they last
   about 13 s. The last 45 m are to be ridden in silence, with Arman listening. Start them right after the bridge is seen (about metre 70). That also fills part of the 28 s.
2. **The steppe is too short for its words when there are friends.** From the start to the groaning fence it is about 147 m, 23-25 s. Planned: moo at 2 s, talk from 4 s (about 7 s alone, about
   **15 s with four**), 10-12 s of wind, Tuesday (about 3 s and a breath). Alone it just fits. In four it is about 9 s too long, and the silence would be what gets lost. Keep two of the four
   moo lines.
3. **Arman must stay last even when somebody has run ahead.** Switch `_runs_after` off until the hand is over, and let the span go by the last *player*.
4. **Bell, knock and blink answer each player once,** not the team once. A flag per player instead of one per scene.
5. **Loosen `hold_back` by the river** as B2 already advised (25 m), or the sprint fights an invisible hand.
6. **Alone, "Everybody came" is false.** One more caption for a team of one: «Пришёл один. Зато какой.» / "One came. The right one."

---

## 3. Eight additions, ranked by effect per hour

### 1. Show him what you hold
**Player.** In the shop you take something off the shelf, turn to Arman and press E: your hand holds it out, and he says what he thinks of it, once for each thing. You laugh, and for the first
time you know why you might want it.

| Thing | He says (draft) |
|---|---|
| Water | «Бери. Мне страшно, руки трясутся. Попью, и ничего.» / "Get it. I get scared, my hands shake. Water helps." |
| Kurt | «Жуёшь и молчишь. Мечта.» / "You chew, you shut up. Perfect." |
| Bar | «Съел, и опять можешь гнать.» / "Eat it and you can sprint again." |
| Flashlight | «Телефоном много не насветишь.» / "A phone won't light much." |
| Dog food | «Это ей? ...Ты нормальный.» / "For her? ...You're all right." |

When the fear bar appears at the tree and there is water in the bag, the hint is his own sentence, in quotation marks. No other explanation.
- **For whom:** strongest alone (he is somebody to consult); works in four.
- **Not a duplicate:** A1 names the blind choice and that he "has no opinion about what was bought". No note gives him one on request. D6-11 has a single line of his about kurt, D1 only a cashier.
- **Uses:** `Inventory.held_item()`, a use zone on `road_friend.gd` like the one of the dog (`stray_dog.gd`, `_build_pet`), `riverside_story.gd` (`_shopping`), `StoryNarrator`, `StressDirector.reveal`.
- **Cost:** 2.5 h. **Risk:** low; one line per thing and evening, never while the cashier speaks.
- **Owner's yes:** not for the story; he reads the lines as always.

### 2. The ones who stayed at home
**Player.** With fewer than four players your phone buzzes: a hero who is not there tonight writes, and you answer with one of two ready words. They are your company until the bridge takes the
network, and at the tree, when everybody must take out the phone anyway, their last message is on the screen and yours says NOT SENT.

- *Bridge, 0:15.* Kira: «Меня не отпустили. Снимите ВСЁ.» Arman: «Трое слились. Ты нет. Запомню.» Now a solo game has a reason, and you are the one who came.
- *Station, while you shop.* Danil: «ну че, страшно?» [1] «нет» [2] «немного». He answers within a few seconds.
- *At the fence, last bar of signal.* Alina: «Напиши, как доедете.»
- *Tree.* Her line again, 23:20. Your answer: NOT SENT.
- **Stronger version, separate question:** at the station you may write «Приезжай!». Last message before the fall: «Ладно, выезжаю. Ждите у моста.» There is no bridge any more, and she cannot be told.
  It is the best twist here, and a promise chapter 3 would have to keep.

- **For whom:** one player above all; also two and three. **Second evening:** another hero means other absent friends.
- **Not a duplicate:** the notes have texts from *Arman* to those present (B1, D3, D5) and from *mothers* (B1, D2, D7; CA 7 put Arman's mum aside). Nobody noticed the three who are missing.
- **Uses:** `phone_post.gd` (a sender for the story), `phone_ui.gd` (`receive`), `phone_mail.gd` (a page with two ready answers), `phone_book.gd`, the existing PHONE phase of `steppe_story.gd`.
  The words also show as a small line (`StoryNarrator.aside`), so nobody has to read a phone while riding. Never in the saddle.
- **Cost:** 5.5 h, about 12 short texts. **Risk:** one more thread at the tree; it replaces the bare "no signal" line, it does not add a beat.
- **Owner's yes:** **yes**, a new story fact: the others exist and stayed at home.

### 3. He turns to the last sound
**Player.** On the quiet stretch Arman faces the last thing he heard, and behind his back he hears half as far. One rings on the left, the other rolls in from the right; alone you ring, let the
bike coast to the other side, and hang the Cup on him while he stares at the place where you were.

- **For whom:** it turns the runner from the one who spoils the round into its bait. Works alone. It is the farmer's rule too: a thrown bottle draws him.
- **Not a duplicate:** D1 and B3 use noise to call the cashier or the cow. In no version of the tag can one *mislead* him.
- **Uses:** `NoiseSystem.noise_made`, `turn_to` of `scripted_mover.gd` (he already uses it), the listener which CA 3.4 builds anyway.
- **Cost:** 2 h inside step 3. **Risk:** falls with the Cup if the trial fails. Must be found by playing; one line at most («Кто там?»).
- **Owner's yes:** no.

### 4. A hare in the lamp
**Player.** On the old road two eyes light up in your lamp, and a hare runs ahead of your wheel in zigzags, for as long as you steer the light so that it stays inside. You chase it, laughing, and
that is exactly when the ticking behind you stops.

After "HA!" the lamp finds it once more. It sits upright in the middle of the road, ears towards the dark ahead. Then it runs back, between your wheels, to the bridge. Cut, 23:26. Nobody says a word.
- **Why here:** the hand is empty from 6:15 on. It also repairs the "HA!": today's design asks people to *notice* a sound that stops while they do nothing else, so they will wait for it. Busy eyes make it a trick.
- **For whom:** full strength alone. In four the one in front has the hare, and those behind call directions.
- **Not a duplicate:** the notes have crows, dogs, a horse and a cricket hole; no animal that the player's own light holds. After the bridge, so the cow rule stands.
- **Uses:** `bike_lamp.gd` (beam 38 degrees, 28 m), `scripted_mover.gd`, the leg swing of `stray_dog.gd`. One small model with bright eyes.
- **Cost:** 6 h, model included. **Risk:** size on a low-resolution screen: at 10 m a hare is a few dozen pixels, so take the picture first. One hare, one time; no crowd, or it steals the swarm.
- **Owner's yes:** no new fact, but show it to him: it is a quiet hint that something is ahead.

### 5. He hears your microphone (under an hour)
**Player.** You giggle into the microphone on the quiet stretch and Arman turns round: «Я слышу, как ты ржёшь.» You joke about him outside the toilet, and through the door comes: «Я всё слышу, вообще-то.»

- **Why:** the first time the game hears a real voice it should be funny. The second time it is the corn.
- **Not a duplicate:** D7 records laughter, D6 lets speech close one's own ears. In no note does Arman react to the live voice.
- **Uses:** `VoiceChat` already reports kind VOICE to `NoiseSystem` on the host. He needs his own reach: with the default setting a shout carries only 6 m. The player's "Off" setting is respected.
- **Cost:** 45 min for both places, once the bell listener exists. The toilet half works without the Cup.
- **Risk:** needs Steam voice, so the bot can only fake the noise; try it with a friend. Alone the microphone is off by design (`_wants_to_record`), so nothing changes there.
- **Owner's yes:** no, two lines to read.

### 6. The light that does not wait (under an hour, second evening)
**Player.** Whoever has been to the farm before starts again, comes over the hill, and the light is already blinking: slowly, once for each of you, and nobody has asked it. The new friend says "oh,
nice", and you do not.

- **Not a duplicate:** D7 has a boy who miscounts and D5 chalk marks from earlier evenings; both need new things on the first map. This is one condition on a scene that is being built anyway.
- **Uses:** the far light of CA 3.6 and `Profile.reached_chapter()`, which already remembers that the farm was reached. The host's profile decides.
- **Cost:** 45 min. **Risk:** none for a first evening. If the owner wants a dull reason: he counts everybody who comes over that hill.
- **Owner's yes:** **yes**, a small one.

### 7. One word more (later evenings)
**Player.** Every evening Arman gets a little further before the fence cracks. You come back partly to hear the end, and you never do.

| Evening | He says |
|---|---|
| 1 | «Во вторник я—» |
| 2 | «Во вторник я приезжал сю—» |
| 3 and on | «Во вторник я приезжал сюда. Он и тогда мигал—» |

The third one tells why he went quiet on the hill.
- **Close to:** D3-16, where the sentence depends on how often he was caught lying. Here it depends on the number of evenings, and the last step belongs to the light, which D3 did not have.
- **Uses:** the line of CA 3.7 and one counter in `core/profile.gd` (only the furthest chapter is stored today).
- **Cost:** 1 h. **Risk:** the third sentence needs about a second more of road; see correction 2.
- **Owner's yes:** **yes**: that the light blinked at Arman on Tuesday is a new fact.

### 8. This time he holds you (second evening)
**Player.** You have crossed this bridge before and wait for his hand. The edge goes from under *your* feet, you hang with your eyes at the height of the concrete, and a yellow sleeve closes round
your wrist: hold E, hold on.

«Я тебе жизнь должен», says your hero. «И воду», says he. In the cellar he hangs by the hand that held you, and nobody mentions it.
- **For whom:** the last player over; alone, always you. Cannot kill: if E is let go, he holds on anyway and complains.
- **Not a duplicate:** in every note and in CA it is Arman who hangs. D6-13 has a leg through the deck as a penalty.
- **Uses:** grip, camera and span of CA 3.5 with the roles exchanged, `bridge_collapse.gd`, `road_friend.gd`; `FallWatch` must let this one fall pass.
- **Cost:** 5.5 h, only after 3.5 works. **Risk:** highest of the eight: a new pose for the player seen by friends, and the rule "whoever steps off the bridge dies" needs a safe exception.
- **Owner's yes:** **yes**.

### Sum

| | Hours | Solo | Second evening | Yes needed |
|---|---|---|---|---|
| 1 Show him | 2.5 | strong | | lines |
| 2 Stayed at home | 5.5 | strong | other friends | **yes** |
| 3 Last sound | 2 | works | | no |
| 4 Hare | 6 | strong | | show it |
| 5 Microphone | 0.75 | no | | lines |
| 6 Light first | 0.75 | works | **yes** | **yes** |
| 7 One word more | 1 | works | **yes** | **yes** |
| 8 He holds you | 5.5 | strong | **yes** | **yes** |

About 24 h. If only 5 h are free: **1, 5, 6, 7.** The first evening gains most from 1, 2 and 4.
With 1 and 2 built, the solo player has done something with Arman in the shop and has three more people to miss.

---

## 4. What I would shrink in the existing design

1. **The quiet test at the couple (CA 4, row 2).** Let Arman put his palm over the Cup («Тсс»), and they ride past. No failure, no heads turning. Two tests of silence within a minute are one too many;
   jokers and runners always lose the first; and the failure interrupts the lines the owner protects. Teach Ctrl once, at the station, where it is a game. Saves 1-2 h.
2. **The Cup after the locusts and on the tape (CA 3.3, rows "after the locusts" and "thorns").** CA 6 promises not to touch the dead silence after the swarm, and then a mug clinks in it. At the tree there
   are already the bell, Tuesday, you on film, the cursor, the whistle, the phone and the fear bar. Keep "Give it here, I'll carry it" (the farm needs it) and the wet mug in the barn. Drop the clink in the
   silence and the one on the tape. Saves 1-2 h and one of seven things at the tree.
3. **The far light going out at the bus stop (CA 3.6).** That scene is timed closely: 0.9 s the lamp nobody touched, 1.3 s the air dies, 1.9 s his words (`road_events.gd`). A light that dies at 2 s covers the one
   moment that matters. It also breaks its own explanation: a man with a lantern far off in the field cannot know when to put it out. Let the fog take the light before the stop, without a word, and let it
   come back at the turn into the field. Saves a line and about 1 h.

---

## 5. Not checked

- Whether anything here is fun. 3 depends on the trial of the Cup.
- The sight of a hare in the lamp, and how it reads in the PS1 picture.
- The metres of the hill and the old road with the new free roll: my 65 s come from CA's table, not from a ride.
- Whether seven spoken opinions in the shop are too many on top of the present lines there.
- How far a real microphone at default settings carries; I only read the constants.
- All lines are drafts and must sound like the owner's friends.
