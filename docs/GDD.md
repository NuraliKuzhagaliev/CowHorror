# CowHorror — Game Design Document (GDD)

Version 1.0 · 2026-12-10 · Working title: **CowHorror** (the final name is chosen before the Steam page; candidates are in §18)

## 0. How to read this document

- This file is the **what and why** of the game. Related documents:
  - Story beats, dialogue and notes: `SCRIPT.md`.
  - Player numbers and controls: `MOVEMENT_CONTROLS.md`.
  - Look and sound: `ART_AUDIO.md`.
  - Code structure: `TECH_ARCHITECTURE.md`.
  - Order of work: `ROADMAP.md`.
  - Risks, money and licenses: `RISKS_BUDGET.md`.
- All numbers are **starting values**. We tune them in playtests and write the new value here.
- Scope labels:
  - **[MVP]**: in the first playable vertical slice.
  - **[MUST]**: required for release.
  - **[SHOULD]**: planned for release, but cut if we run late.
  - **[LATER]**: after release, or only if time allows.

---

## 1. Overview

| Item | Decision |
|---|---|
| Genre | First-person co-op survival horror: run, hide, distract, solve |
| Players | **1–4**. Solo = the host playing alone, on the same code path. Online through Steam lobbies (direct IP only for development). |
| Platform | Windows, sold on Steam. Steam Deck is [LATER]. |
| Engine | Godot 4.7.2 stable, Standard build, GDScript with static typing, Forward+ |
| Length | 2–2.5 hours for the first playthrough (5 chapters) |
| Price | **$2.99** (USD base price; Steam suggests regional prices) |
| Languages | English + Russian, text and voice, at launch. More subtitle languages [LATER]. |
| Look | PS1-era retro (low poly, pixelated textures, vertex jitter, dithering, fog) with modern dynamic light, volumetric fog and restrained post-processing |
| Content | Mature: frequent blood and gore, a cannibalism theme, non-sexual nudity (a monster with no genitals) |
| Release model | Full release on Steam. **No public demo.** |
| AI content | AI-made content (art, sound, text, translation, voice) is allowed for now. The developer will say when a human takes over the work (changed 2026-12-10). Any AI-made content still in the shipped game or store page must be declared in Steam's content survey. |

**Logline.** A group of friends ride their bikes deep into the steppe to watch the falling stars. One of them steps behind a tree and never comes back. On the old collective farm, something has been eating very well all summer.

**Pitch.** CowHorror is a short co-op horror game for 1–4 players, set in a forgotten steppe region in 2006, where phones have no signal and the police post is empty. Players explore, read, solve grounded puzzles and hide from two monsters with opposite rules: **Zorka**, a blood-soaked cow that hunts by sound and rings her own bell, and **the farmer**, a 2.5-metre naked hulk who hunts by sight and opens doors. Proximity voice chat lets the monsters hear you scream.

---

## 2. What the game is about

**Themes**
- **Hunger.** A drought, a dead collective farm, debts, a man who kept his herd alive at any cost. The game shows what hunger turns people and animals into.
- **What you feed, grows.** The farmer fed the helpless (his animals) with the helpless (lost people). That cruelty grew into the monsters.
- **Nobody is coming.** There is no signal, the police post is empty and the land is empty. You only have each other. Played solo, you don't even have that.

**Tone.** Serious, slow-burning dread with grounded 2000s rural details, played completely straight. A killer cow is an absurd image, and the game treats it with total seriousness. Players will laugh at their own panic, but never because the game winks at them. The only scripted banter is Arman's teasing in Chapter 1, before the horror starts; once he disappears, there are no scripted jokes.

**Rules we keep**
- We never explain everything (§6.3).
- We never show a monster in a cutscene before players have met it in gameplay.
- At most one "cheap" jump scare per chapter. Fear comes from sound, darkness, rules and anticipation.

---

## 3. Audience and positioning

- **Primary audience:** players aged 16–30 who play horror with friends over Discord or Steam, and horror YouTubers and streamers. A 2–2.5-hour game fits one video or one stream.
- **Secondary audience:** solo players of short PS1-style horror.
- **Positioning:** a short, story-driven co-op horror game with a memorable monster pair. It is not an endless party loop.
- **Hooks for clips and streams:**
  - the cowbell going quiet;
  - the naked hulk ducking through a doorway;
  - the herd mooing to give you away;
  - a friend's voice cutting off mid-scream.

---

## 4. Unique features

1. **Two monsters with opposite rules.** The cow hunts by ear, can't fit through ordinary doors and rings a bell. The farmer hunts by sight, opens doors and is slow but never stops.
2. **The herd is an alarm.** Ordinary-looking cows stand in their stalls and watch you. If you run or shine a light at them, they moo, and the moo calls Zorka.
3. **Proximity voice.** Monsters hear loud talking. Walkie-talkies let you talk across the map, but the radio crackle makes noise.
4. **A rare setting.** The 2000s steppe: button phones with no signal, collective-farm ruins, a village police post, a burial mound on the horizon.
5. **Shared fate.** In co-op, if half the team dies, the rest are doomed. You protect each other.
6. **Solo is the "true" horror in story, not in numbers.** You lose your only companion in Chapter 1 and get a few solo-only lines and the dead phone ringing for you. Difficulty numbers are the gentlest for one player (decision 2026-12-13, section 14).
7. **Replay value.** Randomized codes and item spots, 3 endings, 7 pieces of evidence for the secret ending, and 4 characters with their own voices.

---

## 5. Core gameplay loop

**Moment to moment (seconds):** move carefully → listen (bell, footsteps, breathing) → decide whether to hide, sneak, distract or run → act → survive.

**Objective loop (5–10 minutes):** get an objective (it appears in the notebook) → explore and read → find an item or a code → solve the step → a monster event → release (a quiet moment, a story clue) → next objective.

**Chapter loop:** travel → discover → first threat → rising tension → climax (a chase or a hold-out) → release and a story reveal → next chapter.

**Session loop (2–2.5 h):** play the chapters in order, saving at checkpoints, and continue another day if needed. Endings unlock as you reach them. Replay to find the other endings and the evidence.

**Tension curve (target):**

```
tension
  ^                                                         /\  Ch5 car chase
  |                                         /\    /\   /\  /  \
  |                       /\  Ch3 bike     /  \  /  \_/  \/    \
  |            /\ Ch2    /  \  chase  /\  / Ch4 waves:          \
  |   ___     /  \ hide /    \_______/  \/  herd, farmer,        \ ending
  |__/   \___/    \____/                     power, cellar        \__
  +--------------------------------------------------------------------> time
   Ch1 (15m)   Ch2 (20m)  Ch3 (18m)        Ch4 (65m)          Ch5 (20m)
```

---

## 6. Story

### 6.1 Premise (what players are told)

