# R07. Touching the world: doors, drawers, repair, carrying, stealing, paying

> **Кратко (RU).**
> 1. Самый важный урок свежий: в мае 2026 Phasmophobia добавила анимацию рук ко всем действиям, получила волну жалоб на «вязкость», извинилась и к июлю убрала анимации смены предмета, взятия, броска и дверей. Значит, рука должна быть видна, но никогда не должна заставлять ждать.
> 2. Правило: чем чаще действие, тем оно короче. Взять, щёлкнуть, открыть: до 0,2 с до касания, следующая кнопка принимается сразу. Долгое и красивое только там, где это бывает один раз за главу.
> 3. Удержание E хорошо, когда отпустить это тоже решение. Сейчас у нас отпустил, и работа тает втрое быстрее, чем шла. Надо: прогресс остаётся, работа громкая, отпустил, и стало тихо. Дёшево, а засовы, решётка и колесо станут страшными.
> 4. Физику «тащи дверь мышкой» из Amnesia брать не надо: её доводят годами, а в сети и с геймпадом она ломается. Берём результат: коротко нажал, дверь открылась; держишь, она приоткрывается тихо, и в щель можно смотреть.
> 5. Найдено в коде: тряска фонарика слышна на 3 м, а фермер не слышит ничего тише 6 м. На ферме это работа без риска: около 12 раз и 30 секунд на один фонарик. Ещё ключ с пояса срывается с 2,6 м, куда рука не достаёт.
> 6. Ниже договор взаимодействия и готовые сценарии по долям секунды: дверь, шкаф, шина, детали пикапа, фонарик, засов, решётка, ключ, собака, газета, касса.

Date of all page reads: **2026-12-28**. Outside research. Our own code was only read, nothing was run or changed.

Marks used below:

| Mark | Meaning |
|---|---|
| **[page]** | I opened the page. Pages reach me through a small model that extracts text, so wording is paraphrase unless in quotation marks |
| **[search]** | only seen in a search result, the page itself was closed to me or not opened |
| **[code]** | read by me in our repository at `67033c4` |
| **[a01] [a03] [r01]** | taken from the sister notes in this folder, not checked again |
| **[calc]** | worked out from constants |
| **[guess]** | my judgement; tune it with film strips and the owner's eye |

This note builds on `a03_world_interaction.md` (what is wrong in our game, object by object) and `a01_hands_state.md` (hands). I do not repeat their tables. I add outside evidence, correct a few of their numbers, and give the designs.

---

## 1. The answer in short

1. A touch feels good when four things meet: the **hand** is there, the **object** answers, the **sound** lands with it, and the player **never waits for the picture**.
2. A touch becomes a chore in three ways: it is **repeated** with no change, it **cannot be interrupted**, or it has **no consequence**.
3. The strongest lever for horror is not animation. It is that work is **loud**, and that letting go is a **real choice**. We already have the noise system. We lack the choice and the feedback.
4. So: short and cancellable for everyday touches, staged and physical for about ten story touches, one rule for all.

---

## 2. What other games show

### 2.1 Phasmophobia, May to July 2026: the warning for our plan

This is the closest and freshest case: a co-op first-person horror game that did exactly what our owner asks for, and had to take part of it back.

