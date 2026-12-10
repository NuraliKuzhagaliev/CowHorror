# CowHorror — Script

Version 1.0 · 2026-12-10 · The design rules behind every scene are in `GDD.md` §8. This file holds the **beats, triggers, dialogue, radio and tape audio, documents and endings**.

English is the master language. The Russian text is written in Stage 16 (`ROADMAP.md`) with the developer, so it reads naturally rather than as a literal translation. Every line has an ID that is used for subtitles, voice files and translation keys.

---

## 1. Cast and voice notes

| Role | Lines (approx.) | Voice direction |
|---|---|---|
| Timur (player) | ~35 lines | Calm, low. Under stress, short clipped words. |
| Alina (player) | ~35 lines | Dry, sarcastic, precise. When it breaks, it breaks hard. |
| Danil (player) | ~35 lines | Fast, nervous, jokes as a defence. Arman's cousin: his lines about Arman are personal. |
| Kira (player) | ~35 lines | Quiet, observant, slow. Never shouts until she does. |
| Arman (NPC) | ~45 lines | Loud, warm, teasing; the life of the group. |
| Sgt. Bekov (radio, tape) | ~12 lines | Tired provincial cop. On tape: professional at first, then a whisper and panic. Recorded with a radio filter. |
| The farmer | 0 words | Breathing, grunts and **humming the "Rassvet" song** (the melody is composed by the developer). |
| TV announcer | 3 lines | Bland 2000s regional news voice. |
| Cattle truck driver | 2 lines | Older, cheerful, oblivious. |

**Total per language:** about 140 player-character lines (4 × ~35: barks, story reactions and solo self-talk) + 45 Arman + 12 Bekov + 5 others ≈ **200 lines** (≈ 400 recordings for EN + RU). Puzzle-specific hints are notebook text, not voice. This is more than "a few lines" and waits for your OK (`GDD.md` §18).

---

## 2. How dialogue works (rules for writing and for code)

- **Line ID format:** `CH<chapter>_<SPEAKER>_<number>`, for example `CH1_ARM_010`. Barks: `BARK_<CATEGORY>_<CHAR>`, for example `BARK_SEE_COW_TIM`.
- **Final IDs (one subtitle key = one audio file per language):** add `_S` or `_G` for the solo or group variant, and a character suffix (`_TIM`, `_ALI`, `_DAN`, `_KIR`) to every line a player character speaks. Examples: `CH1_ARM_001_S`, `CH1_GRP_020_G_DAN`. The tables below show base IDs. Every `{ANY}` or "player" line is recorded by each character in their own words (written in Stage 16), which also lets the Russian text use the right gender forms for each character.
- **Variants:** `[S]` = solo variant, `[G]` = group variant (2–4 players). If a line has no tag, the same line is used for both.
- **Who speaks group responses:** `{ANY}` = a random present player character who is alive and within 15 m of the event. `{NEAREST}` = the present character nearest the event.
- **Barks are short and never overlap.** At most one bark every 8 s per character and one every 3 s across the team. Barks are skipped while that player is talking on voice chat (the code checks the mic).
- **Subtitles show the speaker's name** in their colour.

---

## 3. Chapter 1 — The Disappearance

**Opening card** (black, typewriter text):
`CH1_CARD_01` "12 August 2006. Sukhodol district."
`CH1_CARD_02` "The Perseids peak tonight. Up to a hundred falling stars an hour, far from any light."

### Beat 1.1 — The ride (bike tutorial, ~3 min)

- **Trigger:** the level starts. Players stand by their bikes on a dirt road at sunset. Arman is already on his bike.
- **On-screen hints:** "[E] Get on the bike", "[W] Pedal", "[Shift] Pedal hard".

| ID | Speaker | Line |
|---|---|---|
| CH1_ARM_001 [G] | Arman | "Come on, slowpokes! If we miss the stars because of you, I'm telling everyone you cried." |
| CH1_ARM_001 [S] | Arman | "Come on, slowpoke! If we miss the stars because of you, I'm telling everyone you cried." |
| CH1_ARM_002 | Arman | "Fifteen kilometres. No parents, no village, no nothing. Just us and the sky." |
| CH1_ARM_003 [G] | Arman | "Danil, if you get a flat tyre again, we're leaving you for the wolves." *(only if Danil is present; otherwise skipped)* |
| CH1_ARM_004 | Arman | "See that hill? The old kurgan. Grandpa said they buried a khan in it. Or a horse. Or a khan's horse." |
| CH1_ARM_005 [G] | Arman | "Phones out? See any bars? Me neither. Beautiful." |
| CH1_ARM_005 [S] | Arman | "Check your phone. See any bars? Me neither. Beautiful." |
| — | {ANY} | `BARK_AGREE` |

### Beat 1.2 — Camp (P1, ~4 min)

- **Trigger:** arriving at the windbreak (a line of old poplars by a dry pond, an abandoned concrete well and the kurgan 200 m away).
- Arman lays out a blanket (scripted animation).

