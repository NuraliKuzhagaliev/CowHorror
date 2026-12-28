# R01. Fears to Fathom: what to take, what not to repeat

> **Кратко (RU).**
> 1. Вышло шесть эпизодов. Последний, Scratch Creek (10 июня 2026), уже **кооператив на двоих**: это теперь наш ближайший конкурент. Новее до конца декабря 2026 ничего не найдено.
> 2. Рук игрока в серии **нет**: фонарик и корзина просто висят в воздухе (видно на скриншотах магазина Steam). Наши руки лучше, но поэтому каждая ошибка в них заметнее.
> 3. Почему у нас фонарик «прыгает снизу»: в коде любая вещь выезжает из точки у бедра за 0,2–0,25 с, и каждое нажатие F заново достаёт и убирает фонарик. Решение: первое F достаёт, дальше F только щёлкает кнопкой, фонарик остаётся в руке.
> 4. Игроки любят мелочи: погладить собаку, смыть, съесть пиццу по кусочкам, кинуть молоко в продавца. У нас еда исчезает мгновенно, с одним щелчком.
> 5. Главные жалобы на Scratch Creek: баги, погони без чекпоинтов и без понятного пути, таскание дивана. У нас между коровой на дороге и концом кукурузы чекпоинта нет: его надо добавить.
> 6. Походка и анимация в серии слабые, рецензенты это ругают. Свет, грязная картинка и диалоги текстом работают хорошо; учиться ходьбе надо у других игр.

Date of all page reads: **2026-12-28**. Researcher: Claude. Game code was read in `D:/CowHorror` (branch `main`), nothing was run or changed.

How sure each thing is:
- **[seen]** I opened the page or looked at the screenshot myself. Web pages came to me as a summary made by a small model, so wording is paraphrase.
- **[second-hand]** somebody else says so (walkthrough, mod author, review site, search snippet).
- **[guess]** my own reasoning.

Cost words: **S** = one or two files; **M** = several files plus captures or tests; **L** = a new system or new art.

---

## 1. What exists (December 2026)

| # | Episode | Date | Players | Steam, English reviews | Notes |
|---|---|---|---|---|---|
| 1 | Home Alone | 2 Jul 2021 | 1 | 88% of 5,912 | Free. About 20 minutes (Wikipedia) |
| 2 | Norwood Hitchhike | 6 Jan 2022 | 1 | 85% of 1,770 | Driving, motel, first microphone closet |
| 3 | Carson House | 9 Jan 2023 | 1 | 91% of 1,504 | House-sitting, security cameras, shop |
| 4 | Ironbark Lookout | 20 Oct 2023 | 1 | 91% of 3,113 | Fire tower routine. Also on PlayStation (Oct 2024) |
| 5 | Woodbury Getaway | 12 Sep 2024 | 1 | 85% of 1,806 | Friends, fishing, board games, hide and seek |
| 6 | **Scratch Creek** | **10 Jun 2026** | **2, online only** | **74% of 4,118** (last 30 days 81% of 483) | Proximity voice, matchmaking, two phones |