- **When and where:** 12 August 2006, the peak night of the Perseid meteor shower, in Sukhodol district, a fictional remote steppe region.
- **Who:** five friends aged 18–20, spending August at Arman's grandmother's house in the hamlet of Kamyshi, 12 km east of Sukhodol. Up to four of them are players; the fifth is Arman, who organised the trip. In solo, only your character and Arman ride out.
- **The trip:** they ride their bikes 15 km into the steppe to an old windbreak (a line of trees planted against the wind) by a dry pond, far from any light, to watch the falling stars.
- **The disappearance:** Arman steps behind the trees and is gone. Out there, nobody's phone has signal.
- **Why nobody can help:** there is no mobile mast within 40 km (the nearest is by the highway). Kamyshi is 12 km back through the dark, and grandma has no phone. Sukhodol is a half-empty village of old people who don't open their doors at night. The police post's landline and radio are the only links to the outside, and the landline has been cut.
- **What follows:** the friends ride to the village police post for help. From there, the trail leads to the old Rassvet collective farm and to what lives there.

### 6.2 The truth (hidden lore; players piece together about 70% from documents)

| Year | What happened |
|---|---|
| 1998 | Drought. The Rassvet collective farm goes bankrupt. Its livestock chief, **Grigory Kremen**, keeps the farm and the last herd. |
| 2001 | Kremen's wife dies. He stops coming to the village. Debts grow. |
| Summer 2003 | A hitchhiker dies in a crash near the farm. Kremen, crazed with hunger and debt, feeds the body to his starving herd. The cattle recover. His best cow, **Zorka**, recovers fastest. |
| 2003–2006 | Kremen lures people who are alone and unlikely to be missed: a shepherd, a seasonal combine driver, a student hitchhiker, a vet who noticed something, a travelling saleswoman. He feeds them to the herd and starts eating the meat himself. His body changes: he grows huge and loses his hair, his voice and his mind. Zorka grows huge too, and starts roaming the steppe at night. |
| Summer 2006 | Village dogs disappear. People complain about the smell from the farm, and notice that its cows are fat in a drought year. The district officer, **Sergeant Ruslan Bekov**, starts asking questions. |
| 12 Aug 2006, 21:00–22:10 | Bekov drives to the farm. His last radio calls are recorded on the police post's logger tape. Then silence. |
| 12 Aug 2006, ~22:30 | At the windbreak, 15 km from the farm, Zorka takes Arman. **Chapter 1 begins.** |

### 6.3 What stays unexplained

- Whether the change is "only" the flesh, or something older. The hints are an ancient burial mound (kurgan) near the windbreak where the cow is first glimpsed, Kremen's diary mentioning "the mound answers", and cows that seem to understand.
- How Zorka got 15 km from the farm and back so fast.
- Whether the herd is "infected". The endings hint that it is.

### 6.4 Setting

- **Place:** Sukhodol district, a fictional remote steppe near the edge of a semi-desert, in an unnamed country. There are no real flags, brands or political symbols, but the feel is post-Soviet rural:
  - collective-farm buildings and a concrete bus stop;
  - a village police post with a duty desk;
  - an old boxy police car;
  - irrigation canals and windbreak tree lines;
  - sunflower fields and dry grass;
  - a burial mound on the horizon.
- **Time:** August 2006, at night.
  - Button and flip phones, a CRT TV, cassette tapes, handheld radios. No smartphones.
  - **No signal far out in the steppe** is why nobody can call for help.
- **In-world text:** signs and labels are kept minimal. Anything players must read (notes, documents, codes) opens in a reader that shows the text in the player's language (§12).

---

## 7. Characters

### 7.1 Playable characters (cosmetic only: no special abilities)

Players pick a character in the lobby, and each character can be taken by only one player. A solo player can pick any of the four. Each character has their own look and voice (barks), and the same gameplay abilities.

| Name | Age | Look | Personality | Voice notes |
|---|---|---|---|---|
| **Timur** | 19 | Tall, buzz cut, faded tracksuit jacket, keeps a bike pump on his belt | Practical, the "fixer", hides fear behind tasks | Calm, low; gets clipped when scared |
| **Alina** | 19 | Ponytail, denim jacket with pins, a first-aid pouch | First-year medical student, sharp and sarcastic, reacts to gore clinically | Dry humour; cracks under real horror |
| **Danil** | 18 | Short and wiry, oversized band t-shirt, bucket hat. He is Arman's cousin. | Nervous joker who talks too much when afraid; personally hit by Arman's loss | Fast and high; whispers badly |
| **Kira** | 20 | Short dark hair, hoodie, a cheap digital camera on a strap | Quiet observer who notices details | Soft, measured; rarely raises her voice |

### 7.2 Non-player characters

| Name | Role | Notes |
|---|---|---|
| **Arman** (20) | The friend who vanishes in Chapter 1 (NPC) | Funny, loud, organised the trip. Rides ahead on his own bike and talks to the players. He is taken by Zorka. His belongings, phone and remains are the thread through the story. He is dead (§15). |
| **Sgt. Ruslan Bekov** (40s) | District police officer | Heard only on radio and tape. Found dead in the farm's cellar in Chapter 4. Carries the car keys and his badge. |
| **Grigory Kremen**, "the farmer" | Monster 2 | 2.5 m tall, naked, hairless, no genitals or other gender traits: a huge, horrifying hulk with long arms, a small head and milky eyes. He hums an old collective-farm song. |
| **Zorka**, the cow | Monster 1 | Kremen's prize cow, now huge and soaked in blood, with a broken horn and a bell on her neck. |
| **The herd** | Hazard / alarm | 12–20 normal-looking cows in the barn stalls. They never attack. |

---

## 8. Chapters (design breakdown)

Beat-by-beat events and all dialogue are in `SCRIPT.md`. Target times are for a first playthrough by an average group.

### Chapter 1 — The Disappearance (~15 min, no deaths possible)

- **Location:** the steppe road at sunset, then the windbreak tree line by a dry pond, an abandoned well and a burial mound (kurgan). Dusk falls into night.
- **Goal:** reach the stargazing spot, make camp, find Arman, then go for help.
- **Steps:**
  1. Ride bikes behind Arman: this teaches riding and talking.
  2. Set up camp: collect 3 dry branches, light a fire with matches. This teaches interaction and carrying.
  3. Arman walks off. Players watch the first meteors for about 60 s. Arman calls from behind the trees, "Huh. Somebody lost a cow," then a cowbell rings, then silence.
  4. Search the tree line with flashlights. Players find Arman's flashlight still on in the grass, his cap, and his sneakers placed neatly side by side. There is no blood and no trace of him.
  5. Try to call. "No network." Climb the kurgan, get 1 bar for a moment, call the police number: static, then "Call failed".
  6. An "impossible moment": a cow's silhouette stands on the far ridge and is gone when lit. The cowbell rings far away.
  7. Ride to the lights of Sukhodol (about 2 min in the dark) and arrive at the police post.
- **Puzzles:** P1 (campfire, tutorial).
- **Scares:**
  - Arman's last words and the bell.
  - The neat sneakers.
  - The silhouette on the ridge.
  - An optional moment at the abandoned well: something heavy breathes far below.
- **Solo vs group:** Arman addresses one person or the group (different lines, especially in Russian, where "ты" and "вы" differ). A solo player rides to the village alone and gets extra monologue barks.
- **Optional evidence:** the shepherd's whistle (E1) by the well.
- **Checkpoints:** none (short chapter, no death).

### Chapter 2 — The Police Station (~20 min, no deaths possible)

