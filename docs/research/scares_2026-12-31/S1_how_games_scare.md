# How the best horror games scare (research, 2026-12-31)

**Short answer.** The strongest scare: players know the place is dangerous but not the moment, their hands are busy, the sound bed drops, and one hard hit arrives from an already "cleared" direction. Then it changes something in the game. Dark and unpredictability amplify startle; repetition kills it. No source gives an ideal scares-per-hour figure or silence length. My figures are marked **[mine]**: starting points for playtests.

## 1. Numbers
| Fact | Source | Confidence |
|---|---|---|
| Lab startle probes: broadband noise, 40-50 ms, 95-116 dB, near-instant rise. Do not copy these levels; copy the attack | [2005 review](https://angst.dl8.umn.edu/sites/angst.umn.edu/files/files/lissek20053.pdf), search summary | Medium |
| Rats needed ~90 dB within 12 ms, so slow swells do not startle | Fleshler 1965, secondary | Medium for humans |
| Blink begins ~20-40 ms, arms 125-195 ms. Hold the image past the blink: 0.4-0.8 s **[mine]** | [Startle](https://en.wikipedia.org/wiki/Startle_response), secondary | Medium |
| Darkness increases startle, more so after stress | [Grillon 2007](https://pmc.ncbi.nlm.nih.gov/articles/PMC2093988), abstract level | High on direction; size not found |
| Temporally unpredictable threat raises sustained anxiety and startle | [NPU test](https://pmc.ncbi.nlm.nih.gov/articles/PMC3446242) | High |
| Blink startle shrinks within a session and across 5 daily sessions | Ornitz & Guthrie 1989, abstract | High; no % found |
| A weak sound 6-2000 ms before can damp startle (prepulse), so no click or "whoosh" just before the hit | Search summary | Medium |
| Higher mental load gave higher bodily arousal at jump scares (n=60), not higher self-rating | [Work hard, scare hard?, 2023](https://doi.org/10.1145/3611021), abstract | Medium |
| Screams and alarms have 30-150 Hz *amplitude modulation* (not pitch). Adding 100 Hz modulation raised rated fear (p=.045); roughness/fear r=.65 | [Arnal 2015](https://pmc.ncbi.nlm.nih.gov/articles/PMC4562283) | High; the added-modulation effect is weak |
| Infrasound: "Haunt" study found no effect; a 2026 study (n=36, 18 Hz) found higher cortisol. Skip it: most home speakers cannot play it | [404 Media](https://www.404media.co/scientists-investigated-a-frequency-linked-to-paranormal-encounters-the-results-were-unsettling/) | Medium |
| Films level off at ~10 jump scares each | [Where's the Jump](https://wheresthejump.com/do-modern-horror-movies-contain-more-jump-scares-than-older-movies/), fan data | Medium |
| Until Dawn: ~87 scripted, ~35 per playthrough | [Guinness](https://guinnessworldrecords.com/world-records/412836-most-scripted-jump-scares-in-a-videogame), snippet | Medium |
| Console loudness: about -24 LUFS ±2, peak -1 dBTP | Sony/GANG, secondary | Medium |

**Contradiction:** anticipation increases startle (Grillon 1993), yet scares without cues were rated "less expected and more startling" (Acosta & Sears, under review), both via [Frontiers 2026](https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2025.1569394/full). My reading: signal the danger, never the moment.

**Developers:**
- Lay (Alien: Isolation) calls jump scares "a bit of spice"; a fake-out can tell players to relax. Morin (Outlast): it is about "what leads up to the big scream" ([source](https://www.gamedeveloper.com/design/the-time-and-place-for-jump-scares-according-to-horror-devs)).
- Capcom eased Village's tension curve because people grow immune to constant fear ([GameSpot](https://www.gamespot.com/articles/resident-evil-village-eased-up-on-tension-curve-after-players-found-re7-too-scary/1100-6491218/), snippet).
- Alien's director pulls the monster back when "menace" peaks ([analysis](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation)).

## 2. Ten rules
All numbers here are **[mine]**.
1. Per hour: 4-6 big hits, 8-12 small wrongnesses, 3-5 false alarms. After a big one, 3-6 calm minutes.
2. Drop the bed (crickets, wind, music) 1-4 s before, sometimes with no hit, so silence is not a tell.
3. Attack under 10 ms, 12-18 dB above the bed. Get contrast by lowering the bed, not exceeding the ceiling.
4. Layer it: transient, rough scream (70-100 Hz modulation), low body. Cut to near-silence afterwards.
5. Occupy the hands: paying, repairing, crawling, winding tape.
6. Put a face at 40-70% of screen height, readable in one frame: one silhouette, two bright points.
7. Never the same direction twice in a row.
8. Leave the camera free; seize it at most once a chapter, under 1.5 s.
9. Every big hit costs something: light, item, route or person.
10. Let some build-ups end in nothing. Do not repeat a trick in the same shape.

## 3. Twenty-five scares
D = [Den of Geek](https://www.denofgeek.com/games/scariest-video-game-jump-scares-ever); L = linked; M = from memory, unverified.

| Game | Expected → came; why | Take for us |
|---|---|---|
| RE1 dogs (D) | Empty corridor → dog through window behind you | Shop window: something hits it while players face the till |
| RE1 remake (snippet) | Dogs again → they come on the second pass | Bus stop: nothing first, hit on return |
| P.T. (D) | Radio says look behind → she is there | Tape describes the listeners, then "the one at the back" |
| P.T. ([hack](https://www.gamesradar.com/a-pt-camera-hack-reveals-lisa-is-always-behind-you-and-its-absolutely-terrifying)) | Noises → she really follows, off-screen | Real extra follower on the night road |
| Outlast gap ([L](https://gamedeveloper.com/design/creating-horror-through-level-design-tension-jump-scares-and-chase-sequences)) | First squeeze safe → grabbed in second | Crawl tunnel: farmer's arm in the second |
| Outlast door (D) | Ordinary door → hanging body | Slaughterhouse door: carcass swings, then one breathes |
| Dead Space (D) | Lift is safe → attacker; doors sever its arm | Pickup: arm through the window, left behind in the cab |
| BioShock dentist (D) | Pick up item, smoke → he stands behind | Pick up keys, steam; farmer already there |
| Evil Within (D) | Key in corpse → corpse screams | Key in a carcass |
| Silent Hill 3 (D) | Ride over → red light pursues | Nightmare "ends", corridor keeps coming |
| Fatal Frame (D) | Quiet moment → ghost point-blank | Bench at dawn: one face too close |
| FNAF (D) | Watching screens → it is in the room | CCTV shows him behind the player |
| Until Dawn (D) | Scare behind door → comes after it | Decoy door in basement |
| Prey (D) | Creature behind glass → real one behind you | Cow at the fence, second sound behind |
| F.E.A.R. (D) | Ladder down → girl where you just stood | Look back up the basement ladder |
| Arkham Knight (D) | Move done 100 times → monster on ledge | Fifth routine gate or bike mount |
| Alien: Isolation ([L](https://www.gamedeveloper.com/design/game-design-deep-dive-the-save-system-of-i-alien-isolation-i-)) | Save = safety → can die while saving | Repairs need seconds with your back turned |
| RE Village baby ([L](https://techraptor.net/gaming/guides/resident-evil-village-house-beneviento-guide)) | Take fuse → power dies, it comes | A needed car part switches off the light |
| FAITH ([L](https://www.gamedeveloper.com/design/eight-tools-for-creating-chilling-horror-from-the-maker-of-i-faith-i-)) | Tree is scenery → demon; later trees harmless | One scarecrow in corn is him |
| Convenience Store ([L](https://www.pcgamer.com/this-dollar2-japanese-horror-game-about-a-haunted-convenience-store-really-got-under-my-skin)) | Routine → doors open for nobody | Door bell rings, nobody; CCTV shows somebody |
| Mortuary Assistant ([L](https://bloody-disgusting.com/editorials/3935719/the-mortuary-assistant-scares-ahead-of-the-movie/)) | Job routine → crafted scares in random order | Scare deck, below |
| Lethal Company girl ([L](https://game8.co/games/Lethal-Company/archives/439013)) | Friend raves → only he sees her | One player sees the figure under the lamp |
| Lethal Company Masked ([L](https://estnn.com/lethal-company-masked-what-it-is-this-terrifying-monster)) | Friend returns → it is not him | Fifth "player" in fog or corn |
| Amnesia water (M) | Empty water → splashes approach | Corn stalks part, nothing visible |
| Iron Lung (M) | Photo of nothing → eye fills it | Friend's camera photo shows what eyes missed |

## 4. The cashier
A survey of 1,341 people ties creepiness to *uncertain* threat. Rated above neutral: watching before interacting, asking for a picture, asking personal details, avoiding eye contact, too much or too little emotion. The appearance/behaviour composite (standing too close, peculiar smile, laughing at odd times) also rated above neutral ([results](https://faculty.knox.edu/fmcandre/creepiness_results.html)).

**Sequence [mine]:**
1. He is normal but late: head turns 0.5 s after you, no blinking.
2. He knows how many of you there are, and says one too many.
3. CCTV behind him shows the shop: he is not at the till on it.
4. Lights fail once and return: counter empty. Three seconds of nothing.
5. The player counting change looks up: his face over the counter, bell and scream together.
6. Lights normal; he hands over the change in the same polite voice. Nobody explains.
7. Later, his voice on the tape or his cap at the farm.

## 5. Co-op
- [Cursed Companions' developers](https://gamedeveloper.com/design/how-we-developed-the-co-op-horror-game-cursed-companions): silence after separation creates dread; monsters must be seen or heard before they kill; comedy should come from players.
- **[Mine]:** choose the victim by state: last in line, alone over 15 s, or busy.
- Give different information, not different worlds: one sees, all hear the consequence.
- Trigger when at least two can witness, or when exactly one is alone; never on the first person through a door.
- Muffle proximity voice for 1-2 s before a separation scare.
- False friend: copy the outfit, walk slightly wrong, no name tag, silent when addressed. Let the group find the test.
- Real voice replay exists in mods ([Mirage](https://github.com/qwbarch/mirage), [EchoMimics](https://thunderstore.io/c/lethal-company/p/nomae/EchoMimics/)). Use only with opt-in from everyone, memory only, deleted at session end. Safer: recorded calls and whistles.
- Caught players should keep a small role (knock, rattle the cage) that can help or mislead.

## 6. Replay [mine]
Keep story scares fixed. Draw small ones from a deck: 3+ places × 3+ variants × victim × 0-20 s delay × condition. The host remembers what this group saw and excludes it. On a second run, turn some known hits into false alarms and move the hit to the "safe" moment afterwards.

## 7. Safety and store
- [Xbox guideline 118](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/118) (archived; moved to docs.xbox.com): failure at more than ~3 flashes/s or ~20%+ of the screen; saturated red is stricter. It prefers removing risky content over warnings. WCAG uses 25% of a 10° field. Take the stricter. Lamps should die once, not strobe.
- [WHO/ITU 2025](https://www.who.int/news/item/28-02-2025-new-who-and-itu-standard-aims-to-prevent-hearing-loss-among-gamers): loud-sound warnings, separate volume controls. Exposure reference 80 dBA for 40 h/week. Add a limiter at -1 dBTP and a calibration screen.
- Options: "Scare intensity: Normal/Low" (Alan Wake 2 added [Low/Normal](https://www.pcgamer.com/alan-wake-2-patch-adds-much-requested-option-to-turn-down-the-cheap-jump-scares-that-so-many-people-hate) for visuals and audio), flash reduction, no camera shake, streamer mode without voice capture.
- [Steam survey](https://partner.steamgames.com/doc/gettingstarted/contentsurvey): general content, mature content, generative AI. AI-made art, sound or voice that ships must be disclosed. The public page mentions neither flashing nor jump scares; put both in the store description.

## 8. Ten cheap mistakes
1. A sting on something harmless, repeatedly.
2. Music that announces the hit.
3. The same scream file twice.
4. Scaring at every door.
5. Louder instead of quieter before.
6. A long look at a low-poly monster.
7. Killing without warning.
8. Taking the camera often.
9. No consequence.
10. A hit during important dialogue or on a timer players can learn.

## 9. Not verified
- No measured data on pre-scare silence, dB jump in films or games, face size, false-alarm ratio, or scares per hour in Outlast or similar.
- Several papers read only as abstracts or summaries (PDFs unreadable). Valve's Left 4 Dead pacing times unconfirmed.
- No developer explanation found for FNAF, Iron Lung, the Masked or Fears to Fathom. Visage, SOMA, Madison, Doki Doki, Mouthwashing and Poppy Playtime left out for lack of solid scare descriptions.
- The GDC talk "Building Fear in Alien: Isolation" (2015) exists, but I did not see it.

**Do first:** build the cashier, the second-pass bus stop and the tunnel arm. Test each with people who have not seen it, recording face and voice, and tune silence and level there.