| ID | Speaker | Line |
|---|---|---|
| CH1_ARM_010 [G] | Arman | "Here we are. Best view in the whole district. You guys get firewood: dry branches, three's enough. I'll do the blanket." |
| CH1_ARM_010 [S] | Arman | "Here we are. Best view in the whole district. Get some firewood: dry branches, three's enough. I'll do the blanket." |
| CH1_ARM_011 | Arman | *(on the first branch delivered)* "Look at that, a natural." |
| CH1_ARM_012 | Arman | *(once all 3 are in)* "Matches are in my backpack. Front pocket." |
| CH1_ARM_013 | Arman | *(once the fire is lit)* "Fire. Stars. Sunflower seeds. Life is good." |
| CH1_ARM_014 | Arman | *(optional, if a player goes near the well)* "Don't fall in. I'm not climbing down there for you." |

### Beat 1.3 — Arman leaves (~1.5 min)

| ID | Speaker | Line |
|---|---|---|
| CH1_ARM_015 | Arman | "Nature calls. Don't eat all the seeds." *(walks behind the trees; his flashlight bobs away)* |
| — | event | The first meteor crosses the sky about 10 s later. |
| — | {ANY} | `BARK_METEOR` ("Did you see that?") |
| CH1_ARM_016 | Arman *(distant, behind the trees)* | "…Huh. Somebody lost a cow." |
| CH1_ARM_017 | Arman *(distant, amused)* | "Hey, girl. Where's your owner, huh? You're a big one…" |
| — | event | A cowbell, one soft ring. **Silence.** The crickets stop for 5 seconds. |
| — | event | 45 s pass with more meteors. If the players walk toward the trees, the timer skips ahead. |

### Beat 1.4 — Search (~4 min)

- **Trigger:** 45 s after Arman's last line, or a player entering the tree line.
- **Objective (notebook):** "Find Arman."

| ID | Speaker | Line |
|---|---|---|
| CH1_GRP_020 [G] | {ANY} | "Arman? …Arman, it's not funny!" |
| CH1_GRP_020 [S] | player | "Arman? …Arman, it's not funny." |
| — | find | **Arman's flashlight**, still on, lying in the grass and pointing at nothing. Bark: `BARK_FIND_ARMAN_ITEM`. |
| — | find | **His cap** on a branch at head height. |
| — | find | **His sneakers**, side by side, laces tied, neatly placed, as if he stepped out of them. |
| CH1_DAN_021 | Danil *(if present)* | "He wouldn't… he'd never leave his sneakers. They cost his mom a month's salary." |
| CH1_ALI_021 | Alina *(if present and Danil is not)* | "His sneakers. Laces still tied. That's not right." |
| CH1_TIM_021 / CH1_KIR_021 | Timur / Kira *(fallback, if neither Danil nor Alina is present)* | "Those are his sneakers. Why would he take off his shoes?" |
| CH1_SOLO_022 [S] | player | "Okay. Okay. He's messing with me. He's hiding. Right?" |

### Beat 1.5 — No signal (~2 min)

- **Objective:** "Call for help."
- Opening the phone shows "No network". Hint: "Higher ground might help."
- On the kurgan top: 1 bar flickers. Dialling the police number (02) gives 2 s of static, then "Call failed". Bark: `BARK_NO_SIGNAL`.
- **Impossible moment:** from the kurgan, a large cow silhouette stands on a far ridge against the last light. It disappears when a flashlight points at it or after 4 s. A distant cowbell rings.

| ID | Speaker | Line |
|---|---|---|
| CH1_GRP_030 [G] | {NEAREST} | "There, on the ridge. Do you see it?" |
| CH1_GRP_031 [G] | {ANY} | "The police post in Sukhodol. It's the closest. Let's go. Now." |
| CH1_SOLO_031 [S] | player | "Sukhodol. The police post. I can make it. I can make it." |