- **Location:** a one-storey village police post on the edge of Sukhodol. Inside: entrance and duty desk, the chief's office, an archive room, a holding cell, a storage room with an evidence fridge, a small yard with a dead payphone. The village is dark; the other houses are closed.
- **Goal:** find help. Find out where Bekov went and get a way to defend yourselves.
- **Steps:**
  1. Arrive. The lights are on, the door is unlocked, a cold cup of tea sits on the desk and a chair is knocked over. Nobody is there.
  2. Try the landline: it's dead (the line was cut; the players find the cut wire later outside).
  3. Find the duty-desk key (P2), open the desk and find the logger cassette. Play it: Bekov's last 3 calls from the farm (`SCRIPT.md`).
  4. Fix the base radio (P3): find the radio fuse in the storage room and tune to the frequency written in the duty log. Live audio from Bekov's still-open radio: chewing, a cowbell, heavy breathing, a whispered "help", then humming. The radio can only listen: its transmitter has been broken since May (the duty log says parts were ordered), so nobody can call out.
  5. Read the documents (missing-persons folder, complaints, vet's report, Bekov's notebook, district map). They point to the Rassvet farm, 3 km away.
  6. Open the duty locker (P4) to get the flare pistol and 3 flares.
  7. [SHOULD] Take the walkie-talkies from their charging dock (2 handsets).
  8. **Hide event (scripted, non-lethal):** the power cuts and heavy, slow steps come through the back door. The farmer, seen only as a huge dark shape, walks through, takes the meat from the evidence fridge and stops beside a hidden player, breathing. A hint appears: "Hold breath". He leaves. The lights return.
  9. Decide to go to the farm: Bekov's car is there, and so maybe is Arman. Get on the bikes.
- **Puzzles:** P2, P3, P4.
- **Scares:**
  - Hoofbeats on the tin roof (impossible: a cow on the roof).
  - The dead phone ringing. Picking it up plays chewing.
  - Bloody straw and a cowbell in the holding cell.
  - The evidence fridge full of meat bagged and labelled with case numbers.
  - The hide event.
- **Solo vs group:** the solo player also gets the "dead phone rings for you" scare and extra barks.
- **Optional evidence:** the student ID card (E2) in the evidence box.
- **Checkpoints:** none.

### Chapter 3 — The Hunt (~18 min, first lethal threat)

- **Location:** the night road from Sukhodol to the farm (about 1.5 km of playable path), a collapsed irrigation-canal bridge, a sunflower field, the old collective-farm machinery yard, and the farm fence and barn.
- **Goal:** reach the farm.
- **Steps:**
  1. Ride toward the farm lights.
  2. Find Arman's phone on the road, still vibrating with a low battery. It holds a photo of the five friends, and the last photo is a blurry close-up of a bloody cow's eye. This is evidence E3 and must be picked up. A blood trail leads into the sunflowers.
  3. **First real encounter.** The cowbell rings. Zorka stands on the road in the bike lamps, bellows, and charges.
  4. **Bike chase** (about 2 min): ride along the road and a field track while Zorka gains. It ends at the collapsed bridge: the bikes crash into the canal (scripted end point).
  5. **On foot:**
     - Cross the canal, which has a hiding spot under the bridge.
     - Cross the sunflower field: crouching in the tall plants hides you from sight, but not from Zorka's ears.
     - Cross the machinery yard: hide in the old combine's cab, and use the tractor horn to distract her.
  6. Reach the farm fence. Open a gap (P5): boost a friend over, or use wire cutters from a toolbox.
  7. Run into the barn and push the big doors shut (P6) while Zorka slams them. The chapter ends.
- **Teaches:** hiding, crouching, noise, the cow's rules (she can't fit through narrow gaps and charges in straight lines), throwing distractions, and the flare stun.
- **Optional evidence:** the combine driver's wristwatch (E4) in the combine cab.
- **Checkpoints:** CP3.1 on foot after the crash; CP3.2 at the machinery yard entrance.

### Chapter 4 — The Barn (~65 min, the main part)

- **Location:** the Rassvet farm compound:
  - **Barn:** cowshed with stalls and the herd, milking room, feed kitchen, hayloft, barn office with the fuse box.
  - **Yard:** generator shed, water tower, silo, machinery shed with a tractor and a battery charger, the feeding bell, Bekov's police car (dead battery, no keys), Kremen's truck (on blocks, its wheels gone).
  - **Farmhouse:** kitchen, living room with a CRT TV, bedroom, Kremen's office.
  - **Cellar:** slaughter room, cold room, the "pantry", Kremen's den.
- **Goal:** restore electricity, find Bekov's car keys, prepare to escape.
- **Part 4A — Barn (~20 min).** Zorka patrols the yard and sometimes enters the barn through its **far-end doors**, which stand open to the yard. (The front doors are the ones the players shut in Chapter 3.)
  1. The barn's fuse box is empty: 3 fuses are missing.
  2. Fuse A: milking room (P7, the ear-tag code). **CP4.1** when it is taken.
  3. Fuse B: hayloft (P8, boost or ladder).
  4. Leave the barn through the feed-kitchen hatch.
  - **CP4.2** at the hatch (about 1/3 of the chapter).
- **Part 4B — Farmhouse (~15 min).** Zorka can't enter the house because its doors are too narrow. The house is the farmer's ground.
  1. Get in through a back window (boost, or a crate to stand on). **CP4.3** just inside.
  2. Find the generator shed key and Fuse C in Kremen's office desk (P9, date code).
  3. The farmer wakes in the cellar below: **first real encounter with him**. Escape the house.
  - **CP4.4** outside the house (about 1/2).
- **Part 4C — Power (~15 min).**
  1. Fuel: a heavy canister from the machinery shed.
  2. A spark plug from the tractor (hold 6 s, noisy).
  3. Start the generator (P10: one player holds the choke while another pulls the cord; solo players wedge the choke with a wrench). **CP4.5** when the engine runs (about 2/3).
  4. Insert the 3 fuses (P11). Power on: floodlights, a siren, and the feed conveyor and grinder starting up loudly. **"The farm wakes up"**: both monsters are now active everywhere.
  - **CP4.6** at the fuse box.
- **Part 4D — Cellar (~15 min).** With power on, the cellar's lights and electric hoist work. **CP4.7** at the bottom of the cellar stairs.
  1. Go down into the farmer's den.
  2. In the cold room, lower Bekov's hanging body with the hoist (P12) and take his car keys and badge (E7, required).
  3. Optional: Kremen's diary (lore and secret-ending progress) and the "pantry" (the remains of the victims, including Arman: the hardest gore moment).
  4. Escape up the stairs with the farmer following.
  - The chapter ends in the yard.
- **Scares:**
  - The herd turning their heads in unison.
  - The CRT TV turning itself on to a 2006 milk advert.
  - The farmer ducking through a doorway.
  - The grinder starting by itself.
  - The pantry.
- **Optional evidence:** the vet's stethoscope (E5) in the milking room; the saleswoman's earring (E6) in the farmhouse bedroom.

### Chapter 5 — The Escape (~20 min)

