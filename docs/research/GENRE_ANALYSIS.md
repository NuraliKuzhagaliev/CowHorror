# Readable monsters and talking friends sell co-op horror

## Кратко (RU)

1. Лучшие кооп-хорроры держатся на трёх вещах: у каждого монстра одно понятное правило с предупреждающим звуком, голос игроков сам становится опасностью (монстр слышит), а смерть понятна и один раз поправима (клетка, спасение, наблюдение после смерти).
2. CowHorror уже имеет многое из этого в коде: колокольчик Зорьки, монстры слышат голосовой чат, фермер уносит в клетку, камера с оценкой кадра, директор темпа. Нового жанра придумывать не нужно.
3. Главные дыры: правило «фонарик замораживает Зорьку на 3 с» из сценария не сделано; нет второго близкого звука перед смертью; мёртвые ничего не делают и не говорят друг с другом; нет короткой сцены для выживших перед проигрышем; нет голоса рассказчика.
4. Сюжетные хорроры (Firewatch, Until Dawn, Fears to Fathom) учат: сначала дружба и обычное дело, потом страх; рассказчик между главами; финал обязан дать ту развязку, которую обещал.
5. Первые 10 правок дешёвые (в основном S–M) и почти все касаются фермы и смерти; многие пересекаются с сессией monsters — их делать после её слияния.
6. Главы 3 и 4 пока серые коробки: там уроки (просмотр записи всей командой, разная информация у каждого на рации) можно заложить сразу, без переделки.
7. Цифры продаж и обзоров взяты из заметок на 2026-12-21; то, что помечено «не проверено», так и осталось помеченным.

**Bottom line.** The most successful co-op horror games do not win on content volume. They win because each monster follows **one readable rule with an audible tell**, because **the players' own voices are part of the danger**, and because **death is legible and, once, recoverable**. Lethal Company, R.E.P.O. and Phasmophobia turn friends talking into risk; Dead by Daylight turns capture into a timed, rescuable state; Devour and Pacify tie fear directly to progress; Alien: Isolation and the Left 4 Dead director cheat only on pacing, never on detection. The PS1 and narrative games add the story side: open on a mundane chore, let a survivor narrate, and pay off the threat you promised. CowHorror already has most of the hard systems (a bell that marks the cow, monsters that hear voice chat, a farmer who carries players to a cage, a scored camcorder, a backstage pacing director). What it lacks is the fairness glue around death (a close last warning, the script's 3-second flashlight freeze, something to do while dead or caged, a short scene for survivors before a restart) and the voice that delivers its Reddit-story framing. Those are mostly cheap fixes, and most of them sit in the farm chapter and the death system. Chapters 3 and 4 are still graybox, so the bigger lessons (team watch-party of the tape for the police, split information over radios in the finale) can be built in from the start.

## 2. Scope and method

**Games chosen and why.** The list covers three families the owner asked about. The first family is "friendslop" proximity-voice co-op: Lethal Company, R.E.P.O. and Content Warning, chosen because they define how friends play horror together today. The second is objective and asymmetric co-op: Phasmophobia, Devour, Pacify, The Outlast Trials and Dead by Daylight, chosen because they solve objectives, capture, rescue and escalation, which are the farm chapter's problems. Buckshot Roulette sits between families: a solo hit that later added a 4-player table. The third family is PS1-style and short indie horror (Puppet Combo, Mouthwashing, Iron Lung, Fears to Fathom, Chilla's Art), chosen because CowHorror shares their look and price band, plus narrative horror (Firewatch, Until Dawn, The Dark Pictures) and two pacing references (the Left 4 Dead AI Director and Alien: Isolation), chosen because CowHorror is a told story with a director-driven monster.

**Sources.** Four research note files written on 2026-12-21 from Steam store pages, Wikipedia, press articles, developer interviews, GDC material, community wikis and guide sites, plus a read-only scan of the CowHorror repository (worktree `genre-research-3c333b`) and the owner's script `docs/story/SCRIPT_2026-12-16.md`. Every URL is listed in section 9.

**Data date and caveats.** All Steam numbers were read on **2026-12-21**. The fetch came from a Kazakhstan IP, so **Steam prices showed in KZT (tenge)**, sometimes with a winter sale; USD prices appear only where a press source gave them. Most review counts are the **English-language filter**; Lethal Company's count may be all-language, so counts are not directly comparable. **Fandom wikis returned HTTP 402** and the Phasmophobia wiki.gg returned 401, so many monster rules come from guide sites (marked "guide" or "unverified"). Sales numbers are often third-party estimates and are marked as such. In this document, **"Fact"** means the notes cite a source for it, and **"Analysis"** means it is our reasoning from those facts. Nothing here was play-tested.

## 3. At a glance: the reference games