- **Optional:** at the well, a player who looks down hears heavy, wet breathing far below. Evidence **E1 (shepherd's whistle)** sits on the well's rim, under a stone.

### Beat 1.6 — Night ride (~2 min)

- It is dark. The bike lamps are on and the village lights are on the horizon. Arman's bike is left lying by the camp.
- **Scare:** halfway, a cowbell rings somewhere to the left in the dark, matching the bikes' speed for a few seconds, then stops.
- **End:** arriving at the police post. Fade → Chapter 2.

---

## 4. Chapter 2 — The Police Station

**Card:** `CH2_CARD_01` "Chapter 2. The Police Station."

### Beat 2.1 — Arrival (~2 min)

- A one-storey white brick building with a blue stripe and a "POLICE" sign (localized texture).
- One light is on inside. The door is unlocked.
- Inside: a cold cup of tea, a knocked-over chair, and the radio hissing quietly.

| ID | Speaker | Line |
|---|---|---|
| CH2_GRP_001 [G] | {ANY} | "Hello? Anyone? We need help!" |
| CH2_GRP_001 [S] | player | "Hello? Is anyone here? Please." |
| — | {ANY} | `BARK_EMPTY_PLACE` |

- **Objective:** "Find someone. Use the phone."
- **The landline:** silence, no dial tone. Bark: `BARK_PHONE_DEAD`.

### Beat 2.2 — The tape (P2, ~4 min)

- **Objective:** "Find out where the officer went."
- The duty desk is locked. The key is in 1 of 3 places (seed): Bekov's jacket on a hook, the desk tray, or the shelf behind the kettle.
- The desk holds a cassette logger with the tape still in it. Press Play:

| ID | Speaker | Line *(timestamp read by the logger's voice: "Twenty-one ten.")* |
|---|---|---|
| CH2_BEK_001 | Bekov *(radio)* | "Base, Bekov. I'm at Rassvet. Kremen's not answering, the house is dark. Truck's here. I'm going to look around." |
| CH2_BEK_002 | Bekov | *(21:40)* "Base… the barn. The cows. They're… eating. Base, do you copy? They're eating something—" *(static)* |
| CH2_BEK_003 | Bekov *(whisper)* | *(22:05)* "It's him. It's Kremen. God… he's so big. He's not… he's not wearing… Don't send anyone. Don't let anyone come out here. Don't—" *(a long, low moo; tape hiss to the end)* |

- Bark after the tape: `BARK_AFTER_TAPE` (for example Kira: "Kremen. The Rassvet farm. That's three kilometres from here.").

### Beat 2.3 — The radio (P3, ~4 min)

- **Objective:** "Get the radio working."
- The base radio is dead: its fuse is blown. A spare fuse is in the storage room, locked with a padlock whose key hangs on the duty-desk key ring. The frequency comes from the duty log (seed: 4 options, for example "Patrol channel: 148.250").
- On the right frequency (live):
  - static;
  - wet chewing;
  - a cowbell;
  - slow, heavy breathing very close to the microphone;
  - a weak voice: **CH2_BEK_004** "…help… me…";
  - then low **humming** of the Rassvet song, getting closer to the mic;
  - then a click.
- Bark: `BARK_AFTER_RADIO`.
- The transmit lamp stays dark: the radio can only listen (D2-1: "transmitter broken again"). Nobody can call out.

### Beat 2.4 — Documents and locker (P4, ~5 min)

- **Objective:** "Search the station." The documents to collect are in §8 of this file: D2-1 to D2-7.
- The duty locker has a 4-digit lock. A note in the office reads "My locker = my birthday. — K." The duty roster lists 3 officers with birthdays; the seed picks which officer's initial and birthday apply.
- **Reward:** the **flare pistol** + 3 flares. Hint: "[LMB] Fire flare: stuns anything for a few seconds."
- [SHOULD] **Walkie-talkies:** 2 handsets in the charging dock. Hint: "Hold [B] to talk on the radio. Radios crackle. Things may hear it."
- **Optional evidence E2:** a student ID card (Dina Musina) in an evidence box: "found on the Rassvet road, 06.2004".

### Beat 2.5 — Scares (Director, low tension, once each)

- **Hoofbeats on the roof:** heavy steps cross the tin roof from one end to the other. Bark: `BARK_IMPOSSIBLE`.
- **The dead phone rings** (solo: always; group: 50%). Picking it up plays wet chewing, then a dial tone.
- **The holding cell:** fresh straw with blood on it, and a cowbell lying in the straw (not Zorka's: a smaller bell).
- **The evidence fridge:** meat in plastic bags labelled with case numbers in marker. Bark: `BARK_GORE_MILD`.

### Beat 2.6 — The visitor (scripted hide event, non-lethal, ~2 min)

- **Trigger:** the radio is fixed **and** the locker is open (or 12 min have passed in the chapter).
- The power dies, and the radio and fridge hum stop. A big door at the back creaks. Hint: **"Something is coming. HIDE. [E]"**. The hiding spots are lockers, under the desk and the cell bunk.
- **Heavy, slow footsteps.** A shape too tall for the corridor ducks through the doorway. The players see only a huge dark silhouette in a doorway, never the full body.
- It goes to the evidence fridge and takes the bags of meat. The fridge light shows a grey, hairless arm.
- It stops by the hiding spot of the nearest hidden player: breathing for 4 s. Hint: **"Hold [Space] to hold your breath."**
- It leaves through the back. The power returns after 5 s.
- If a player didn't hide, it stands still facing them for 3 s, the lights flicker, and it is gone. This is the only non-lethal "mercy" in the game.

| ID | Speaker | Line |
|---|---|---|
| CH2_GRP_040 [G] | {ANY} *(whisper, after it leaves)* | "What. Was. That." |
| CH2_GRP_041 [G] | {ANY} | "Bekov's car is at the farm. And Arman… maybe Arman too. We go now, or we never go." |
| CH2_SOLO_041 [S] | player | "That was him. Kremen. …The car's at the farm. It's the only way out of here." |

- **Objective:** "Go to the Rassvet farm." Get on the bikes → Chapter 3.
- On the way out, the cut phone wire hangs from the pole outside (environmental storytelling).

---

## 5. Chapter 3 — The Hunt

**Card:** `CH3_CARD_01` "Chapter 3. The Hunt."

### Beat 3.1 — The road (~3 min)

- A night ride toward the farm lights, on a dirt road between dry grass and sunflowers. Wind.
- **Find on the road (required):** **Arman's phone** (E3), still vibrating with a low-battery warning.
  - The wallpaper is a photo of all five friends at the bus stop.
  - The last photo in the gallery is a blurry close-up of a huge bloody cow's eye.
- Bark: `BARK_ARMAN_PHONE` (Danil, if present: "That's his. That's Arman's phone. Arman's wallpaper. That's us.").
- A blood trail leads from the road into the sunflowers. Following it 10 m finds nothing but trampled stalks.

### Beat 3.2 — First encounter + bike chase (~3 min)

- **Trigger:** back on the bikes, 60 m down the road.
- The cowbell rings ahead. The bike lamps light **Zorka** standing in the middle of the road: huge, wet and dark. Her bell is still. She lowers her head and gives a long bellow.
- **Chase:** players ride along the road, then a field track. Zorka follows, rubber-banded to stay 8–20 m behind and closing in when players slow down.
  - Obstacles: potholes and a fallen post.
  - A wrong turn into the field slows the bikes (soft ground).
  - Distances are tuned so a careful rider survives without needing flares.
- **End trigger:** the collapsed irrigation-canal bridge. The bikes go off the broken edge into the shallow canal (scripted fall, camera tumble). Zorka stops at the edge and bellows, then her bell moves away to find a way down.
- **CP3.1** (on foot, in the canal).

| ID | Speaker | Line |
|---|---|---|
| — | {ANY} | `BARK_SEE_COW` (first time, special: "That's… that's a COW?") |
| — | {ANY} | `BARK_CHASE` |
| CH3_GRP_010 [G] | {ANY} *(after the crash)* | "Everyone okay? Get up. GET UP. Under the bridge!" |
| CH3_SOLO_010 [S] | player | "Up. Get up. Move." |

### Beat 3.3 — Canal and sunflowers (~4 min)

- **Objective:** "Reach the farm."
- **Teaching moment:** the bell approaches, so hide under the bridge (2 spots) or crouch in the reeds. Zorka passes along the canal bank, stops (the bell goes silent), listens, and moves on.
- **Hint:** "When the bell stops, she's listening. Stay quiet."
- **The sunflower field** (200 m): crouching hides you from sight, but every running step makes noise. Zorka investigates sounds. A Director scare plays: stalks rustling in a line toward the player, then stopping.

### Beat 3.4 — Machinery yard (~5 min)

- An old collective-farm yard: a rusted combine, a tractor, fuel tanks and a toolbox. **CP3.2** at the entrance.
- **Tools here:**
  - The **tractor horn** (interact: a loud 60 m lure, usable once).
  - The **combine cab** (hiding spot for 2).
  - Bottles.
  - Hand flares [SHOULD].
- **Optional evidence E4:** the combine driver's wristwatch on the cab floor, stopped at 23:47.
- **P5, the farm fence:**
  - Boost: one player crouches at the marked spot, another climbs over and unbars the small gate from inside.
  - Wire cutters: from the toolbox, in 1 of 2 spots (seed).

### Beat 3.5 — The barn (~2 min)

- Run across 40 m of open yard to the barn. Zorka charges from the dark: a sidestep or a flare saves you.
- **P6:** push the big barn doors shut. Zorka slams into them once, twice. The bell rings, then fades away.
- **End of chapter:** inside, darkness. Dozens of animals breathe in the dark. The flashlight finds a row of cows in stalls, all turning their heads toward the players at the same time.

| ID | Speaker | Line |
|---|---|---|
| CH3_GRP_030 [G] | {ANY} *(whisper)* | "They're… just cows. Right? Just normal cows." |
| CH3_SOLO_030 [S] | player *(whisper)* | "Just cows. Just normal cows." |

---

## 6. Chapter 4 — The Barn

**Card:** `CH4_CARD_01` "Chapter 4. The Barn."

### Part 4A — Barn (~20 min)

- **Objective:** "Find a way to turn the power on." (The barn office has a big fuse box with 3 empty slots, and a note on it: D4-1.)
- **The herd:** 16 cows in stalls. They follow players with their heads and moo when someone sprints or shines a light into their faces (`GDD.md` §9.4).
- **Fuse A (P7), milking room:**
  - A milk-tank valve is locked with a 3-number combination.
  - The "milk record" board (D4-2) names the 3 best milkers this month (seed).
  - Their ear-tag numbers can only be read up close in the stalls.
  - **Optional evidence E5:** the vet's stethoscope hanging on a milking hook.
  - **CP4.1** when Fuse A is taken.
- **Fuse B (P8), hayloft:** a boost spot or a ladder that has to be carried in from the far stall. The hayloft has hay hiding spots, and Zorka can't climb.
- **Zorka:** enters through the barn's far-end doors (open to the yard; the front doors were shut in Ch3) after the first 3 min (the Director decides when), patrols the central aisle, and responds to herd moos.
- **Scares:**
  - **The feed kitchen grinder** has fresh blood in its hopper (`BARK_GORE`).
  - **A newspaper clipping** on the barn office wall: "Rassvet's Zorka — district champion, 1999" (D4-11).
- **Exit:** the feed-kitchen hatch to the yard. **CP4.2.**

| ID | Speaker | Line |
|---|---|---|
| CH4_GRP_001 [G] | {ANY} | "Three fuses. Somebody took them out on purpose." |
| CH4_SOLO_001 [S] | player | "Three fuses. Of course. Of course it's three." |

### Part 4B — Farmhouse (~20 min)

- **Objective:** "Find the generator shed key." (A note on the shed door says "Key in the house. —G.K.")
- **Getting in:** the front door is nailed shut. Use the back window: boost, or a crate to stand on. **CP4.3** just inside.
- **Inside** it is a frozen 2006:
  - a CRT TV with static;
  - a wall calendar on August;
  - a dusty wedding photo;
  - dried flowers;
  - everything covered in dust except one armchair facing the TV.
- **P9, the office desk:** the date-code lock (DD.MM).
  - The photo "Zorka — district champion" (D4-3) has a date on the back.
  - The August calendar has a circled day labelled "Zorka's day".
  - The seed picks which one is the real code: a note in the desk area says which is "the day that matters" (D4-5).
- **The desk holds:** the **generator shed key**, **Fuse C** and the **farmer's diary, part 1** (D4-6).
- **Optional evidence E6:** the saleswoman's earring in the bedroom, in a jar with other jewellery.
- **Scare:** the TV switches itself on to a 2006 milk advertisement ("Rassvet: milk from the heart of the steppe!"), then static.
- **Farmer reveal** (when the key is taken):
  - The floor creaks below. Humming rises from the cellar door in the kitchen, which is chained from the **inside**. The chain snaps.
  - **The farmer climbs out:** first the hand, then the head ducking under the frame, then the whole body unfolding to its full height.
  - It is the first time players see him in full, in their own flashlights and in gameplay, not a cutscene.
  - The house becomes his ground. Escape through the window or the back door.
- **CP4.4** in the yard behind the house.

| ID | Speaker | Line |
|---|---|---|
| — | {ANY} | `BARK_SEE_FARMER` (first time, special: "Oh God. Oh God, that's a PERSON.") |
| CH4_GRP_010 [G] | {ANY} *(after escaping)* | "That was Kremen. That's what Bekov saw." |
| CH4_SOLO_010 [S] | player | "That's Kremen. That's what's left of him." |

### Part 4C — Power (~13 min)

- **Objective:** "Start the generator."
- **Fuel (P10):** a heavy canister in the machinery shed (1 of 2 spots). Carrying it slows the player and makes noise.
- **Spark plug:** taken from the tractor in the machinery shed with a 6 s hold. Its noise is a 10 m event every 2 s.
- **Generator:** choke + cord. Co-op: one player holds the choke while another pulls. Solo: wedge the choke with the **wrench** from the shed's workbench. Each pull is a 12 m noise event, and the third pull starts the engine (25 m continuous noise). **CP4.5.**
- **Back in the barn office, fuses (P11):** insert the 3 fuses by colour.
- **"The farm wakes up":**
  - Floodlights snap on across the yard and a siren wails for 5 s.
  - The feed conveyor starts and the grinder starts by itself.
  - **The Director releases both monsters to the whole farm.**
- **CP4.6.**

| ID | Speaker | Line |
|---|---|---|
| CH4_GRP_020 [G] | {ANY} | "Lights! We have lights— oh no. Oh no, everything's on." |
| CH4_SOLO_020 [S] | player | "Lights. Finally. …Why is everything on?" |

### Part 4D — Cellar (~12 min)

- **Objective:** "Find the car keys." Bekov's police car in the yard has no keys in the ignition. A note in the car (D4-8) says "Battery dead again. Kremen has a charger in his shed. Keys stay on me."
- **The cellar:** the kitchen door now leads down to a concrete corridor lit by flickering bulbs. **CP4.7** at the bottom of the stairs. Rooms:
  - **Slaughter room:** hooks, a drain and a chopping block. Gore level: high.
  - **Cold room:** Bekov's body hangs on a hook from an electric hoist. **P12:** hold the hoist lever for 8 s (noise). Take the **car keys** and the **police badge (E7, required)**.
  - **Kremen's den:** a filthy mattress, the diary part 2 (D4-9) and the farm's ledger of the herd (D4-10). Optional; counts toward the secret ending lore.
  - **"The pantry":** the remains of victims, including Arman's jacket and the rest of him. This is the hardest gore moment. Optional to look at closely.
- **The farmer patrols the cellar** (his home), and the cow can't enter. The way out is the kitchen stairs or the coal chute (a crawlspace the farmer can't use).
- **End:** back in the yard. Card.

| ID | Speaker | Line |
|---|---|---|
| — | Danil (if present) | `CH4_DAN_030` "That's his jacket. That's… Arman. ARMAN." *(this line is loud: a voice-style noise event)* |
| — | {ANY} *(if Danil is absent)* | `CH4_GRP_030` "That's Arman's jacket. …I'm sorry. I'm so sorry." |
| CH4_SOLO_030 [S] | player | "Arman. …I'm sorry. I'm getting out. I'm getting out of here for you." |

---

## 7. Chapter 5 — The Escape

**Card:** `CH5_CARD_01` "Chapter 5. The Escape."

### Beat 5.1 — Hold-out (P13)

- **Objective:** "Charge the car battery."
- The battery is in the police car's trunk, dead, next to a box of 2 flares (always there). The charger is in the machinery shed.
  - Carry the battery there (heavy).
  - Plug it in. Charging takes 75–90 s (`GDD.md` §14), and the charger hum is a 25 m continuous noise.
- **Both monsters hunt** under the Director's "one chases at a time" rule. Flares and distractions are the tools. A "charge %" lamp on the charger shows progress.

### Beat 5.2 — The car

- Carry the battery to the car and install it (hold 5 s).
- **First key turn:** the starter coughs and dies (scripted; `BARK_CAR_FAIL`). The second turn starts the engine. The headlights come on, lighting Zorka standing 30 m away by the barn.
- **CP5.1.**

### Beat 5.3 — Optional "Ashes" (P15)

- A second fuel canister sits by the generator.
- Players who pour fuel at 3 marked spots in the barn and light it (matches from the machinery-shed shelf, or a pistol flare) set the barn on fire. The herd screams.
- **Scripted:** the farmer walks **into** the burning barn toward his herd and doesn't come out.
- **Effect:** the farmer is gone for the rest of the chapter, and Zorka is enraged (hearing +15%).

### Beat 5.4 — The gate (P14)

- The electric gate is closed. The button is in the gatehouse, 25 m from the car's path. Pressing it opens the gate for 20 s.
- **If the barn didn't burn:** the farmer walks toward the gate from the farmhouse. A flare buys 3 s.

### Beat 5.5 — The chase (~3 min)

- **CP5.2** as the car leaves the gate.
- **Driving:** the farm road, then a dirt track across open steppe, then the old bridge over the main canal.
- **Zorka:**
  - She chases and rams the car (25% damage each time).
  - Passengers throw flares or firecrackers from the windows: a flare hit makes her fall back 40 m.
  - Obstacles: fence posts, a ditch, a dead cow on the road, a fallen power line (sparks).
- **Barks:** `BARK_CAR_CHASE`. A solo driver holds the look-back button and fires or throws (`MOVEMENT_CONTROLS.md` §10.2).

### Beat 5.6 — The bridge (finale)

- The old concrete bridge. Zorka cuts across the field and appears **ahead** on the bridge (an impossible moment, but explained: a field shortcut).
- **Head-on charge.** The car hits her at speed:
  - the windscreen cracks red;
  - she goes over the bonnet and into the canal;
  - the bell rings once underwater.
- The car limps on. Ending (§9).

| ID | Speaker | Line |
|---|---|---|
| CH5_GRP_050 [G] | {ANY} | "Is she… is she gone?" |
| CH5_GRP_051 [G] | {ANY} | "Drive. Just drive." |
| CH5_SOLO_050 [S] | player | "Don't look back. Don't look back. Just drive." |

---

## 8. Documents (readable notes)

Kept short (40–120 words each), typed or handwritten. **D** = document, followed by the chapter. Items marked **code** carry a seeded value.

| ID | Title | Content (summary; the final text is written in Stage 16) |
|---|---|---|
| D1-1 | Arman's trip plan (in his backpack) | A list in Arman's handwriting: "Perseids peak 12/08. Windbreak at dry pond — no lights for 15 km. Bring: seeds, blanket, matches, Danil (he'll whine). Back by 3. Don't tell mom." |
| D2-1 | Duty log (**code**: radio frequency) | The last entries: "21:05 Bekov to Rassvet re complaints (smell, dogs). Patrol channel 148.250." Earlier entries: lost goats, a drunk tractor driver, "Mrs Rudenko's flyers about her daughter again"; "Base transmitter broken again — parts ordered in May." |
| D2-2 | Missing persons folder | 5 cards with photos: P. Gorin (shepherd, 09.2003), D. Musina (student, 06.2004), O. Vasko (combine driver, 08.2004), M. Iskakov (vet, 03.2005), S. Rudenko (saleswoman, 10.2005). Each has a note: "last seen on the Rassvet road". |
| D2-3 | Complaint letters | 3 letters from villagers: the smell from Rassvet; "all the dogs gone in June"; "Kremen's cows are fat as barrels and it hasn't rained since May — what does he feed them?" |
| D2-4 | Vet report (M. Iskakov, 02.2005) | "Herd at Rassvet: unusual weight gain, aggression. Cow 'Zorka' (tag 1): pupils dilated, gums dark red, refused hay. Blood in milk. Recommend testing. Kremen refused access." The last line is underlined twice. |
| D2-5 | Bekov's notebook | "Five people in three years on one road. Nobody looks because nobody is from here." / "Kremen not seen in the village since spring. Buys nothing. Sells milk." / "Going tonight. If I'm wrong, I'll apologise." |
| D2-6 | Duty roster (**code**: locker birthday) | Three officers with birthdays. One officer's initial matches the "K." note. |
| D2-7 | District map | A hand-drawn map: Sukhodol → 3 km → Rassvet farm (circled in red pen) → 40 km → the highway. |
| D4-1 | Note on the fuse box | Printed: "Do not touch. — Admin. Rassvet". Underneath, scrawled: "Hungry at night when it's bright. Keep it dark." |
| D4-2 | Milk record board (**code**) | "Best milkers, July: ____, ____, ____" with 3 cow names (seed), each next to a stall number. |
| D4-3 | Champion photo | Kremen (normal, 1999) with Zorka and a ribbon: "District champion". The back is dated (**code** option A). |
| D4-4 | Calendar | August 2006. One day is circled: "Zorka's day" (**code** option B). |
| D4-5 | Kremen's note | Tells which date "matters": "Not the day they gave us the ribbon. The day she first ate." or the opposite (seed). |
| D4-6 | Diary, part 1 | 2001–2003, short entries: his wife's death; the drought; the herd starving; "The boy on the road was already dead. I did not kill him. The cows did not mind." / "They are strong again. Zorka is the strongest." |
| D4-7 | Feed instructions (in the feed kitchen) | A chart for the "special feed": numbers and times, a grinder setting, the "bones separately" line crossed out. |
| D4-8 | Bekov's car note | "Battery dead again. Kremen has a charger in his shed. Keys stay on me." |
| D4-9 | Diary, part 2 | 2004–2006, handwriting deteriorating: "I eat with them now. I am not hungry any more, I am only hungry." / "My clothes do not fit. Nothing fits." / "The mound answers when Zorka goes out at night." The last pages are only the melody notes of the Rassvet song. |
| D4-10 | Herd ledger | "Rassvet herd: 47 head." Columns of weights rising. The last line reads "Zorka — 1,140 kg." |
| D4-11 | Newspaper clipping (barn office) | "Rassvet's Zorka — district champion, 1999." A photo of a younger, smiling Kremen with the cow. Lore only, no code. |

---

## 9. Endings

### Ending A — "Dawn" (default)

1. **The highway at dawn.** The car dies on the shoulder, steaming. Silence. Birds. Present characters' barks: `BARK_ENDING_RELIEF`.
2. **A phone gets one bar** (any player's): the network icon appears.
3. **A cattle truck** slows and stops beside them. The driver leans out:

| ID | Speaker | Line |
|---|---|---|
| END_A_DRV_01 | Driver | "You kids alright? Car trouble? Where're you coming from?" |
| END_A_GRP_01 [G] / END_A_SOLO_01 [S] | {ANY} / player | "…Rassvet. The farm." |
| END_A_DRV_02 | Driver | "Rassvet! Kremen's place? Best milk in the district. I'm taking his herd to the city today — sold the lot. Hop in, I'll drop you." |

4. **Final shot:** slats in the truck's side and a cow's eye looking out. It blinks. Black. The cowbell rings once. Credits.

### Ending B — "Ashes" (the barn burned)

1. Same escape and the same highway. **No truck.**
2. Cut to a CRT TV with static and a 2006 regional news intro:

| ID | Speaker | Line |
|---|---|---|
| END_B_TV_01 | Announcer | "A fire last night at an abandoned livestock farm near Sukhodol. Investigators report human remains belonging to at least fourteen people. The owner, Grigory Kremen, is presumed dead." |
| END_B_TV_02 | Announcer | "The remains of the herd were found in the barn. Police say one large animal is unaccounted for." |

3. **Final shot:** the windbreak and the kurgan from Chapter 1 at dusk. A scorched, huge cow stands on the kurgan. The bell rings. Black.

### Ending C — "The Truth" (all 7 pieces of evidence)

1. They don't stop at the highway. Day. The district police station in Zarechensk.
2. The evidence is laid out on a desk one item at a time (close-ups): the whistle, the student ID, Arman's phone, the watch, the stethoscope, the earring, Bekov's badge. If the diary was read, a duty officer reads a page and goes pale.
3. **Epilogue text cards:**
   - `END_C_CARD_01` "The Rassvet farm was sealed on 14 August 2006."
   - `END_C_CARD_02` "Remains of fourteen people were identified. Grigory Kremen was never found." *(variant if the barn burned: "Grigory Kremen's remains were found in the burned barn.")*
   - `END_C_CARD_03` "The herd was culled. 47 head according to the record. 46 carcasses."
4. **Final shot:** the open steppe at night under falling stars. Far away, a cowbell rings. Black.

**All endings:** after the credits, a stats screen (`GDD.md` §13.6) and "Endings found x/3".

---

## 10. Barks (about 35 lines per character, including story reactions)

Each category has one line per character, recorded by that character's actor. The example lines below set the tone; the full table is written in Stage 16 using these categories.

| Category | Trigger | Timur | Alina | Danil | Kira |
|---|---|---|---|---|---|
| AGREE | Generic yes | "Yeah." | "Sure." | "Yeah yeah yeah." | "Mm-hm." |
| METEOR | First meteor | "There! See it?" | "Make a wish. Quick." | "Whoa, whoa, did you see that?" | "…Beautiful." |
| FIND_ARMAN_ITEM | Arman's things | "That's Arman's." | "That's his. Why is it here?" | "That's Arman's! Arman!" | "He dropped it. He wouldn't drop it." |
| NO_SIGNAL | Failed call | "Nothing. No signal." | "Call failed. Of course." | "No-no-no, come ON." | "No network." |
| EMPTY_PLACE | An empty building | "Nobody. Lights on, nobody." | "Where is everyone?" | "Okay, this is creepy, this is very creepy." | "It's like they just… left." |
| PHONE_DEAD | Dead landline | "Line's dead." | "Dead. Cut, maybe." | "It's dead! The phone's dead!" | "No dial tone." |
| IMPOSSIBLE | Roof hooves etc. | "That's… on the roof?" | "That's not possible." | "Is that on the ROOF?!" | "…Something's up there." |
| GORE_MILD | Bagged meat etc. | "Don't look." | "That's… that's muscle tissue. Human." | "Is that meat? Why is that labelled?" | "Those are case numbers." |
| GORE | Heavy gore | "Keep moving. Don't look." | *(gags)* "Oh God." | "I'm gonna be sick, I'm gonna be sick." | *(silence, then a shaky breath)* |
| SEE_COW | Sighting Zorka | "Cow. COW!" | "It's her! Move!" | "COW! COW COW COW!" | "She's here." |
| BELL_STOP | The bell goes silent nearby | *(whisper)* "She stopped." | *(whisper)* "Shh. She's listening." | *(whisper)* "Why'd it stop, why'd it stop—" | *(whisper)* "Don't move." |
| SEE_FARMER | Sighting the farmer | "It's him. Back, back!" | "Kremen! Run!" | "No no no NO—" | "He's here. Lights off." |
| CHASE | Being chased | "Run! Don't stop!" | "Go, go, GO!" | "RUNRUNRUN!" | "This way! Follow me!" |
| HIDE | Suggesting hiding | "Hide. Now." | "Get in somewhere!" | "Where do I hide, where do I hide?" | "In here. Quiet." |
| LOST_IT | A monster gave up | "I think we lost it." | "…It's gone. For now." | "Is it gone? Tell me it's gone." | "It's moving away." |
| TEAMMATE_DIED | A teammate dies | "NO!" | "No— oh God, no." | "No! No no NO!" | *(a stifled scream)* |
| ALONE | Solo, idle in tension (solo only) | "Just me. Just me now." | "Talk to yourself, Alina. Keep talking." | "Arman, if this is a joke, I swear…" | "Breathe. In. Out." |
| FLARE_FIRED | Firing a flare | "Get back!" | "Back off!" | "AAAAH!" *(fires)* | "Now!" |
| ITEM_FOUND | Picking up a key item | "Got it." | "Found it." | "Yes! YES! Got it!" | "Here." |
| HINT_GENERIC | Stuck-timer level 1 (objective-specific lines are written per puzzle) | "Think. What do we need?" | "We're missing something obvious." | "There's gotta be something we didn't check." | "Look again. Slowly." |
| CAR_FAIL | First key turn fails | "Come on, come on…" | "Don't you dare." | "WHY WON'T IT START?!" | "Again. Try again." |
| CAR_CHASE | During the car chase | "She's on us!" | "Faster!" | "SHE'S RIGHT THERE!" | "Throw it! Now!" |
| ENDING_RELIEF | The highway at dawn | "We made it." | "It's morning. It's actually morning." | *(laughing and crying)* "We're alive." | "…Arman should be here." |

The remaining categories (written in Stage 16) are:
- picked up battery;
- low flashlight;
- heard bell far;
- herd mooed;
- door locked;
- found note;
- generator start;
- power on;
- hiding spot taken;
- holding breath fail (gasp);
- doom;
- respawned;
- cellar enter;
- car start;
- gate open;
- after tape;
- after radio;
- Arman's phone;
- solo self-talk ×6.

---

## 11. Music and song cues (composed by the developer)

| Cue | Where | Direction |
|---|---|---|
| "Rassvet" song | The farmer's humming; the Ch4 TV advert; diary D4-9 | A simple, cheerful collective-farm style melody in a major key, 8 bars, that becomes horrifying when hummed slowly and off-key. Compose it first: everything else quotes it. |
| Ch1 ride | Sunset ride | Warm, nostalgic guitar or synth pad. The only "happy" music in the game. |
| Chase sting | Bike and car chases | Pounding low drums plus a distorted cowbell sample. Short and loopable. |
| Doom | The doom sequence | A rising drone that cuts to silence. |
| Ending themes | A / B / C | Variations on the Ch1 ride theme, broken, slowed and detuned. |

Full audio direction: `ART_AUDIO.md`.