- **Location:** the farm yard, the machinery shed, the gatehouse and electric gate, the farm road, open steppe, and an old bridge over the main canal leading to the highway. **Chapters 4 and 5 share one level:** Chapter 5 starts with a title card, not a loading screen, and the farm stays exactly as the players left it.
- **Goal:** fix the car, open the gate, escape. The cow is not ready to let you go.
- **Steps:**
  1. **Hold-out (P13):** the car battery charges in the machinery shed for 75–90 s (§14). The charger hum is loud, and both monsters hunt. Players hide, distract and use flares.
  2. Carry the heavy battery to the car (2 players carry it faster), install it (hold 5 s) and start the car. The first try fails; the second works.
     - **CP5.1** (car ready).
  3. **Optional choice, "Ashes":** pour fuel at 3 marked spots in the barn and light it: with matches (a box always sits on the machinery-shed shelf) or a pistol flare. The barn burns. The herd panics, and the farmer goes into the burning barn to save it (scripted). This changes the ending.
  4. **The gate (P14):** a button in the gatehouse opens the electric gate for 20 s. One player presses it while the others drive up and collect them. A solo player presses it and runs 25 m to the car. The farmer walks toward the gate, so use a flare.
  5. **Car chase** (about 3 min): drive the farm road into the steppe toward the canal bridge. Zorka chases and rams the car. Passengers fire the flare pistol and throw firecrackers and bottles out of the windows; the driver avoids obstacles. A solo driver holds the look-back button and fires or throws too (`MOVEMENT_CONTROLS.md` §10.2). A box of 2 flares is always in the police car's trunk, so the chase can be won even if the team used every flare earlier. The car has health (§9.2).
     - **CP5.2** (chase start).
  6. **Finale:** at the old bridge Zorka cuts across and rams the car head-on. The scripted ending sequence depends on the choices made (§15).
- **Evidence:** Chapter 5 has none of its own. Ending C needs all 7 pieces in the team's hands when the car reaches the bridge (§15).

---

## 9. Monsters

### 9.1 Common rules (fairness)

1. **Monsters never cheat with their senses.** The Director (§9.5) may know where players are, but it only sends a monster to a general **area**. The monster then has to see or hear the player.
2. **Every monster telegraphs.** The cow's bell and bellow, the farmer's footsteps and humming. Players always get a warning before an attack.
3. **Only one monster chases at a time.** There are no pincer traps (§9.5).
4. **Monsters never appear in a player's view.** They teleport only from out-of-sight "backstage" points.
5. **Escalation happens after players escape, never after deaths,** and it is capped per chapter.
6. **Readable rules.** After about 10 minutes, players should be able to describe each monster's rules out loud.

### 9.2 Zorka (the cow)