| Game | Type | Players | Release | Steam % positive (reviews) | Known sales / peak players | Length |
|---|---|---|---|---|---|---|
| Lethal Company | Scavenge-and-quota co-op | Not in notes | EA 23 Oct 2023 | 97% of 277,161 (may be all languages) | Peak 240,817 (SteamDB via search); est. >10 M copies by Jan 2024 (third-party) | Day cycle ends at midnight; 3-day quota cycles |
| R.E.P.O. | Physics-retrieval co-op | Up to 6 | EA 26 Feb 2025 | 96% of 144,663 | Peak 271,571 (SteamDB via search); ~3 M copies est. (unofficial) | Level by level (roguelike) |
| Content Warning | Film-monsters-for-views co-op | Up to 4 | 1 Apr 2024 (free 24 h) | 93% of 35,830 | Peak 204,439; 6.2 M claims free, >1 M sold after | Dive of 500 s oxygen; 3 days per run |
| Phasmophobia | Ghost-investigation co-op | 1-4, VR | EA 18 Sep 2020 | 94% of 362,262 | 25 M+ (Jul 2025); peak ~112k (sources differ) | Not verified |
| Devour | Objective co-op (burn items) | 1-4 | 28 Jan 2021 | 90% of 20,837 | Peak ~12.1-12.3k (aggregators, low confidence) | Up to 1 h per session |
| Pacify | Objective co-op / PvP | Store contradicts itself | 22 Feb 2019 | 87% of 11,211 | Not found | Not verified |
| The Outlast Trials | PvE co-op trials | 1-4 | EA 18 May 2023; full 5 Mar 2024 | 94% of 48,100 | 500k+ first EA week; 2 M players Apr 2024 | Not verified |
| Dead by Daylight | 4v1 asymmetric | 5 (4 + killer) | 14 Jun 2016 | 79% of 266,617 | 60 M players (Nov 2023); peak 170,073 (25 Jun 2026, free week) | Match-based |
| Buckshot Roulette | Turn-based bluff duel | Solo; 4-way table added later | 4 Apr 2024 | 95% of 37,661 | 8 M+ on PC (Dec 2025) | 15-20 min |
| Stay Out of the House (Puppet Combo) | PS1 stalker horror | Solo | 14 Oct 2022 (Steam) | Very Positive, ~1,525-1,586 reviews (% not captured) | Not found | Not verified |
| Mouthwashing | Narrative PS1-style horror | Solo | 26 Sep 2024 | 95% of 25,360 | 500k+ by 19 Feb 2025 | About 2-3 h |
| Iron Lung | Short minimalist horror | Solo | 9 Mar 2022 | 92% of 8,619 | No official figure | About 1 h |
| Fears to Fathom: Home Alone | Episodic "survivor tells" horror | Solo | 2 Jul 2021 | 88% of 5,905 (free) | Not found | Short episode |
| Night Delivery (Chilla's Art) | Mundane-job Japanese horror | Solo | 4 Jun 2021 | Mostly Positive, ~1,187 reviews | Not found | Short |
| Firewatch | Narrative walking mystery | Solo | 9 Feb 2016 | 89% of 57,450 | 2.5 M+ by May 2018 | Not in notes |
| Until Dawn (2015) | Branching horror film-game | Solo / pass-the-pad | 2015 (PS4) | Not on Steam (remake page region-blocked) | VGChartz est. 1.90 M (unofficial); remake Steam peak 2,607 | 10 chapters |
| Man of Medan (Dark Pictures) | Branching horror with co-op modes | 2 online; up to 5 couch | 29 Aug 2019 | 74% of 3,581 | 1 M copies (Aug 2020) | Not in notes |
| Left 4 Dead / Alien: Isolation | Pacing references only | — | — | — | — | Alien campaign 12-18 h |

Sources for the table: the Steam store pages, Wikipedia pages and sales articles cited in section 4 and listed in section 9.

## 4. Analysis by axis: what the best games do

### 4.1 Core loop: carry the prize through danger

**Fact.** The friendslop games share one skeleton: a short timed trip into danger, bring something back, turn it into money or views, meet a rising bar. Lethal Company crews sell scrap to "the Company" and must be back on the ship before midnight; if nobody alive is aboard at liftoff, all scrap is lost ([Wikipedia: Lethal Company](https://en.wikipedia.org/wiki/Lethal_Company); [Steam](https://store.steampowered.com/app/1966720/Lethal_Company/)). In R.E.P.O. **damage lowers an item's value**, so a piano or a vase is a liability you carry through monsters ([Wikipedia: R.E.P.O.](https://en.wikipedia.org/wiki/R.E.P.O.)). Content Warning's prize is a recording: players film until they run out of oxygen, battery "or friends", then upload to SpöökTube for views ([Steam](https://store.steampowered.com/app/2881650/Content_Warning/)). The objective games use a "find N things" loop: Phasmophobia gathers evidence to name one of 20+ ghost types ([Steam](https://store.steampowered.com/app/739630/Phasmophobia/)); Devour and Pacify find and burn ritual items ([Devour Steam](https://store.steampowered.com/app/1274570/DEVOUR/); [Pacify Steam](https://store.steampowered.com/app/967050/Pacify/)); Dead by Daylight survivors repair generators and escape ([Steam](https://store.steampowered.com/app/381210/Dead_by_Daylight/)). The PS1 games keep the verb set tiny: hide from a stalker (Puppet Combo), photograph through a grainy camera (Iron Lung), or do an ordinary job while something is wrong (Chilla's Art) ([Wikipedia: Puppet Combo](https://en.wikipedia.org/wiki/Puppet_Combo); [GGRecon](https://www.ggrecon.com/reviews/iron-lung-review/); [Famitsu](https://www.famitsu.com/news/202002/20191858.html)).

*Analysis.* CowHorror's farm chapter is already a Devour-style "find 4 parts" loop (battery, wheel and jack, belt, keys), and its camcorder is a Content Warning prize. The missing idea is "the prize is a liability": the tape only matters if the camcorder physically survives to Chapter 3. The project should not copy the quota or roguelike layer; a chapter-based story gets the same tension from "carry the evidence out alive".

### 4.2 First five minutes: a mundane chore, a friend, a promise

**Fact.** Chilla's Art builds games from everyday Japanese places the brothers personally find frightening, such as a late-night convenience-store shift ([Famitsu](https://www.famitsu.com/news/202002/20191858.html)). Fears to Fathom's first episode is a 14-year-old home alone, and each episode is "narrated by the ones who survived" ([Steam](https://store.steampowered.com/app/1671340/Fears_to_Fathom__Home_Alone/)). Firewatch opens with a short text prologue with choices, then gives the player a warm voice on a walkie-talkie ([Wikipedia: Firewatch](https://en.wikipedia.org/wiki/Firewatch); [GDC GNR 2018](https://media.gdcvault.com/gdc2018/GameNarrativeReview/Laks_GNR-James-Laks-Firewatch.pdf)). Mouthwashing opens on the consequence (the crash already happened) and makes the cause the mystery ([GamesRadar](https://www.gamesradar.com/games/horror/existential-weird-and-dark-mouthwashings-surreal-philosophical-processing-of-mortality-hits-hard)). The co-op hits rely on premise plus friends rather than tutorials; Lethal Company's first group choice is whether to guide crewmates from the ship or explore together ([Steam](https://store.steampowered.com/app/1966720/Lethal_Company/)). The notes found **no primary source** on the first-launch flow of Lethal Company, R.E.P.O. or Content Warning.

*Analysis.* The owner's opening (sunset ride with Arman, jokes, a petrol station errand, a survivor narrator saying "It was August 2006...") is already the textbook hook. The narrator line promises that something will happen, which builds dread for free. The risk is delivery: today the narrator exists only as subtitles, and only 6 character lines per language are voiced, so the emotional investment Firewatch gets from a voice is not there yet.

### 4.3 Fear escalation: tie danger to progress or to a clock

**Fact.** Devour's cultists grow "faster and more enraged as the game progresses" and spawn more fiends ([Steam](https://store.steampowered.com/app/1274570/DEVOUR/)); each goat burned makes Anna more aggressive and the storm more violent ([TechRadar](https://techradar.com/gaming/pc-gaming/the-scariest-part-of-this-horror-game-isnt-the-demons-its-the-micromanaging)). Pacify's girl gets faster with every doll burned, making the task "exponentially more difficult" ([The Smoke Signal](https://thesmokesignal.org/2020/10/24/gamebytes-pacify/)). Lethal Company uses a clock ("nights are dangerous", leave by midnight) and Content Warning an oxygen timer of 500 s ([Steam LC](https://store.steampowered.com/app/1966720/Lethal_Company/); [Wikipedia CW](https://en.wikipedia.org/wiki/Content_Warning_(video_game))). Phasmophobia's hunts start when average team sanity falls to about 50%, with ghost-specific exceptions; exact numbers change between patches and come from guides ([GamePressure](https://www.gamepressure.com/phasmophobia/hunting-phase/z6db79)). Alien: Isolation unlocks some alien behaviours at set campaign points so it seems to learn, and deaths do not trigger unlocks ([Game Developer](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation)).

*Analysis.* For CowHorror the cheapest escalation is "progress = danger" on the farm: each part installed should make the farmer or Zorka noticeably more active, announced by a sound or weather change. Chapter 1 already has a natural clock (sunset, then dusk, then night); it only needs to read on screen. A stress meter is being built in a parallel session; Phasmophobia shows it works best as a slow, visible clock that feeds monster behaviour.

### 4.4 Monster behaviour and fairness of death: one rule, one tell, one rescue

**Fact.** Monster rules in Lethal Company are single and readable (guide-level sources): the Eyeless Dog is blind and hunts by noise; the Coil-Head moves only when nobody looks at it ([Dot Esports guide](https://dotesports.com/indies/news/all-monsters-in-lethal-company-and-how-to-deal-with-them)). R.E.P.O.'s Huntsman is blind and **voice and text chat count as sound** (guide-level, numbers unverified) ([fantime-horror guide](https://www.fantime-horror.com/repo/monsters/huntsman/)). The Outlast Trials roster has enemies that each break one safe habit: a Pouncer hides in lockers, a blind Berserker hunts by sound, a Night Hunter is blinded by bright light (early-access article, may be outdated) ([The Nerd Stash](https://thenerdstash.com/all-outlast-trials-enemies-what-they-do)). Dead by Daylight documents fairness best: a terror-radius heartbeat (default 32 m or 24 m depending on killer speed) and layered chase music tell survivors where the killer is ([DbD wiki.gg Terror Radius](https://deadbydaylight.wiki.gg/wiki/Terror_Radius)); capture is a three-stage hook with 70 s stages, a 1 s unhook, 10 s of post-rescue protection and an anti-camp meter ([DbD wiki.gg Hooks](https://deadbydaylight.wiki.gg/wiki/Hooks)). Alien: Isolation's alien "can't cheat": a director knows where the player is and steers it, but the alien must find the player with its senses; it teleports only twice in a 12-18 hour campaign, both for cutscenes ([Game Developer](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation)). Pacify lets co-op players **interrupt the girl when she catches someone** ([Steam](https://store.steampowered.com/app/967050/Pacify/)). R.E.P.O. revives a dead player by carrying their head to extraction ([PC Gamer](https://www.pcgamer.com/games/horror/repo-how-to-heal-and-revive/)). On the PS1 side, Nun Massacre's console release **added a difficulty option** ([Wikipedia](https://en.wikipedia.org/wiki/Puppet_Combo)), and reviewers tie Puppet Combo to "jank" ([Destructoid](https://www.destructoid.com/reviews/review-stay-out-of-the-house-puppet-combo-pc-lofi-horror/)).

*Analysis.* Zorka's bell is an inverted terror radius: ringing means "she is roaming", silence means "she is coming". That is scarier than a heartbeat and fair once taught, but silence alone can end in a death with no warning. A second, close tell (breath, hooves, grass) closes that gap. The farmer's cage is DbD's hook in PvE; DbD shows the parts that make it fair: a state everyone can see, a quick rescue, brief protection after rescue, and a reason for the captor to leave. Teach each rule once safely, then enforce it the same way in the permadeath finale.

### 4.5 Co-op: voice as danger, splitting up, roles

**Fact.** Proximity voice is the defining feature of Lethal Company, R.E.P.O. and Content Warning ([Wikipedia LC](https://en.wikipedia.org/wiki/Lethal_Company); [R.E.P.O. Steam](https://store.steampowered.com/app/3241660/REPO/)). R.E.P.O.'s store says "you should stay quiet around monsters". Phasmophobia uses the real voice as an input through speech recognition, and PC Gamer called it "perhaps the most innovative feature" ([PC Gamer](https://pcgamer.com/phasmophobia-online-co-op-ghost-hunting-game); [Steam](https://store.steampowered.com/app/739630/Phasmophobia/)). Lethal Company gives a safe support role: a player on the ship can view positions on radar and open doors through the terminal; walkie-talkies are sold as long-range voice ([Wikipedia](https://en.wikipedia.org/wiki/Lethal_Company)). In Lethal Company the dead are reportedly in a separate voice channel (player explanation, not official), and popular mods change dead voice and spectating, which shows demand for something to do when dead ([Steam discussion](https://steamcommunity.com/app/1966720/discussions/1/4034727918500474483); [Thunderstore EnhancedSpectator](https://thunderstore.io/c/lethal-company/p/Aueser/EnhancedSpectator/)). Devour's downed players can still move and call out the monster's position (guides) ([PC Invasion](https://pcinvasion.com/?p=248266)). The Outlast Trials states co-op is **never forced for mandatory objectives** ([Steam](https://store.steampowered.com/app/1304930/The_Outlast_Trials/)). The Dark Pictures' Shared Story puts two players in "different characters in concurrent scenes" ([Bandai Namco EU](https://en.bandainamcoent.eu/news/the-dark-pictures-man-of-medan-multiplayer-walkthrough-shared-story)). Firewatch carries a whole relationship over a walkie-talkie and lets the player stay silent ([Wikipedia](https://en.wikipedia.org/wiki/Firewatch)).

*Analysis.* CowHorror already lets monsters hear voice chat (talk 4 m, shout 12 m), which is the genre's strongest clip generator. It also already has walkie-talkies in Chapter 4. What is missing is the other half: the dead and the caged have nothing to do and nobody to talk to ("living never hear the dead" is in code, but no dead-to-dead channel is noted), and no player has a safe support job. Chapter 4's three switchboards are a natural place for Shared-Story-style split information over radio.

### 4.6 Humour and streamability: laughing at death, clips by design

**Fact.** PC Gamer called Lethal Company "co-op horror comedy" that "delivers slapstick on demand" ([PC Gamer](https://www.pcgamer.com/lethal-companys-co-op-horror-comedy-is-like-phasmophobia-but-immediately-more-chaotic-and-deadly)); it won the Steam Awards "Better With Friends" and the Streamer Awards Stream Game of the Year ([Wikipedia](https://en.wikipedia.org/wiki/Lethal_Company)). Content Warning built the streamer loop into play (record, upload, views, watch parties) ([Steam](https://store.steampowered.com/app/2881650/Content_Warning/)). Phasmophobia was "Twitch's latest surprise hit" in autumn 2020, with Halloween timing helping ([PC Gamer](https://pcgamer.com/phasmophobia-online-co-op-ghost-hunting-game); [Gameranx](https://gameranx.com/updates/id/212305/article/phasmophobia-developer-only-expected-at-most-500-players-at-peak-launch/)). Until Dawn topped YouTube's trending games for August 2015 ([Game Developer](https://gamedeveloper.com/business/-i-until-dawn-i-youtube-s-top-trending-game-of-august)). Chilla's Art credits streamers and VTubers and says watching reactions helps them ([Famitsu](https://www.famitsu.com/news/202002/20191858.html)). Iron Lung's sales rose with Markiplier's film announcement and the 2023 submersible news ([Twinfinite](https://twinfinite.net/news/indie-game-iron-lung-sees-a-rise-in-sales-after-titanic-submersible-incident/)). The Firewatch DMCA dispute with PewDiePie led to review-bombing ([PC Gamer](https://www.pcgamer.com/uk/firewatch-is-getting-review-bombed-on-steam)).

*Analysis.* CowHorror's tone is "ordinary ride with jokes, then unease, then fear", with few jumpscares. That fits: the humour should come from friends on proximity voice and physical comedy (bikes, a giant farmer carrying a friend), not from scripted gags. Clip moments already exist in the script (the tentacle taking Arman, the tape with the whistle, the engine failing twice). A shareable still or clip from the camcorder and a public "streaming allowed" policy are cheap multipliers.

### 4.7 Pacing and difficulty: change frequency, not lethality

**Fact.** The Left 4 Dead director tracks per-survivor intensity and cycles Build Up, Sustain Peak (3-5 s), Peak Fade and Relax (30-45 s); "Algorithm adjusts pacing, not difficulty" ([Booth 2009 slides](https://www.slideshare.net/slideshow/ai-left-4-dead/19893053)). Alien: Isolation's menace gauge sends the alien "backstage" when menace stays high too long ([Game Developer](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation)). Session lengths are short: Content Warning dives last 500 s of oxygen, Devour sessions up to an hour, Buckshot rounds 15-20 minutes, Iron Lung about an hour, Mouthwashing about 2-3 hours ([Wikipedia CW](https://en.wikipedia.org/wiki/Content_Warning_(video_game)); [Devour Steam](https://store.steampowered.com/app/1274570/DEVOUR/); [Buckshot Steam](https://store.steampowered.com/app/2835570/Buckshot_Roulette/); [GOG Iron Lung](https://www.gog.com/en/game/iron_lung); [Ginx](https://www.ginx.tv/en/?p=69403)). Pacify's store calls solo "difficult" ([Steam](https://store.steampowered.com/app/967050/Pacify/)); a Japanese review found it terrifying solo and rowdy fun in co-op ([Game*Spark](https://www.gamespark.jp/article/2019/03/08/88005.html)).

*Analysis.* CowHorror's MonsterDirector already has a backstage and peak rule, and difficulty scales by player count. The 30-45 s relax window is for a shooter; a slow-burn story game needs relax phases of minutes. Tracking menace per player stops one friend being hounded while the others are bored. At about 80 minutes across four chapters, each chapter is close to one Content Warning dive or one Devour session, which is a good stream unit. Solo needs separate tuning.

### 4.8 Story and delivery: survivor narrator, interludes, honest payoff

**Fact.** Fears to Fathom is framed as survivors telling their stories; players enjoy the "is it real?" ambiguity, though press argues the episodes did not happen exactly as told ([Steam](https://store.steampowered.com/app/1671340/Fears_to_Fathom__Home_Alone/); [GameRant](https://gamerant.com/fears-to-fathom-real-life-horror-stories-video-game-adaptation/)). Until Dawn places Dr. Hill's direct-to-player interludes between its 10 chapters, uses a human red herring before the real monster, and uses a strict autosave so choices stick ([Wikipedia: Until Dawn](https://en.wikipedia.org/wiki/Until_Dawn)). Mouthwashing stacks revelations through a non-chronological order ([GamesRadar](https://www.gamesradar.com/games/horror/existential-weird-and-dark-mouthwashings-surreal-philosophical-processing-of-mortality-hits-hard)). Iron Lung shows the outside only through a grainy camera's photos ([GGRecon](https://www.ggrecon.com/reviews/iron-lung-review/)). Firewatch's ending is its "main point of contention": the mystery gets a mundane answer and the two never meet ([Wikipedia](https://en.wikipedia.org/wiki/Firewatch)). The friendslop games have thin story; R.E.P.O. lists "more story" and "a proper ending" as future goals ([Steam](https://store.steampowered.com/app/3241660/REPO/)).

*Analysis.* A chaptered story with friendslop-quality co-op is a real differentiator. The owner's script already uses the survivor-narrator frame and a red herring (the unseen toilet scare, then the tentacle and the farmer). Narrator lines between chapters can play Dr. Hill's role. The two endings (SIGNAL / STATIC) must deliver a payoff equal to the camcorder build-up, or players will say "That's it?".

### 4.9 Graphics, sound and UI: cheap look, expensive ears, diegetic tools

**Fact.** Chilla's Art switched to a VHS-like low-poly early-PlayStation style partly for cost after an expensive game ([Famitsu](https://www.famitsu.com/news/202002/20191858.html)). Murder House uses a synth score and intentionally low-quality sound mixing; Nun Massacre offers CRT and VHS tracking options ([Wikipedia](https://en.wikipedia.org/wiki/Puppet_Combo)). Iron Lung's UI is fully diegetic: a map, proximity sensors, a camera ([GGRecon](https://www.ggrecon.com/reviews/iron-lung-review/)). Content Warning's main UI device is the handheld camera ([Steam](https://store.steampowered.com/app/2881650/Content_Warning/)). Firewatch began from one poster-style painting, used colour fog and a reused kit of 23 tree types ([Wikipedia](https://en.wikipedia.org/wiki/Firewatch); [Thumbsticks](https://www.thumbsticks.com/gdc-2015-the-art-of-firewatch)). Dead by Daylight layers music by distance thirds, with chase music replacing the closest layer ([DbD wiki.gg Chase Music](https://deadbydaylight.wiki.gg/wiki/Chase_Music)). Buckshot Roulette is built in Godot ([KitGuru](https://www.kitguru.net/gaming/joao-silva/buckshot-roulette-hits-8-million-sales-console-port-gets-delayed/)).

*Analysis.* CowHorror's look is already on target (vertex snap, affine textures, 5-bit colour with dither, half-resolution viewport, fog). Sound is the weaker side: about 80 generated sound effects and 3 CC0 music files exist, but **none has been checked by ear**. Distance fog tinted by time of day is a cheap way to show the sunset-to-night progression in Chapter 1. The camcorder is CowHorror's best diegetic UI and can carry more of the scare (Iron Lung).

### 4.10 Why people play, and what reviews say

**Fact.** The top PvE co-op games sit at 93-97% positive (Lethal Company 97%, R.E.P.O. 96%, Phasmophobia 94%, The Outlast Trials 94%, Content Warning 93%); asymmetric Dead by Daylight sits at 79% despite huge reach (store pages cited in section 3). Short PS1 and narrative games score high when every minute is dense: Mouthwashing 95%, Buckshot Roulette 95%, Iron Lung 92% ([Mouthwashing Steam](https://store.steampowered.com/app/2475490/Mouthwashing/); [Buckshot Steam](https://store.steampowered.com/app/2835570/Buckshot_Roulette/); [Iron Lung Steam](https://store.steampowered.com/app/1846170/Iron_Lung/)). Cited complaints: Phasmophobia updates called "another grindfest" ([Notebookcheck](https://www.notebookcheck.net/Phasmophobia-hits-30-million-sales-as-Crimson-Eye-returns-and-Steam-is-already-calling-it-another-grindfest.1425352.0.html)); Devour's scariest part is "the micromanaging" ([TechRadar](https://techradar.com/gaming/pc-gaming/the-scariest-part-of-this-horror-game-isnt-the-demons-its-the-micromanaging)); Pacify's PvP "monotonous" ([Game*Spark](https://www.gamespark.jp/article/2019/03/08/88005.html)); Firewatch's ending. Small teams shipped the hits: Lethal Company solo, Content Warning five developers in about two months, R.E.P.O. a small studio ([Wikipedia LC](https://en.wikipedia.org/wiki/Lethal_Company); [Landfall press kit](https://landfall.se/content-warning-press-kit); [GamePressure](https://www.gamepressure.com/newsroom/lets-just-fail-quickly-how-a-game-meant-to-flop-became-a-steam-hi/z07dad)). Buckshot's 4-player table came after launch and coincided with continued sales growth to 8 M ([KitGuru](https://www.kitguru.net/gaming/joao-silva/buckshot-roulette-hits-8-million-sales-console-port-gets-delayed/)). Content Warning's free first day brought 6.2 M claims ([Game Developer](https://gamedeveloper.com/business/content-warning-opens-to-near-205k-players-nets-6-2m-owners-at-launch)).

*Analysis.* People play these to laugh and scream with friends, and to finish something in one evening. The review side punishes grind, fiddly logistics, PvP friction and weak endings. No systematic sampling of Steam review text was done, so these are the cited themes only. For a $2.99, ~80-minute game, length is unlikely to be the main complaint; bugs and network jank are the likely rating risk (analysis, not measured).

## 5. How they do it, how we do it: chapter by chapter

"CowHorror now" cites the state scan of 2026-12-21. "Planned only" means it is in the script but not in code.

### Chapter 1: start, ride, petrol station, bridge, tree, corn chase

| Axis | Reference games do | CowHorror now | Gap |
|---|---|---|---|
| First-5-minute hook | Mundane chore and a friend before any threat (Chilla's Art, Fears to Fathom); a voice that makes you care (Firewatch) | Sunset ride with Arman, graffiti legend, jokes: `game/story/road/riverside_story.gd`, `road_friend.gd`; narrator as subtitles only | No narrator voice; few voiced lines (6 per language). Ride session is working on Arman now |
| Escalation | A visible clock (LC midnight, CW oxygen); fear tied to time | Timeskip to evening, `dread_director.gd` far-off sounds | Time of day not used as a readable clock (fog colour, light) |
| Red herring | Human or mundane scare before the real monster (Until Dawn) | Arman's unseen toilet scare at the petrol station (script); petrol shop in stress-shop session | Fine as scripted; needs Arman's voiced reaction to land |
| Monster rule taught safely | Teach one rule before it can kill (Alien, analysis) | Tentacle takes Arman in view (`game/story/steppe/tree_taking.gd`); tape shows humming, dragging, whistle | Good: someone else's death teaches. Bell rule for Zorka first shown in the corn chase |
| Co-op | Proximity voice, monsters hear it (R.E.P.O.) | `game/player/voice_chat.gd`; monsters hear talk 4 m / shout 12 m; `team_vote.gd`, `team_patience.gd` | No safe moment that teaches "she hears your voice" |
| Set piece | One-mechanic set pieces (Iron Lung camera, Buckshot table) | Bridge single file with bikes, collapse: `bridge_collapse.gd`; corn chase with bell left and right; `seamless_cut.gd` into farm | Strong. Check bell direction reads in stereo by ear (unverified) |
| Streamability | Clip moments at ~10-min intervals | Tentacle grab, tape playback, cow under the last lamp | Camcorder footage cannot leave the game |

### Chapter 2: the farm

| Axis | Reference games do | CowHorror now | Gap |
|---|---|---|---|
| Core loop | Find N items, each one raises danger (Devour, Pacify) | 4 repair parts in any order, each a checkpoint: `game/story/farmstead/farmstead_story.gd` | Installing a part does not yet visibly raise danger |
| Capture | Hook stages, visible state, quick rescue, post-rescue protection, anti-camp (DbD) | Farmer carries to cage; friend frees in 3 s, solo 12 s loud; 3rd catch = choke kill: `game/farmstead/farmstead_farmer.gd` | No visible "last life" mark; no post-rescue protection or anti-camp noted |
| Interrupt the grab | A teammate breaks a capture (Pacify) | Zorka: rescue possible before the arm rip (`game/kill/`); farmer: not noted | No way to break the farmer's carry |
| Zorka rule | One rule plus an audible tell (LC, DbD) | Bell while moving, silent when hunting; sight cone 50°, 10 m dark / 20 m lit: `game/monsters/zorka.gd` | Script's flashlight-freeze max 3 s NOT in code; no close tell after silence |
| Two monsters, two rules | Each enemy breaks one habit (Outlast Trials) | Farmer: sight 28 m dark / 55 m lit, whistle breaks off when he hears, lamps falter near him | Rules are distinct; make sure each is taught before it kills |
| Stunned players | Downed players still act (Devour); concurrent separate scenes (Shared Story) | 4 surreal dreams while stunned: planned only | Stunned player has nothing to do |
| Pacing | Director cheats on pacing, not detection (Alien) | MonsterDirector backstage and peak rule; `game/monsters/difficulty_table.gd` by player count | Per-player menace not noted; relax phases length unknown |
| Story beat | Payoff of earlier threat | Arman's torn body in the barn; mirror shot of farmer and bell together | Fine; strong clip moment |

### Chapter 3: the village (Karagash)

| Axis | Reference games do | CowHorror now | Gap |
|---|---|---|---|
| Evidence pays off | Recording scored by what is on screen; watch parties (Content Warning) | ClipScorer (framing, light, steadiness), team playback, police verdict: `game/evidence/clip_scorer.gd`, `tape_playback.gd`, `tape_verdict.gd` | Level is graybox (`levels/n3_village`); the police scene can be built as a team watch party |
| Continuity | Consistent world builds trust | N3 still spawns a UAZ instead of the farmer's pickup | Continuity bug |
| Escalation | Behaviours unlock at story points (Alien) | `game/story/n3/n3_attack.gd` exists (graybox) | Decide which new monster behaviour unlocks here, and teach it |
| Restricted view | Seeing only through a camera (Iron Lung) | NightShot, zoom in camcorder | No scare that exists only in the viewfinder |
| Co-op | Never force co-op for required goals (Outlast Trials) | Find fuel, police post, attack, run (script) | Check every goal works solo |

### Chapter 4: forest tower

| Axis | Reference games do | CowHorror now | Gap |
|---|---|---|---|
| Radio co-op | Relationship and information over a walkie-talkie (Firewatch); split scenes (Shared Story) | Walkie-talkies `game/radio/*`; co-op fuse panels with solo relay; three switchboards in sync (script) | Each switchboard could show different information that must be described over radio |
| Permadeath | Strict stakes where it matters (Until Dawn autosave) | Ch4 permadeath in `game/death/death_director.gd` | Finale must test only rules learned earlier |
| Light as safety | A monster beaten by light (Outlast Night Hunter) | Light = safe zone (script); level graybox `levels/n4_forest` | Teach the light rule before the blackout |
| Ending | Pay off the promised threat (Firewatch complaint) | Send video to military, SIGNAL / STATIC endings depend on score | Ending content planned only; make both endings feel earned |
| Replay | Visible branch points invite replays (Until Dawn) | Two endings driven by clip score | Show the player that the score mattered (what the military saw) |

### Cross-cutting systems

| Axis | Reference games do | CowHorror now | Gap |
|---|---|---|---|
| Death and spectate | Dead keep a role: own voice channel (LC, reported), revive via body (R.E.P.O.), downed still act (Devour) | Half team dead, 6 s doom, checkpoint restart; `game/death/spectator.gd`; living never hear the dead | No dead-to-dead voice; "survivors see a short cutscene" not found; no revive of downed players |
| Voice | Monster hears voice (R.E.P.O., Phasmophobia) with counterplay | Proximity 10 m full / 30 m silent; monsters hear voice | No teach moment; no mic sensitivity or opt-out noted |
| Narrator | Survivor narrator (Fears to Fathom); chapter interludes (Until Dawn) | Subtitles only, no voice-over audio | Voice-over missing |
| UI | Diegetic tools (Iron Lung, Content Warning) | `ui/hud/hud.gd`: prompts, hold ring, coloured subtitles, 4-slot hotbar, goal hint after 120 s, notebook | Fine and minimal; objective hints being reworked in tasks-car session |
| Audio | Terror radius and layered chase music (DbD); stylised mix (Puppet Combo) | `game/audio/music_director.gd` drone + chase layer by cow distance; ~80 generated SFX; 3 CC0 tracks | Nothing checked by ear; close tell after bell silence missing |
| Look | PS1 filters as a cost choice (Chilla's Art); colour fog (Firewatch) | psx_lit, psx_post (5-bit + Bayer dither), half-res viewport, fog, mist banks | Fog colour not tied to time of day |
| Streamability | Clips by design (CW), clear streaming policy (Firewatch lesson) | Tape gallery and team playback inside the game | No export of stills or clips; no stated streaming policy |
| Replay | Structured randomness within limits (L4D, Devour randomized spawns) | Repair in any order | Fixed part locations (script); randomizing needs owner's OK |
| Network quality | Bugs and jank cost rating points (analysis) | Two-PC play not verified; old issues (cutscenes host-only on clients, HideSpot kind never set) unchecked | Co-op correctness not proven |

## 6. Prioritised change list

Costs: **S** = under a day, **M** = 1-3 days, **L** = a week or more of Claude work. "Owner's ear" means a sound must be judged by the owner, because Claude cannot hear. "Overlap" names the running sessions (monsters, stress-shop, props-art, tasks-car, ride) and idle ones (cow-sounds, map-edges, ui-coop).

**P1. Zorka: add the script's flashlight freeze and a close "last tell".**
What: implement the owner's rule that Zorka freezes in a flashlight beam for at most 3 s (in the script, not in code). Add one close sound (breath, hooves, grass) that always plays in the last seconds before she can kill after the bell goes silent.
Why: one rule plus an audible tell makes death fair and clippable (DbD terror radius, [wiki.gg](https://deadbydaylight.wiki.gg/wiki/Terror_Radius); LC Coil-Head look-at-it rule, [Dot Esports](https://dotesports.com/indies/news/all-monsters-in-lethal-company-and-how-to-deal-with-them)); Alien never cheats on detection ([Game Developer](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation)).
Cost: S-M; owner's ear for the tell.
Files: `game/monsters/zorka.gd`, `game/monsters/cow_sight.gd`, `game/player/flashlight.gd`, `game/audio/cow_sfx.gd`.
Overlap: monsters, cow-sounds: wait until merged.

**P2. Survivors' short scene before a restart, and a clear "why you died" line.**
What: the script says survivors see a short cutscene before game over; this was not found. During the 6 s doom, show the survivors a short shot of the cause (farmer leaving with the body, Zorka's silhouette) and one subtitle line naming the rule that was broken.
Why: legible death keeps rules learnable (Alien teaching, Until Dawn consequences, [Wikipedia](https://en.wikipedia.org/wiki/Until_Dawn)); Puppet Combo shows opaque deaths read as jank ([Destructoid](https://www.destructoid.com/reviews/review-stay-out-of-the-house-puppet-combo-pc-lofi-horror/)).
Cost: S-M.
Files: `game/death/death_director.gd`, `ui/hud/hud.gd`.
Overlap: none.

**P3. Give the dead and the caged something to do and someone to talk to.**
What: dead players hear and talk to other dead players (separate channel); the spectator camera can follow any living player; caged players stay audible to nearby living players so they can shout warnings.
Why: LC's separate dead channel (reported) and popular spectator mods show demand ([Steam discussion](https://steamcommunity.com/app/1966720/discussions/1/4034727918500474483); [Thunderstore](https://thunderstore.io/c/lethal-company/p/Aueser/EnhancedSpectator/)); Devour's downed players still call out the monster ([PC Invasion](https://pcinvasion.com/?p=248266)).
Cost: M.
Files: `game/player/voice_chat.gd`, `game/death/spectator.gd`, `game/death/death_director.gd`.
Overlap: none (ui-coop idle; check it is not mid-change).

**P4. Co-op correctness pass before more content.**
What: run two local game instances through Chapter 1 and Chapter 2; fix the known old issues (cutscenes running host-only on clients, HideSpot kind never set) in the new levels.
Why: high ratings go with clear-rule PvE games, and bugs and jank cost rating points at a low price (analysis from [Puppet Combo reviews](https://www.destructoid.com/reviews/review-stay-out-of-the-house-puppet-combo-pc-lofi-horror/) and section 4.10).
Cost: M. A real two-PC test still needs the owner and a friend later (not a blocker).
Files: `game/story/road/*`, `game/story/steppe/*`, `game/story/farmstead/*`, hide spots in `levels/farmstead`.
Overlap: monsters, ride, tasks-car: wait until merged, then test.

**P5. Narrator voice-over for the opening, chapter breaks and the endings.**
What: record the calm survivor narrator lines that already exist as subtitles ("It was August 2006..."), plus one short interlude between each chapter. Keep subtitles.
Why: survivor-narrated frame builds dread for free (Fears to Fathom, [Steam](https://store.steampowered.com/app/1671340/Fears_to_Fathom__Home_Alone/)); Dr. Hill's interludes between chapters ([Wikipedia](https://en.wikipedia.org/wiki/Until_Dawn)).
Cost: M; needs voice generation (check credits first) and the owner's ear; interlude text needs owner's OK.
Files: narrator subtitle source in `game/story/*`, `ui/hud/hud.gd`, `game/audio/audio_mix.gd`.
Overlap: none.

**P6. Farm: each installed part raises the danger, and the game says so.**
What: after each of the 4 parts, raise the farmer's patrol radius or speed, or Zorka's roam frequency, one step; announce it with one sound or weather change (wind, dogs, lamp flicker).
Why: progress = danger in Devour and Pacify ([TechRadar](https://techradar.com/gaming/pc-gaming/the-scariest-part-of-this-horror-game-isnt-the-demons-its-the-micromanaging); [The Smoke Signal](https://thesmokesignal.org/2020/10/24/gamebytes-pacify/)).
Cost: S (an `escalation_tracker.gd` already exists to hook into).
Files: `game/story/farmstead/farmstead_story.gd`, `game/monsters/monster_director.gd`, `game/monsters/escalation_tracker.gd`.
Overlap: monsters, tasks-car: wait until merged.

**P7. Farmer cage fairness kit.**
What: a visible "last life" mark on a player who has been caged once; a few seconds of protection after a rescue; the farmer must leave the cage area after a short time (anti-camp), which also gives others time to repair.
Why: DbD hook stages, 10 s post-rescue protection, anti-camp meter ([wiki.gg Hooks](https://deadbydaylight.wiki.gg/wiki/Hooks)).
Cost: M.
Files: `game/farmstead/farmstead_farmer.gd`, `game/story/farmstead/farmstead_story.gd`, `ui/hud/hud.gd`.
Overlap: monsters: wait until merged.

**P8. Let a teammate break the farmer's carry.**
What: a flare, a thrown item, or the camcorder light at the farmer's face makes him drop the carried player (once per carry). Zorka already has rescue before the arm rip.
Why: Pacify's "interrupt the girl when she catches someone" ([Steam](https://store.steampowered.com/app/967050/Pacify/)); DbD's wiggle-free drop rule ([wiki.gg](https://deadbydaylight.wiki.gg/wiki/Hooks)).
Cost: S-M.
Files: `game/farmstead/farmstead_farmer.gd`, `game/monsters/hand_flares.gd`.
Overlap: monsters: wait until merged.

**P9. Teach "they hear your voice" once, and add a mic setting.**
What: one safe early moment where talking loudly makes the bell stop or turn toward the group (no kill). Add a mic sensitivity slider and a no-mic fallback (sprint, dropped items, bike bell still make noise).
Why: voice as danger is the genre's strongest clip hook (R.E.P.O. Huntsman, [guide](https://www.fantime-horror.com/repo/monsters/huntsman/); Phasmophobia, [PC Gamer](https://pcgamer.com/phasmophobia-online-co-op-ghost-hunting-game)).
Cost: S.
Files: `game/player/voice_chat.gd`, `game/noise/*`, `game/story/steppe/steppe_story.gd`, settings UI.
Overlap: monsters (hearing numbers): wait; ui-coop idle: none.

**P10. Camcorder: reward filming the monster, and show the score to the team.**
What: check `clip_scorer.gd`; if it does not already, add "monster in frame and how close" as a scoring factor, and show the score during team playback.
Why: Content Warning's views depend on monster danger and how prominent it is on screen ([Wikipedia](https://en.wikipedia.org/wiki/Content_Warning_(video_game))).
Cost: S.
Files: `game/evidence/clip_scorer.gd`, `game/evidence/filmable.gd`, `game/evidence/tape_playback.gd`, `ui/tape/*`.
Overlap: none.

**P11. Export camcorder stills (and later clips) to a folder.**
What: save tape stills as PNG files the players can share. Exporting real video clips is a later, larger step whose feasibility in Godot is not verified.
Why: Content Warning built the streamer loop into play ([Steam](https://store.steampowered.com/app/2881650/Content_Warning/)).
Cost: S for stills; L and unverified for video.
Files: `game/evidence/tape_stills.gd`, `ui/tape/*`.
Overlap: none.

**P12. Voice Arman's key lines and give the ride a small bond.**
What: voice Arman's main lines in Chapter 1 (ride, toilet return, the tree). Optionally let players answer or stay silent at one or two moments.
Why: Firewatch gets investment from a voice and lets silence be a choice ([Wikipedia](https://en.wikipedia.org/wiki/Firewatch)); his loss must land.
Cost: M; voice generation and the owner's ear; new lines need owner's OK.
Files: `game/story/road/road_friend.gd`, `game/story/road/riverside_story.gd`, `ui/hud/hud.gd`.
Overlap: ride: wait until merged.

**P13. Feed the new stress meter into pacing, not into instant danger.**
What: once the stress meter lands, use team stress as an input to MonsterDirector's build-up and relax timing.
Why: Phasmophobia's sanity works as a slow, visible clock ([GamePressure](https://www.gamepressure.com/phasmophobia/hunting-phase/z6db79)); L4D's intensity drives pacing, not difficulty ([Booth 2009](https://www.slideshare.net/slideshow/ai-left-4-dead/19893053)).
Cost: S-M.
Files: `game/monsters/monster_director.gd`, the stress code from that session.
Overlap: stress-shop, monsters: wait until merged.

**P14. Per-player menace and relax phases measured in minutes.**
What: track menace per player so the director pulls the farmer or Zorka away from someone chased too long; tune relax phases to minutes for this slow-burn game.
Why: Alien's menace gauge and backstage retreat ([Game Developer](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation)); L4D cycle ([Booth 2009](https://www.slideshare.net/slideshow/ai-left-4-dead/19893053)).
Cost: M.
Files: `game/monsters/monster_director.gd`, `game/monsters/difficulty_table.gd`.
Overlap: monsters: wait until merged.

**P15. Solo audit: every required goal works alone, with its own tuning.**
What: walk each chapter solo; list any goal that needs two people (two-hand battery, two-person carry, switchboards) and confirm the solo path; add solo rows to the difficulty table.
Why: Outlast Trials never forces co-op for mandatory goals ([Steam](https://store.steampowered.com/app/1304930/The_Outlast_Trials/)); Pacify is much harder solo ([Steam](https://store.steampowered.com/app/967050/Pacify/)).
Cost: S-M.
Files: `game/monsters/difficulty_table.gd`, `game/story/farmstead/farmstead_story.gd`, `game/story/n4/n4_station.gd`.
Overlap: monsters, tasks-car: wait until merged.

**P16. Time-of-day fog colour through Chapter 1.**
What: tint fog and sky from warm sunset to blue dusk to black night across the ride, bridge and corn, so the clock reads on screen.
Why: Firewatch's colour fog and layered colour ([Thumbsticks](https://www.thumbsticks.com/gdc-2015-the-art-of-firewatch)); a visible clock is cheap escalation (LC, [Wikipedia](https://en.wikipedia.org/wiki/Lethal_Company)).
Cost: S; screenshots to check.
Files: environments in `levels/riverside_road`, `levels/steppe_road`.
Overlap: ride, map-edges: wait for ride.

**P17. Fix the Chapter 3 vehicle continuity.**
What: spawn the farmer's pickup in N3, not a UAZ.
Why: the ending of Chapter 2 rams the gate in the pickup; consistency builds trust in the story (analysis).
Cost: S.
Files: `levels/n3_village`, `game/story/n3/n3_story.gd`.
Overlap: tasks-car (car work): check first.

**P18. Chapter 3 police scene as a team watch party.**
What: build the police post scene around the existing team playback: everyone watches the tape together with the officer, and his reaction follows the clip score.
Why: Content Warning's SpöökTube watch parties ([Steam](https://store.steampowered.com/app/2881650/Content_Warning/)).
Cost: M.
Files: `game/story/n3/n3_post.gd`, `game/story/n3/n3_officer.gd`, `game/evidence/tape_playback.gd`, `game/evidence/tape_verdict.gd`.
Overlap: none.

**P19. Assist option that keeps the rules.**
What: one "story" setting that slows monsters and lengthens rescue windows but keeps every rule the same.
Why: Nun Massacre needed a difficulty option added later ([Wikipedia](https://en.wikipedia.org/wiki/Puppet_Combo)).
Cost: S-M; needs owner's OK (tone).
Files: `game/monsters/difficulty_table.gd`, settings UI.
Overlap: monsters, ui-coop: wait for monsters.

**P20. Chapter 4 switchboards: split information over the radios.**
What: each switchboard shows a different part of what is needed (a colour, a number, a sound), so players must describe it over the walkie-talkie; solo relay keeps working.
Why: Shared Story's concurrent scenes ([Bandai Namco EU](https://en.bandainamcoent.eu/news/the-dark-pictures-man-of-medan-multiplayer-walkthrough-shared-story)); Firewatch's radio bond ([Wikipedia](https://en.wikipedia.org/wiki/Firewatch)).
Cost: M; details need owner's OK.
Files: `game/radio/*`, `game/story/n4/n4_station.gd`, `levels/n4_forest`.
Overlap: none.

**P21. Chapter 4 finale tests only rules taught earlier.**
What: list the rules (bell, silence, flashlight freeze, farmer sight, light = safe) and make the permadeath finale use only these; teach the light rule before the blackout.
Why: Alien unlocks behaviours at fixed points and never via deaths ([Game Developer](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation)); Until Dawn's stakes stick only when fair ([Wikipedia](https://en.wikipedia.org/wiki/Until_Dawn)).
Cost: M.
Files: `game/story/n4/n4_rules.gd`, `game/death/death_director.gd`, `levels/n4_forest`.
Overlap: monsters: wait until merged.

**P22. One viewfinder-only sight per chapter.**
What: something visible only through the camcorder (NightShot) or on the tape afterwards, for example a shape in the corn.
Why: Iron Lung shows the world only through a grainy camera ([GGRecon](https://www.ggrecon.com/reviews/iron-lung-review/)).
Cost: M; may need art; new beats need owner's OK.
Files: `game/evidence/camcorder_tool.gd`, `game/evidence/cam_state.gd`, chapter story scripts.
Overlap: props-art if new models: none otherwise.

**P23. Dreams while stunned (already planned).**
What: build the 4 planned dreams; awake players heard muffled; shaking the sleeper speeds waking.
Why: keeps a downed player busy (Devour, [PC Invasion](https://pcinvasion.com/?p=248266)); separate concurrent scenes (Shared Story).
Cost: L; art and sound; owner's ear.
Files: `game/farmstead/farmstead_farmer.gd`, new dream scenes, `game/player/voice_chat.gd`.
Overlap: monsters (stun): wait; props-art for models.

**P24. Endings that pay off the tape.**
What: in both SIGNAL and STATIC endings, show what the military saw from the team's own footage, so the score clearly mattered.
Why: Firewatch's ending is its main complaint ([Wikipedia](https://en.wikipedia.org/wiki/Firewatch)); Until Dawn's visible consequences drive replays ([Game Developer](https://gamedeveloper.com/business/-i-until-dawn-i-youtube-s-top-trending-game-of-august)).
Cost: M.
Files: `game/story/n4/n4_scenes.gd`, `game/evidence/tape_verdict.gd`.
Overlap: none.

**P25. Streaming policy and release timing.**
What: state on the store page that streaming and monetised videos are allowed; confirm every music and sound file is CC0 and credited; aim a demo or release at October.
Why: Firewatch's DMCA backlash ([PC Gamer](https://www.pcgamer.com/uk/firewatch-is-getting-review-bombed-on-steam)); Phasmophobia's Halloween timing ([Gameranx](https://gameranx.com/updates/id/212305/article/phasmophobia-developer-only-expected-at-most-500-players-at-peak-launch/)).
Cost: S; release timing needs owner's OK.
Files: credits record (gd-sfx-licensing), store text.
Overlap: none.

## 7. Top 10 at a glance

| # | Change | Cost | Overlap |
|---|---|---|---|
| P1 | Zorka: 3 s flashlight freeze (script) + close last tell | S-M, owner's ear | monsters, cow-sounds: wait |
| P2 | Survivors' short scene + "why you died" line | S-M | none |
| P3 | Dead-to-dead voice, follow-cam spectating, caged players audible | M | none |
| P4 | Co-op correctness pass on two instances; fix host-only cutscenes, HideSpot | M | monsters, ride, tasks-car: wait |
| P5 | Narrator voice-over + chapter interludes | M, voice + owner's ear | none |
| P6 | Each farm part raises danger, announced by sound | S | monsters, tasks-car: wait |
| P7 | Cage fairness kit (last-life mark, post-rescue protection, anti-camp) | M | monsters: wait |
| P8 | Teammate breaks the farmer's carry | S-M | monsters: wait |
| P9 | Teach "they hear your voice" + mic slider + no-mic fallback | S | monsters: wait (numbers) |
| P10 | Clip score rewards filming the monster; show score in playback | S | none |

## 8. Gaps and what to verify next

The monster rules for Lethal Company, R.E.P.O., Phasmophobia and Devour come mostly from guide sites because Fandom wikis were blocked; hearing ranges, Phasmophobia's death rules and Devour's capture rules are unverified. No first-launch flow for Lethal Company, R.E.P.O. or Content Warning was sourced, so the "first five minutes" lesson for friendslop games rests on analysis. No systematic sampling of Steam review text was done for any game; praise and complaint themes are the few cited ones. Lethal Company's player count and USD price, and USD prices for Iron Lung, Mouthwashing and Buckshot Roulette, were not verified. Sales figures for Lethal Company, R.E.P.O. and Until Dawn are third-party estimates. Inside the project, verify before building: whether `clip_scorer.gd` already scores monster presence (P10), how long the MonsterDirector's relax phases are now (P14), whether any dead-to-dead channel exists in `voice_chat.gd` (P3), whether Godot can export a short video from the tape at all (P11), and the stereo direction and loudness of the bell and every new tell by the owner's ear. Finally, none of the lessons has been play-tested; each should be checked in a real session.

## 9. Sources

1. https://store.steampowered.com/app/1966720/Lethal_Company/
2. https://en.wikipedia.org/wiki/Lethal_Company
3. https://store.steampowered.com/app/3241660/REPO/
4. https://en.wikipedia.org/wiki/R.E.P.O.
5. https://store.steampowered.com/app/2881650/Content_Warning/
6. https://en.wikipedia.org/wiki/Content_Warning_(video_game)
7. https://www.gamepressure.com/newsroom/lets-just-fail-quickly-how-a-game-meant-to-flop-became-a-steam-hi/z07dad
8. https://gamesradar.com/a-24-hour-free-giveaway-sent-steams-new-viral-co-op-mega-hit-to-the-moon-with-62-million-owners-after-its-first-day
9. https://dotesports.com/indies/news/all-monsters-in-lethal-company-and-how-to-deal-with-them
10. https://beebom.com/lethal-company-all-monsters-counter/amp/
11. https://twinfinite.net/guides/lethal-company-all-monsters/
12. https://steamcommunity.com/app/1966720/discussions/1/4034727918500474483
13. https://thunderstore.io/c/lethal-company/p/Aueser/EnhancedSpectator/
14. https://thunderstore.io/c/lethal-company/p/MyTeam1488/DeadButEmployed/
15. https://www.fantime-horror.com/repo/monsters/huntsman/
16. https://www.noobfeed.com/articles/repo-how-to-beat-huntsman
17. https://www.pcgamer.com/games/horror/repo-how-to-heal-and-revive/
18. https://dotesports.com/indies/news/how-to-revive-your-teammates-in-r-e-p-o
19. https://www.pcgamer.com/lethal-companys-co-op-horror-comedy-is-like-phasmophobia-but-immediately-more-chaotic-and-deadly
20. https://www.gamesradar.com/games/horror/life-after-lethal-company-solo-creator-zeekerss-says-weirdly-not-a-lot-has-changed-after-one-of-the-biggest-indie-hits-in-recent-memory-and-he-still-has-a-good-handful-of-ideas-for-games
21. https://stealthoptional.com/news/content-warning-devs-inspired-by-deadly-youtubers/
22. https://steamdb.info/app/1966720/charts
23. https://steamdb.info/app/3241660/charts
24. https://gamedeveloper.com/business/lethal-company-sold-an-estimated-10-million-copies
25. https://www.pushtotalk.gg/p/how-lethal-company-sold-10-million-copies
26. https://gameworldobserver.com/2023/11/16/lethal-company-sales-640k-copies-57k-ccu-new-indie-hit-zeekerss
27. https://wnhub.io/news/indie/item-47358
28. https://gamedeveloper.com/business/content-warning-opens-to-near-205k-players-nets-6-2m-owners-at-launch
29. https://www.pcgamer.com/games/horror/april-fools-phenom-content-warning-draws-in-more-than-204000-concurrent-players
30. https://landfall.se/content-warning-press-kit
31. https://store.steampowered.com/app/739630/Phasmophobia/
32. https://lootlevelchill.com/news/phasmophobia-voice-recognition-added-to-console-versions/
33. https://pcgamer.com/phasmophobia-online-co-op-ghost-hunting-game
34. https://www.gamepressure.com/phasmophobia/hunting-phase/z6db79
35. https://www.gamesradar.com/phasmophobia-tips-beginners-how-to
36. https://steamcommunity.com/app/739630/discussions/0/3159832276081745916
37. https://gameranx.com/updates/id/212305/article/phasmophobia-developer-only-expected-at-most-500-players-at-peak-launch/
38. https://worthplaying.com/article/2025/7/1/news/146702-phasmophobia-surpasses-25-million-sales-across-all-platforms
39. https://www.notebookcheck.net/Phasmophobia-hits-30-million-sales-as-Crimson-Eye-returns-and-Steam-is-already-calling-it-another-grindfest.1425352.0.html
40. https://www.nme.com/news/phasmophobia-update-surges-player-count-to-highest-since-launch-3034692
41. https://destructoid.com/?p=972242
42. https://store.steampowered.com/app/1274570/DEVOUR/
43. https://techradar.com/gaming/pc-gaming/the-scariest-part-of-this-horror-game-isnt-the-demons-its-the-micromanaging
44. https://pcinvasion.com/?p=248266
45. https://dotesports.com/indies/news/devour-tips-and-tricks-to-survive
46. https://tracker.gg/population/steam/1274570?page=5
47. https://store.steampowered.com/app/967050/Pacify/
48. https://thesmokesignal.org/2020/10/24/gamebytes-pacify/
49. https://www.gamespark.jp/article/2019/03/08/88005.html
50. https://store.steampowered.com/app/1304930/The_Outlast_Trials/
51. https://dotesports.com/outlast/news/how-to-revive-players-in-the-outlast-trials
52. https://thenerdstash.com/all-outlast-trials-enemies-what-they-do
53. https://gamingbolt.com/the-outlast-trials-sells-over-500000-copies-in-first-week
54. https://worthplaying.com/article/2024/4/12/news/141579-the-outlast-trials-reaches-2-million-players-reveals-toxic-shock-update-season-1-details
55. https://store.steampowered.com/app/381210/Dead_by_Daylight/
56. https://deadbydaylight.wiki.gg/wiki/Hooks
57. https://deadbydaylight.wiki.gg/wiki/Terror_Radius
58. https://deadbydaylight.wiki.gg/wiki/Chase_Music
59. https://www.vgchartz.com/article/459175/dead-by-daylight-tops-60-million-players/
60. https://opencritic.com/news/33683/ten-years-after-launch-dead-by-daylight-just-shattered-its-record-player-count
61. https://en.wikipedia.org/wiki/Puppet_Combo
62. https://www.destructoid.com/reviews/review-stay-out-of-the-house-puppet-combo-pc-lofi-horror/
63. https://store.steampowered.com/app/1846170/Iron_Lung/
64. https://www.ggrecon.com/reviews/iron-lung-review/
65. https://www.gog.com/en/game/iron_lung
66. https://twinfinite.net/news/indie-game-iron-lung-sees-a-rise-in-sales-after-titanic-submersible-incident/
67. https://store.steampowered.com/app/2475490/Mouthwashing/
68. https://www.gamesradar.com/games/horror/existential-weird-and-dark-mouthwashings-surreal-philosophical-processing-of-mortality-hits-hard
69. https://www.ginx.tv/en/?p=69403
70. https://gamedeveloper.com/business/mouthwashing-sales-top-500k-copies-ps5-and-switch-ports-in-tow
71. https://store.steampowered.com/app/2835570/Buckshot_Roulette/
72. https://www.kitguru.net/gaming/joao-silva/buckshot-roulette-hits-8-million-sales-console-port-gets-delayed/
73. https://store.steampowered.com/app/1671340/Fears_to_Fathom__Home_Alone/
74. https://gamerant.com/fears-to-fathom-real-life-horror-stories-video-game-adaptation/
75. https://www.famitsu.com/news/202002/20191858.html
76. https://store.steampowered.com/app/1611490/Night_Delivery/?l=english
77. https://store.steampowered.com/app/896520/Stay_Out_of_the_House/
78. https://en.wikipedia.org/wiki/Firewatch
79. https://media.gdcvault.com/gdc2018/GameNarrativeReview/Laks_GNR-James-Laks-Firewatch.pdf
80. https://www.thumbsticks.com/gdc-2015-the-art-of-firewatch
81. https://store.steampowered.com/app/383870/Firewatch/
82. https://www.pcgamer.com/uk/firewatch-is-getting-review-bombed-on-steam
83. https://en.wikipedia.org/wiki/Until_Dawn
84. https://gamedeveloper.com/business/-i-until-dawn-i-youtube-s-top-trending-game-of-august
85. https://www.vgchartz.com/game/84124/until-dawn/sales
86. https://en.bandainamcoent.eu/news/the-dark-pictures-man-of-medan-multiplayer-walkthrough-shared-story
87. https://store.steampowered.com/app/939850/The_Dark_Pictures_Anthology_Man_of_Medan/
88. https://gamingbolt.com/the-dark-pictures-anthology-man-of-medan-has-sold-over-1-million-copies
89. https://www.slideshare.net/slideshow/ai-left-4-dead/19893053
90. https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation
