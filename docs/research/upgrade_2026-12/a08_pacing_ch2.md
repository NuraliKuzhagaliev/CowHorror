# A08. Chapter 2 as a game loop: the farm, the basement, the tunnels, the dreams

> **Кратко (RU).**
> 1. Основа хорошая: большая карта с кольцами, понятные звуки фермера, клетка вместо смерти, тяжёлое колесо, поимка всей команды, живой финал. Ломает впечатление не идея, а то, что игра почти ничего не объясняет.
> 2. Главный провал: ключ на поясе. Подсказки «сорвать» нет, пока фермер не «занят», а занят он примерно 7 секунд из 45 и обычно за закрытой стальной дверью. Через 2,5 минуты он молча уносит ключ в логово, а подсказка приходит через 10 минут.
> 3. Фермера каждые 14–20 секунд отправляют к точке, ближайшей к игроку, а механизм «передышки» на ферме отключён пустой функцией. Поэтому нет спокойных минут и нельзя ничего спланировать. В соло это, судя по коду, приводит его прямо к клетке пойманного.
> 4. Поиск деталей вслепую: список говорит, чего не хватает, но не где искать. Самое заметное здание, ангар, не содержит ни одной детали.
> 5. Провисает в трёх местах: осмотр пустой фермы без конца и угрозы, повторяющиеся сны, поиск ключа. Шкала страха на ферме почти ничего не меняет.
> 6. Сначала дешёвые правки (сообщения, подсказки, блеск ключа, клетка, неверный текст «в сарае»), потом спокойствие и распорядок фермера, потом постановка сильных сцен.

Date: 2026-12-28. Read-only audit of `main` at 67033c4.

**How to read the marks.** **[code]** = I read it in the code. **[calc]** = I computed it from numbers in the code or from marker positions in
`env_farm.glb`. **[guess]** = my estimate. Nothing here was run: Godot was not allowed. I found **no measured play time of chapter 2 anywhere in the
documents I read**, so every "first time" duration is a guess.

---

## 1. The loop in one picture

```
ARRIVE -> LOOK -> MEETING -> SEARCH (5 parts, any order) -> CAPTURE (forced) -> BASEMENT -> KEY (belt) -> START -> ESCAPE -> finale
         no enemy   sack      farmer hunts                    everybody loses     dream,      stealth       3 cranks  5 rams   live scene
         no limit   42 s                                                          grate
```

| Phase | Goal on screen | Risk | What the player knows | Resource | Recovery |
|---|---|---|---|---|---|
| ARRIVE | Follow the lanterns to the farm | cow behind, 60 s rule at the gap | lights, roar, a line: "through the fence, now" | none | checkpoint `cp2_0` |
| LOOK | Find a way out of here | **none inside the fence** | nothing points to the garage | 16 food items and torches lie about | not needed |
| MEETING | Fix the farmer's pickup | he hunts if you come within 6 m | whistle, lantern, one line | same | `cp2_10` when it ends |
| SEARCH | the same | farmer: cage, cage, death | what is missing, **not where** | light, stamina, hiding places | a checkpoint for each part |
| CAPTURE | none | cannot be avoided | "The light! He is in here with us." | all items dropped | not counted as a catch |
| BASEMENT | Get out of the basement | he may hear the bolt | grate prompt when looked at | no flashlight | `cp2_51` |
| KEY | Get the key back | same farmer, now thin and crawling | "Now it rings on his belt." | same | `cp2_52` |
| START, ESCAPE | Start the engine; ram the gate | each crank calls him | message at the main gate | truck health, 0.55 l of petrol | `cp2_6` |
| Finale | Drive! | 9 s of standing still = death | message and scene | none | `cp2_6` |

The skeleton is right for the genre: carry things through danger, then a twist, then a run. The weak side is **information**. The player is
rarely told what the rules are, and in the KEY phase not even that a rule exists.

## 2. How long each part takes

