# 03 — Horror design research: pursuers, senses, hiding, co-op

Researched 2026-12-10. **[H]** = high confidence (primary or well-documented source), **[M]** = medium (good secondary source or a single source), **[L]** = low (guides or forums). Most design sources date from 2014–2023. They are older than a year, but the design principles they describe are stable. "Unconfirmed" means I could not verify the claim.

## 1. How pursuer monsters work

- **Alien: Isolation [H].** Two layers. A director always knows where the player is, but it sends the alien only to the player's *general area*. The alien's behaviour tree then has to find the player with its senses: "the alien is never allowed to cheat".
  - **Menace gauge.** It rises with proximity, line of sight and the motion tracker. At its peak the alien retreats to the vents ("backstage"), and the number of menace episodes is capped.
  - **Gated behaviours.** Locker searching and vent crawling unlock only after the player escapes repeatedly. Unlocks never come from player deaths, and fallback triggers keep the alien on pace.
  - **Fairness rules.** Designers mark areas the alien never searches. It teleports only twice, both times in cutscenes.
  - **Senses.** Four vision cones, short "eyes in the back of its head" traces, hearing thresholds (weapon fire ≫ footsteps), and touch. Sensor values decay, so the alien forgets.
  - **Difficulty knobs.** Sight and hearing sensitivity, backstage time, patrol radius.
  - Sources: [Thompson 2017](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation), [Thompson 2020](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation).