| Date | What happened | Source |
|---|---|---|
| 5 May 2026 | Update 0.17: new bodies, and character animations for equipment, objects and the environment. Flashlights go to the **left hand**. Everything carried is visible on the body. Doors get physics and keep moving after you let go | [page] [Kinetic Games](https://www.kineticgames.co.uk/news/phasmophobia-player-character-update-01700) |
| 5-11 May | Players call it sluggish; switching plays an animation; items block the view; salt is placed at the end of its animation. About 3,700 negative Steam reviews from 5 May | [page] [Automaton](https://automaton-media.com/articles/newsjp/20260512-442434/) |
| 11-12 May | The developer apologises. 0.17.1.0: switch animation **removed**, salt lands at the **start** of its animation, hold poses moved out of the view | [page] [patch notes](https://kineticgames.co.uk/news/phasmophobia-v01710-patch-notes) |
| 21 July | 0.18.0.0: the hand animations for grabbing, dropping, moving doors and hovering removed "to speed up gameplay". Others still see the drop animation. Any Use animation can be cancelled by pressing Use again | [page] [preview](https://kineticgames.co.uk/news/phasmophobia-quality-of-life-update-preview), [notes](https://patchbot.io/games/phasmophobia/articles/879-v01800-13-willow-street-rework-quality-of-life-1) |

**What it does not prove.** The update also had ugly faces, bugs and stutter, so the anger is not about hands alone. Phasmophobia is replayed for hundreds of hours; ours is a story played once or twice. We can afford more hand than they can.

**What we take:**
- The *result* (light on, thing mine, door unlocked) comes at contact or earlier, never at the end of a clip.
- The next key is always accepted. A clip never locks the player.
- The own view may be shorter than what friends see.
- Hold poses stay out of the middle of the picture.
- What they kept: left-hand light, things visible on the body.

### 2.2 Amnesia and Penumbra: mouse physics

From Thomas Grip's post of 3 September 2010 [page] ([Frictional](https://frictionalgames.com/2010-09-lets-not-forget-about-physics/)):

| Thing | What was wrong in Penumbra | What Amnesia did |
|---|---|---|
| Doors | You had to grab the right spot; bad under stress | Grab anywhere; about a week of tuning; the door **stays where you leave it** |
| Drawers | Went on sliding after you stopped | Quicker to react, stop when you stop |
| Valves | The most complaints of all; grabbing the centre did nothing | Rebuilt: grab anywhere, the game reads which way you mean |
| Held things | A version that snapped things to a fixed place felt wrong | Real physics, but without lag |

He writes of almost five years with that system. In The Bunker (2023) nearly every touch can be heard by the monster, which reacts even inside the walls [page] ([Point'n Think](https://www.pointnthink.fr/en/frictional-games-the-bunker-a-turning-point-for-the-series/)).

**For us:** do not take the mouse dragging. It needs years, it fights the network (our host decides everything) and the gamepad. Take the three results: *grab anywhere*, *stays where you leave it*, *stops when you stop*.

### 2.3 Voices of the Void: everything can be touched, and the price of it

- A lo-fi horror game, 4.9 of 5 from 6,158 ratings on itch.io [page] ([itch.io](https://mrdrnose.itch.io/votv)). So "touch everything" in a rough look works.
- Its controls split the players. When 0.9 changed them (thread opened 31 October 2025, 77 replies) people named: delay from "hold to interact", things grabbed by accident, containers that need a held key and a scroll. Others found it quicker. The threshold between tap and hold is a setting, 0.2 s by default [page] ([thread](https://itch.io/t/5482623/how-to-return-the-old-controls-in-090)).
- An older thread: "grab" and "hold" are different commands with nearly the same name; "arm busy" messages; storing and dropping are separate keys [page] ([thread](https://itch.io/t/3963223/suggestions-for-control-improvements)).

**For us:** many things to touch, **one** key. E does the obvious thing. Holding E does the slower, careful version of the *same* thing. No third meaning.

### 2.4 R.E.P.O.: physics is the whole game

- 96% positive of 144,930 reviews [page] ([Steam](https://store.steampowered.com/app/3241660/REPO/)). Carrying fragile things together *is* the game.
- It is still being repaired 20 months later: grab stutter (5 November 2026) and grab strength that changed with the frame rate (November 2026) [page] ([Steam news feed](https://api.steampowered.com/ISteamNews/GetNewsForApp/v2/?appid=3241660&count=60&maxlength=2500)).

**For us:** do not add physics carrying as a side dish. The wheel and battery need a clean two-hand carry, not a simulation. r01 found that dragging a sofa for two was among the most hated parts of Fears to Fathom: Scratch Creek.

### 2.5 Doors: the best horror instrument there is

| Game | Door | Source |
|---|---|---|
| Outlast (2013) | One button, two ways: ease it open or throw it. Hands touch walls when you stand close. In a chase you burst through and slam it behind you | [page] [Saving Content](https://www.savingcontent.com/2013/09/10/outlast-review/) |
| Resident Evil Requiem (2026) | Nudge it a few centimetres and look through the gap. Closing it gently slows the hunter. Slamming draws those who hunt by sound; you can use that as bait | [page] [FinalBoss](https://finalboss.io/resident-evil-requiem-made-me-terrified-of-doors) |
| Call of Duty: Modern Warfare (2019) | Open, slam, or crack open to peek | [page] [Gamepressure](https://www.gamepressure.com/editorials/why-are-game-developers-afraid-of-doors/z93ea) |
| The Last of Us Part II | Doors swing both ways so you never pull one into yourself. Holding a button to close it was tried and dropped as unsatisfying; doors shut themselves in fights | [page] same article |
| Half-Life: Alyx | Doors open both ways: getting through matters more than realism | [page] [Engadget](https://www.engadget.com/2020-03-31-half-life-alyx-valve-interview-vr.html) |
| Visage | A reviewer would rather have doors that never open not answer at all | [search] PlayStation LifeStyle |

Ours already opens away from the player, waits for the hand (0.16 s), and slams at a run [code] `game/interaction/door.gd:7-16`. What is missing is the **middle speed: the crack**.

### 2.6 Holding a button: when it is good

| Fact | Source |
|---|---|
| Dead by Daylight, generator: 90 s alone. **Progress stays** when you let go. Four pairs of pistons start one after another, at about 0, 25, 50 and 75%: you read the progress on the machine itself | [page] [wiki](https://deadbydaylight.wiki.gg/wiki/Generators) |
| Two people: 85% speed each, about 53 s together. Four: about 41 s | [page] same |
| Skill check there: 8% chance each second, 1.1 s long, good zone 13% of the dial, great zone 3% (+1%), a miss costs 10% and makes a loud bang | [page] [wiki](https://deadbydaylight.wiki.gg/wiki/Skill_Checks) |
| Xbox guideline: look hard at every hold of **2-3 seconds or more**; give another way | [page] [XAG 107](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/107) |
| The Long Dark has a setting that turns every hold into a press | [page] same |
| Offer hold, toggle or automatic as a choice | [page] [Game Accessibility Guidelines](https://gameaccessibilityguidelines.com/avoid-provide-alternatives-to-requiring-buttons-to-be-held-down/) |
| Players against holds: it breaks the flow. Players for: it is a built-in "are you sure", and you can **break it off and run**, unlike a locked animation | [page, forum] [CONTROL Resonant](https://steamcommunity.com/app/3669870/discussions/0/589564796296370117/) |

**Conclusion.** The last line is the heart of it. A hold is worth having in horror because you can let go. We punish letting go.

### 2.7 Loud tools: The Bunker

- The torch works on a dynamo: you must charge it by hand and that is loud, so even light is a decision [page] ([Point'n Think](https://www.pointnthink.fr/en/frictional-games-the-bunker-a-turning-point-for-the-series/)).
- The creative lead wants handling "fiddly enough for it to create tension and be realistic, but not be frustrating" [page] ([DualShockers](https://www.dualshockers.com/amnesia-the-bunker-combat-preserve-series-roots/), 15 Feb 2023). To know how many bullets are left you must look into the cylinder: a second or two.
- Under the running generator lies a barely heard tone that suggests running out [page] ([Superjump](https://www.superjumpmagazine.com/the-making-of-amnesia-the-bunker/), 30 Jul 2024).

### 2.8 Cars: Pacific Drive and My Summer Car

- Pacific Drive: swapping parts should be easy; the player need not know which tool to use. Habits and small rituals make the car a character [page] ([Game Developer](https://www.gamedeveloper.com/design/the-secret-sauce-of-pacific-drive-s-spooky-vibes-maintaining-your-car), 1 Nov 2022).
- The team dropped a menu for swapping panels: you take one off, lay it down, fit the new one [search, the page is gone].
- My Summer Car: bolt by bolt with the right spanner and the mouse wheel. Loved by a niche, but the size of the spanner is the main friction [search].

**For us:** the way of Pacific Drive. The part goes into its place under your hands. No tool choice, no bolt sizes.

### 2.9 Little games inside a job

- **Dredge**: if you press nothing, the fish is still caught. Good timing makes it quicker, a mistake slows it. "Not frustrating" was a pillar [page] ([Game Developer](https://www.gamedeveloper.com/design/trawling-in-the-deep-how-black-salt-games-made-spooky-fishing-rpg-i-dredge-i-), 27 Apr 2023).
- **Schedule I**: praised because chores became small hand movements; also criticised as boring after many repeats, and players ask how to switch them off [search; PC Gamer 31 Mar 2025 opened only as a headline].
- **Kingdom Come**: picking a pocket is a hold; the longer you search, the more time and better things you have [page] ([wiki](https://kingdomcomedeliverance.wiki.gg/wiki/Pickpocketing)). Guides add that holding too long gets you noticed [search].

### 2.10 Small things and paper

- **Gone Home**: tossing things about by default felt like being a vandal, so the game offers "put back" when you look at the place it came from. The creator invites everybody to copy it [page, partly search] ([PC Gamer](https://pcgamer.com/anybody-who-wants-to-copy-put-back-into-their-gamei-invite-you-to-do-so-says-gone-home-creator-on-keeping-a-tidy-house), 29 Sep 2017).
- **Papers, Please**: its maker found that just moving documents about is fun; only paper and stamps are heard, no music [search].
- **Visage**: things in both hands and awkward placing were a steady complaint [search: Wccftech, Game Informer].

### 2.11 Alien: Isolation: the weight of a lever

- Grab with the trigger, then turn with the stick; the movements have weight [search: Nintendo Life, page closed to me].
- A critic loved flipping switches, pulling levers and welding because it made him *be* an engineer, and leaning back in the locker. He found long walks from lever to lever slow, and hated terminals that look alive but are not [page] ([Brendan Keogh](https://brkeogh.com/2014/10/17/notes-on-alien-isolation/), 17 Oct 2014).
- Another complained that one cover opens while a hundred other things are dead [page] ([Adrian Chmielarz](https://www.theastronauts.com/2014/10/alienating-player-first-60-seconds-alien-isolation/), 18 Oct 2014).

### 2.12 Hands on screen

- Overwatch's lead animator: hands must never cover the aim or clutter the view; a reload was moved to the other hand because the first version blocked the picture; watch first-person clips from outside too [page] ([Inven Global](https://www.invenglobal.com/articles/1187/how-overwatchs-first-person-animation-breathed-life-into-heroes)).
- Firewatch: a small reticle grows over a thing you can use, its name fades in only when you are near [page] ([Campo Santo](https://blog.camposanto.com/post/92161541664/feedback-is-the-lifeline-that-connects-the-player), 18 Jul 2014).

### 2.13 Theory and hard numbers

| Fact | Number | Source |
|---|---|---|
| To feel "I did it", the answer must come within | **0.1 s** | [page] [Nielsen](https://www.nngroup.com/articles/powers-of-10-time-scales-in-ux/) |
| Thought keeps flowing up to | 1 s | same |
| Sound and picture seem apart when sound is early by / late by | **45 ms / 125 ms** (TV tests with experts, so only a guide for us) | [page] [Wikipedia on ITU-R BT.1359-1](https://en.wikipedia.org/wiki/Audio-to-video_synchronization) |
| "Juice" in an action RPG, 3,018 players, four levels | **medium and high** beat both none and extreme | [search + page] Kao 2020, [survey](https://ar5iv.arxiv.org/html/2011.09201), DOI 10.1016/j.entcom.2020.100359 |
| Steve Swink's principles | predictable result; small variety each time; immediate feedback; impact that tells weight | [page] [Game Developer](https://www.gamedeveloper.com/design/principles-of-virtual-sensation) |

Our drawers knock 0.46-0.84 s after they have stopped [a03]. That is four to seven times past the limit where people notice.

### 2.14 Weak evidence, use with care

- PEAK: with empty hands you offer a hand and pull a friend up [page] ([TheGamer](https://www.thegamer.com/peak-beginner-tips-trick-guide/), 20 Jun 2025). How long eating takes: not found.
- Lethal Company: weight slows you, down to about 20% speed at 315 lb by a fan's measurement [search]. For us "heavy" as one simple state is enough.

---

## 3. Feels good or feels like a chore

| Feels good | Feels like a chore |
|---|---|
| Something changes at least twice a second | A ring fills, the world stands still |
| You can stop, and what you did stays | Letting go throws it away |
| It is loud and you know it | It is loud and nobody told you, or it costs nothing at all |
| Two or three different motions | The same motion again |
| Done once in a chapter, leaves a mark | Done twelve times, leaves nothing |
| The part goes in under your hand | You wait, then the part is there |
| Wrong moment is your own mistake | Wrong pixel, wrong tool, wrong key |

---

## 4. Our own numbers, seen this way

| Job | Hold | How often | Comment |
|---|---|---|---|
| Tyre | 3 x 2 s | one bike each | Good length. Best sounds in the game |
| Truck parts | 1.5 (tarp) + 4 + 4 + 7 + 3 + 4 + 4 + 1 = **28.5 s** | once | [calc] from `farmstead_rules.gd:14-17`, `farm_pickup.gd:30`. Fine, if things move |
| Bolt from outside / inside | 3 s / 12 s | after a catch | `farm_cages.gd:16-18` |
| Wake a friend | 12 s | after a catch | `dream_rules.gd:18` |
| Grate | 5 s | once | `underground_rules.gd:31` |
| **Shaking the torch** | 1.5-3.4 s | every 13-38 s of light: **about 12 times, 30 s in all for one torch** | [calc] from `torch_contact.gd:8-9` and 270 s of charge |

So the job people do most is the one with the least in it.

### Three things found in the code [code]

1. **Shaking the torch is without risk on the farm.** It reports 3 m (`flashlight.gd:26, 238`). The farmer drops every noise under 6 m (`farmstead_farmer.gd:32`, test in `zorka.gd:725`). In The Bunker the same act is a decision because it is loud.
2. **A comment is out of date.** `farmstead_rules.gd:18` says he ignores anything under 9 m and only the wheel is loud. The limit is 6. So the jack (8), battery (6), belt (6) and every normal door (6, `noise_system.gd:13`) **do** reach him. The player is told by nothing.
3. **The key comes off the belt from up to 2.6 m** (`underground_rules.gd:53`). The own arm can come out about 1.2 m in all (0.66 m arm [a01], plus 0.5 shoulder and 0.1 slide, `interaction_driver.gd:48-49`). So in the scariest theft of the game the hand cannot touch the thing. The same holds for anything near the end of the 2.2 m ray (`player.tscn:83`).

---

## 5. How long may a touch take

The rule I take from Phasmophobia, Dredge and Schedule I: **time is a budget; price = length x number of times.**

| Class | Examples | Hand touches at | Whole visible movement | May it hold the player? |
|---|---|---|---|---|
| **A. Everyday** (dozens of times) | take, put down, click, drawer, cupboard, door | 0.12-0.20 s | up to 0.5 s | Never. Next key taken at once |
| **B. Now and then** (up to ten) | hide, sit, fridge, read, drink, shake | 0.2-0.3 s | 0.6-1.5 s | Feet slow, can be broken off |
| **C. Once** (story) | tarp, parts, key at the belt, grate, Arman's camera | 0.3-0.5 s | 1.5-7 s, in 2-4 different steps | Yes, but letting go always works |

All seconds here are [guess] inside the limits of section 2.13.

**Where I differ from the sister notes.** a01 proposes 0.42 s for drawing the torch. After the Phasmophobia case I would film 0.25, 0.35 and 0.45 s side by side and let the owner choose, with the result (light) not later than 0.25 s. With "F is only a click" (a01, r01) the draw happens rarely, so this is no longer the big question. For swapping things I would stay at 0.25-0.30 s.

---

## 6. Feedback layers, toned for horror

Shooters stack effects to make you feel strong. Horror needs the opposite: **small, heavy, close and uneven.**

| Layer | Do | Do not |
|---|---|---|
| Hand | Real contact, fingers close, slight strain on heavy things | Hands in the middle of the picture |
| Object | Slow start, hard stop, 2-4 degrees of settling | Bounce, stretch, glow bursts |
| Sound | Three parts: take hold, way, stop. Dry and near. 3+ versions, pitch +-6% | One loud all-purpose click; musical "success" sounds |
| Camera | Nod 0.2-0.4 degrees on contact, up to 0.8 on a heavy clank, over 0.12 s | Shake for everyday touches |
| Light | The torch dips when both hands work; a lamp flickers when the battery goes in | Coloured flashes |
| Breath | Held before the theft, let out after; a grunt on heavy lifts | A grunt on every drawer |
| Silence | 0.3-0.5 s of nothing after a loud clank, so everybody listens | Filling the gap |
| Screen | Small ring at the crosshair for holds; a loudness mark only when the noise can reach a monster | Big bars, "GREAT!" |

Camera movements follow the existing shake setting.

---

## 7. The interaction contract (version 2)

a03 gave five parts: anticipation, contact, response, sound, aftermath. I keep them and add what outside evidence demands.

| # | Rule | Test |
|---|---|---|
| 1 | **You see before you press** what it is, tap or hold, free or locked | every prompt has a kind |
| 2 | **The hand starts in the same frame**, before the network answers | own hand moves within 1 frame |
| 3 | **Contact in 0.12-0.20 s**; the thing does not change before it | thing still visible until contact |
| 4 | **The result comes at contact**, not at the end of the clip | light, ownership, lock change no later than contact |
| 5 | **Never wait:** a clip can be cut by walking, running, or the next key | press E, then run: speed is normal within 0.1 s |
| 6 | **While holding, the thing itself moves**, with a change at least twice a second | `progress` drives a node |
| 7 | **Letting go is safe:** progress stays (jobs of 2 s or more) | release at 50%, come back, still 50% |
| 8 | **What a monster hears, you hear**, and you see that it is loud | every noise report has a sound |
| 9 | **Sound sits on the movement:** never more than 45 ms early or 100 ms late | measured, as a03 did |
| 10 | **Every refusal answers in the hand first**, then in words; the second time it is short | no silent E |
| 11 | **It stays changed** and friends see the full movement, even when your own view is shorter | seen from another player |
| 12 | **Reachable:** a hand action starts only where the hand can get to | target within 1.2 m, or the body steps in |
| 13 | **Holds can be switched to presses** in the settings | one option for all |

If a thing cannot keep rules 1, 3, 4, 8 and 10, it gets no prompt.

---

## 8. The verbs, one by one

Times are from pressing E. "Now" lines come from a03 unless marked.

### 8.1 Door

| Press | What happens |
|---|---|
| **Tap** | 0 hand goes, 0.16 on the lever, creak starts, slow then free, 0.82 it stands. As now |
| **Hold E** (new) | 0.16 lever goes down without a click, then the door creeps open as long as E is held: 0-35 degrees in 1.6 s. Let go: **it stays there.** You stand at a gap a hand wide and look and listen |
| Tap on a door ajar | opens it wide, or shuts it when you stand behind it |
| Run | slam, as now |
| Locked | lever down, leaf jerks 1.5 degrees, rattle, the true reason. Second time only the rattle |
| Blocked by a body | starts, bumps, comes back |

- **No delay for the tap:** the game needs about 0.16 s to tell a tap from a hold. That is exactly the time the hand is under way (`HAND_SECONDS`, `door.gd:11`). The wait is hidden inside the reach. In Voices of the Void the same wait is visible and hated.
- **Noise:** normal 6 m (he hears it), slow 2.5 m (he does not), slam 15 m. One line of teaching is enough.
- **Build:** a third kind in `Interactable` (tap or hold), a share of opening kept by the host. `Door.hold_at` (`door.gd:254`) already places a door at a share.
- **Care:** monsters, saves and "is open" must know a door ajar. Below 60% it should count as shut for sight and paths [guess].
- **Where it pays:** the farm house, the toilet door at the station, the slaughterhouse.

### 8.2 Cupboard, drawer, fridge

| | Drawer | Cupboard | Fridge |
|---|---|---|---|
| 0.14 s | fingers on the handle | same | same |
| Way | 0.40 s, stops hard, things inside slide 2 cm on | 0.50 s, last 3 degrees swing back | sticks for 0.08 s, then the seal gives: "thup" |
| Stop | wooden knock on the last frame | small rattle | bottles clink, lamp on, hum louder |
| Empty | something worthless lies in it | same | bare shelf, a jar |

- E pressed again shuts it. No hold needed.
- Moving on without shutting is fine, it stays open. In the station the cashier may grumble about the fridge (text needs a yes; idea of r01).
- **Quiet noise** 3 m, under his limit, so searching is safe but a *slammed* one is not. Rule 8 then stays simple.

### 8.3 Take and put down

- Take: thing stays until the hand is there (0.18 s), then travels **with** the palm. If a friend was first, the fist closes on air and drops: a small honest joke.
- Put down (G): hand lowers 0.15 s, opens, thing leaves with its own turn.
- **Put back** (new, from Gone Home): when you hold a thing and look at the place it came from, the prompt says "Put back" and it lies there exactly as before. For shop goods this is also the way to change your mind before paying.

### 8.4 Mend a tyre (3 x 2 s, stays 6 s)

| Step | Hands | Bike | Sound |
|---|---|---|---|
| Tape | left holds the tyre, right carries the roll round it | tape grows with progress, the wheel turns a quarter | rip, rip, press |
| Lighter | flame along the edge, left thumb smooths | edge darkens, small smoke | flick, then hiss |
| Pump | both hands up and down, 3 strokes of 0.62 s | tyre swells a third with each stroke, the bike rises 2 cm | stroke, valve click |
| End 0.4 s | thumb presses the tyre | it holds | a dull "tock" |

- Interrupted: stays where it was (now the step runs back).
- The second player is not a copy: he shines a light or holds the wheel, and it is quicker (already "assisted").
- The roll and the lighter must be the real things from the hands, so the L key and the shop get a meaning.
- Leave the length alone. It is right, and `noise_every` 0.62 already fits three strokes (`bike_tyres.gd:52`).

### 8.5 Put a part into the truck

One pattern: **bring, set, fasten, the truck answers.** The hold only runs it.

| Part | Steps during the hold | The truck answers |
|---|---|---|
| Canister, 4 s | cap off 0.6, tilt 0.6, pours 2.3 (glug rises in pitch), down 0.5 | needle of the gauge lifts; empty can stays on the floor |
| Jack up, 4 s | five strokes of 0.8 | the body rises **with each stroke**, springs groan |
| Wheel, 7 s | both hands lift it on 1.6, four nuts of 1.2, tug 0.6 | each nut one ratchet and one clank: that is the 20 m noise |
| Jack down, 3 s | valve hiss | it settles, dust |
| Battery, 4 s | lowered in 1.4, two clamps of 1.2 | at the second a spark; cab lamp and dashboard glow for 0.5 s |
| Belt, 4 s | over three wheels, 1.2 each | snaps tight, the fan turns a little |
| Keys, 1 s | in, half a turn | dashboard clicks |

- **Progress stays**, so a team can do two nuts, hear the whistle, go dark, and come back. The silent whistle after each part (already in the game) then really matters.
- Both hands lie on battery and wheel (now there are none [a03]).
- Loudness mark at the crosshair only for the wheel and jack.

### 8.6 Shake the torch

Now: hold R 1.5-3.4 s, about 12 times per torch, no danger on the farm.

Proposal:
- **Each press of R is one shake** of 0.25 s with a flash of light; 2 to 5 shakes bring it back. Holding R goes on shaking by itself, so nobody must mash.
- The flashes are the reward and the horror: for a tenth of a second the room is lit. In some of them something may stand there [the scare needs the owner's yes].
- Fewer: 6-7 times per torch, not 12 (raise `SINKS_EVERY` to about 25-65 s).
- Louder: 7 m, so near the farmer it is a decision. Crouched and slow, one shake at a time, 4 m.
- **Owner's question**, because the bad contact is from his script and this makes the farm harder.

### 8.7 Open a cage bolt

| | From outside, 3 s | From inside, 12 s |
|---|---|---|
| Hand | on the knob of the bolt, not on the door | fingers through the bars |
| Movement | lifts, sticks, slides in two jerks, falls out | six shoves of 2 s; the bolt creeps 1.5 cm with each |
| Sound | scrape, scrape, clank | a clank per shove: 12 m |
| Let go | stays | **stays** |
| Rhythm | - | shove when he is far or carrying somebody, wait when he looks |

- Needs the bolt as its own small part on the door. Touch box from 1.0 x 1.6 m down to the bolt with some help in aiming (`farm_cages.gd:89`).
- `noise_every` 1.5 s now; make it 2.0 s so that every noise is one visible shove.
- Afterwards the friend gives a hand and pulls the prisoner up, 0.6 s (PEAK). Optional.

### 8.8 Force the grate (5 s)

Three pulls of 1.5 s with 0.25 s of rest between:
1. dust falls, one corner comes loose, short screech;
2. the bars bend 4 degrees, long screech;
3. it breaks, hangs for 0.2 s, falls (the good fall we have), then **half a second of silence**.

Each screech is a 12 m noise. Two people: one on each side, and it takes half. Stop after a pull: it stays bent.

### 8.9 Steal the key from the belt

This should be the best ten seconds of chapter 2.

| Time | What |
|---|---|
| before | The prompt appears only within **1.2 m**, behind him, crouched or walking slowly (now 2.6 m) |
| 0-0.3 s | hand goes out, own breath stops, ears close up a little |
| 0.3-1.3 s | hold E: fingers close round the ring; the bell must be kept quiet. Moving the mouse much or walking makes it ring |
| danger | when his "busy" is about to end, his own breathing **stops 0.6 s before** he turns. Let go: he heard nothing |
| 1.3 s | it comes free: one tiny clink, key in the hand, everything still |
| +1.6 s | he feels for it, groans (exists: `belt_key.gd:119`) |

- Let go early: nothing lost, try again. Progress here does **not** stay: this is the one job where holding on is the risk (Kingdom Come).
- Ring too loud: he looks round, no automatic catch.
- Risk: harder than now. The 150 s rule that he leaves the ring in the den stays as the way out.

### 8.10 Feed the dog

1. 0-0.4 s: tin over the bowl, the dog lifts its head.
2. 0.4-1.5 s: tilt and shake, lumps fall into the bowl, three soft sounds. The dog sniffs and gets up **during** this.
3. It eats for 6 s, tail going. The player is already free.
4. Afterwards "Pet" (tap): hand on the head, 1.2 s, three versions, the dog leans in. Works for everybody, always.

Petting the dog is among the most praised small things in Fears to Fathom reviews [r01].

### 8.11 Read a paper and put it back

- 0.18 s hand on it, 0.35 s it comes up **from the table into both hands** and the table is empty meanwhile. The view leans 3 degrees, the world behind gets dimmer, sounds stay clear (you listen while you read).
- E, Esc or a step: it goes back to exactly where it lay, 0.25 s, small slap. If a monster hunts: dropped at once.
- Friends see you holding a real sheet.
- One reader at a time per sheet? No: a second one gets his own view, nobody waits.

### 8.12 Pay at the till

| Step | What | Time |
|---|---|---|
| 1 | E at the counter: the team's unpaid goods are laid out in a row, a friend can add | 0.3 s each, 1.2 s at most |
| 2 | The cashier draws them over one by one: beep, price on the small green display | 0.45 s each, 3 s at most, quicker with many |
| 3 | E "Pay": **one** note goes from your hand to his | 0.5 s |
| 4 | the ready drawer springs open, coins, shut | 1.0 s |
| 5 | bag or things back into the hands and backpacks; the purse counter drops | 0.4 s |

- **No counting of coins.** The evidence is thin (forum posts and mods that simplify change in Supermarket Simulator [search]), but it is a job for one, while three others wait.
- Not enough money: he pushes one thing back with a finger. Better than a text.
- The list stays as a small receipt (a03, owner's question 2).
- Whole thing under 7 s, and nobody else is locked meanwhile.

### 8.13 Hide (short)

Two steps, not a cut: door (as 8.2), step in with the eyes gliding 0.6-0.8 s, doors pulled shut. Quick version 0.35 s when hunted. In Dead by Daylight the fast way into a locker is loud and the normal way quiet [search]: same idea as our doors: **tap = quick and heard (6 m), hold = slow and silent.** One grammar for doors and wardrobes.

---

## 9. What not to take

- Dragging doors with the mouse; physics carrying; tool sizes; counting change.
- Skill checks with a dial. They belong to a match, not a story; the skill here is *listening and letting go*.
- Mashing a key.
- A clip that must end before the next key works.
- Prompts on doors that never open. After the first honest rattle the prompt goes.

---

## 10. Lessons and order

| # | Lesson | Where | Cost |
|---|---|---|---|
| L1 | Never wait for the hand: result at contact, clip can be cut | all | M |
| L2 | Progress stays when you let go | `interactable.gd:17, 61-64` | S |
| L3 | Loud work you can see and hear | `repair_point.gd:89-104` | S-M |
| L4 | Tap or hold: the quiet door | `door.gd`, `interactable.gd` | M |
| L5 | The thing moves with the hold (truck, bolts, grate, tyre) | farm, steppe | L |
| L6 | The theft of the key as a scene | `belt_key.gd`, `underground_rules.gd:53` | M |
| L7 | Torch: presses, fewer, louder | `torch_contact.gd`, `flashlight.gd` | S |
| L8 | Reach: hand actions start where a hand reaches | `player.tscn:83`, `interactor.gd` | S-M |
| L9 | Sound in three parts on the movement | doors, `openables.gd` | S-M |
| L10 | Put back | `papers`, shop, items | S-M |
| L11 | Till under 7 seconds | station | M |
| L12 | Dog: feed in beats, then pet | `stray_dog.gd` | M |
| L13 | Setting "hold or press" + ring at the crosshair | `settings.gd`, `interactor.gd` | S |
| L14 | Hiding with the same grammar as doors | `hide_controller.gd` | M |
| L15 | Horror tone sheet: medium effects, silence after a clank | all | S |

**Order I would build:** L2, L13, L3 (a day or so of small changes that alter every job) → L1 with L9 (the shared timing of a03, steps 1 and 5) → L4 → L6 → L5 → L7, L8 → L11, L12, L10, L14.

Then test on five touches first (drawer, door, chocolate bar, tyre, bolt), film them, show the owner, and only then roll it out. Kinetic shipped everything at once.

---

## 11. Contradictions, gaps, questions

**Contradictions**
1. "Hands on everything" (the owner, Firewatch, Outlast) against "take the hands off" (Phasmophobia, July 2026). My way out: class A short and cuttable, class C rich.
2. a01 wants 0.42 s for a draw; I would test 0.25-0.45.
3. An automatic summary first told me the July patch did *not* remove the hand animations. The official text says it did; I checked two pages.
4. Dead by Daylight pages differ on the penalty of a missed check between wikis; I use the current one (10%).

**Gaps**
- Nothing here was seen moving: I cannot watch video. Outlast, Resident Evil and Alien timings in seconds were **not found**; my seconds are guesses inside perception limits.
- Not opened: Kotaku (403), Nintendo Life (403), Medium on Alien lockers (403), Vigaroe (no answer), The Sound Architect (certificate), Lukewarm Games (404), PC Gamer bodies (cut off), Frictional's 2009 puzzle post (connection), Swink's book, Kao's full paper.
- No developer explanation found for: Outlast doors, Voices of the Void controls, R.E.P.O. grabbing.
- Chilla's Art: only machine summaries of reviews (repetitive, bugs); nothing about how its hands or doors are made.
- Our delay over Steam for guests is not measured. Rule 4 depends on it: a guest's "contact" at 0.18 s hides a round trip up to that.
- Who hears the cow's and farmer's noises was read, not played.

**Questions for the owner (all optional)**
1. Quiet door by holding E: yes?
2. Torch: fewer sinkings but louder shaking, so the farmer can hear it?
3. The key: must one come really close (1.2 m) and hold for a second? It is scarier and harder.
4. The till with things on the counter and a note from hand to hand (same as a03)?
5. May petting the dog be possible at any time?

---

## 12. Sources

**Opened 2026-12-28**
- Phasmophobia: [0.17 update](https://www.kineticgames.co.uk/news/phasmophobia-player-character-update-01700), [0.17.1.0 notes](https://kineticgames.co.uk/news/phasmophobia-v01710-patch-notes), [Quality of Life preview](https://kineticgames.co.uk/news/phasmophobia-quality-of-life-update-preview), [0.18.0.0 notes](https://patchbot.io/games/phasmophobia/articles/879-v01800-13-willow-street-rework-quality-of-life-1), [Steam news feed](https://api.steampowered.com/ISteamNews/GetNewsForApp/v2/?appid=739630&count=40&maxlength=3500), [Automaton, 12 May 2026](https://automaton-media.com/articles/newsjp/20260512-442434/), [Xbox Wire on the design](https://news.xbox.com/en-us/?p=220740)
- Frictional: [Let's not forget about physics, 3 Sep 2010](https://frictionalgames.com/2010-09-lets-not-forget-about-physics/), [Superjump, 30 Jul 2024](https://www.superjumpmagazine.com/the-making-of-amnesia-the-bunker/), [DualShockers, 15 Feb 2023](https://www.dualshockers.com/amnesia-the-bunker-combat-preserve-series-roots/), [Point'n Think, about 2023](https://www.pointnthink.fr/en/frictional-games-the-bunker-a-turning-point-for-the-series/)
- Voices of the Void: [itch.io](https://mrdrnose.itch.io/votv), [controls thread 2025](https://itch.io/t/5482623/how-to-return-the-old-controls-in-090), [controls thread 2024](https://itch.io/t/3963223/suggestions-for-control-improvements)
- R.E.P.O.: [Steam](https://store.steampowered.com/app/3241660/REPO/), [news feed](https://api.steampowered.com/ISteamNews/GetNewsForApp/v2/?appid=3241660&count=60&maxlength=2500)
- Doors: [Saving Content on Outlast, 10 Sep 2013](https://www.savingcontent.com/2013/09/10/outlast-review/), [FinalBoss on Requiem, 13 Mar 2026](https://finalboss.io/resident-evil-requiem-made-me-terrified-of-doors), [Gamepressure, 26 Mar 2021](https://www.gamepressure.com/editorials/why-are-game-developers-afraid-of-doors/z93ea), [Engadget on Alyx, 31 Mar 2020](https://www.engadget.com/2020-03-31-half-life-alyx-valve-interview-vr.html)
- Holds: [Dead by Daylight generators](https://deadbydaylight.wiki.gg/wiki/Generators), [skill checks](https://deadbydaylight.wiki.gg/wiki/Skill_Checks), [lockers](https://deadbydaylight.wiki.gg/wiki/Lockers), [Xbox guideline 107](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/107), [Game Accessibility Guidelines](https://gameaccessibilityguidelines.com/avoid-provide-alternatives-to-requiring-buttons-to-be-held-down/), [forum on holds](https://steamcommunity.com/app/3669870/discussions/0/589564796296370117/)
- Jobs: [Pacific Drive, 1 Nov 2022](https://www.gamedeveloper.com/design/the-secret-sauce-of-pacific-drive-s-spooky-vibes-maintaining-your-car), [Dredge, 27 Apr 2023](https://www.gamedeveloper.com/design/trawling-in-the-deep-how-black-salt-games-made-spooky-fishing-rpg-i-dredge-i-), [Kingdom Come pickpocketing](https://kingdomcomedeliverance.wiki.gg/wiki/Pickpocketing), [PEAK tips, 20 Jun 2025](https://www.thegamer.com/peak-beginner-tips-trick-guide/)
- Things and hands: [Gone Home, PC Gamer, 29 Sep 2017](https://pcgamer.com/anybody-who-wants-to-copy-put-back-into-their-gamei-invite-you-to-do-so-says-gone-home-creator-on-keeping-a-tidy-house), [Overwatch hands](https://www.invenglobal.com/articles/1187/how-overwatchs-first-person-animation-breathed-life-into-heroes), [Firewatch feedback, 18 Jul 2014](https://blog.camposanto.com/post/92161541664/feedback-is-the-lifeline-that-connects-the-player)
- Alien: Isolation: [Keogh, 17 Oct 2014](https://brkeogh.com/2014/10/17/notes-on-alien-isolation/), [Chmielarz, 18 Oct 2014](https://www.theastronauts.com/2014/10/alienating-player-first-60-seconds-alien-isolation/)
- Theory: [Swink's principles](https://www.gamedeveloper.com/design/principles-of-virtual-sensation), [survey "Designing Game Feel"](https://ar5iv.arxiv.org/html/2011.09201), [Nielsen, 4 Oct 2009](https://www.nngroup.com/articles/powers-of-10-time-scales-in-ux/), [sound and picture sync](https://en.wikipedia.org/wiki/Audio-to-video_synchronization)

**Only seen in search results**
- Kao 2020 (DOI 10.1016/j.entcom.2020.100359), [PC Gamer on Schedule I, 31 Mar 2025](https://www.pcgamer.com/games/sim/schedule-1-is-great-because-it-knows-crafting-sucks-unless-you-turn-everything-into-a-fun-minigame/) (headline only), [Nintendo Life on Alien: Isolation](https://www.nintendolife.com/reviews/switch-eshop/alien_isolation), [Lukewarm Games on Pacific Drive](https://www.lukewarmgames.com/home/pacificdrive), [80.lv on Lucas Pope](https://80.lv/articles/lucas-pope-on-making-games-out-of-restrictions), [Visage at PlayStation LifeStyle](https://www.playstationlifestyle.net/review/839799-visage-review-pt-would-be-proud-ps4/), Wccftech and Game Informer on Visage, My Summer Car guides, Supermarket Simulator forum and mods, Lethal Company weight (Reddit)