| Part | Somebody who knows the way | First time, 1 player | First time, 4 players | Where the number comes from |
|---|---|---|---|---|
| ARRIVE | 20–40 s | 30–60 s | 45–75 s (one at a time through the gap) | 90 m ride [calc], rest [guess] |
| LOOK | 25 s | 3–10+ min | 2–6 min | 70 m to the garage [calc], rest [guess]; **no upper limit** [code] |
| MEETING | 42 s, runs while you work | same | same | 100.9 m at 2.4 m/s [calc] |
| SEARCH | solo about 3.5 min, four people about 2 min, farmer ignored | 15–30 min | 8–15 min | walk 3.74 m/s, heavy 2.6 m/s, 27 s of holds [calc]; first time [guess] |
| CAPTURE | 15 s solo | same | 45–120 s, hard limit 150 s | `underground_rules.gd:14,18` [code] |
| BASEMENT | 1.5–2.5 min | 2.5–5 min | 2.5–6 min | dream at most 175 s, bolt 12 s, grate 5 s [code]; way out about 25 s [calc] |
| KEY | about 1 min with luck | 3–15 min | 3–10 min | see section 5 [guess] |
| START, ESCAPE | 40 s | 1–2 min | 1–2 min | 3 × 2.7 s of cranking, 3 + 2 rams [code] |
| Finale | 45 s | 45–60 s | 45–60 s | stall scene 11.8 s [code] |
| **Whole chapter** | **about 9–12 min** | **about 30–60 min** | **about 20–45 min** | sum, [guess] |

**One capture costs a solo player about 2–3.5 minutes:** carry about 10 s, dream 1–2.9 min, bolt 12 s, about 85 m back [calc].

**Cheap first step:** `FarmsteadStory.phase_changed` already exists (`farmstead_story.gd:12`). Write phase, seconds, catches and hints to a local text
file. After one evening with friends we have real numbers instead of my guesses.

## 3. The farmer: what he does and what a player can do

### 3.1 His numbers by team size [calc]

| Living, free players | Walk | Search | Run | Lunge | Sees in the dark | Sees a lit torch | Time to be noticed (near / far) |
|---|---|---|---|---|---|---|---|
| 1 | 1.8 | 2.9 | 4.05 | 6.0 every 4.4 s | 18 m | 36 m | 0.46 / 1.2 s |
| 2 | 2.0 | 3.3 | 4.5 | 6.7 every 3.5 s | 21 m | 42 m | 0.42 / 1.1 s |
| 3 | 2.2 | 3.6 | 5.0 | 7.4 every 3.0 s | 25 m | 48 m | 0.38 / 1.0 s |
| 4 | 2.4 | 3.9 | 5.4 | 8.0 every 2.5 s | 28 m | 55 m | 0.33 / 0.9 s |

Player: walk 3.74, sprint 5.2 for about 7 s, crouch 1.4. So **alone you can outrun him, with four you cannot.** Nobody is told that.

### 3.2 Options when he is near

| Option | Does it work? | Is it taught? |
|---|---|---|
| Hear him and go round | Yes. Whistle 75 m, drone 30 m, steps 26 m, lamps falter at 13 m (`farm_voice.gd:11-29`). The best part of the system | By itself |
| Switch the torch off | Yes, it halves his range | **No.** No text says that light gives you away |
| Crouch behind him | Yes, he does not feel a crouched player | No |
| Hide (24 places above, 7 below) | Safe unless he saw you, heard you, or you used the same place three times | Only the word "Hide" |
| Break line of sight | He gives up after 5 s (`farmstead_farmer.gd:35`) | No |
| Sprint | Alone yes, with four no | No |
| Lure: crows on the slaughterhouse | Works: a torch beam or a runner makes them fly and he comes (`farm_crows.gd:116-118`) | No |
| Lure: dead cows in the cowshed | Works: loud noise there makes them moo and he comes | No |
| Lure: truck horn, 60 m | Works from the moment the tarp is off, even with no battery (`vehicle.gd:55,1583`) | No |
| Lure: throw something | Almost useless: 6 m of noise (`world_item.gd:22,485`), he sees you first | No |
| Shout | By default the microphone counts half (`voice_chat.gd:28`): normal talk is 2 m, a full shout 6 m, and he ignores less than 6 m | No |
| Save a friend he is carrying | **No.** Only a flare does it, and no flare can be found since 25 December | — |