- **Amnesia: The Bunker [H].** The stalker prefers darkness and hears the player, and light keeps it away. Its behaviour should "have a clear logic that the player can understand" plus variation and escalation. Resources, traps and codes are randomized, "even the codes themselves" ([GamingBolt, 2023-03-28](https://gamingbolt.com/amnesia-the-bunker-interview-semi-open-world-structure-stalker-and-more)). A trapping mechanic was cut as "out of character" for a beast of "utterly bestial fury and blood" ([Escapist, 2024-04-09](https://www.escapistmagazine.com/amnesia-the-bunkers-monster-used-to-be-an-even-bigger-nightmare/)). Some players feel tiny noises are punished too harshly ([Steam](https://steamcommunity.com/app/1944430/discussions/0/3808406410968520048)) [L].
- **SOMA [H].** Thomas Grip's test is "Can the player make a mental model of them?" Monsters that are too mechanical become "gameplay objects", and monsters that are too random become unreadable. When playtesters couldn't tell whether a monster was hostile, the team polarised the monsters into "really docile or pretty aggressive" ([Game Developer, 2015](https://gamedeveloper.com/design/the-tricky-design-problem-of-i-soma-i-s-memorable-monsters)).
- **Hello Neighbor [H/M].** The Neighbor guesses the player's position from sounds and from changes to the house, and sets traps on the routes the player escaped by. It was "too smart" early on, so the team used a weaker AI at the start ([Game Developer, 2017-12-08](https://gamedeveloper.com/design/designing-a-domestic-hunter-killer-thriller-the-i-hello-neighbor-i-way)). One review complains that "there's apparently no limit on how many traps he can lay" and that the puzzles lack internal logic ([bit-tech, 2017-12-15](https://bit-tech.net/reviews/gaming/pc/hello-neighbor-review/1/)). **Lesson:** adaptation must be capped and visible, and the puzzles around it must be logical.
- **Granny [M].** "Granny hears everything", including dropped items. You get five "days" (lives). Hiding is allowed, but she "may still spot you" ([Steam](https://store.steampowered.com/app/962400/Granny/)).
- **Choo-Choo Charles [M].** A spider-train chase "would only be funny for a few minutes", so the developer added train upgrades and weapons. On foot the player is more exposed and can hear Charles roaming ([Game Developer, 2023-02-09](https://www.gamedeveloper.com/design/exploring-the-subversive-childhood-horror-of-choo-choo-charles)). In short, the vehicle means safety and power, and being on foot means vulnerability.
- **Lethal Company [L/M].** Eyeless Dogs are blind and hunt by sound, including voice. They roar when they notice someone, guess positions imprecisely, and can't use ladders ([GameSkinny](https://www.gameskinny.com/tips/how-to-survive-eyeless-dogs-in-lethal-company/), [Pro Game Guides](https://progameguides.com/lethal-company/how-to-deal-with-eyeless-dogs-in-lethal-company/)).
- **R.E.P.O. [L/M].** Proximity voice, and monsters react to talking and to physics noise ([Notebookcheck](https://www.notebookcheck.net/Silence-is-key-New-co-op-horror-game-on-Steam-uses-proximity-chat-and-noise-reactive-enemies.970595.0.html)). Zeekerss criticised the Huntsman for one-shotting players out of nowhere, and asked for "an in-game way to learn about how enemies work" ([PC Gamer via Yahoo](https://tech.yahoo.com/general/articles/repo-fun-lethal-company-creator-132203742.html); I only saw a snippet).
- **Phasmophobia [H].** Since January 2021 ghosts hunt players who talk *too loudly*, measured by mic loudness only. The developer's reason: "Lots of people thought it was a feature so it has been added" ([Voicebot, 2021-01-13](https://voicebot.ai/2021/01/13/speak-too-loudly-while-playing-phasmophobia-and-video-game-ghosts-will-hunt-you-down/)).
- **The Outlast Trials [M].** There are no ranged enemies, so you "can always be stealthy and hide… always outrun". Co-op "can make it less scary, but more fun". Chases happen organically, maps were kept small enough to work solo, and the team "went too far" with systemic randomness. These quotes come from search summaries of interviews ([Film Stories](https://filmstories.co.uk/features/the-outlast-trials-how-red-barrels-created-a-scarily-fun-co-op-experience/), [GameSpot](https://www.gamespot.com/amp-articles/the-outlast-trials-isnt-outlast-3-but-it-can-still-be-classic-outlast/1100-6514253/)).
- **Content Warning:** no primary monster-design source found.

**Patterns:**
1. The director knows everything, but the monster's senses don't cheat.
2. Monsters cycle through patrol → investigate → chase → search → give up, with built-in forgetting.
3. Planned retreats create waves of pressure.
4. Escalation is capped and never triggered by deaths.
5. Behaviour is readable enough for players to build a mental model.
6. The monster stays in character.

## 2. Choosing a target and scaling for 1–2 players

- **Left 4 Dead [H].** The game tracks intensity per survivor (damage, being incapacitated, nearby kills). Intensity decays, except while enemies are engaging. Pacing uses "the max intensity of all 4 Survivors" and runs Build Up → Sustain Peak (3–5 s) → Peak Fade → Relax (30–45 s, no mobs). Special infected spawn where they are "not visible by the Survivor team", and boss encounters are "NOT affected by adaptive pacing". In the slides' words, "Constant, unchanging combat is fatiguing" ([Booth, GDC 2009](https://www.slideshare.net/slideshow/ai-left-4-dead/19893053)).
- **Avoiding target ping-pong [M].** Give the current target a sticky bonus of about 10–20%. A challenger must win by a clear margin and hold that lead for a minimum dwell time. Re-score on events plus a slow timer, not every frame ([StraySpark](https://www.strayspark.studio/blog/ai-threat-tables-target-selection-ue5), [Bugnet](https://bugnet.io/blog/how-to-fix-enemy-aggro-switching-to-the-nearest-target-every-frame)). An academic study found that threat-ordered targeting worked best, though it tested companions rather than monsters ([FDG 2014](https://www.cs.mcgill.ca/~jtremb59/Papers/fdg2014_paper_32.pdf)).
- **Solo vs co-op.** One critic found The Outlast Trials terrifying solo, but in co-op tension was "too often interrupted" ([PC Gamer](https://www.pcgamer.com/the-outlast-trials-opening-moments-are-beyond-terrifying-but-it-loses-steam-fast-in-multiplayer)) [M]. I found no official player-count scaling for Phasmophobia. The forum claim that solo sanity drain is halved is **unconfirmed**.

## 3. Hiding

- **Alien: Isolation.** When the alien sniffs at your locker, you must lean back and hold your breath, and holding your breath drains health. This is reported by guides and reviews, for example [Game Informer](https://gameinformer.com/b/features/archive/2014/10/07/alien-isolation-tips-survival-guide-game-informer.aspx); I did not read the source wording [M]. Locker searching unlocks only after repeated escapes [H].
- **DOORS (Roblox).** Each hiding spot protects against some entities but not others, and one entity attacks the hiding spots themselves ([wiki](https://doors-game.fandom.com/wiki/Hiding)) [L].
- **Problems.** Lockers let players reset tension "for as long as you like" ([itch.io](https://itch.io/post/9511748)) [L]. Veteran testers said "hiding from monsters is getting old", and Grip suggests adding luring tools [H, SOMA article].
- **Pattern:** a hiding spot is safe by default, becomes risky when the player gives the monster a cue, and can't be repeated forever for free.

## 4. Sound and voice detection

- **Event sounds.** Alien: Isolation uses a separate threshold for each sound type. Granny reacts to doors, footsteps and drops. Hello Neighbor also reacts to *changed state* (opened doors, broken windows). The Thief sensory system ([Leonard, GDC 2003](https://intelligent-artifice.com/2003/03/making_sense)) is the classic reference, but I could not open its full text.
- **Microphone [H].** Phasmophobia measures loudness only, so whispering is safe. *Alien: Isolation 2* has an **optional** setting that turns mic volume into a "logical sound" with "attenuation" over distance, and a barking dog can give you away ([Shacknews, 2026-10-28](https://www.shacknews.com/article/151178/alien-isolation-2-mic-gameplay-feature)). *A Quiet Place: The Road Ahead* also made its mic detection optional ([Insider Gaming, 2024-10-09](https://insider-gaming.com/a-quiet-place-mic-monitor-feature/)).
- **Pitfalls.**
  - Background noise causes false triggers.
  - Players who can't control their voice are disadvantaged. I found only one forum comment on this [L].
  - Being heard from beyond your own perception range feels unfair (the Huntsman complaint).
  - **Gap:** I found no source on streamer-specific problems.
  - The current norm is opt-in or a toggle.

## 5. Two monsters

- **Gap:** I found no designer postmortem on preventing two monsters from double-teaming the player.
- **Indirect evidence.**
  - In the Resident Evil 2 remake, blind, sound-hunting Lickers share the police station with Mr X, whom gunfire attracts most. This comes from guides and a [PC Gamer interview headline](https://www.pcgamer.com/resident-evil-2s-director-talks-mr-xs-ai-scary-footsteps-and-the-dmx-mod); details are unconfirmed [L].
  - Left 4 Dead places its bosses outside adaptive pacing.
  - SOMA shows that each monster needs a distinct, readable rule.
- **Inferred pattern:** give each monster a different sense and a different counter, and let one director ration total pressure.

## 6. What makes co-op horror work; mistakes; puzzles

- **Co-op dilutes fear.** Fixes are separating the players, proximity voice, and fewer but deadlier threats. Josh Bycer recommends "fewer but more dangerous enemies" plus random events. He notes that Dead Space attacks "so often that the tension doesn't build up" ([Game Developer, 2015](https://www.gamedeveloper.com/design/the-balancing-act-of-tension-in-horror-game-design)) [H].
- **Jump scares** interrupt an established loop, for example in the middle of a puzzle. Reuse a given pattern only "once or twice a game" ([Mitchell, 2015](https://gamedeveloper.com/design/creating-horror-through-level-design-tension-jump-scares-and-chase-sequences)). Grip argues that gory cutscenes bring relief rather than fear, and that monsters shouldn't be revealed in cutscenes ([GamingBolt, 2014](https://gamingbolt.com/frictional-games-dev-talks-about-alien-isolation-game-suffers-from-two-major-horror-design-issues)).
- **A monster that is always present tires players out.** Alien's backstage periods and Left 4 Dead's Relax phase both exist to prevent this.
- **Puzzles.**
  - We Were Here designs co-op puzzles around "what will this make you explain?" ([Epic interview](https://store.epicgames.com/news/we-were-here-forever-turns-brave-adventurers-into-voices-in-the-dark)) [M].
  - Use graduated hints (3–5 levels, from vague to specific), triggered by time or by stuck behaviour ([handbook](https://brycecovert.github.io/adventure-game-designer-handbook/docs/faq.html)) [L/M].
  - 68.3% of 104 surveyed puzzle players had used hints when stuck ([UW paper](https://faculty.washington.edu/weicaics/paper/papers/HaoHZC2022.pdf)) [M].
  - Little Nightmares III's solo AI partner reportedly caused occasional soft-locks (unconfirmed).

## 7. Death, spectating, checkpoints

- **Grip [M/H].** Death in horror means "relief and repetition". Designers should "postpone death" to "extend the terror". This is from his 2014 blog post, as reported by [Bloody Disgusting](https://bloody-disgusting.com/news/3292474/frictional-wants-postpone-death-soma/). In Amnesia, trial-and-error repetition was removed, and death was replaced by waking up with changed events (GDC Europe 2011 talk, reported by GameSpot) [M].
- **Softened death in other games.**
  - Granny gives five days.
  - The Outlast Trials has a bleed-out state, then a revive with a syringe that takes about 8 s and can be interrupted ([Dot Esports](https://dotesports.com/outlast/news/how-to-revive-players-in-the-outlast-trials)) [M].
  - In Lethal Company the dead talk only to each other ([Steam](https://steamcommunity.com/app/1966720/discussions/0/4034727918503359594)) [L].
  - In SOMA's Safe Mode, "while you can't die, the monsters may still be dangerous" ([Game Developer, 2017](https://gamedeveloper.com/design/how-frictional-pacified-i-soma-i-s-monsters-without-sacrificing-the-scary)).
- **Evaluation of "one dies → survivor doomed":**
  - *Pros:* shared fate, a strong reason to protect your partner, no lonely solo stretch inside a co-op run, simple checkpoint sync.
  - *Cons:* the survivor loses agency. A sudden AI "cheat" feels cheap. Restarts double for each player. In Grip's terms it becomes "relief and repetition". Watching a guaranteed death is dead air for the spectator.
  - *Verdict:* the rule works if the doom is **short, readable, in character, and comes after a rescue chance**.

## 8. Chases and pacing

- **Outlast 2 [H].** Lead players "without them feeling they're being led", using light, debris and enemy placement. "You have to create beats": false safety, then a slowdown so the pursuer can catch up. Vary how chases start, keep them short, and exaggerate the pursuer's audio ([Game Developer, 2017-05-18](https://gamedeveloper.com/audio/the-art-of-the-chase-level-design-and-player-orientation-in-i-outlast-2-i-)).
- **Mitchell [H].** Teach how the enemy behaves *before* the chase. Preview the route, offer real choices with real dead ends, and avoid one-press deaths.
- **Vehicles.** Choo-Choo Charles shows that vehicle-chase novelty fades fast. **Gap:** I found no sourced guidance on rubber-banding; distance-based speed matching is common practice but unsourced here.

## Recommendations for CowHorror

**Cow (fast hearing hunter, animal logic).**
- *States:* Graze/Backstage → Patrol → Alert (bellow and stamp, about a 1 s telegraph) → Investigate (heads to the sound position *plus an error*) → Charge (straight lines and wide turns, so a sidestep or an obstacle saves you) → Search (sniffs for 10–20 s) → Give up.
- *Senses:* hearing is primary. Sight works only up close or against players who are moving.
- *Limits:* it can't open doors, climb ladders or squeeze through gaps. Distractions pull it away. A flare stuns it for about 5 s, then it retreats.

**Farmer (slow, relentless stalker).**
- *States:* Chores/Backstage → Patrol → Investigate → Stalk (walks, opens doors, goes to your last known position) → Lunge at grab range → Search (checks hiding spots, but only when it has a cue) → slow give-up, with a long memory.
- *Senses:* sight is primary. Flashlights and lit rooms expose players. Hearing reacts only to loud events.
- *Telegraph:* heavy footsteps are always audible.

**Director (runs on the host).**
- Keep a menace gauge for each player. When the higher of the two peaks, force the monster backstage for 30–90 s.
- Send monsters to *zones*, never to exact coordinates. Never teleport a monster in view.
- **Only one monster may chase at a time.** The other is forced to backstage or to patrol a distant zone.
- No pincers. Before committing a second threat, check that the player has a navmesh path to an escape or hiding spot outside that monster's senses.
- Escalations (for example, the farmer checking lockers) unlock after repeated escapes. They are capped per chapter and never triggered by deaths.

**Target selection (a starting point; tune in playtests).**
`score = 0.35*noise + 0.25*visible + 0.15*inLight + 0.15*(1 - dist/maxDist) + 0.10*recentlyIgnored`
- The current target gets a +20% bonus.
- Switch only if the challenger leads by at least 15% for at least 1.5 s.
- Re-score on events and every 0.5 s.
- `recentlyIgnored` spreads pressure across chases, not within one.

**Hiding rules.**
- A spot is safe unless one of these happened: the monster saw you enter, you made noise or spoke loudly inside, or you used the same spot 3 or more times in a row (capped).
- Holding your breath during a check costs stamina.
- Spots work differently per monster. Tall grass beats the farmer's eyes but not the cow's ears.
- After giving up, the monster keeps patrolling nearby for a while. This stops "hide forever" without cheating.

**Voice.**
- Use loudness only, attenuated by distance in the game world. The monster's hearing radius is no larger than the player's own hearing range.
- Settings: Off, Reduced (default) or Full. Push-to-talk is always available, with an on-screen mic meter.
- Dead players never trigger monsters.

**Solo vs co-op.**
- *Solo:* slightly lower lethality (hearing radius about −15%, slower to re-acquire a target, longer backstage). Make it scarier through more audio cues and near misses.
- *Co-op:* faster re-acquisition, more checks of hiding spots, split objectives, hearing about +10–20%.
- Every co-op puzzle has a solo path, such as a prop that holds a lever down or a longer timer.

**Death flow.**
1. A caught player is downed for 20–30 s. The partner can revive them in about 5 s, but a monster can interrupt.
2. If the downed player dies, the survivor is doomed. Both monsters chase openly, and the change is visible (rage bellow, the farmer running). This lasts 20 s at most, with no hidden cheats.
3. The dead player spectates in first person on a separate voice channel.
4. Reload in 10 s or less.
5. Checkpoints sit before every chase and after every solved puzzle, so a player replays no more than 5–7 minutes (my rule of thumb, unsourced).

**Pacing (2–2.5 h).**
- Each chapter cycles exploration → foreshadowing → encounter → release, in rounds of 5–10 min.
- Two or three big chases in the whole game: the bike chase, the farm reveal, the car escape.
- Keep the opening under about 10 min, and let players hear the cow before they see it.

## Confidence / open questions

- **High:** the Alien: Isolation and Left 4 Dead systems, Frictional's principles, Outlast 2's chase lessons, and the mic detection in Phasmophobia and Alien: Isolation 2.
- **Medium/low:** details for Lethal Company, R.E.P.O., Granny and Resident Evil 2 come from guides.
- **Unconfirmed:** Phasmophobia's solo sanity rate, Mr X's AI, the full Zeekerss quotes.
- **Gaps:** rules against two monsters ganging up, rubber-banding in vehicle chases, voice detection for streamers.
- **To test in playtests:**
  - whether players accept the doom rule once there is a rescue window;
  - whether solo really feels scarier at lower lethality;
  - the target-score weights;
  - false voice triggers with real headsets.