| Aspect | Value / rule |
|---|---|
| Size | 1.7 m at the shoulder, 2.8 m long. Collision: she needs openings at least 1.4 m wide and 1.9 m high, so she **cannot pass through ordinary house doors**, windows, narrow gaps or fences. |
| Speeds | Walk 1.8 m/s · trot 4.0 m/s · chase 4.8 m/s · **charge 8.5 m/s** (straight line, at most 2.5 s, wide turns, then 2 s of recovery) |
| Senses | **Hearing (main):** reacts to noise events (§9.8) and investigates the sound position with an error of 2–4 m. **Sight (weak):** 100° cone, 10 m in the dark, 20 m if the player is lit, plus 3 m all around for players moving fast. Her sight meter fills in the §14 time. She can't see players crouched in tall grass, hay or sunflowers. |
| States | Graze/Backstage → Patrol → Alert (bellow and hoof stamp, 1 s) → Investigate → Chase → Charge → Search (sniffs 10–20 s) → Give up (patrols the nearby zone for 60 s) → Backstage |
| Telegraphs | The bell rings whenever she moves and **goes silent when she stops to listen**. Bellow before a charge. Heavy breathing. |
| Attack | Within 1.5 m during a chase or charge: a gore attack. **The player dies** (1.5 s first-person sequence, §13). |
| Counters | Narrow doors and gaps. Ladders and the hayloft (she can't climb). Hiding spots. Distraction noises. **Flare: stunned 5 s, then flees for 10 s, then immune to flares for 30 s.** Fire: she won't come within 3 m of a burning hand flare [SHOULD]. |
| Breakables | Marked weak wooden barriers (shown by cracked boards). She breaks them in a charge. |
| In the car chase (Ch5) | Speed matched to the car: she stays 10–25 m behind and closes in when the car slows. Each ram does 25% damage to the car. A flare hit makes her fall back 40 m. Four rams = crash = death → CP5.2. |
| Escalation | **Ch3:** no hiding-spot checks. **Ch4:** breaks weak barriers. After 2 escapes in the same zone, she headbutts a locker she *saw* a player enter. **Ch5:** rams the car. |

### 9.3 The farmer

| Aspect | Value / rule |
|---|---|
| Size | 2.5 m tall, but his collision body is a capsule 0.35 m in radius and only 1.9 m tall (his model leans forward). Ordinary doors (1.0 × 2.0 m) make him **duck and slow to 0.8 m/s**. He cannot enter crawlspaces, vents or under-floor gaps, and cannot reach under beds. |
| Speeds | Walk 1.6 m/s · stalk 2.6 m/s · hurry 3.6 m/s · **lunge 6 m/s for 0.6 s within 3 m**. A walking player (3.74 m/s) slowly gains on a stalking farmer; a sprinting player escapes easily. His danger is ambushes, corners and guarded exits. |
| Senses | **Sight (main):** 110° cone, 14 m in the dark, 30 m if the player is lit (a flashlight on, or a lit room). A sight meter fills in the §14 time (twice as fast within 5 m, half as fast at maximum range). **Hearing (secondary):** only loud events (sprinting, slammed doors, breaking glass, firecrackers, loud voice). **Memory:** keeps the last known position for 60 s. |
| States | Chores/Backstage → Patrol → Investigate → Stalk → Hurry → Lunge → Search (checks hiding spots, **only with a cue**) → slow give-up → Backstage |
| Doors | Opens normal doors. Breaks locked doors in 4 s (loud, so players hear it coming). |
| Telegraphs | Heavy footsteps audible up to 25 m. Wet breathing. He hums the "Rassvet" collective-farm song, slower when he is hunting. |
| Attack | A grab within 2 m: **the player dies** (lifted, then fade to black). |
| Counters | Darkness (flashlight off). Breaking line of sight. Hiding. Crawlspaces. **Flare: he covers his eyes for 3 s, then hurries for 10 s; immune for 30 s.** A thrown burning hand flare draws him toward its light [SHOULD]. |
| Where he appears | **Ch2:** scripted hide event only. **Ch4B:** house and cellar. **Ch4C onward:** the whole farm. **Ch5:** the yard and the gate. |
| Escalation | After 2 escapes in a zone, he checks one hiding spot per search even with a weak cue (up to 3 times per chapter). |

### 9.4 The herd

- **Where:** 12–20 cows in barn stalls (Ch4) and around the yard (Ch5). They never move from their spots and never attack.
- **Idle:** they turn their heads to follow players within 8 m.
- **Alarm:** a player within 4 m who is **sprinting, shining a flashlight in their faces, or throwing something near them** makes the nearest cow moo. That is a noise event with a 30 m radius, and it draws Zorka. Crouching or walking past with the flashlight off is safe.
- **Ear tags:** they carry numbers used in puzzle P7, so players must get close to read them.

### 9.5 The Director (pressure manager, runs on the host)

- **Menace.** Each player has a "menace" value from 0 to 100.
  - It rises while a monster is within 15 m, has line of sight to them, or is chasing them.
  - It falls slowly at other times.
- **Peak rule.** If the highest menace goes above 85, or a chase lasts more than 40 s, the active monster gives up and goes **backstage** for a pause. Pause lengths are in §14.
- **One hunter.** Only one monster may be in Chase/Charge/Lunge at a time. The other is held in Patrol in a different zone, or Backstage.
- **No pincers.** Before sending a second monster toward a player, check that the player still has a path to a hiding spot or exit outside that monster's senses. If not, send it elsewhere.
- **Dispatch.** When a monster is idle, the Director sends it to the **zone** of the least recently pressured player, or toward recent noise. It never sends one to exact coordinates.
- **Scare events.** When tension is low, the Director plays non-lethal events from a per-chapter list (a distant bell, a shadow crossing a window, knocking, the TV turning on). Each event plays at most once per playthrough. Solo plays them 1.5× as often.
- **Doom.** Runs the doom sequence (§13.3).
- **Scripted sequences are exempt:** the Ch2 visit, the Ch3 bike chase, the Ch5 hold-out and the Ch5 car chase have fixed lengths and ignore the peak rule. Only the script decides which monster acts there.

### 9.6 Target selection (when several players are possible targets)

```
score = 0.35 × noise + 0.25 × visible + 0.15 × in_light + 0.15 × (1 − distance / max_distance) + 0.10 × recently_ignored
```

- All inputs run from 0 to 1. `recently_ignored` spreads pressure across chases.
- **Sticky target:** the current target gets +20%. Switch only if another player leads by at least 15% for at least 1.5 s.
- **Timing:** re-score on events (new noise, new sighting) and every 0.5 s.
- **Ignored:** dead players and players who are hidden and silent.

### 9.7 Hiding rules

- **Spots:** lockers and wardrobes (1 player), under beds and desks (1), hay piles (2), tall grass and sunflowers (crouch: any number), under the canal bridge (2), the combine cab (2).
- **Entering and leaving:** entering takes 0.8 s and leaving 0.6 s. The view is limited (slats, gaps).
- **A spot is safe unless there is a cue:**
  - the monster **saw** the player enter;
  - the player made noise inside (moving, a loud voice, a dropped item);
  - the same player used the same spot 3 times in a row within one chapter.
- **When cued:** the monster checks the spot with a probability from §14. A check means death, unless a teammate distracts it in time.
- **Hold breath:** while hiding, hold the button to cut your voice and breathing noise. It drains stamina 12/s; at 0 you gasp, which counts as a noise cue. Exact keys are in `MOVEMENT_CONTROLS.md`.
- **Per monster:** tall grass beats the farmer's eyes but not the cow's ears. Lockers beat the cow (she can't open them) unless she saw you go in.
- **After giving up:** the monster patrols nearby for 60 s, so hiding forever is not free.

### 9.8 Noise and voice

- **Every sound with gameplay meaning is a noise event** with a position, loudness and radius. Base radii are in `MOVEMENT_CONTROLS.md` §6. Examples:

| Source | Radius |
|---|---|
| Crouching | 1 m |
| Walking | 5 m |
| Sprinting | 14 m |
| Door slammed | 15 m |
| Bottle smashed | 20 m |
| Firecracker | 35 m |
| Herd moo | 30 m |
| Generator / charger | 25 m continuous |
| Car horn | 60 m |

- **Voice.**
  - Proximity voice chat.
  - The host measures each speaker's loudness. Talking above a threshold creates a voice noise event with a radius of up to 12 m (normal talk about 4 m, shouting about 12 m).
  - A monster never hears a voice from farther away than a player standing there would.
  - **Setting:** Mic detection Off / Reduced (default) / Full. Dead players never trigger monsters.
- **Walkie-talkies [SHOULD].** Hold the radio key to talk to all radio holders anywhere. The crackle creates a 6 m noise event at both the talker and the listener.

---

## 10. Items

Each player has **4 inventory slots** plus their hands. Heavy items take both hands and no slot (§`MOVEMENT_CONTROLS.md` §8). Items exist physically in the world, so any player can pick them up, drop them or pass them on. The host owns all items.

| Item | Where | Use | Notes |
|---|---|---|---|
| Flashlight | Each player starts with one | Light. Monsters see you better when it's on. | Battery lasts 8 min of continuous use and dims below 15%. At 0% a dim, flickering last-ditch beam (4 m) remains, so nobody is ever stuck in total darkness. Flickers when a monster is within 10 m. [MVP] |
| Phone (button phone) | Each player starts with one | Clock, "No network", a weak screen glow | [MUST] in Ch1–2. Photographing notes is [LATER]. |
| Spare battery | Found | Refills the flashlight by 50% | Consumable [MVP] |
| Matches | Ch1 (Arman's backpack); a box always on the machinery-shed shelf in Ch4–5 | Light the campfire; light the fuel for "Ashes" (P15) | Tutorial in Ch1 |
| Flare pistol + flares | Ch2 duty locker; flares found later | Stuns a monster (§9.2, §9.3) | One pistol for the team. Flares are separate items (ammo). Totals in §14. [MVP] |
| Firecrackers | Found (Ch3–5) | Throw: after a 2 s fuse, a 35 m noise lure | [MVP] |
| Bottle / stone | Found everywhere | Throw: a noise lure (bottle 20 m, stone 8 m) | [MVP] |
| Alarm clock | Ch4 farmhouse | Place it: rings after 10 s for 15 s, a 20 m lure | [SHOULD] |
| Hand flare (road flare) | Ch3 machinery yard, Ch5 | Light it and throw: 60 s of light. Repels the cow, draws the farmer. | [SHOULD] |
| Walkie-talkie ×2 | Ch2 | Long-range voice (§9.8) | [SHOULD] |
| Key items | Story (see §11) | Duty-desk key, radio fuse, wire cutters, fuses A/B/C, generator shed key, fuel canister (heavy), spark plug, wrench, car keys, car battery (heavy) | Fixed or randomized spots |
| Evidence E1–E7 | Spread across the chapters | Secret ending | Shared count for the team |
| Documents | Everywhere | Story, codes, hints | Read in the reader, collected into the notebook |

**The feeding bell** (a fixed object in the farm yard): ringing it calls Zorka to it, as a lure. It is risky: you have to get away from it in time.

### 10.1 Resource placement

> **Decision 2026-12-13:** the flare counts below are flares *found* in the levels. The 13.5 start kit (decision 2026-12-13: pistol + 2 flares in chapter 3, pistol + 1 flare in chapters 4-5) is on top of them, because players do not carry items between levels (the kit is how the pistol travels). Chapters 4 and 5 share one level, so the kit is placed once. Revisit after the first playtest if the game feels too generous.

| Resource | Ch1 | Ch2 | Ch3 | Ch4 | Ch5 | Total |
|---|---|---|---|---|---|---|
| Flares (1 / 2 / 3 / 4 players) | 0 | 3 (with the pistol) | 0 / 1 / 2 / 3 | 1 / 2 / 3 / 4 | 2 (box in the car trunk, always) | 6 / 8 / 10 / 12 |
| Spare batteries (per player) | 0 | 1 | 1 | 2 | 1 | 5 per player |
| Firecrackers (per player) | 0 | 0 | 1 | 2 | 1 | 4 per player |
| Bottles and stones | — | a few | many | many | a few | — |

- **Light budget:** 8 min of full beam + 5 spares × 4 min = about 28 min per player across about 110 min of night. Players are meant to switch the flashlight off while hiding and sneaking. Phones glow, Ch4 is partly lit after power-on, and the last-ditch beam means nobody is ever fully blind.
- These numbers are tuned in Stage 18.

---

## 11. Puzzles

All codes and some item spots come from a **random seed** the host picks when a new game starts. The seed is stored in the save.

| ID | Ch | Puzzle | Solo solution | Co-op extra | Randomized |
|---|---|---|---|---|---|
| P1 | 1 | Campfire: 3 branches + matches | Collect all 3 | Split up to collect | Branch spots (6 possible) |
| P2 | 2 | Duty-desk key | Search Bekov's jacket, the desk tray, the kettle shelf | — | Key in 1 of 3 spots |
| P3 | 2 | Base radio: fuse + frequency | Fuse in the storage room; frequency in the duty log; turn the dial | One reads the log aloud, one tunes | Frequency (4 options) |
| P4 | 2 | Duty locker code (4 digits) | A note says "locker = my birthday"; the duty roster has birthdays | One reads, one enters | Which officer (3) |
| P5 | 3 | Fence gap | Wire cutters from a toolbox in the machinery yard | Boost a friend over; they open the gate from inside | Toolbox spot (2) |
| P6 | 3 | Barn doors | Push both doors alone (slow: 6 s each) | 2+ players push at once (3 s) | — |
| P7 | 4 | Milk-tank valve lock (3 numbers) | Read the "milk record" board (3 cow names), find those cows' ear tags in the stalls, enter the numbers | One reads tags, one enters | Which cows (6 combinations) |
| P8 | 4 | Hayloft (Fuse B) | Carry a ladder from a far stall and place it | Boost | Fuse spot in the hayloft (3) |
| P9 | 4 | Office desk lock (date: DD.MM) | Wall photo "Zorka — champion" + calendar with a circled day | — | Which date (4) |
| P10 | 4 | Generator start | Wedge the choke with the wrench, then pull the cord 3 times (each pull is a noise event) | One holds the choke, one pulls | Fuel spot (2), spark plug always on the tractor |
| P11 | 4 | Fuse box | Match the 3 fuses to the coloured labels | — | Label order |
| P12 | 4 | Cold-room hoist | Hold the lever for 8 s (noise) while the body lowers | One holds the lever, one keeps watch | — |
| P13 | 5 | Battery charging hold-out | Survive 75 s | Survive 75–90 s (§14) | — |
| P14 | 5 | Electric gate | Press the button, run 25 m to the car within 20 s | One presses, the others drive up | — |
| P15 | 5 | Optional "Ashes" | Pour fuel at 3 spots (hold 3 s each), then light it with matches (always on the machinery-shed shelf) or a pistol flare | Split the 3 spots | — |

**Design rules**
- Every co-op extra has a solo path, and every solo path works in co-op.
- No pixel hunting: important items glint faintly when a flashlight beam hits them.
- Nothing can make a puzzle impossible. Key items cannot be destroyed or lost. Dropped key items in unreachable spots return to their last valid spot after 30 s.

---

## 12. Objectives, notebook and hints

- **No HUD markers.** The current objective is written in the character's **notebook** (hold Tab), in their handwriting.
- **Collected documents** go into the notebook too, so they can be re-read.
- **Notes reader:** reading a note opens a full-screen reader in the player's language. In co-op the game keeps running while you read.
- **Hint ladder** (setting Hints: On by default / Off). The stuck timer counts per objective while the team makes no progress:
  1. **After 3 min:** a character says a vague hint ("We need some kind of light for the hayloft…").
  2. **After 6 min:** the notebook adds a specific line ("The fuse might be up in the hayloft. There's a ladder in the far stall.").
  3. **After 10 min:** a nudge in the world: a sound or a light flicker at the right place.
- **Subtitles** are on by default for all speech and important sounds ("[cowbell, distant]").

---

## 13. Death, doom, checkpoints, saves, fail and win

### 13.1 When a player is caught

- Death is instant: a short first-person attack (cow 1.5 s, farmer 2 s), then black.
- The dead player becomes a **spectator** and sees through a living teammate's eyes (first person). Mouse buttons switch between teammates.
- **Dead players can hear everyone, but only other dead players hear them** (no backseat warnings to the living).

### 13.2 Solo

- Death → a short fade → restart from the **last checkpoint** in long chapters (3, 4, 5), or from the **chapter start** in short ones. Chapters 1–2 have no deaths.
- The reload takes no more than 10 s.

### 13.3 Co-op and doom (the developer's rule, extended to 3–4 players: approved 2026-12-10)

> **Replaced on 2026-12-22 (the owner):** a dead player watches a living friend and gets up at the next checkpoint. Only when everybody is dead does the team go back to the last checkpoint (alone: at once). No doom, no permanent death. The text below is kept for history.

- **The team is doomed when dead players ≥ half of the team:** 2 players → 1 death; 3 players → 2 deaths; 4 players → 2 deaths.
- **Doom sequence (at most 20 s, visible, in character):**
  - Zorka gives a long rage bellow and the farmer starts to run.
  - Both monsters go straight for the nearest survivors. Hiding spots are ripped open, flares have no effect, and the lights flicker.
  - The survivors die. Then a fade, and the whole team restarts from the last checkpoint.
- **Saved before doom:** if the survivors reach the next checkpoint first, every dead player respawns there.
- **Why:** shared fate makes you protect each other. Research (03 §7) says such a rule feels fair only if it is short and readable **and** players first get a chance to save a teammate. We keep it short and readable, but cut the rescue chance (a downed/revive state) to save scope. If Stage 7 testers call doom "cheap", the downed/revive option ([LATER]) is the first fix.

### 13.4 Checkpoints

- **Every chapter start is a checkpoint** (`cp1_0` … `cp5_0`). Short chapters (1 and 2) have only that one.
- **Inside long chapters** ("CP4.2" in the text = `cp4_2` in code and saves):
  - Ch3: CP3.1 (in the canal after the crash), CP3.2 (machinery yard entrance).
  - Ch4: CP4.1 (Fuse A taken), CP4.2 (feed-kitchen hatch, ≈1/3), CP4.3 (inside the farmhouse), CP4.4 (outside the house with the key, ≈1/2), CP4.5 (generator running, ≈2/3), CP4.6 (power on), CP4.7 (bottom of the cellar stairs).
  - Ch5: CP5.1 (car ready), CP5.2 (chase start).
- **A checkpoint stores the world state:** doors, collected items, puzzle progress, inventories, the monsters' starting positions and the seed.
- **Target:** a player rarely replays more than about 8–10 minutes, and never more than 2–3 minutes before a chase.

### 13.5 Saves and carrying items between chapters

- **One save slot per host**, stored on the host's PC.
  - **Continue** loads the last checkpoint reached (approved 2026-12-10; the original answer was "the start of the last chapter"). The last checkpoint is friendlier and costs almost nothing, because checkpoint data exists anyway.
  - **Chapter Select** lists unlocked chapters. A chapter started from there uses the starting items below and **no evidence from earlier chapters**.
- **Items carried between chapters:** at the end of a chapter the host records each character's items and the team's evidence; the next level hands them back at its start (how: `TECH_ARCHITECTURE.md` §5.7). Chapters 4 and 5 are one level, so nothing needs carrying there.
- **Starting items per chapter** (used by Chapter Select, and as a minimum for everyone):

| Chapter | Every player | Team (given to the host's character) |
|---|---|---|
| 1 | Flashlight (100%), phone | — (matches are in Arman's backpack) |
| 2 | Flashlight, phone | — |
| 3 | Flashlight, phone | Flare pistol + 2 flares; walkie-talkies [SHOULD] |
| 4 | Flashlight, phone | Flare pistol + 1 flare; Arman's phone (E3) |
| 5 | Flashlight, phone | Flare pistol + 1 flare; car keys; Bekov's badge (E7) |

- **Group changes:** joining players may be different people from last time. Items held by an absent character are placed at the checkpoint's spawn point.
- **Per-player profile:** endings found (0/3) and settings.

### 13.6 Fail and win

- **Fail:** there is no game-over screen; a team death always returns to a checkpoint.
- **Win:** reaching an ending.
- **After an ending:** credits, then a summary screen with play time, deaths, evidence found (x/7) and endings found (x/3).

---

## 14. Difficulty for 1 / 2 / 3 / 4 players

There is one difficulty, scaled by player count. **Decision 2026-12-13 (developer): the more players, the harder; there are no difficulty levels, and solo is the gentlest.** This replaces the earlier goal "solo is scarier"; the first bullets below describe the old plan and are superseded by the table.
- **Harder with more players:** every column of the table grows with the team (hearing, sight speed, hiding checks, search time, scare events, fewer flares per head). A solo player has nobody to share with, but meets the gentlest numbers.
- **Scares:** ×1.0 solo up to ×1.4 with four players; solo-only lines stay (story, not numbers).
- *Note (approved 2026-12-10):* research (03 §2) suggests making solo slightly *easier* in numbers so it stays fair. We follow your goal instead; if the Stage 7 playtests show solo is unfair, we soften the 1-player column first.

| Parameter | 1 player | 2 players | 3 players | 4 players |
|---|---|---|---|---|
| Monster hearing multiplier | 1.00 | 1.05 | 1.10 | 1.15 |
| Sight meter fill time (farmer / cow) | 1.1 s / 1.4 s | 1.0 / 1.3 | 0.9 / 1.2 | 0.8 / 1.1 |
| Backstage pause after a peak | 45–80 s | 40–70 s | 35–60 s | 30–50 s |
| Chance to check a hiding spot (with a cue) | 60% | 70% | 80% | 90% |
| Search time before giving up | 15 s | 16 s | 18 s | 20 s |
| Non-lethal scare events | ×1.0 | ×1.1 | ×1.25 | ×1.4 |
| Flares in the whole game (§10.1) | 6 | 8 | 10 | 12 |
| Battery hold-out (P13) | 75 s | 75 s | 90 s | 90 s |
| Car rams to crash (Ch5) | 4 | 4 | 4 | 4 |
| Doom trigger | — (death = restart) | 1 death | 2 deaths | 2 deaths |

---

## 15. Endings and secrets

The **evidence** set has 7 pieces:

| Code | Item | Where |
|---|---|---|
| E1 | Shepherd's whistle | Ch1 |
| E2 | Student ID card | Ch2 |
| **E3** | **Arman's phone** | **Ch3, required** |
| E4 | Combine driver's watch | Ch3 |
| E5 | Vet's stethoscope | Ch4 |
| E6 | Saleswoman's earring | Ch4 |
| **E7** | **Bekov's badge** | **Ch4, required** |

The team shares the count. **Only evidence collected in the current run counts** (it is stored in the save, not the profile), so Ending C needs a run started from Chapter 1 (New Game, or Continue from that run).

Endings are chosen at the bridge in this priority order: **C**, then **B**, then **A**.

| Ending | Condition | What happens (script in `SCRIPT.md`) |
|---|---|---|
| **A — "Dawn"** | The default escape | The car dies on the highway at dawn. A cattle truck stops. Its driver: "Rassvet? Kremen's farm? Best milk in the district." The truck is full of the Rassvet herd going to the city. |
| **B — "Ashes"** | The barn was burned (P15) | Same escape. Epilogue: a CRT news report says remains of 14 people were found at a burned farm and the farmer is presumed dead, but "a large animal" was not found. Last shot: scorched Zorka standing on the kurgan from Chapter 1. |
| **C — "The Truth"** | All 7 pieces of evidence collected | The friends drive to the district police and lay out the evidence. Epilogue text: the farm is sealed and the herd culled, "47 head according to the record; 46 carcasses." Far away in the steppe, a cowbell rings. If the barn was burned, one epilogue line changes. |

- **Endings found** are stored in each player's profile and shown in the main menu (x/3).
- **Ending scenes** show only the characters who are present.

---

## 16. Co-op specifics

- **Lobby:**
  - Up to 4 players: the host creates a lobby and invites Steam friends. **Joining also works while the game runs (2026-12-23): the newcomer looks on until the next checkpoint.**
  - Each player picks a free character and presses Ready; the host presses Start.
  - Direct IP connection exists only in development builds.
- **During play:**
  - No pause in co-op: the menu opens as an overlay.
  - Solo pauses the game.
- **Disconnects:**
  - **A client leaves:** the host and the others continue. The scaling in §14 switches to the new player count at the next checkpoint. The leaver's items drop where they stood.
  - **The host leaves:** clients return to the menu with a message. Progress is on the host's last checkpoint save.
- **Voice:** proximity voice chat, plus walkie-talkies [SHOULD] (§9.8).
- **Name tags:** a teammate's name shows when you look at them within 10 m. There is a setting to hide them.
- **Character dialogue in co-op:** scripted lines are spoken by characters who are present. Response barks come from a random present character (`SCRIPT.md` §2).

---

## 17. Scope (Step 3 analysis): MVP, Must, Should, Later

### 17.1 Honest assessment

- **The project is realistic for one beginner plus AI-written code over about 18–22 months at 20+ hours a week, if we keep the cuts below.** This is an estimate; we re-estimate after Stage 2 using our real speed (`ROADMAP.md`).
- **Biggest risks:**
  1. Networking of 1–4 players, especially level changes and checkpoints.
  2. Drivable physics vehicles over the network (no tested Godot 4.7 example exists).
  3. Making two monsters fair and scary.
  4. Voice-recording 4+ characters in two languages with volunteer actors.
  5. Art production by a beginner (rigging skill 0, Blender modeling 1).
  6. Marketing without a demo, at $2.99.
  7. Steam payouts in the developer's country, still unconfirmed.

  The full list is in `RISKS_BUDGET.md`.
- **Art and voice are the least certain estimates.** At your current skills (modeling 1, rigging 0), art may take 1.5–2× the planned sessions. If Stage 10 runs over, the release window moves later or we use the cut list (§17.5).

### 17.2 Cuts and simplifications

Item 1 changes your Step 1 answer and was approved on 2026-12-10. Item 2 still waits for your OK (§18).

1. **Vehicles (approved 2026-12-10):** you originally chose fully drivable physics vehicles. Research found no working networked Godot 4.7 car example and a report of passenger stutter, so we build an **arcade** version first as a safety net, then the physics version, and ship physics if it passes the network test (`ROADMAP.md` Stage 8). In both versions the bike can't tip over by itself; its lean is visual.
2. **Voice acting budget (proposal):** about **200 recorded lines per language** (≈ 400 files): Arman 45, Bekov 12, others 5, and about 35 per player character (short barks, story reactions, solo self-talk). Puzzle-specific hints are notebook text, not voice. Player characters have no long conversations with each other; real players talk on voice chat anyway. This is more than the "few lines" you planned (§18).
3. **No character abilities;** the characters are cosmetic. **No downed/revive state** (it is [LATER], to try if playtests ask for it).
4. **Outdoor levels are guided paths,** about 300–800 m long with side areas, hidden by fog, fences and canals. There is no open world.
5. **Destruction:** only marked weak barriers can break.
6. **Endings:** 3 endings that share the final level and differ only in the last 1–2 minutes and the epilogue.
7. **The herd** uses a tiny animation set (idle, head turn, moo) and never moves from its spots.

### 17.3 The MVP (vertical slice): "The Barn — East Wing"

- **What it is:** a 15–20 minute slice of Chapter 4A for 1–4 players. It is built to answer three questions: **Is it scary? Is it fun? Does co-op work over the internet?**
- **Contents:**
  - Player controller, flashlight, interaction, inventory, throwing.
  - Networking for 1–4 players (direct IP and Steam lobby with test app 480).
  - Proximity voice and mic detection.
  - Zorka with hearing and sight, the herd alarm, and the Director with one monster.
  - Hiding and hold breath, flare stun, distraction items.
  - Puzzle chain: fuses A and B → fuse box → power → open the barn gate = the slice is won.
  - 1 checkpoint, death → spectate → doom → reload.
  - The PS1 look: low resolution, vertex jitter, dithering, fog, volumetric fog.
  - Ambience and monster sounds; subtitles; a minimal main menu, lobby and settings.
  - Placeholder characters: CC0 base characters. A first pass of the cow: the restyled CC0 cow.
- **Not in the MVP:** the farmer, vehicles, the other chapters, voice acting, localization, endings and polish.
- **Gate:** at least 6 test sessions (2 solo, 2 with 2 players, 2 with 3–4 players). Pass criteria:
  - at least 70% of testers say "scary" or "tense";
  - at least 70% want to keep playing;
  - no blocking network bug in 3 internet sessions in a row;
  - 60 fps on the dev PC at 1080p.

### 17.4 Feature list

| Feature | Label |
|---|---|
| First-person movement, sprint, crouch, stamina, jump, flashlight, interaction | MVP |
| Inventory (4 slots), heavy items, throwing | MVP |
| Networking 1–4 (ENet dev + Steam lobby / invites) | MVP |
| Proximity voice chat + mic detection setting | MVP |
| Cow AI, herd alarm, Director v1, hiding, noise system | MVP |
| Death → spectate → doom → checkpoint reload | MVP |
| PS1 rendering + post-processing + volumetric fog | MVP |
| Notebook, notes reader, subtitles | MVP |
| Farmer AI + two-monster Director | MUST |
| Chapters 1–5 with all puzzles P1–P15 | MUST |
| Bikes and car (arcade or physics, decided in Stage 8) | MUST |
| 4 playable characters + Arman, animations | MUST |
| EN + RU text, EN + RU voice (barks, Arman, radio) | MUST |
| Save/continue, chapter select | MUST |
| 3 endings, evidence | MUST |
| Settings: graphics, audio, voice, controls, accessibility | MUST |
| Credits and third-party licenses screen | MUST |
| Hint ladder | MUST |
| Gamepad support | SHOULD |
| Walkie-talkies, hand flares, alarm clock | SHOULD |
| Steam achievements | SHOULD |
| Key rebinding UI | SHOULD |
| Rich presence ("Chapter 4 — The Barn") | LATER |
| Phone camera for notes | LATER |
| Downed/revive option | LATER |
| More subtitle languages | LATER |
| Steam Deck verification | LATER |
| Prologue demo (only if wishlists stall below 3k; developer's decision) | LATER |

### 17.5 Cut list (if we fall behind, cut in this order)

1. Walkie-talkies, hand flares, alarm clock.
2. Steam achievements, the key-rebinding UI.
3. The herd's fire-panic animation and the Ending C desk close-ups (text cards only).
4. Physics vehicles → arcade (already planned as the fallback).
5. Player-character story lines → generic barks only (about 20 per character).
6. Gamepad support (moved to a patch).
7. Last resort: 4 distinct player models → 2 models with 2 colour variants each.

---

## 18. Open questions

1. **Steam payout country** (needed before paying the fee). See `RISKS_BUDGET.md`.
2. **Final title.** Candidates: *Rassvet*, *Zorka*, *The Herd*, *Feed*, *Steppe Hunger*. Check that each is free on Steam.
3. **Voice actors:** who voices each character in EN and in RU. One female voice per language is needed for Alina and Kira (two actors, or one actor with two distinct voices).
4. **How the naked monster is classified by Steam.** Ask Valve support during store setup.
5. **Voice scope:** about 200 lines per language (§17.2), instead of "a few". Keep it, or go lean (barks only)?

---

## 19. Change log

| Date | Change |
|---|---|
| 2026-12-10 | v1.0. Based on the developer's answers (Step 1) and research. Changes to those answers, for the developer to confirm or reject: Continue loads the last checkpoint instead of the chapter start; the death rule is extended to 3–4 players ("doom at half the team dead"). |
| 2026-12-10 | v1.1 after an independent review: proposals marked (Continue, doom for 3–4, vehicles, solo tuning); more checkpoints in Ch4 and chapter starts as checkpoints; items carried between chapters and starting items; resource placement; Ch4 and Ch5 share one level; farmer collision size; scripted sequences exempt from the Director; "blood scent" removed; story fixes (where the friends live, why nobody can call out, the truck, the receive-only radio); voice budget recounted; cut list added. |
| 2026-12-10 | v1.2: the developer approved the four changes: Continue = the last checkpoint (§13.5); doom at half the team dead for 3–4 players (§13.3); vehicles arcade first, physics if it passes the Stage 8 test (§17.2); solo tuning (§14). The voice scope (§18) is still open. |