There is more counterplay in the code than a player can find. The three working lures are good systemic toys that nobody will discover on purpose.

### 3.3 Can players plan? Mostly not

Three things work against it, all [code]:

1. **He is sent to you.** The shared `MonsterDirector` runs on the farm too. Every 20 s alone, every 14 s with four (`cow_table.gd:15`), if he is on his
   round, his goal becomes the patrol point **nearest** to one player (`monster_director.gd:162-164, 277-286` → `farm_farmer.gd:281-285`). The farm's own
   code wanted something softer: a place 9–34 m from somebody, 60 % of the time, "never straight to them" (`farmstead_farmer.gd:41-43, 707-726`). The
   director overwrites that.
2. **The relief valve is not connected.** After a long or very tense chase the director calls `go_backstage` (`monster_director.gd:262-266`). For this
   farmer the function is empty (`farmstead_farmer.gd:533-534`). That was done on purpose so that he never vanishes, but nothing replaced it. So there is
   no planned calm at all. Our own notes (`03_horror_design.md`, section 1) name planned retreat as the thing that creates waves of pressure.
3. **His round is random**, so there is no routine to learn.

The tests and the chase lab do not catch this: `tools/qa/farmer_chase.gd` builds the farm without a `MonsterDirector`, and I found no farm test that adds one.

### 3.4 Detection has no "hm?" step

Sight goes from PATROL straight to CHASE (`zorka.gd:1249-1270`) in 0.33–1.2 s. The roar comes together with the chase, so it is no warning. Noise is
better: he stops, the whistle breaks off, he sniffs. Sight needs the same beat.

### 3.5 Do catches and deaths feel fair?

| How you lose | Warning | Fair? |
|---|---|---|
| Catch 1 and 2 | roar at the start of the chase | Soft punishment, good idea. The sudden start hurts |
| **Catch 3 = death** | **none** | No. The counter is nowhere on screen (`farm_cages.gd:35,128`). It also never goes back to zero when a new checkpoint is reached, only after a death or a reload, while the owner's script says "since the last checkpoint" |
| Cow in the corn | bell stops, message | Yes |
| Fear at 100 | bar, heartbeat | Yes, and almost never happens here |
| Finale, 9 s | "It caught. Drive!" | Yes |
| Truck wrecked or empty | message, 3 s | Yes |

### 3.6 The solo cage trap [code, needs one run to confirm]

1. He puts you in a barn cage, runs at least 45 m away and is deaf to the barn for 16 s. Good.
2. You dream for 1–3 minutes. Every 20 s the director sends him to the point nearest to "the player", and that is `farmer_patrol_08`, **10 m from the cage
   doors** [calc].
3. You wake and work the bolt: 12 s, noise 12 m, which he hears from 16.8 m [calc]. He comes.
4. The bolt opens and at that moment you are prey again, with no grace period (`farm_cages.gd:6`). He is standing there.
5. Catch 2. The same again. Catch 3 is death.

With friends the captive also counts as "least pressured", so he drifts back to the barn while somebody is coming to help.

## 4. Search: fun or pixel hunt?

**Good:** every item that can be taken has a faint rim (`item_aura.gd`), so it is not a pixel hunt at arm's length. Parts lie in sensible places.
Carrying the wheel about 100 m at 2.6 m/s with no light and no sprint is **the best gameplay of the chapter**: slow, exposed, a real choice to drop it.

**Bad:** it is a *building* hunt with no clues.