- Steam says Scratch Creek is co-op only [seen]. On 5 June 2026 the developer wrote that a single-player update was planned after release [seen]. On 28 December the store page still says co-op only, so I found **no sign that it shipped**.
- I found no episode newer than Scratch Creek. The fan wiki calls it "Season 2"; Wikipedia calls it a separate co-op line, "Together".
- Fangoria (Oct 2026) lists Scratch Creek as a single-player game. That is wrong; the store page is right.
- Size of the series: Home Alone more than 2.3 million downloads, the others more than 1.25 million copies together (JoBlo, Oct 2026) [second-hand]. Scratch Creek passed 100,000 copies in five days (developer's post, 15 Jun 2026) [seen].
- A film and TV adaptation was optioned in October 2026 (Fangoria, Dread Central) [seen].

**This corrects our older research.** `GENRE_ANALYSIS.md` treats the series as solo and looks only at Home Alone. Its items P5 and P12 ask for recorded voices; the owner has decided against voices, so those two items are closed.

---

## 2. How an episode is built

Built from walkthrough step lists [second-hand]. Nobody published exact minutes, so shares are **my estimate**.

### The common skeleton
1. A card with who, where and when. A survivor tells the story in the past tense, so you know something will happen.
2. An ordinary goal: warm the lasagna, drive home, start a new job, move house.
3. A trip with a stop: petrol station, diner, pizza place. Several strangers to talk to; one is slightly wrong.
4. Arrival. A small tour of the place where you will later hide.
5. A daily routine, done two or three times. Each time one thing is different.
6. A false alarm with an ordinary explanation.
7. One mistake by somebody, and the threat is inside.
8. Hide (often with the microphone), run, get out. One ending; you live because you "made the right choices".

### Ironbark Lookout (the routine episode)
| Share | What the player does |
|---|---|
| ~20% | Drives the camper, reads texts, diner: order, toilet, wash hands, eat, pay, tip |
| ~10% | Gets key and flashlight from the ranger, walks to the tower, starts the generator |
| ~45% | Three or four days of: thermometer, wind gauge, weather, type the report, firewood + fuel + match, cook pasta from the fridge, microwave the leftovers next day, look through binoculars |
| ~15% | Small wrong things between the chores: a whistle, a shadow, a scream, a visitor from a radio tower that has been dead for years |
| ~10% | Hide under the bed in silence, hide in the toilet, run to the camper |

### Woodbury Getaway (the friends episode)
Office (computer game, make a coffee in six steps, book a cabin) → pack the car → pizza place (cash machine, six people to talk to) → drive with a friend who comments on your driving → cabin tour → fishing (cast, hook, keep the slider on the fish, three times) → cook the fish → board game in the basement → hide and seek with the friend → **some of the same hiding places again, now with a real intruder**.

That last step is the best idea of the episode [guess]: the game teaches hiding as a joke, then uses it in earnest.

### Scratch Creek (the co-op episode)
| Part | Together or apart | What happens |
|---|---|---|
| Moving day | together | Small boxes alone, sofa only in pairs; one reverses the car, the other hitches the trailer |
| Road | two jobs | One drives, one reads the map app and says the turns. The passenger also has a clicker game on the phone |
| Fallen tree | together | Both get out; while they work a stranger touches the trailer. The first scare grows out of a chore |
| Repair shop, farmhouse | together | Nobody can help until morning |
| Guest house | **apart** | One runs a bath, the other walks alone to a church basement for towels, gets locked in, finds a tunnel |
| 3:33 at night | **apart, different facts** | One overhears a plan downstairs; the other wakes alone with a man in the bathroom |
| Chase | together | Tunnel, hide in coffins, wait behind a tree, hide in the trailer |
| Escape | two jobs | One unhooks the trailer, the other starts the car. With the trailer on, the car stalls |

Good payoff: the trailer they hitched together at the start is what nearly kills them at the end.
Walkthroughs disagree about the middle: one has a visitor called Henry at the door, another a silent man in the bathroom. I could not settle it.

---

## 3. Everyday jobs, and why people like them

**What they are.** Coffee in Woodbury: cup, water, pour, cup in, choose, lid, button, cream. Fire in Ironbark: wood, fuel, match. Dog food in Carson House: find flashlight, find can, can opener, pour, throw the can away.

**What top reviews praise is tiny and useless.** Among the ten top positive reviews of Carson House [seen]: petting the dog (three reviews), using the toilet, eating the free pizza, watching the TV shows until they repeat, riding the bike into the shop, throwing milk at people. Two reviewers *complain* that they could not wash their hands. In Norwood the clerk reacts when you throw goods at him, and it is an achievement.

**Why it works [guess].**
1. Every step has its own object and sound, so your hands feel busy.
2. The world answers silly behaviour.
3. The chore holds you still in one spot while you listen. Dread Central makes the same point: heating food or fetching water is tense because you wait.

**When it stops working** [seen in reviews].
- Carson House: GameGrin (3.5/10) counted about 45 minutes of chores before anything happened.
- Woodbury: more chores than horror, an hour and a half before suspense, fishing and board games should be skippable.
- Ironbark: mechanics are set up and then dropped; the bear spray never matters.
- Norwood: carrying luggage one piece at a time, and doing it again after a death.

**Rule for us [guess]:** a job is good when it is under about 30 seconds, has two or three *different* motions, leaves a visible result, and comes back later as danger. It is bad when it is the same motion repeated, or when death makes you do it again.

---

## 4. Hands, picking up, using

This is the owner's main question, so I looked at 23 store screenshots with my own eyes.

| Screenshot | What is seen |
|---|---|
| Ironbark, tower at night | A big flashlight floats at the **lower left**, black against its own beam. **No hand.** Two prompts: G to throw, F to use |
| Woodbury, basement | The same flashlight, lower left, **no hand** |
| Carson House, shop | A basket floats in the lower middle with real goods standing inside it. **No hands** |
| Woodbury, Ironbark, Scratch Creek, driving | Steering wheel, **no hands on it** |
| Scratch Creek, passenger seat | The *partner* has a full body, both hands on the wheel, head turned |
| Scratch Creek, yard at night | The partner holds a flashlight up at the shoulder |
| Woodbury, spirit board | One hand on the pointer: it belongs to the person opposite |

So the player is a floating camera and only *other* people have bodies. Supporting facts:
- A fan VR mod for episodes 1–4 lists visible hands as something **the mod adds** [second-hand].
- Adventure Gamers: no inventory; one item in each hand, two buttons, two items at most.
- The VR mod puts the flashlight in the left hand and the item in the right for Ironbark. Each hand has one job.
- The crosshair is a thin ring; a dot appears in it over something usable [seen on several shots].
- The phone is a flat panel opened with Esc, not an object in the hand [second-hand: walkthroughs, VR mod]. A flat panel cannot distort.

**I could not find out** how an item moves from the shelf to the hand. No page describes it and I cannot watch video.

### What this means for us
They avoid our problem by not drawing hands. We already have five-finger hands that really hold things, which is better, and friends see it too. But then the *movement* must be right. I read our code and found four causes:

1. **The hop from below.** `HeldPose.POCKET = (0.24, -0.8, 0.02)` (`game/items/held_pose.gd:16`) is a point by the hip. Every item is moved in a straight line from it to the palm in 0.2 s (`world_item.gd:25`, `:118`) and the torch in 0.25 s (`character_animator.gd:39`, `held_hands.gd:212`).
2. **F both draws and lights.** `Flashlight.toggle()` (`flashlight.gd:132`) has no pause, and the arm is up only while the light is on (`character_animator.gd:443`). Pressing F many times pumps the arm up and down. The beam also comes on at once, before the torch is up.
3. **A taken thing jumps to the hip first.** `WorldItem._apply_held` sets `_draw = 0` (`world_item.gd:387`), so a bar leaves the shelf, vanishes, and rises from the pocket. The hand did reach for the shelf, but it brings nothing back.
4. **The torch changes hands with no transition.** `HeldHands.torch_side()` (`held_hands.gd:59-64`) answers "left" as soon as an item begins to be drawn, so the torch should go from the right hand to the left between two frames.

**The phone on Q [guess, needs frames].** `camera_feel.gd:70` narrows the whole view to 48 degrees in 0.28 s (`phone_pose.gd:6`, `:12`). If the torch was out, at that same time it is still going down for 0.25 s and only then does the phone come up. So the world zooms first, and whatever is near the camera swells. That fits "it distorts".

---

## 5. Phone, driving, microphone

**Phone.** Texts give the next task, make friends feel real, and carry the scare. In Woodbury a message asks whether somebody else is with you. In Scratch Creek the partners can text each other, an icon shows when the other is on the phone, and people enjoyed joking that way. Dread Central wanted a choice of replies in episode 1. **How a reply is typed I could not confirm.**

Ours is richer as an object (keys, snake, radio, player messages). But all story messages are already in the inbox at the start (`phone_book.gd:75-84`). I found no code that delivers one **during** the ride.

**Driving.** It is for talk, not for skill: radio, horn, texts, a friend who comments on crashes. Complaints: heavy steering, cars that flip and get stuck, empty stretches. The co-op episode fills the empty road by giving the passenger the map.

**Microphone.** Norwood uses it in one place: you hide in a wardrobe, a volume meter appears at the side of the screen, too loud means caught. A student paper's essay praises that it comes as a surprise and does not cover the whole game. Later episodes repeat it once or twice each. Trouble: some microphones are not picked up, and I found no in-game sensitivity setting.

Ours goes further (monsters hear voice chat, a wardrobe can be given away by a whisper), but I found nothing that **shows** the player how loud they are: a search of `ui/hud/hud.gd` finds no meter.

---

## 6. Camera, people, picture

**Cutscenes.** In every dialogue shot the camera stays with the player, the other person faces you, the line is large and close to their face, with one or two replies under it. Waiting people are *busy*: a cook at the stove, a waitress with a full tray, a man leaning on the counter with his hands on the cup, a customer walking away from the till. I found no description of longer directed scenes.

**Walking and faces are the weak side.** Indie Hive calls the animation stiff; a Carson House review asks for better models and animation; a Scratch Creek review calls movement clunky. Do not take gait from here.

**Light, from the screenshots** [seen]:
- One warm lamp per picture, everything else blue. The lamp has a halo and lights the mist under it.
- Night sky is **dark blue, never black**, so roofs, trees and wires read as shapes.
- Nearly black branches at the edges frame the view.
- One bright sign says where to go (pizza place, motel, "stay with us").
- Sunset: strong yellow light from low down, long shadows, a dark grey-blue sky behind.
- Interiors are full of small labelled things in rows.
- Over it: grain, soft blur, slight colour fringe. It hides simple models.

Complaints about the picture: the VHS filter cannot be switched off (Norwood), wide screens are cropped (Ironbark), chases are too dark to find the way (Scratch Creek).

---

## 7. What the developer said

Little is open to read.
- Mukul Negi ("Rayll") was 19 when Input wrote about him (Oct 2021). First idea from horror-story videos; then players mailed him 132 stories. He nearly stopped after episode 1.
- October 2026 (Dread Central, Fangoria): he agrees the games work because the situation could happen to anyone, not only because of scares.
- 15 June 2026, Steam: he calls the co-op release a huge learning experience, says the schedule was tight because of the summer sale, and apologises for bugs. The patch of 14 June fixed softlocks, matchmaking, chat and colliders; he says the code was rebuilt after release. A mouse-sensitivity slider came a week after launch.
- The engine is Unity (itch.io pages).
- Not opened: the Sportskeeda interview (server refused), YouTube interviews.

**Voice, honestly.** The series is not silent. Steam lists no full audio for episodes 2 to 5, and one review says the companion in Woodbury has no voice, only text. But other reviews of Ironbark and Woodbury mention voice acting, so some parts (probably the narrator and the radio) are spoken. Scratch Creek has full English audio, and one of its top negative reviews says the voiced heroes hurt immersion. So: long talks as **text** are normal in this series and accepted; it is not proof that a game with no voice at all does as well. It does not speak against the owner's rule.

---

## 8. What players praise and hate

| Praise | Hate |
|---|---|
| Ordinary place, believable threat | Bugs that block the way: **99 mentions**, the top complaint about Scratch Creek |
| Atmosphere and sound (top praise for Ironbark, about 13% of reviews) | Chases: no checkpoint, no visible way, invisible walls (**36 mentions**; one reviewer died 10+ times, one was stuck about 40 minutes) |
| Co-op with a friend is fun (82 mentions) | Dragging furniture, above all the sofa (**35 mentions**) |
| Splitting the pair keeps the tension | The one who waits has nothing to do |
| Small toys and silly reactions | Long calm start with no unease (episodes 3 and 5) |
| Clues you understand only after the end (Woodbury) | Rushed ending, set-up things that never matter |
| Low price | Replaying chores and dialogue after a death |

Counts for Scratch Creek are from VaporLens, an automatic summary of reviews: good for order, not for exact numbers. Steam texts are the ten top reviews on each page, a small sample.

---

## 9. Lessons for CowHorror

### L1. F is a switch, not a holster
- **What.** First F: the hero takes the torch from the belt, and the beam clicks on when it is nearly up. Every next F: only the thumb moves, *click*, the dark torch stays in the hand. It goes to the belt after about 6 seconds switched off, or at once when the hand is needed (phone, heavy thing, hiding).
- **Where.** `flashlight.gd` (`toggle`, new "out" state beside `is_on`), `character_animator.gd:443`, one more synced value in `player_sync.gd`.
- **Why.** Ironbark: the flashlight sits in view and F *uses* it. It removes the owner's exact complaint.
- **Cost M.** Risk: a dark torch in the hand must not count as light for monsters; tests and bots read `is_on`.

### L2. One hand, one job
- **What.** Light, lighter and phone always in the **left** hand, things always in the **right**. If one must move, it is a visible motion, never a jump.
- **Where.** `held_hands.gd:59`, grips of the three flashlights, phone and lighter.
- **Why.** Ironbark's fixed sides. The player learns the picture of their own hands once.
- **Cost M. Ask the owner:** he is used to the torch on the right. Show two captures before choosing. Risk: the beam and its spill light must be moved and looked at again.

### L3. What you take comes from where it lay
- **What.** The hand reaches the shelf, closes, and brings *that* object to the holding place in one arc. Putting away: over the shoulder into the backpack. Dropping: from the palm, with the hand opening.
- **Where.** `world_item.gd` (`_apply_held` remembers the starting place; `_process` blends from it), the existing "take" gesture of 0.7 s. First try it on the station shelves and fridge.
- **Why.** The series has no hand and gets away with it; we show one, so the thing must be in it.
- **Cost M.** Risk: lag on guests. The thing may start its way only when the host has said yes; the hand can wait on it for a moment.

### L4. The phone comes up without the world zooming
- **What.** Order: torch down, then phone up, and the view does not narrow, or by a few degrees only and after the phone has arrived.
- **Where.** `camera_feel.gd:70`, `phone_pose.gd`, `pocket_light.gd` (`_shine`).
- **Why.** Theirs is a flat panel. Ours is nicer, but the zoom gives it away.
- **Cost S–M.** Risk: without the zoom the letters get smaller; `glass_corners` feeds the mouse and the sharp screen, so check both. Take ten frames of Q first: the cause is still a guess.

### L5. Food is eaten, not deleted
- **What.** Bar: three bites, the model gets shorter, crumbs, wrapper left. Water and energy drink: three gulps, the head tips. Fear goes down with each bite. A scare interrupts it and the rest stays in the hand.
- **Where.** `shop_service.gd:70` (gone at once) and `:90` (one "click"), `eat_tool.gd`, models of bar, water, energy drink, kurt.
- **Why.** Pizza, pasta and fish in the series go bite by bite, and reviews remember the meals.
- **Cost M.** Risk: in a chase it must stay quick (about 1.5–2 s), or nobody eats.

### L6. A checkpoint at the corn, and a way you can see
- **What.** New checkpoint where the team enters the corn. After two failures there the cow gives a little more room. The fed dog runs ahead on the trail and shows the way; without the dog, flattened stalks do.
- **Where.** `steppe_story.gd` `_is_in_the_corn` (between `cp1_5` and `cp2_0`), `game/story/field/*`, `game/npc/stray_dog.gd`.
- **Why.** "No checkpoint, no direction" is the main design complaint about Scratch Creek. Now a team death at the end of our 500 m field repeats the road as well.
- **Cost S** (checkpoint) **to M** (dog as guide). Risk: a checkpoint while the cow is close to somebody; save only in the quiet between waves.
- Already right: `cp1_5` is saved *after* the transformation, so that scene is not replayed.

### L7. Useless things that answer
- **What.** Station: tap and soap, flush, hand dryer, fridge door left open and the cashier grumbles, goods thrown at him and he reacts (three lines, then the price goes on the bill). Dog: pet it, not only feed it. Farm kitchen: a tap that coughs brown water, a radio that turns on **and the farmer hears it** (the radio was already idea 2.3 in `FUN_PASS.md`).
- **Where.** `levels/riverside_road` station, `azs_shop.gd`, `cashier_npc.gd`, `stray_dog.gd`, `levels/farmstead` house.
- **Why.** Dog, toilet, TV and thrown milk are what top reviews talk about; "cannot wash hands" is a real complaint.
- **Cost M** (each toy S). New lines need the owner's yes. Risk: sounds nobody has heard yet; toys must not block the story.

### L8. Messages arrive during the ride
- **What.** Three or four messages at story moments, before the bridge: Mom at the bench, the operator after the night cut, Mom again at the shop. Two ready answers each. After the bridge the phone says the last answer was **not delivered**, and it stays so.
- **Where.** `phone_book.gd`, `phone_post.gd`, `phone_mail.gd`; moments from `riverside_story.gd`; the silence after `bridge_collapse.gd`.
- **Why.** Texts are how the series gives warmth first and loneliness later. We lose the network at the bridge, but nobody was writing to us, so nobody misses it.
- **Cost M.** Text needs the owner's yes. Risk: four phones ringing at once; send each hero a different one.

### L9. Show how loud you are, but only when it matters
- **What.** In a wardrobe, with the farmer near, a small bar appears at the edge: your voice, and the line you must not cross. Nowhere else. Without a microphone the same bar shows held breath.
- **Where.** `hide_controller.gd`, `voice_chat.gd`, a small HUD part; the four big wardrobes of the farm house.
- **Why.** Their best-remembered use of the microphone: one place, a meter, a surprise. We already punish the whisper; we just do not say so.
- **Cost S–M.** Risk: friends on Discord make no sound in the game; the bar must respect the existing microphone setting.

### L10. Repair as three different motions, with a job for the free one
- **What.** Keep 2 + 2 + 2 seconds. Tape: the hand goes round the tyre. Lighter: the flame moves along the edge. Pump: the arms go up and down and the tyre visibly fills. A friend who shines on the wheel makes it a quarter faster.
- **Where.** `bike_tyres.gd`, "work" gesture in `interaction_driver.gd`, `thorn_stop.gd`. The same idea later for the pickup.
- **Why.** Coffee and fire have a different motion in each step; driver and map-reader are both needed.
- **Cost M.** Risk: do not add key-mashing; holding E must stay enough.

### L11. Heavy things: once, short, never lost
- **What.** Walk every part of the pickup with a stopwatch: under about 45 s of carrying each, no door that catches the wheel, no second trip after a death if it was already near the garage. **No** physics furniture for two.
- **Where.** `levels/farmstead`: wheel in the hayloft, jack in the slaughterhouse, battery in the cellar.
- **Why.** Sofa (35 mentions) and luggage are the most hated jobs of the series.
- **Cost S** (measure) **to M** (move things). Risk: moving parts changes the map; ask the friend who builds it.

### L12. People who are busy
- **What.** Everybody who waits has a job for the hands, stops it to talk, turns head first and body second, and goes back to it. Cashier: counts coins, wipes the counter. Couple: shares seeds. Arman: cleans the lens, checks the brakes.
- **Where.** `cashier_npc.gd`, `bench_couple.gd`, `road_friend.gd`.
- **Why.** Diner and pizza place look alive in one still picture because of it, with simple models.
- **Cost M.** Risk: `road_friend.gd` is large and shared by many scenes. Gait itself: see the other notes.

### L13. Two answers instead of one line
- **What.** In three places the nearest player may choose one of two short answers (Arman at the start, the cashier, Arman after the toilet). Same story, a different line back. Silence is allowed.
- **Where.** `game/dialogue/conversation.gd` (I saw no choice in it), `ChapterOneTalks`.
- **Why.** Nearly every dialogue screenshot shows replies: it is the cheapest way to make a talk yours.
- **Cost M.** Text needs the owner's yes. Risk: four players, one choice; show everybody who answered.

### L14. One lamp, blue night, black edge
- **What.** Check ten fixed views (station from the road, bridge, blue sign, tree, corn edge, farm gate, yard, house, barn, slaughterhouse) against four questions: is there one warm lamp? is the sky lighter than the ground shapes? is there something dark near the camera? does one bright thing say where to go?
- **Where.** `levels/riverside_road`, `levels/steppe_road`, `levels/farmstead`; the station sign first.
- **Why.** It is what makes simple models look expensive in their screenshots.
- **Cost M.** Risk: lamps cost frames on weak laptops; PS1 look stays, and grain or blur needs an off switch.

### L15. Learn hiding as a joke first (optional, story)
- **What.** Under the bridge or on the riverside Arman counts to ten "for the video", everyone hides, he finds them by sound and laughs at who talked.
- **Why.** Woodbury teaches hiding as a game with a friend and then sends an intruder. Ours first asks for silence when death is near.
- **Cost M. Needs the owner's yes.** Risk: makes the calm part longer. If accepted, 60 seconds at most and skippable.

### L16. No dead ends before new content
- **What.** One pass through chapters 1 and 2 with two and with four copies: at every step ask what happens if a player falls, dies, leaves, throws the key thing away, or stands in the door. Each step must have a way out by itself.
- **Where.** `riverside_story.gd`, `steppe_story.gd`, `farmstead_story.gd`, `team_patience.gd`.
- **Why.** Same developer, same style: 85–91% for the solo episodes 2–5, 74% for the co-op one. Bugs are the top complaint, and he says himself the date was too tight.
- **Cost M.** Risk: the result does not show on a screenshot, so it is easy to skip.

### Order I would do them
1. L1, L3, L2, L4 (the hands: the owner's own words).
2. L16, L6 (nothing blocks, little repeats).
3. L5, L7, L10 (alive).
4. L12, L14.
5. L8, L9, L13, L11.
6. L15 if the owner says yes.

### Do not take
Floating things without hands. The stiff walking. Forty-five minutes of chores. Furniture for two. Doors that kill the moment you open them. A filter that cannot be switched off.

---

## 10. Contradictions and gaps

1. **Pick-up motion** in the series: not described anywhere I could open. Needs somebody to watch a video for a minute.
2. **Typed replies** on the phone: not confirmed. One achievement needs a message sent by hand in Scratch Creek.
3. **Is the flashlight visible when it is off** in the series? Unknown. L1 is our design, only supported by the "F to use" prompt.
4. **Exact minutes** per part: nobody publishes them; the shares in section 2 are estimates.
5. Guides for Scratch Creek contradict each other; some look machine-made. I used the ones that agree with the store page and each other.
6. Rayll on *why* he does things (microphone, camera, animation): almost nothing. Fandom wiki answered 402, Sportskeeda 405, Destructoid, Neoseeker and Dot Esports 403.
7. Review percentages differ by source and day: Scratch Creek 74% (Steam, English, today), 76% (Niklas Notes), 55% "positive sentiment" (VaporLens, another method).
8. **How much is voiced** in episodes 1–5: Steam and the reviews do not match fully (section 7).
9. In our game: L4's cause is read from code, not seen. The hand swap (L2) and the jump to the hip (L3) are also read, not run.

---

## 11. Sources (all opened 2026-12-28 unless marked)

Steam store: [Home Alone](https://store.steampowered.com/app/1671340?l=english), [Norwood Hitchhike](https://store.steampowered.com/app/1763050?l=english), [Carson House](https://store.steampowered.com/app/2120900?l=english), [Ironbark Lookout](https://store.steampowered.com/app/2506160?l=english), [Woodbury Getaway](https://store.steampowered.com/app/2961530?l=english), [Scratch Creek](https://store.steampowered.com/app/4121170/)

Developer posts: [100K+ copies, 15 Jun 2026](https://steamstore-a.akamaihd.net/news/externalpost/steam_community_announcements/1835236783572235), [major patch, 14 Jun 2026](https://steamstore-a.akamaihd.net/news/externalpost/steam_community_announcements/1835236783566887), [co-op at release, single-player planned, 5 Jun 2026](https://steamstore-a.akamaihd.net/news/externalpost/steam_community_announcements/1834602721191543); read through the [Steam news feed](https://api.steampowered.com/ISteamNews/GetNewsForApp/v2/?appid=4121170&count=30&maxlength=3000)

Screenshots looked at (23 in all, from the store pages of episodes 3 to 6; the ones used here): [Ironbark flashlight](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/2506160/ss_475e86682d6015fbd3c4c6ae61383b15e8036de4.1920x1080.jpg), [Woodbury basement](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/2961530/ss_2ea73bcef3790b337640923885dfe843dac0e522.1920x1080.jpg), [Carson House basket](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/2120900/ss_5351e6987aea1872457d2cff7dcc4adfc847ab20.1920x1080.jpg), [Woodbury driving](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/2961530/ss_0a15d05819eb35e6a8622242fd22104be59e185c.1920x1080.jpg), [Scratch Creek passenger](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/4121170/acf4fb00f1c689c93df3d716e08ee8d3390ed7c8/ss_acf4fb00f1c689c93df3d716e08ee8d3390ed7c8.1920x1080.jpg), [Scratch Creek guest house](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/4121170/2ff888ba241d41cef1fed45511083a527985e848/ss_2ff888ba241d41cef1fed45511083a527985e848.1920x1080.jpg), [Ironbark diner](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/2506160/ss_169639bd560022208861366511813c92c5c98451.1920x1080.jpg)

Player reviews (ten top ones per page): Scratch Creek [negative](https://steamcommunity.com/app/4121170/negativereviews/?browsefilter=toprated&filterLanguage=english) and [positive](https://steamcommunity.com/app/4121170/positivereviews/?browsefilter=toprated&filterLanguage=english), Woodbury [negative](https://steamcommunity.com/app/2961530/negativereviews/?browsefilter=toprated&filterLanguage=english) and [positive](https://steamcommunity.com/app/2961530/positivereviews/?browsefilter=toprated&filterLanguage=english), Ironbark [negative](https://steamcommunity.com/app/2506160/negativereviews/?browsefilter=toprated&filterLanguage=english), Carson House [negative](https://steamcommunity.com/app/2120900/negativereviews/?browsefilter=toprated&filterLanguage=english) and [positive](https://steamcommunity.com/app/2120900/positivereviews/?browsefilter=toprated&filterLanguage=english), Norwood [negative](https://steamcommunity.com/app/1763050/negativereviews/?browsefilter=toprated&filterLanguage=english) and [positive](https://steamcommunity.com/app/1763050/positivereviews/?browsefilter=toprated&filterLanguage=english); summaries: [VaporLens](https://vaporlens.app/app/4121170/fears_to_fathom_scratch_creek), [Niklas Notes, Ironbark](https://niklasnotes.com/dashboard/game/35400/fears_to_fathom_ironbark_lookout)

Critics: [Adventure Gamers, Ironbark](https://adventuregamers.com/games/fears-to-fathom-ironbark-lookout), [Indie Hive, Ironbark, 30 Jan 2024](https://indie-hive.com/fears-to-fathom-ironbark-lookout/), [GameGrin, Carson House, 17 Jul 2023](https://www.gamegrin.com/reviews/fears-to-fathom-carson-house-review/), [Dread Central on Home Alone](https://www.dreadcentral.com/editorials/483398/ultra-indie-spotlight-sunday-fears-to-fathom-shows-how-terrifying-the-ordinary-can-be-2/), [Brewster Bear Facts on microphones, 25 Apr 2024](https://www.brewsterbearfacts.com/arts-culture/video-games/implementing-mic-detection-in-horror-games/)

Developer and business: [Input/Inverse, 27 Oct 2021](https://www.inverse.com/input/gaming/mukul-negi-rayll-fears-to-fathom-home-alone-norwood-hitchhike), [Fangoria, 16 Oct 2026](https://www.fangoria.com/fears-to-fathom-adaptation/), [Dread Central, 16 Oct 2026](https://www.dreadcentral.com/news/594101/fears-to-fathom-video-game-franchise-getting-feature-adaptation-from-sryn-productions/), [JoBlo, Oct 2026](https://www.joblo.com/scarlet-stallone-fears-to-fathom/), [Wikipedia](https://en.wikipedia.org/wiki/Fears_to_Fathom), [itch.io, episode 2](https://rayll.itch.io/fears-to-fathom-ep2), [itch.io, episode 5](https://rayll.itch.io/f2f-ep5)

Walkthroughs and mod: [ShowGamer, episodes 1–5](https://showgamer.com/en/prohozhdeniya-igr/2578-prohozhdenie-fears-to-fathom-gayd-po-vsem-epizodam), [ShowGamer, Scratch Creek](https://showgamer.com/en/prohozhdeniya-igr/4597-prohozhdenie-fears-to-fathom-scratch-creek), [Whisper of the House, Scratch Creek](https://www.whisperofthehouse.com/fears-to-fathom-scratch-creek/walkthrough), [Nerdschalk, Scratch Creek story](https://nerdschalk.com/fears-to-fathom-scratch-creek-story-and-ending-explained/), [VR mod for episodes 1–4](https://github.com/pau1is/fears-to-fathom-vr)

Could not open: Fandom wiki (402), [Sportskeeda interview](https://www.sportskeeda.com/esports/news-rayll-creating-fears-fathom-series) (405), Destructoid, Neoseeker and Dot Esports (403), web archive (blocked for this tool), YouTube interviews (no transcript).
