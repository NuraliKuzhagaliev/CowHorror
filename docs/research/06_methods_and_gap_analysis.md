# 06 - Methods of successful games and our gaps

Researched 2026-12-19. Our side was studied by **reading the code only**: the game was not run, nothing was measured.
Other agents were changing the code on the same day, so function names are given instead of line numbers.

Confidence: **[H]** high (official docs, a developer's own words, or plainly visible in our code), **[M]** medium
(one secondary source, or a conclusion from several facts), **[L]** low (weak source). **[Ours]** = my proposal: the
numbers in it are starting values to tune in a playtest, not facts from a source.

This document goes on from `docs/research/03_horror_design.md` (directors, senses, hiding, death, chases) and
`docs/RESEARCH_GAMEPLAY.md` (chapter 1 rules). What is in them is not repeated, only referenced.

## 0. Short conclusions

1. **Staging at 80 m is the main risk of the tentacle scene.** Measured from the map's own markers, the waiting group is
   about **87 m** from the tree. In our small PS1 picture Arman is then only **5 to 7 pixels tall**, and a 30 cm thick
   tentacle is about **one pixel**. Nothing can be "seen" there unless it is made to be seen: a light on Arman, sideways
   movement, a much thicker tentacle, or a place nearer to the road (section 3).
2. **The scream will be almost inaudible.** With today's numbers it loses about **35 dB** before it reaches the group,
   because every story sound has the same short reach setting (section 3.3).
3. **In co-op the clients most likely never see the camcorder tape.** The steppe level does not create the `Cutscenes`
   node on every peer. This is the same bug that was found earlier in other levels (`MECHANICS_REVIEW_2.md`, M-01).
4. **The player waits about 80 seconds with nothing to do** (Arman walks about 50 s, then 28 s of silence), and the
   whistle that the script puts there is missing.
5. **One idle or stuck player can stop chapter 1 for everybody.** Several steps wait for "all players near", without a
   time limit.
6. **The notebook says "Follow Arman." for the whole of chapter 1**, even after Arman is gone. The right texts already
   exist in the translation files; nobody uses them.
7. **Continue brings back the place, not the story.** The chapter 1 story does not save its phase, so after Continue the
   steppe starts again from the ride. The riverside part, the longest one, writes no story checkpoint at all.
8. For smoothness: Godot 4.7 already avoids most shader stutter. What is left is (a) effects created for the first time
   in the middle of a scene, (b) levels loaded on the main thread, (c) one huge corn mesh and one huge grass mesh.
   **We have no numbers yet, so measure first.**

## 1. Tension: directors, and planned versus random scares

**What the games do**

- Alien: Isolation and Left 4 Dead are covered in `03_horror_design.md`, sections 1 and 2. The common rule: pressure
  rises, peaks, and then the game *deliberately* gives a rest.
- **Dead Space remake (2023).** Its "Intensity Director" also controls light, smoke and sound, not only monsters. EA
  calls it "a content organization, spawning, and pacing control system". The technical director said "There's no point
  in always having the same intensity", and that scripting every encounter by hand would be painstaking and probably
  predictable. Events are graded from 1 to 11. The size of the library is disputed: about 350 events in one source,
  "more than 1200" in EA's own post (probably counted differently). [H for the idea]
  ([Game Developer, 2023-01-26](https://gamedeveloper.com/design/diving-into-the-nightmarish-new-systems-of-the-dead-space-remake);
  [EA post, seen only in search excerpts](https://www.ea.com/technology/news/inside-dead-space-4-the-intensity-director))
- **The Outlast Trials.** Moving to co-op meant giving up many of the scripted scares of the earlier games; the
  developers accepted that. [M, search excerpt]
  ([PC Gamer](https://pcgamer.com/games/horror/you-just-have-to-make-them-think-this-world-is-real-and-this-world-can-hurt-you-the-outlast-trials-devs-discuss-a-changing-horror-genre-and-an-insatiable-need-for-scares))
- **Short indie horror.** David Szymanski (Dusk, Iron Lung) makes short games because of tension: "I didn't think that I
  could build up tension and then have a payoff if they were leaving and coming back." He also asks whether "enough stuff
  happening that's scary" fills the time that the gameplay needs. [H]
  ([Software Engineering Daily transcript, 2024](https://softwareengineeringdaily.com/wp-content/uploads/2024/07/SED1712-Dusk.txt))
- **Gap:** I found no strong source that compares scripted and random scares in short indie horror. What follows is my
  conclusion. [M]

**Conclusion for a game of 2 to 2.5 hours.** Big story moments should be scripted (everybody gets them, and they are
better made). The quiet stretches between them should be semi-random (they feel alive, and a second run differs).
Random events must never step on a scripted one.

**What we have**

- `game/story/road/dread_director.gd`: random far calls, wind and corn noises every 45 to 110 s at night. It is silent
  while the cow is shown or the story asks for quiet. This is the right shape.
- `MonsterDirector` with a menace gauge, used by the older levels. `Zorka` has a full set of behaviours.
- Chapter 1 itself is fully scripted (`RiversideStory`, `SteppeStory`).

**Gaps**

- `DreadDirector` knows only sound. It never touches light (a lamp dying, a distant light) and does not know how tense
  the last minutes were.
- `SteppeStory.dread_quiet()` is true only in `WAIT`. During the scream, the attack on the bikes and the search, the
  random sounds are stopped only while the cow happens to be visible.
- After the scream, four strong events come close together: the scream, the bikes destroyed 4 s later, the tape, the
  cow on the hill. There is almost no rest between them.

**Recommendations [Ours]**

- 1a. Make `dread_quiet()` true from the moment Arman leaves until the team has watched the tape (S).
- 1b. Give `DreadDirector` two or three light events (a lamp goes out behind the group; a light far away that stops) and
  a rule "nothing for 40 s after a story peak" (M).
- 1c. Spread the peaks: abduction, 20 to 30 s of a quiet walk to the tree, remains, tape, 10 s of nothing, then the cow.

## 2. Co-op horror loops

**What the games do**

- **Lethal Company.** The creator calls it "a game about laughing at death". Voice works only at close range by default.
  The author of the article, not the developer, concludes that this keeps players close, and that the best moments come
  when danger scatters them. [H for the first quote, M for the analysis]
  ([Push to Talk, 2024-01-19](https://www.pushtotalk.gg/p/how-lethal-company-sold-10-million-copies))
- **R.E.P.O.** Added to the monsters: carrying clumsy physical objects together, which causes noise and accidents.
  [M, search excerpt]
  ([PC Gamer](https://www.pcgamer.com/games/horror/r-e-p-o-is-my-new-favourite-co-op-horror-game-which-combines-lethal-companys-looting-loop-with-content-warnings-zany-monsters))
- **Phasmophobia.** Its lead developer wanted a *co-op puzzle game* first; the horror came second. [M, search excerpt]
  ([PC Gamer](https://www.pcgamer.com/games/horror/it-didnt-exist-and-i-wanted-to-play-it-phasmophobias-lead-dev-got-tired-of-trawling-around-steam-for-a-co-op-horror-puzzle-game-so-decided-to-just-make-it-himself))
- **Content Warning.** The goal is to *film* the danger, so players walk towards it. [M, search excerpt]
  ([FandomWire interview](https://fandomwire.com/content-warning-interview-landfall-games-hanna-fogelberg/))
- **Left 4 Dead.** When a special zombie pins a player, the others must come and save them. [H]
  ([Game Developer, 2023-11-21](https://gamedeveloper.com/design/15-years-later-chet-faliszek-dishes-on-the-making-of-left-4-dead))
- **Gap:** no developer explanation found of why a voice that suddenly cuts off is so frightening.

**What applies to a linear story game, and what does not [M]**

| Idea | For us? | Why |
|---|---|---|
| Voice only near | Yes, already built | The tree is 87 m away and our voice ends at 30 m: whoever goes there alone is really alone |
| Everyone loses if one dies | Yes, it is in the script | It must come with a fast retry (section 4) |
| Being saved by a friend | Yes, the farm | The cage that opens only from outside is exactly this |
| Clumsy carrying together | Yes, the farm | The battery carried with two hands makes noise and makes people laugh |
| Filming | Partly | The team's single camcorder could hold a short clip that the players filmed themselves; nice, not needed |
| Money quotas, random maps | No | They give endless replay. We sell one strong story evening |

Replay value for us comes from differences that do not break the story: parts of the pickup in different places, who gets
caught, which dream each player sees.

**What we have.** Near voice with a 10 m to 30 m fade and loudness for monsters (`game/player/voice_chat.gd`), two-person
carrying, `DeathDirector`, `TeamVote`. **Gap:** in chapter 1, from the start to the farm, players have no job that needs
two people; they only follow Arman. Real voice between two computers has never been tested.

**Recommendations [Ours].** 2a. Give the waiting group a small shared job at the stop (section 4). 2b. Test real voice
with one friend before building more on it (S for us, needs a person).

## 3. Showing a friend being taken, without taking the camera

### 3.1 What the sources say

- **Valve, Half-Life 2: Episode One commentary.** [H, text taken from a fan wiki's transcript]
  - "it can be a real pain to get them to notice important environmental events": so Alyx *points* at it.
  - "a solitary soldier firing at the player to draw their attention to where the dropship climbs into view."
  - "the lights go off to grab the player's attention": darkness first, then the important thing is the only bright spot.
  - ([Episode One commentary](https://combineoverwiki.net/wiki/Developer_commentary/Half-Life_2:_Episode_One))
- **Episode Two commentary.** [H, same kind of transcript]
  - A "look trigger" starts the big event when the player *looks at* the place, not when a timer ends.
  - Most dramatic scenes are closed off so the player cannot go on until they are over. In one scene "we simply placed a
    few barrels to block the way".
  - In an open battle they could not force players to look; they "tried to increase the odds that the player would end
    up in the best possible position for the show."
  - ([Episode Two commentary](https://combineoverwiki.net/wiki/Developer_commentary/Half-Life_2:_Episode_Two))
- **Startled birds** flying towards the event draw the eye, but the trick loses its power when used too often. [M]
  ([Game Developer, 2008-07-09](https://gamedeveloper.com/design/how-designers-turn-heads))
- **360-degree film research** has our exact problem: the viewer may look anywhere. [H for the review]
  - Viewers follow a person who looks at something, moving things, and sounds, whose direction they search for.
  - Light and movement cues help only if they are already in view. For somebody looking away, **sound is the first cue**.
  - Forced turning of the view works fast but "can destroy the experience".
  - ([Rothe et al., 2019](https://www.mdpi.com/2414-4088/3/1/19/htm))
- **Dead Space (2008), the "drag tentacle".** The closest relative of our scene: a huge tentacle takes the hero by the
  leg and drags him, and the player keeps control. The director said it caused so many problems that the team changed the
  way it worked: the scene was built piece by piece, in "layers". Two other planned parts of the game were cut for it.
  The scene lasts about 40 s. [M, secondary report]
  ([PlayStation LifeStyle, 2019-01-08](https://www.playstationlifestyle.net/?p=736223))
  **Lesson:** build it in layers, each playable on its own: (1) Arman is dragged by nothing, with the right timing and
  sound; (2) the tentacle; (3) the wound and the remains; (4) the network; (5) polish.
- **Gaps:** no source found on co-op games making sure that *all* players see an event, or on what to do with players who
  run to help during a scripted abduction. Sections 3.4 and 3.5 are my own design.

### 3.2 The geometry of our scene

From the marker positions stored in `env_steppe_loc03.glb` and from `SteppeStory`. [H for the positions, M for the pixels]

- Group (`marker_group_wait`) at x 149, z -4. Arman stops 7 m short of the tree, at about x 177, z 78: **87 m away**.
- The picture is drawn at half the window size (`Settings.render_shrink`), field of view 75 degrees. Fog at night is
  density 0.012; the share of the picture left after fog is calculated with the usual `exp(-density * distance)`.

| Distance | Arman (1.7 m), window 1280x720 | Arman, screen 1920x1080 | Tentacle 0.3 m thick | Picture left after fog |
|---|---|---|---|---|
| 87 m (now) | 4.6 px | 6.9 px | 0.8 / 1.2 px | 35 % |
| 60 m | 6.6 px | 10 px | 1.2 / 1.8 px | 49 % |
| 45 m | 8.9 px | 13 px | 1.6 / 2.3 px | 58 % |
| 30 m | 13 px | 20 px | 2.3 / 3.5 px | 70 % |

- **The present drag trail points away from the viewer.** From the remains to `marker_drag_trail_end` is 13.4 m, but only
  about **1.5 m of it is sideways** as seen by the group. A body dragged along it seems to stand still and shrink.
- The tree stands on a rise (ground about 9.8 m; the group's eyes are at about 8.3 m). Arman could therefore be a dark
  figure **against the sky**, which is the best possible readability. Check this with a screenshot from the group's place.
- Nothing lights the tree: the street lamps stand along the road, the moon is weak (0.12), and Arman carries no torch.

### 3.3 The sound problem

`StoryNarrator.make_speaker` gives every sound `unit_size = 4`. Godot 4.7 lowers a sound by distance, then lowers it again
linearly towards `max_distance`, then dulls the high tones. The formulas were read in
[Godot's own source, 4.7](https://raw.githubusercontent.com/godotengine/godot/4.7-stable/scene/3d/audio_stream_player_3d.cpp). [H]

- Now: `_scream()` plays at +4 dB with reach 140 m from a point about 102 m from the group. Result about **-35 dB**. [H, calculated]
- With `unit_size` 25, reach 300 m, +3 dB: about -13 dB, roughly 22 dB louder. [Ours]
- The file `scream_far` was already generated as a *distant* scream, so it is made distant twice.
- `cue()` plays at a **fixed point**. A friend who is dragged away while calling needs a speaker that is a **child of
  Arman**, so that the voice really moves away.

### 3.4 Recommended staging [Ours]

1. **Give Arman a torch.** The cheapest and strongest change. A moving light reads at any distance. It shows where he is
   during the walk, shakes when he is grabbed, lights the tentacle from nearby, and is dragged through the grass until it
   goes out. With it the scene can stay at the tree.
2. **Better still, bring the grab nearer, to 45 to 60 m** (between `marker_friend_path_02` and `_03`). He goes behind the
   tree; after a few seconds he comes out again, waves the torch and calls that he is coming; everybody relaxes. Then it
   happens on his way back. False safety before the blow is the rule from Outlast 2 (`03_horror_design.md`, section 8).
   If the owner wants it exactly at the tree, point 1 becomes required.
3. **The tentacle comes from the side, not from behind the tree:** out of a bank of mist or a thorn bush 15 to 25 m to the
   left or right of him (along the direction of the road). Only then are its length and movement visible. Drag him
   **sideways first**, about 12 to 20 m, and only then away into the dark. The artist's blood trail (`event_tree_blood`)
   lies on the old line: use it as the last part, or add our own marks.
4. **Exaggerate the thickness.** "Like the cow's, only longer" is right for the look (same flesh, same claw), but at 87 m
   the cow's thickness is invisible. Use about 0.6 to 0.8 m at the root and 0.3 m near the claw, slightly paler and
   wetter than the ground. Check from the group's place, in the dark, in a 1280x720 window.
5. **Prepare the attention in steps:**
   - the night sounds stop;
   - the flickering lamp above the group (`lamp_l3_04_flicker`) goes out: they stand in the dark and Arman's torch is the
     brightest thing in view;
   - Arman himself calls: "Guys? Is that you?";
   - only then the tentacle moves. First slowly (grass moves, a wet sound), then fast.
6. **Start on a look, with a time limit.** Begin when every living player looks towards Arman (`SteppeStory._is_looking`
   already exists), or after 5 s at the latest. Never wait forever.
7. **Suggested timing (about 13 s):** 0 s something rises from the mist; 1.5 s it strikes and wounds him, he screams, the
   torch falls and swings; 3 s he crawls and calls for help; 5 s it takes his leg; 5 to 8 s slow drag (2 m/s), he grabs at
   the grass; 8 to 13 s fast drag (6 to 7 m/s) into the mist, his voice moves away and **stops in the middle of a word**;
   then 5 s of full silence.
8. **Move the attack on the bikes.** `_scream_step()` destroys them 4 s after the scream, behind the players' backs, in
   the middle of the drag. Two events on opposite sides split the attention. Start it when the drag is over *and* the team
   has left the road (nobody within about 30 m of the bikes), with a time limit of about 20 s.
9. **Put the remains where he was wounded, at the moment of the wound.** Today `show_clues()` makes everything appear at
   the scream. The torch lying in the grass then works as a natural guide to the place: an objective without a marker.

### 3.5 Players who run to help, or who followed him [Ours]

- **Do the maths instead of building a wall.** Sprint is 5.2 m/s for about 7 s, then 3.74 m/s. From the road a helper
  needs about **20 s for 87 m** and about 9 s for 45 m. A 13 s scene at the tree is over before anybody arrives. At 45 m
  the helper gets close and *just* misses him, which is the better feeling.
- The last part of the drag must be faster than a sprint (6 to 7 m/s; up to 9 m/s while a player is within 6 m).
- Never hurt or stop the helper. If somebody stands beside Arman (nothing prevents following him today), the scene simply
  plays close up, so it must hold up at 2 m as well. Arman can say once "Turn away, will you", but nobody is blocked.
- A very near player may get a camera shake (`Player.shake`) and dirt, never a locked camera.

### 3.6 Network and code traps

- **Copy the method of the kill scene** (`docs/KILL_SCENE.md`, section 2). It is the best pattern we have: the host sends
  **one** reliable event with every number (start point, mist point, wound point, drag path, seed, lengths); each peer
  plays it from a pure function of time, and a client starts a little later by half its ping (`KillDirector._late_by`).
  Do not stream the tentacle's shape over the network. [H: it exists and has a two-peer test]
- **The running clip.** `RoadFriend._process` plays the panic run whenever he moves faster than 2.6 m/s. Dragged at 6 m/s
  he would *run* while lying down. It needs an explicit "dragged" state. [H]
- `RoadFriend._step_around` pushes his body away from players who come near. Switch it off during the scene, and switch
  off his solid body on every peer, or he will shove helpers. [H]
- **Attach the tentacle to the foot as each peer draws it**, not to a separately sent position, or there will be a gap.
  `KILL_SCENE.md` warns that Godot 4.7 returns bone positions from *before* pose changes.
- A mesh that is stretched by code or a shader keeps its old bounding box and can vanish at the edge of the screen. Set
  `custom_aabb` or `extra_cull_margin`
  ([Godot 4.7, GeometryInstance3D](https://docs.godotengine.org/en/4.7/classes/class_geometryinstance3d.html)). [H]
- Mist that moves fast leaves ghost trails in volumetric fog ("try to avoid moving FogVolumes or Light3Ds too fast"), and
  simple flat sheets are usually cheaper
  ([Godot 4.7, volumetric fog](https://docs.godotengine.org/en/4.7/tutorials/3d/volumetric_fog.html)). The steppe level
  uses ordinary fog only, so a still bank of 3 or 4 soft sheets is enough. [H]
- **The cow on the hill can vanish unseen.** In `_watch_over()` the counter `_watch_seen` rises even when nobody looks.
  If all players look at the ground, she is gone after 1.6 s and a player says "It was standing right there". Count only
  the time when somebody looks, and add a limit. Use the same corrected helper for the tentacle. [H]

### 3.7 The story lines that must change

After a visible abduction some lines are wrong. `FR_WHERE` ("Arman?! ARMAN!") still works as a cry. `FR_TAKEN` ("Somebody
took him") should become something like "What WAS that?". The script's secret (cow or farmer?) survives only if players
see **the limb and never its owner**, so the mist must hide the root. The tape still has a job: the whistle on it is the
one thing that does not fit an animal.

## 4. Clarity, waiting, retry, soft locks

**What the sources say**

- Xbox Accessibility Guideline 109: players should be able to review the current objective "at any given time", and get
  hints or direction when they make no progress for a while. [H]
  ([Microsoft](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/109))
- Waiting (Maister, 1985, about queues in shops and banks, not games): "Occupied Time Feels Shorter Than Unoccupied
  Time"; uncertain waits and unexplained waits feel longer. [H for the text, M for using it in games: a later review says
  the effect of filling time is not conclusively proven]
  ([David Maister](https://davidmaister.com/articles/the-psychology-of-waiting-lines/))
- Super Meat Boy: "penalty equals frustration", and respawn is "almost instantaneous". [H]
  ([Game Developer, 2010-04-21](https://www.gamedeveloper.com/game-platforms/-i-super-meat-boy-i-s-mcmillen-explains-why-so-hard-))
- Valve's testers preferred that Alyx state a goal and then step aside, not nag. [H]
  (Episode One commentary, link in section 3.1)
- **Gap:** no strong developer source found on soft locks in co-op.

**What we have**

- Notebook on Tab, `HintDirector` (hints after 3, 6 and 10 minutes), Arman as a natural guide, and `_start_over()` in the
  steppe, which brings the team back after about 1.4 s plus a short black card. That retry is good.

**Gaps [H, all from the code]**

| Place | Problem |
|---|---|
| `RiversideStory`, `SteppeStory` | Neither ever sets an objective. The notebook shows `N1_OBJ_RIDE` ("Follow Arman.") for the whole chapter. `N1_OBJ_WAIT`, `N1_OBJ_FIND`, `N1_OBJ_TAPE`, `N1_OBJ_CORN`, `N1_OBJ_FARM` exist and are translated. `HintDirector` works only for puzzles, so it cannot help here either |
| `SteppeStory` phases `LEAVES` + `WAIT` | His way is about 86 m at 1.7 m/s = about 50 s, then `WAIT_SECONDS` = 28. About 80 s with nothing to do |
| `WAIT` | The script has a short old whistle after 10 to 15 s. It is not in the code, only on the tape. The farmer's later line "That whistle was on the recording" loses its first half |
| `_all_within(...)` in `RIDE`, `TO_BRIDGE`, `TO_SKIP`; `_gather()` | Wait for *every* player, with no limit. One player away from the keyboard stops the game |
| `TeamVote` | Needs everybody's yes and never times out. The limits proposed in `RESEARCH_GAMEPLAY.md` (rules 3.1 to 3.3) were not built |
| `SteppeStory` saving | It is not in the `stateful` group (the stories of `n1` to `n4` are). After Continue at `cp1_3` or `cp1_4` it starts again at `SEAT` |
| `RiversideStory` | No checkpoint after the time skip or after the bridge, although the script asks for both |

**Recommendations [Ours]**

- 4a. **Objectives:** one line per phase in `_enter()` of both stories, using the existing keys (S).
- 4b. **Make the wait shorter and fuller.** Arman walks at 2.2 to 2.4 m/s on the flat. He talks while he goes: three short
  shouted jokes at about 15, 35 and 60 m, each quieter. Cut `WAIT_SECONDS` to 10 to 14, with the whistle at about 6 s.
  Give the group a small thing to do: lay down the bikes, or Arman says "Shine here so I can see where I'm going", which
  also makes them look the right way. Target: no more than 25 s without something new (S).
- 4c. **No endless waiting:** one shared helper "team is here". After 30 s it goes on once at least half the living players
  are there and brings the rest along during a black screen; in the vote, silence for 20 s counts as yes (M).
- 4d. **Save the story:** `get_state()` / `set_state()` with the phase and what is already shown, checkpoints after the
  time skip and the bridge, and on restore jump to the phase without replaying it (M).

## 5. Smoothness in Godot 4.7

**What the docs say** (all from the 4.7 pages) [H]

- **Shader stutter.** Since 4.4 Godot prepares shader pipelines early, at mesh loading and when objects enter the scene.
  It cannot prepare what it has not seen yet. Advice: keep a hidden copy of each effect in the scene from the start, even
  as an invisible child of the player. The counters to watch: *Mesh* (longer loading), *Surface* (a hitch when new objects
  first appear), *Draw* (a stutter in play; should stay at 0), *Specialization* (harmless background work)
  ([Reducing stutter](https://docs.godotengine.org/en/4.7/tutorials/performance/pipeline_compilations.html),
  [Performance](https://docs.godotengine.org/en/4.7/classes/class_performance.html)).
- **Shader baker** (export setting, off by default): shortens the *first* start, which matters most with Direct3D 12 (we
  use it). It "is not a replacement for pipeline precompilation".
- **Background loading:** `load_threaded_get` still blocks if the loading has not finished
  ([docs](https://docs.godotengine.org/en/4.7/tutorials/io/background_loading.html)). Building a level in `_ready()`
  happens on the main thread in any case.
- **Grass and corn:** one MultiMesh is all or nothing, "there is no screen or frustum culling possible for individual
  instances". Make several for different areas ([docs](https://docs.godotengine.org/en/4.7/tutorials/performance/using_multimesh.html)).
  The same logic applies to one big ordinary mesh. With visibility ranges, fade mode "Disabled" is the fastest
  ([docs](https://docs.godotengine.org/en/4.7/tutorials/3d/visibility_ranges.html)).
- **Occlusion culling** is "most effective in indoor scenes". On the open steppe it is not worth our time; it may help in
  the farmer's house ([docs](https://docs.godotengine.org/en/4.7/tutorials/3d/occlusion_culling.html)).
- **Physics interpolation:** move things in physics ticks and call `reset_physics_interpolation()` after a teleport
  ([docs](https://docs.godotengine.org/en/4.7/tutorials/physics/interpolation/using_physics_interpolation.html)).
- **Jitter on Windows:** "Exclusive Fullscreen" is smoother than plain "Fullscreen"
  ([docs](https://docs.godotengine.org/en/4.7/tutorials/rendering/jitter_stutter.html)).
- **Lights:** spot shadows are much faster than omni shadows; distant lights should fade out
  ([docs](https://docs.godotengine.org/en/4.7/tutorials/3d/lights_and_shadows.html)).

**What is already right in our game:** interpolation is on and teleports call the reset; street lamps fade at distance and
have no shadows; other players' torches cast shadows only within 20 m; the steppe has no volumetric fog.

**The moving clouds.** The sky shader multiplied the running time by the changing wind strength. Ten minutes into a
session, one gust moved the clouds about 60 times more than their normal drift. The grass shader had the same mistake.
**Another agent fixed both while this was being written** (constant cloud speed; the wind's movement summed over time).
The rule to keep: never multiply `TIME` by a value that changes.

**Gaps**

| Gap | Where | Conf. |
|---|---|---|
| We measure nothing but FPS. The F3 overlay computes "Frame ms" from the average FPS, so a single hitch is invisible | `ui/debug/debug_overlay.gd` | H |
| Solo play loads levels with plain `load()` on the main thread; only online play uses the background loader | `Main._go_to_level`, `_enter_saved_game` | H |
| The black screen belongs to the old level and is deleted with it, so the new level shows its first, heaviest frames openly | `riverside_road.gd` `card()`, `cut_to_steppe()` | M |
| Dust, sparks and blood materials are created at the moment of use | `BridgeCollapse._puff`, `game/rendering/vfx.gd`, `game/kill/kill_vfx.gd` | M |
| The steppe corn, wheat and grass are one mesh each, always drawn whole. They also cast shadows from torches, because only the old `n1_corn` turns that off | `SteppeKit.place` | H that it is so, M that it costs much |
| The shader baker is not set in our export file | `export_presets.cfg` | H |
| The sky shader uses `TIME`, so Godot picks the real-time sky mode, which wants a radiance size of 256; we ask for 32. The docs say this gives a warning and the 32 is ignored | `NightSky.attach` | M |

**Recommendations [Ours]**

- 5a. First **measure**: add to F3 the longest frame of the last 5 s, the five pipeline counters, draw calls and triangles.
  Then ride through chapter 1 once after restarting the game and note where *Surface* or *Draw* jumps (S).
- 5b. One black cover in `Main` (not in the level) that stays until the new level has drawn about 10 frames, and
  background loading in solo too (M).
- 5c. An "effects warm-up": at level start create one hidden copy of each effect and of the tentacle. The tentacle must
  exist from the first second of the level, invisible, as the cow already does (S).
- 5d. Turn off shadows of grass, corn and wheat in `SteppeKit` (S). Cut them into pieces of about 40 m with
  `visibility_range_end` only if 5a shows that they are expensive (M).
- 5e. Turn on the shader baker before the next build for friends. The docs say it does not work with a `--headless`
  export (S).

## 6. Network for scripted scenes

**What the sources say**

- Unity's multiplayer manual has the clearest rule, and it fits Godot too: "Should a player joining mid-game get that
  information?" If yes, it is **state**; if no, it is an **event**. "Sending state with RPCs won't be transmitted to late
  joining clients." [H]
  ([Unity Netcode 2.8](https://docs.unity3d.com/Packages/com.unity.netcode.gameobjects@2.8/manual/learn/rpcvnetvar.html))
- Godot 4.7: reliable messages keep their order within a channel and cost more; separate streams can use separate
  channels; a message arrives only if the node exists **at the same path** on both computers. [H]
  ([Godot 4.7, high-level multiplayer](https://docs.godotengine.org/en/4.7/tutorials/networking/high_level_multiplayer.html))
- Halo: Reach builds on the older Tribes model, which sorts data by how it must be delivered. I could not read the
  originals, so nothing here depends on them. [L]

**What we have.** The host decides and everything goes through reliable calls; the kill scene is a model of "one event,
local playback"; joining after Start is refused (`Net._on_peer_connected`), so a *true* late joiner does not exist today.
The same need still appears with **Continue** and with a slow computer that loads late. State that cannot be sent again is
therefore still a bug.

**Gaps**

| Gap | Where | Conf. |
|---|---|---|
| **The tape does not reach clients.** `CutscenePlayer.ensure(self)` is missing, so only the host creates the node `Cutscenes`, on first use. The call to clients then finds nothing. The host watches 19 s of tape while the others stand there, and it cannot be skipped. The old levels have this fix | `levels/steppe_road/steppe_road.gd` `_ready()` | H from the code, not run with two computers |
| `_on_peer()` sends the friend, the clues and the cow, but not "Arman is hidden", broken bikes, hidden herd cows or the phase | `SteppeStory._on_peer` | H |
| There is no check that a client really started a scene | `CutscenePlayer`, the future tentacle scene | M |

**Recommendations [Ours]**

- 6a. Add `CutscenePlayer.ensure(self)` to both new levels, plus a test that runs through every level in `Chapters.TABLE`
  and checks that the node exists *before* the first scene (S). **Do this first.**
- 6b. For each story keep one small dictionary "what is true now" (phase, Arman visible/hidden/taken, clues, bikes, cow).
  Use the same dictionary for saving (4d) and for sending to a peer. Events (sounds, shakes, the tentacle's movement) stay
  events (M).
- 6c. Cosmetic things (blood drops, grass, tentacle waves) use the seed from the event and the local clock; small
  differences are fine. Anything that *decides* something (where the remains lie, when the scene ends) comes from the host.
- 6d. If a client was not ready, it must jump to the end state (Arman gone, remains there), not play the scene late.
- 6e. Test with two game copies on one PC, then with an artificial delay of about 150 ms.

## 7. Ranked list

Effort: **S** up to half a day, **M** one to two days, **L** more. These are my estimates.

| # | What | Impact | Effort | Where |
|---|---|---|---|---|
| 1 | Create the `Cutscenes` node on every peer, with a test (6a) | Very high in co-op: the key story clip is missing | S | `steppe_road.gd`, `riverside_road.gd` `_ready()` |
| 2 | Arman's torch, the lamp above the group goes out, tentacle from the side, sideways drag, thicker limb (3.4) | Very high: without it the scene is not visible | M | the new scene, `SteppeStory`, `RoadFriend` |
| 3 | Audible scream and calls for help that move with him (3.3) | Very high | S | `StoryNarrator.make_speaker` / `cue`, a speaker on `RoadFriend` |
| 4 | Bike attack after the drag, not during it; start on a look with a limit; fix `_watch_over` (3.4, 3.6) | High | S | `SteppeStory._scream_step`, `_watch_over` |
| 5 | One event plus local playback for the tentacle; a "dragged" state for Arman (3.6) | High: sync and a believable picture | M-L | new scene class modelled on `game/kill/` |
| 6 | Shorter, fuller wait and the missing whistle (4b) | High | S | `SteppeStory` constants, `LEAVES` / `WAIT`, `strings.csv` |
| 7 | Objectives for each phase of chapter 1 (4a) | High for clarity | S | `_enter()` in both stories |
| 8 | Time limits for "everybody must be here" and for the vote (4c) | High in co-op | M | both stories, `team_vote.gd` |
| 9 | Save and restore the story phase; riverside checkpoints (4d, 6b) | High | M | `SteppeStory`, `RiversideStory` |
| 10 | Measure hitches: longest frame, pipeline counters (5a) | Medium, but everything else in section 5 depends on it | S | `debug_overlay.gd` |
| 11 | Warm up effects and the tentacle at level start (5c) | Medium | S | level `_ready()`, `vfx.gd`, `kill_vfx.gd` |
| 12 | Plants without shadows; splitting them only if measured (5d) | Medium | S / M | `SteppeKit.place` |
| 13 | Cover that survives the level change, background loading in solo (5b) | Medium | M | `core/main.gd`, `level_loader.gd` |
| 14 | Quiet around story peaks, light events (1a, 1b) | Medium | S / M | `dread_director.gd`, `SteppeStory.dread_quiet` |
| 15 | Shader baker for builds (5e) | Low to medium (first start only) | S | `export_presets.cfg` |

**Suggested order:** 1, 3, 4, 7 (small and certain), then 2 + 5 + 6 together as "the tentacle scene", then 8 and 9, then
10, and the other performance points according to what 10 shows.

## 8. How to check the result

- Screenshot from `marker_group_wait`, at night, in a 1280x720 window: show it to somebody who does not know the scene and
  ask what is happening. If they cannot tell, it is not finished.
- Play the scene four ways: standing still; looking at the river; running to him at once; standing next to him.
- Two copies: the same remains in the same place, both see the tape, both see the end.
- Continue from `cp1_3` and `cp1_4`.
- One player does nothing for two minutes at every stop: the game must go on.
- A person has to listen: the scream, the calls and the silence after them. The agents cannot hear.

## 9. What is uncertain

- Nothing was run. The tape bug, the Continue behaviour and the sound levels follow from the code and need one test each.
- The pixel sizes are calculated; whether he really stands against the sky depends on the terrain behind the tree.
- No solid sources were found for: co-op scenes that all players must see, helpers in scripted abductions, soft locks in
  co-op, voices that cut off, scripted versus random scares in short indie games.
- The Valve quotes come from a fan transcript of the official in-game commentary. PC Gamer, FandomWire and the EA post
  were seen only as search excerpts.
- Several design sources are older than a year (1985 to 2024). That is normal for design principles. The Godot pages are
  the 4.7 versions.

## Кратко (RU)

Главное. Сцену со щупальцем сейчас нельзя просто поставить у дерева: от группы до него около 87 м, в нашей картинке Арман
там высотой 5-7 пикселей, а щупальце толщиной 30 см занимает один пиксель. Поэтому дать Арману фонарик, погасить лампу над
игроками, выпускать щупальце сбоку (а не из-за дерева), тащить сначала вбок и сделать его толще; лучше всего схватить его
на обратном пути, в 45-60 м. Крик сейчас почти не слышен (теряет около 35 дБ), а голос должен двигаться вместе с Арманом.
Корова ломает велики ровно во время этой сцены: это надо перенести на потом. Найдены ошибки: в кооперативе запись с камеры,
скорее всего, видит только хост; в блокноте всю главу написано «Ехать за Арманом»; после «Продолжить» степь начинается
заново; один отошедший игрок останавливает игру для всех; перед криком около 80 секунд нечего делать, и пропал свист из
сценария. По лагам: сначала измерить рывки, затем готовить эффекты заранее и отключить тени у травы и кукурузы. Ошибку с
бегущими облаками в тот же день исправил другой агент. Игра не запускалась, всё это выводы из кода: их нужно проверить.