| Part | Place | Straight line to the truck [calc] | What tells you |
|---|---|---|---|
| Petrol | next to the truck | 5 m | you see it |
| Jack | slaughterhouse table | 27 m | nothing |
| Keys | peg at the bedroom door, upstairs | 41 m | nothing |
| Battery | cellar of the house | 41 m | nothing |
| Belt | far end of the cowshed | 84 m | nothing |
| Wheel | hay shed | 92 m | nothing |

- The checklist names what is missing, never where (`n2.csv:120`). The first line about the truck does the same (`n2.csv:131`).
- The first hint with a place comes after **600 s on one step** (`step_hints.gd`, `farmstead_story.gd:384`), and the clock starts again with every step
  done, also a step by a friend elsewhere. A slow team that makes some progress never gets help.
- The older farm had three-step hints for each part (`N2_HINT_WHEEL_0..2`, still in `n2.csv:70`). The new farm lost them.
- The **hangar** is the biggest building, and the artist's notes say it is seen at once from the gap. It holds no part, only a drink, a soda and a
  diary half. A new team goes there first and learns that searching does not pay.
- The artist drew a second place for every part (`part_spawn_*_02`), two of them in the hangar, for replays. The game always uses `_01`
  (`farmstead.gd:266`).

**Rewards are weak.** 16 food items and torches lie about, but fear is rarely a problem (section 6), so most cupboards give you something you do not need.

## 5. The belt key: why the owner had to ask

What the code wants the player to do: come from behind (within 2.6 m), while he is *busy*: looking at a cage, carrying somebody, or crawling.

What the player gets:

| Step | What happens | Problem |
|---|---|---|
| He takes the key | while everybody sleeps | Nobody ever **sees** the ring go onto his belt |
| First one out | one line: "The key was in the lock. Now it rings on his belt." (`n2.csv:160`) | Gone in seconds. The objective says only "Get the key back" |
| Finding him | whistle once in about 100 s now (40 s × 2.5, `farmstead_farmer.gd:77`, `farm_voice.gd:96`), key jingle reaches 24 m (`belt_key.gd:15`) | On a farm of 140 × 110 m plus tunnels he is nearly silent exactly when you must find him |
| Seeing the ring | small ring, no rim, though every other item has one | Looks like decoration |
| Creeping up behind him while he walks | **no prompt, no word, nothing** (`belt_key.gd:173`: the touch box is switched off unless he is busy) | The player decides "this is not how it works" |
| Window 1: he looks at a cage | 7 s, at most once in 45 s (`underground_rules.gd:47-48`), at the cage nearest to a free player but at least 8 m from everybody | From the garage that is the **basement**, behind a steel door that only he opens. Nobody guesses to go back to the place they have just escaped from |
| Window 2: he crawls | he crawls at 2.2 m/s, you at 1.4 m/s | You can never catch him from behind [calc] |
| Window 3: he carries a friend | he runs at 10.8 m/s; then about 2 s at the cage | Needs a sacrificed friend and somebody already waiting below |
| After 150 s | he walks to his den and leaves the key there (`belt_key.gd:93-105`) | **No sound, no line, no message.** Players go on hunting a belt that is empty |
| After 600 s | the hint explains the trick (`n2.csv:162`) | Far too late |

There is one neat solution hidden in the numbers: wait at the torn grate; cage 3 is 8.1 m away, so he comes there, turns his back, and you have 7 s to walk
behind him [calc]. That is a great heist. Nobody knows it exists.

**How to make it the best scene of the chapter:**
1. *Show it once, safely.* When the first sleeper opens their eyes in the basement, he stands at the next cage with his back to us, bolt in hand, the ring and
   its bell on his belt in the lamp light. 6–8 s, then he goes out and the steel door shuts. `check_cage` exists already; it is a matter of timing and light.
2. *Give the ring the item rim* and make it swing visibly. One call: `ItemAura.attach(_ring)`.
3. *Say "not now".* Behind him while he is not busy: a grey prompt such as "He would feel it. Wait until he is busy."
4. *Let the bell lead.* Jingle to 45–60 m in this phase.
5. *More windows with a pattern:* he also stops at the trough, the truck and Arman's pen, 8–10 s with his back turned, always in the same order. A lure
   (crows, horn, cows) should also count as "busy" while he looks.
6. *Tell them when he leaves it:* the jingle stops, a player says "The bell... he left it down there", and the objective becomes "Search his den".
7. *Hints at 60 s, 150 s, 240 s* instead of 600 s.

## 6. Fear, food, dreams

**Fear bar.** Hunted: +4 a second near him, +1.5 at 30 m, times 0.9, halved alone, and never above 90 (`stress_director.gd:22-35`). It ebbs at 2.4 a second.
Above 70 the picture sways. It does not change what the farmer does. Death from fear needs minutes in pitch dark. So on the farm the bar is a picture
effect, and food that lowers it has little value. Two side effects [code]: panting is a 4 m noise and he ignores everything below 6 m, so **being out of
breath costs nothing**, and Kurt from the shop ("quieter breathing") only helps with the gasp inside a hiding place.

*Optional, owner decides:* above 70, breathing in a hiding place becomes loud enough for him. Then the bar, the food, holding the breath and Kurt all start
to matter with one number.

**Dreams.** Four worlds with one rule each, a broken rule never kills, and nobody is idle: a strong idea and mostly well made. Problems:
- Always the same shape: six marks, 30 m apart (`dream_rules.gd:53-54`). A solo player can see three in one evening, and one of them is forced.
- **Waking early gives nothing when friends are free.** You wake behind a bolt that only they can open.
- The dream is cut off from the farm. It could be the place where the game tells you where a part is.

**What a captive does:** dreams, then waits. Awake in the cage they can talk, not act. The friend needs 3 s for the bolt and up to 12 s of shaking.

## 7. Escalation

On paper: with every part he checks the truck more often (100 s down to 30 s) and whistles less (9 s up to 40 s) (`farmstead_rules.gd:27-28`).
In play: the truck visit is overwritten by the director within 14–20 s, and the rarer whistle only takes information away. The player hears
"The battery is in." and nothing changes that they could notice. Escalation should be **seen**:

| Parts in | Proposal |
|---|---|
| 0–1 | fixed loop, whistles, long stops: players learn him |
| 2 | one yard lamp goes out for each part from now on. The diary says why: the light must stay on, because then nobody comes |
| 3 | he breaks the loop and sits down by the truck for a while |
| 4 | no whistle, lantern off: only steps, breath and drone |
| 5 | the capture |

## 8. Where the chapter sags

1. **LOOK.** An empty farm with no enemy, no limit and no pointer. Two quiet minutes are excellent, ten are boring. The first hint comes after 10 minutes.
   One can even carry all parts to the garage before the farmer exists; the code has a branch for it (`farmstead_story.gd:323-325`).
2. **Dream number two and three.**
3. **KEY**, for the reasons above. It comes right after the strongest twist and kills the pace before the finale.
4. **The tunnels.** The artist built a shelter, a den, a collector and nine ways in. The nearest way out is about 40 m from the grate [calc], so most teams
   will see a tenth of it. The den heist and short cuts would give it a purpose.

## 9. Moments that could be remembered and are not yet

| Moment | Now | What is missing | Cost |
|---|---|---|---|
| The man with the sack | walks 42 s; you may be under the bonnet and miss it; then **the sack disappears** (`sack_walk.gd:88-93`) | the garage lamp dips, a friend says "Down!", you watch through the door crack; later the sack lies in the barn and can be opened (what is in it: owner) | M |
| The lights go out in the garage | click, 2.5 s, somebody is grabbed | 5–6 s: dark, his whistle **inside** the garage, his lantern lights up behind you | S–M |
| Waking in the basement | you wake, he is gone | his back, the bolt, the ring (section 5) | S–M |
| Finding Arman | press E, one line (`farmstead_story.gd:407-411`). If nobody presses E, nothing | happens on sight: sound drops away, flies, each hero has a line, the camera can film it | M, text by owner |
| The whistle and the cow | the diary says her steps stop when he stops whistling | make it true: when the tune breaks off, the bell in the corn stops too. Two monsters, one rule, almost free | S |
| Stealing the key | see section 5 | see section 5 | M |

One story knot: Arman already lies in the cowshed when the level starts (`farmstead.gd:301-308`), so the sack cannot be him, though everybody will think so.

## 10. What became of the earlier ideas

**GENRE_ANALYSIS, only what touches the farm**

| Idea | State |
|---|---|
| P1 cow freezes in the flashlight | not done; I found no such code |
| P2 short scene and "why you died" | half: a shot of the body for the last death (`death_scene.gd`), no word about the reason |
| P3 the dead and the caged | half: the dead talk to each other and can change whom they watch; captives dream; a waking captive has nothing to do |
| P5 narrator voice, P12 Arman's voice | dropped by the decision "no recorded voices" |
| P6 each part raises danger, and the game says so | numbers yes, but cancelled by the director and never announced |
| P7 cage fairness | leaving the cage is in the code but cancelled by the director; no last-life sign; no protection after a rescue |
| P8 break the carry | code only for flares, which cannot be found: in effect not done |
| P9 teach "they hear your voice" | a microphone setting exists; no lesson; on the farm talk is not heard by default |
| P10 film the monster | nothing on the farm is marked `Filmable`: neither the farmer, nor Arman, nor the finale |
| P13 fear feeds the pacing | not done |
| P14 calm phases, pressure for each player | pressure is counted, the calm is an empty function here |
| P15 solo | speeds and sight done well; the cage trap (3.6) shows that solo needs a real walk-through |
| P19 assist option | not found |
| P22 something only the camera sees | not on the farm |
| P23 dreams | done, all four |
| P4 two-computer check | not checked by me |
| P11, P16–P18, P20, P21, P24, P25 | other chapters or release matters |

**FUN_PASS, chapter 2**

| Idea | State |
|---|---|
| 2.1 routine, then its break | not done (random points) |
| 2.2 his whistle is the one on the tape | done, the same file (`farmstead_farmer.gd:54`, `road_scenes.gd:13`) |
| 2.3 radio in the house | not done |
| 2.4 cassette and horn | the horn exists and calls him; no cassette |
| 2.5 firecrackers | the item exists, but is no longer sold |
| 2.6 cows as a decoy | done in another form: the dead ones moo at noise |
| 2.7 Arman's things lead to him | not done on the farm |
| 2.8 dreams | done |
| 2.9 a silly prop | not found |

## 11. Problems, ranked by how much they hurt

| Id | Problem | Where | Severity | Cost |
|---|---|---|---|---|
| C2-01 | The belt-key theft cannot be understood | `belt_key.gd:108-112,173`; `underground_rules.gd:47-54` | breaks the feeling | M |
| C2-02 | He silently moves the key to the den; hint after 10 min | `belt_key.gd:93-105`; `farmstead_story.gd:384,395-396` | breaks the feeling | S |
| C2-03 | He is steered to the player all the time and there is no calm | `monster_director.gd:162-164,262-286`; `farmstead_farmer.gd:533-534` | breaks the feeling | M |
| C2-04 | Solo: he is led back to the cage while you break out | `monster_director.gd:277-286`; `farm_cages.gd:17-18` | breaks the feeling | S |
| C2-05 | No clue where parts are; hangar empty | `farmstead_story.gd:296-298,381-385`; `n2.csv:120,131` | clearly noticeable | M |
| C2-06 | Noticed and chased in under a second; light rule never taught | `zorka.gd:1249-1270`; `farmstead_farmer.gd:26-28,467-468` | clearly noticeable | M |
| C2-07 | Third catch kills without warning; counter outlives checkpoints | `farm_cages.gd:128-130,299`; `farm_carry.gd:94-99` | clearly noticeable | S |
| C2-08 | LOOK has no threat, pointer or end | `farmstead_story.gd:228-236` | clearly noticeable | M |
| C2-09 | Nothing can be done for a carried friend; lures untaught | `farm_carry.gd:225-229`; `world_item.gd:22` | clearly noticeable | M |
| C2-10 | Danger grows only on paper | `farmstead_rules.gd:27-28`; `farmstead_story.gd:302-306` | clearly noticeable | M |
| C2-11 | After the basement the message still says "in the barn" | `farmstead_story.gd:419-425`; `farm_underground.gd:181`; `n2.csv:104` | clearly noticeable | S |
| C2-12 | Arman's body: one line, only on E | `farmstead_story.gd:407-411` | clearly noticeable | M |
| C2-13 | The sack scene can be missed and has no payoff | `sack_walk.gd:88-93`; `farmstead_story.gd:249-259` | clearly noticeable | M |
| C2-14 | The garage capture is over before it frightens | `underground_rules.gd:12`; `story_capture.gd:70-76,154-167` | clearly noticeable | M |
| C2-15 | Dreams repeat one pattern; waking early gives nothing | `dream_rules.gd:53-54`; `farm_cages.gd:289-294` | clearly noticeable | M |
| C2-16 | The fear bar and food hardly matter here | `stress_director.gd:22-35`; `breath_noise.gd:7` | clearly noticeable | S |
| C2-17 | Prey again the moment the cage opens | `farm_cages.gd:211-223` | clearly noticeable | S |
| C2-18 | Most of the tunnels are never seen | `farm_underground.gd:157-164`; shelter hut | polish | M |
| C2-19 | The camera records nothing of value on the farm | no `Filmable` in `levels/farmstead`, `game/farmstead` | polish | S |
| C2-20 | Parts always in the same places | `farmstead.gd:262-266` | polish | S |
| C2-21 | The horn works with no battery and no key | `vehicle.gd:1583-1590` | polish | S |

## 12. Order of work I would follow

1. **Repairs, about 1–2 days:** C2-11, C2-02, C2-07, C2-04, C2-17, rim on the ring, shorter hints, phase log for playtests.
2. **A farmer one can read:** C2-03, C2-06, C2-10 together (calm, routine, "hm?" step, lamps). One job, because all three change the same decisions.
3. **The heist:** C2-01 with the basement waking scene and C2-14.
4. **The search:** C2-05, C2-08, then C2-20.
5. **Friends help friends:** C2-09.
6. **Feeling:** C2-12, C2-13, C2-15, C2-16, C2-18, C2-19.

After steps 1–2: one solo run and one run with friends before going on.

**How C2-03 could look in code:** give `FarmsteadFarmer.go_backstage(seconds)` a body: he breaks off, walks home whistling loudly, a window lights up, and for
45–80 s (the numbers are already in `difficulty_table.gd:60-66`) he ignores the director. The director skips captives and never picks a point nearer than about
12 m to a player on this level. Add a test **with** a `MonsterDirector`.

## 13. Questions for the owner

1. What is in the sack? It can lie in the barn afterwards and be opened.
2. May the parts change places between two games (the artist's second marks)?
3. May fear above 70 make breathing audible to the farmer?
4. May a friend make him drop somebody once, by hitting him with a thrown thing or by the horn?
5. Arman's scene: may each hero get one line of their own?

## 14. Not checked

- Nothing was run. The solo cage trap, the real chase length and all sounds need a run and an ear.
- First-time durations are guesses.
- Look of the scenes, animation, hands: other notes. Steam play and late joiners on the farm: not looked at.
- `cow_farmer_beats.gd`, `cow_farmer_fight.gd`, `giant_rig.gd`, `giant_stride.gd` and most files that build the dream worlds were not read; `farm_choke.gd`,
  `farm_finale_show.gd` and `openables.gd` only in part.
