# A05. Scripted scenes and transitions of chapters 1 and 2: an editor's audit

**Коротко по-русски (6 строк)**
1. Сцены надёжно работают в сети и почти нигде не отнимают управление, но главное часто происходит за спиной у игрока, слишком далеко или слишком быстро.
2. Самая слабая из важных сцен: «корова против фермера». Шесть событий за 5 секунд, в 14 м сзади, через маленькое окно, под дождём; фермер бежит без единого звука.
3. Друг, который делает карты, уже поставил метки «куда повернуть взгляд» (мост, выезд с фермы), а код их не использует. Анимации «помахал и ушёл», «сел на велик», «слез» тоже лежат готовые и нигде не играют.
4. Никто не играет телом, когда говорит: ни Арман, ни игроки. Арман не вздрагивает, когда рядом из туалета вылетает кассир, и не показывает рукой на указатель.
5. Смерть от коровы длится около 8,6 с, пропустить её нельзя, потом ещё 4,8 с заставки, и игрок встаёт пешком лицом к отбойнику. По вашему сценарию он должен сразу сидеть на велике.
6. Первыми переделать: финал фермы, превращение коровы, прощание Армана с криком и записью, обрушение моста, человек с мешком. Раскадровки ниже.

Date: 2026-12-28. Commit read: 67033c4 (main). Read-only audit.

**How I worked.** I read the code of every scene. Lengths are computed from the constants, the text lengths and the speech
speed (`SpeechVoice.seconds`). Distances are computed from the markers inside the map files. I did not start the game. I looked at
three contact sheets of game frames that already existed (two of the steppe, one of the farm drive) and at the old sheet of the kill
scene. I believe the frames show the current map set, but I did not make them. Nothing here was heard by me.

Marks: **[V]** verified in code or in a frame. **[C]** computed. **[G]** my guess, needs a look in the running game.

`game/ch1/ch1_story.gd` is not used by the current story: only the retired level `levels/ch1_steppe` makes it. The built-in scenes of
`game/cutscene/cutscene_library.gd` (`ch1_opening`, `ch1_arman_taken`, `end_a..c`) belong to the retired story too. In chapters 1 and 2
the CutscenePlayer now plays only three things: the tape, the death of the last player, the fade at the end of chapter 2.

---

## 1. Verdict in one page

The system under the scenes is good. The host decides, every machine plays the same seconds, late joiners catch up, nobody can block the
story. The rule "your eyes stay your own" is right for a first-person co-op game, and I would keep it.

What is missing is **direction**. A film editor asks four questions of every shot: where does the viewer look, how big is the subject,
how long do I hold it, what is the last picture. Most scenes here answer none of them. They place an event in the world and hope.

Four faults repeat:

| Fault | Where it shows |
|---|---|
| The event is behind the player and nothing turns the head | bridge falls into the river, cow versus farmer, sack man, cow at the fence |
| The subject is too small | cow under the lamp (about 10 % of the picture height, measured on a frame), cow versus farmer (about 15 %) |
| Too many beats in too few seconds, or one dead shot for too long | finale: 6 beats in 5 s; tape: about 10 s of still grass; talk at the fork: 17 s of standing |
| Actors do not act | speech never moves a body, except one loop in the first scene, one after the toilet, the cashier and the bench couple |

One tool already solves the first fault. `LookLock` (`game/player/look_lock.gd`) turns every player's own eyes to a point and narrows the
view. It is used **once** in the whole game, for the cow under the lamp (`cow_reveal.gd:103`) [V].

---

## 2. Every staged moment in order

Length: solo / four players. "Free" = can walk and look. "Feet held" = can look, cannot walk.

### Chapter 1

| # | Moment, code | Length | Control | Camera | Acting and blocking | Sound, light | In / out | If you look elsewhere | Skip | Verdict |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | Intro under the bridge, `story/ch1/bridge_intro.gd` | after the 4.5 s title: ~25 s / ~46 s [C] | feet held | own eyes, turned to him once (:172) | Arman 3.1 m away, turns his camcorder to each player present. One `talk` loop for the whole scene (:122). Players stand still while "speaking" | beep, typed speech, sunset | black, two lines, 2.3 s fade in; ends with a beep | nothing lost | **none** | Good idea, good first 8 s. The plan (253 letters, 11 s) is said while he turns to the road (:88): a wall of text over a back |
| 2 | First cut 21:40, `riverside_road.gd:183-211` | ~3.5 s | free, then moved | hard black | sentence broken in the middle of a word | beep, silence, "21:40" | hard in, 0.12 s out, already rolling | nothing lost | no need | **Best edit in the game.** One flaw: the HUD stays on the black (see P7) |
| 3 | Cashier in the dark, `story/road/cashier_scare.gd` | 0.74 s run, 1.3 s black, 2.6 s face, 5.5 s talk, 7.7 s walk [C] | free; those in the doorway are put back inside | own eyes, shake | He is a black clot, then a man. Arman, about 2 m from his path, does nothing | slam twice, lamps to 12 % | from play to play | those who browse shelves see only lamps | no | Strong. Lamps are back 1.4 s after he stops, but his face only starts at 1.3 s and ends at 3.9 s: a flat black man in a lit shop (:208-214) |
| 4 | Toilet, `riverside_story.gd:899-1007`, `toilet_scare.gd` | 4.6 s inside, then up to 25 s | free | own eyes through a 40 % gap | Arman looks up at the window 1.6 s before; runs 1.5 m out of the door | claw sound heard to 22 m, bulb sags | he shouts, door slams open | **almost everybody misses the limbs** | no | The best picture of the station half, made for a player who happens to stand at the gap |
| 5 | Builders' fence, `bridge_gate.gd` | ~8 s [G] | free | own eyes | real: walks up, grips, drags, hand stays on it | rattle | play to play | nothing | no | Good small scene, the model for the rest |
| 6 | Bridge falls, `bridge_collapse.gd` | 1.9 s fall; then ~6 s of the edge going into the river [C] | free | own eyes, shake | Arman stops at the edge, shouts, runs | crash, sparks, dust, weak moon 5.5 s | play to play | **the second half is always behind you** | no | Expensive event, no direction (P3) |
| 7 | "No way back", he films the gap, `riverside_story.gd:734-767` | 13.4 s talk + 4.5 s film (four) | free | own eyes | he turns to the gap and lifts the camcorder | beep | play | little | no | Right idea, too long a stand |
| 8 | Fork, `riverside_story.gd:386-391` | ~17 s (four) [C] | free | own eyes | "Look, the sign!" and he does not turn or point [V] | none | then a ride and a fade with "Evening" | you may never see the sign | no | Talking statues |
| 9 | Second cut "Evening", `riverside_road.gd:215-222`, loading, `steppe_story.gd:460-481` | 3.4 s + loading | free | fade 1.2 s, card, black loading, hard open | players stand for up to 1.5 s, facing across the road, then are popped into the saddle [V, by reading] | breath and corn rustle while loading | hard in | | no | Weak twin of the first cut (P13) |
| 10 | Thorns, `steppe_story.gd:588-599`, `thorn_stop.gd` | 18 s talk (four) | free | no jolt | tyres hiss; Arman gets off by a pop, leaves on the **first letter** of his goodbye (:498-501) | hiss | play | you miss the last sight of him | no | P4 |
| 11 | Scream, `tree_loss.gd` | 5 s, 6 s until they may go | free | own eyes | he is hidden, then invisible | recorded cry, blow, cut voice | speech is cut off | picture is almost black for everybody | no | Sound does the job, the picture gives nothing |
| 12 | Find, `steppe_story.gd:698-727` | player's pace, gather up to 25 s | free | own eyes | flat red shape, flat yellow rag, backpack | none | banner "Pick up Arman's camera" over the blood [V, frame] | nothing | no | A checklist, not a discovery |
| 13 | Tape, `road_scenes.gd`, `arman_tape_view.gd` | up to ~28 s [C] | locked | full screen 4:3 | really filmed frames, 2 per second, then 4 | hum, whistle, cry, drag, steps | static in, blue STOP | everybody sees it | all hold Space 1.2 s | Great idea. Slide show; after the fall about 10 s of the same grass |
| 14 | "Check your phones", `steppe_story.gd:760-773` | 6 s + up to 45 s | free | phone in hand | the same line on every run | fear bar appears | "Checkpoint" over the line [V, frame] | little | no | Works. The HUD fights the line |
| 15 | Cow transforms, `cow_reveal.gd` | 5.4 s | feet and eyes held | own eyes pulled, view 75 to 25 degrees | ordinary cow walks 5 m into the light, legs grow in 1.8 s | moo, thunder, roar, creak | control back 0.6 s after the shape is complete | impossible | no | Right idea, too small and too short (P2) |
| 16 | Chase, lamps, leap, herd, `steppe_chase.gd` | rider's pace; leap 1.9 s, landing 1.7 s | rides | own eyes, shake | she stands and waits up to 14 s for them to mount (`HEAD_START`) | thunder of legs, lamps burst | play | the leap goes from behind to in front, so riders see it | no | Best action beat. She is moved along an arc with no leap pose of her own (:445-470) [V]; how it looks: [G] |
| 17 | Corn, seamless change of level, `field_ride.gd`, `seamless_cut.gd` | ~500 m | rides | own eyes | waves | rustle, roar | **no cut at all** | nothing | no | Very good |

### Chapter 2

| # | Moment, code | Length | Control | Camera | Acting and blocking | Sound, light | In / out | If you look elsewhere | Skip | Verdict |
|---|---|---|---|---|---|---|---|---|---|---|
| 18 | Fence, `walk_bike_zone.gd:48-58`, `arrival_chase.gd:151-161` | 1.3 s down, cow stands 2.4 s, bell 2 s later | on the ground | camera tumble | thrown off the bike; line "Get up!" | bike pile, roar, bell | red title over live play when the first is through (`farmstead_story.gd:180`) | nobody sees her stop: she is behind them | no | Good fall. The stop of the hunter is lost |
| 19 | Man with the sack, `sack_walk.gd` | 42 s [C] | free | own eyes | walks one line at one speed, never stops, never looks | whistle at -10 dB, lantern reaches 11 m | he disappears at the barn (`stop()`, :88-92) | **you can miss the first sight of the villain completely** | no | P9 |
| 20 | Caught 1 and 2, `farm_carry.gd` | 0.9 s scream, 1.15 s lift, run, 1.1 s put down | look only | own eyes drawn to his face, picture tears | excellent: shoulder or leg, body follows him | scream, static | **hard cut to the dream** in the moment he puts you down | impossible | no | Best first-person scene. Its last beat is thrown away (P8) |
| 21 | Caught 3, `farm_choke.gd` | 2.7 s [C] | none | own eyes to the end, then outside for the fall | turn, throat, lift, scream, neck, drop | roar, choke, snap | rises over the body | impossible | no | Short, clear, brutal. Leave it |
| 22 | Dreams, `farmstead/dreams/*` | 1 to 2.5 min, at most ~3 min | walks | second body, own sky | friends walk ahead and vanish when unseen | strong | hard black in; eyes open 1.4 s; waking: shut 0.7 s, then you get up from the floor | own machine only | no | Good. Falling asleep has no last look at the cage |
| 23 | Everybody taken, `underground/story_capture.gd` | 2.5 s dark, up to 25 s each, 150 s at most | free until caught | own eyes | same catch as always; some are "snatched" with a cry | switch click, lamps off | each into an own dream | the others hear | no | The turning point of the chapter has no picture of its own (P8) |
| 24 | Waking in the basement | each alone, minutes apart | free in a cage | own eyes | no shared moment, the crawling farmer is not introduced | none staged | | | no | Missing scene |
| 25 | Ignition, three tries, `farmstead_rules.gd:24` | 1.2 s each | drives | own eyes | key turns, coughs | good suspense | play | | no | Good |
| 26 | Garage gate (3 hits), main gate (2 hits), `rammed_gate.gd` | player's pace | drives | **no shake at all from the hit** [V: no camera shake in `rammed_gate.gd` or `vehicle.gd`] | leaves dent and swing | slam, 18 sparks | play | | no | Needs weight |
| 27 | Storm, `farm_finale.gd:16`, `storm.gd` | 7 s from stars to thunderstorm | drives | own eyes | | rain, lightning | starts only at the gate | | no | Comes from nowhere |
| 28 | Cow versus farmer, `farm_finale_show.gd` | 1 s + 6.5 s run + 4.3 s fight | seated | own eyes, **nothing turns them back** | six beats in 5 s | run is silent | "It caught. Drive!" | **driver who cranks the starter sees nothing** | no | P1 |
| 29 | Chapter end, `farmstead_scenes.gd:16-24` | 3.8 s | drives | fade 2 s | no line, no last picture | two rattles | black, loading | | no | Stops, does not end (P16) |

### Deaths and restart

| Moment, code | Length | Camera | Notes |
|---|---|---|---|
| Kill by the cow, `kill/*` | 8.6 s with the turn; 8.0 to 11.2 s in all [C] | leaves the eyes at once (0.45 s blend, `kill_camera.gd:9`), then five framed shots | Clear, well framed, body cut in pieces. The same film every time, no skip |
| Then, in the chase, last one alive | + 4.8 s card, world reset at 1.4 s (`steppe_story.gd:998-1026`) | black | About **13 s** from the catch to control. Then on foot, facing across the road |
| A friend dies, others live | the dead one jumps straight into a friend's eyes | hard cut | Acceptable |
| Last one of a team, `death/death_scene.gd` | 3.8 s, then reload | slow push down to the body, cold light | Good shot, silent. **Puts a second, whole body beside the torn one** (P12) |
| Solo: fall from the bridge, heart | 0.8 s fade (`death_director.gd:275-296`) | none | No death at all, the picture just goes |

---

## 3. Problems, ranked by how much they hurt the feeling

Cost: S under a day of Claude work, M 1 to 3 days, L a week or more.

### Breaks the feeling

**P1. The climax of chapter 2 is unreadable.** `farm_finale_show.gd:11-16`, `farm_finale.gd:19, 78-95`.
- Player sees: the engine dies, a line says "Look behind us!", and somewhere behind, through a small rear window half covered by a pillar, a
  small red shape does something for five seconds. On an existing frame she is about 40 of 270 lines high.
- Cause: he is caught 14.4 m from the truck, she stands up at 12.7 m [C]. View stays 75 degrees. The 33 s choreography was squeezed so that
  arrive, hit, wrap, lift, tear, bolt take 5.2 s. Nothing turns the eyes. The driver has a "look back" button (right mouse, `project.godot:202`)
  that no text in the game mentions [V: no hint in the localization files]. The map has `marker_exit_look_back`; no code reads it [V].
- Also: his run is **silent**. The steps signal of his rig is not connected in the finale and nobody plays a voice for him [V,
  `farm_finale_show.gd:122-137`]. And the real farmer standing in the gate is put away when the engine dies (`farm_finale.gd:85`) while the
  show starts its own farmer about 20 m further back [C]: whoever looks back at that moment sees him jump.
- Fix: shot list 1. Cost M.

**P2. The cow transforms far away, for a moment, under a HUD, and then waits politely.** `cow_reveal.gd:16-23`, `steppe_story.gd:74`.
- Player sees: a tiny cow under a lamp, then a red spider, 0.6 s later control is back. Then she stands there for up to 14 s until everybody
  has mounted.
- Cause: 26 m away [C]. Growth ends at 4.8 s, the scene at 5.4 s. The HUD (fear bar, backpack bar, dot) stays: this scene does not use
  `HudCurtain` [V, frame]. No scene of chapter 1 quiets the music: the group `quiet_scene` is used only by the sack walk and the choke [V].
- Fix: shot list 2. Cost M.

**P3. The bridge falls into the river behind everybody's back.** `bridge_collapse.gd:265-291`.
- Player sees: the way in front. Hears a crash. Turns round when it is over.
- Cause: the second fall starts when the last player is at least 9 m past the deck and has been there for 1 s, so all are walking away. The
  pieces go "the piece at their feet first", made to be watched. The friend who builds the maps left `marker_bridge_collapse_look` (the asset
  notes say it is where to turn the camera) and `marker_bridge_strip_look`. No code reads either [V].
- Fix: shot list 4. Cost S.

**P4. Arman leaves without a goodbye.** `steppe_story.gd:498-501`, `arman_npc.gd:94`.
- Player sees: a yellow back walking quickly into the fog while the line is still being typed. It is the last time anybody sees him alive.
- Cause: he starts on the first letter of the line, at 2.55 m/s. The clip `p5_walk_away` (a wave and a look back, 4.8 s) was made for exactly
  this and is never played: `walk_away()` has no caller [V].
- Fix: shot list 3, part A. Cost S.

**P5. Nobody acts when they speak.** `arman_npc.gd:99`, `story_narrator.gd:122-126`.
- Player sees: text at the bottom, and dolls. In a team of four it is impossible to see who said the line.
- Cause: `talk_for()` (hands talk, also on the bike with `bike_ride_talk`) is called only by the retired station story [V]. Players' bodies
  never react to their own line. Heads do not turn to the speaker. There is no mouth or eye movement on any human.
- Fix: one listener on `narrator.said`: the speaker's body plays `talk` for `SpeechVoice.seconds()`, on a bike `bike_ride_talk`; heads within
  6 m turn to the speaker (`HeadLook` exists). Add three gestures for Arman: point (the arm IK `reach_for` can already hold a direction),
  flinch, hands on knees. Mouth: swap between 2 or 3 painted mouths on the blips, PS1 style. Cost M.

**P6. The death in the chase is long, always the same, and gives back a wrong start.** `kill_timeline.gd:18-24`, `steppe_story.gd:998-1026`,
`player.gd:512`.
- Player sees: 8.6 s of the same tearing, "She caught up with you. Again." (also the first time), black, then stands beside the road looking
  across the guard rail, must find the bike and mount.
- Cause: no skip in `KillScene`; `respawn` always sets the view to north (-Z) while the road goes to +X [V]; `_start_over` puts the team on
  foot. The owner's script says: in the saddle, facing forward, 1.5 s head start.
- Fix: the whole film once per player and session. Afterwards a 3 s cut (catch, turn, bite, black). Hold a key 0.6 s to end it: the code for
  an early end exists (`end_early(COMMITTED)`). Retry seated, facing down the road, she roars behind, 1.5 s head start. Target: 5 s from
  catch to pedals. Cost M.

### Clearly noticeable

**P7. The black is not black, and messages step on the best beats.** `riverside_road.gd:387-392`, `main.tscn:48-50`, `checkpoint_service.gd:113`.
- The black sheets of the levels are inside the small game picture; the HUD lies above it [V]. So the backpack bar and the dot stay on the
  black of the intro, the 21:40 cut, "Evening", the fog and the card after a death. "Checkpoint" is written over "Arman! Come on, we're
  done!", over "no signal" and right after the transformation; "Objective updated" covers the blood by the tree [V, frames].
- Fix: `HudCurtain.lower/raise` in `cover()`, `card()`, the first scene and the reveal, speech left visible; a queue that holds checkpoint and
  objective messages until 2 s after a scene. Cost S.

**P8. "Everybody is taken" has no picture of its own.** `farm_carry.gd:244-247`, `dream_director.gd:190-193`, `story_capture.gd`.
- He puts you down and in the same moment you are asleep: `shut_in` calls `dreams.sleep` at once. The code comment says the player looks at
  him as he bolts the door; the player's own screen never shows it [V].
- Everybody dreams alone and wakes minutes apart. The gaunt farmer on all fours with the keys on his back, the strongest new image of the
  chapter, is met by chance.
- Fix: section 5. Cost M.

**P9. The first sight of the farmer can be missed, or ended by one step.** `sack_walk.gd:88-114`, `farmstead_story.gd:36, 228-265`.
- It starts when somebody sits in the cab or 25 s after the tarp: all are inside the garage. The whistle is turned down to -10 dB. His
  path passes 6.8 m from the back door; he starts hunting at 6.0 m [C]. One step out for a better look ends the scene.
- When the hunt starts, the sack is not dropped: the walking figure is hidden and another farmer appears in the same place, so the sack
  vanishes [V]. The same at the barn: he is switched off. This is the owner's complaint "things disappear into nowhere", with the main villain.
- Fix: shot list 5. Cost M.

**P10. The scream and the find have no picture.** `tree_loss.gd:180-187`, `steppe_story.gd:682-704`.
- During the scream the frame is nearly black [V, frame]. The remains are a flat red shape and a flat yellow shape. All are lit the same.
- Fix: shot list 3, parts B and C. Cost M.

**P11. The tape is a slide show and its second half is one still.** `arman_footage.gd:16-17`, `road_scenes.gd:91-107`, `cutscene_player.gd:242`.
- 2 frames per second for the ride and the tree, 4 after the fall. Nothing moves for about 10 s. "Hold Space to skip" stands in the corner the
  whole time. The tape is dated 1998 while Arman's first words are "August 18th, 2006"; the code says this is on purpose, but a new player
  will read it as an error.
- Fix: shot list 3, part D. Cost M.

**P12. Two bodies for one death.** `death_scene.gd:40`, `death_director.gd:83-84`, `kill_scene.gd:265`.
- In a team, when the last one is killed on the farm, the closing shot adds a whole lying model near the headless one that is already there.
  The same after the neck break [V, by reading]. Fix: if remains or a choke body exist, film them and spawn nothing. Cost S.

**P13. The steppe opens badly.** `steppe_story.gd:460-481`. Hard open, you stand facing across the road for up to 1.5 s, then you are in a saddle.
  Fix: seat them under the loading screen, open from black in 0.12 s already rolling, exactly like 21:40. Cost S.

**P14. Long talks standing still.** `riverside_story.gd:386-391, 734-744`, `bridge_intro.gd:88`. Fork 17 s, gap 13 s, thorns 18 s, plan 11 s for
  four players. The words are the owner's, so stage them: point at the sign, walk while talking, show the bridge in the distance during the
  plan. Cost M. Optional question to the owner: may the fork be said while they walk the last 40 m to it?

**P15. The toilet limbs are seen by almost nobody.** `riverside_story.gd:19-21, 931-954`. The scene does not wait for a viewer. Fix: Arman in, door
  ajar, light flickers through the gap onto the hall floor, a scrape on the wall. The limbs start when somebody is within 5 m of the gap,
  at the latest after 9 s. He says a muffled word first. Cost S.

**P16. Chapter 2 stops without an ending.** `farmstead_scenes.gd:16-24`. After the storm nobody says a word and there is no last look. Fix: end of
  shot list 1. Cost S. New words need the owner's yes.

**P17. People and bikes swap by popping.** `road_friend.gd:600-634`. He is on the bike, next frame he stands beside another bike. The clips
  `bike_mount` and `bike_dismount` (1.9 s each) are in every human model and never played [V]. Fix: play them for Arman first (he gets on or
  off about eight times in chapter 1). Cost M.

**P18. The cashier: light and Arman.** `cashier_scare.gd:208-214`, `riverside_story.gd:823-830`. Fix: lamps stay at 12 % while he is black and come back
  with the face, one tube after another. Arman jumps back, bumps the cooler, raises his free hand, lowers the camcorder. Cost S.

**P19. Solo deaths by a fall or by fear are only a fade.** `death_director.gd:275-296`. Fix: fall: keep the eyes for 0.7 s looking up at the bridge edge,
  splash, black. Heart: tunnel, knees, side view of the floor, last beat, black. 1.5 to 2 s each. Cost S.

**P20. The leap has no body.** `steppe_chase.gd:445-470`. She is held and moved along an arc 14 m high. Fix: legs gathered, then spread before landing; shadow
  over the road; the rider's view is pushed up 6 degrees for 0.4 s (the owner's script asks for a small jerk upward; it also asks for a much
  lower flight, +3.5 m). Cost M.

### Polish

- **P21. Storm from a clear sky.** `farm_finale.gd:16`. The truck needs about 4 s from the gate to the place where it dies, the storm 7 s. Let far
  thunder and rising clouds begin with the first starter try; `Storm.ease_to` can already do it. Cost S.
- **P22. No weight in the ramming.** `rammed_gate.gd:107-119`. Add trauma 0.5, 0.7, 0.9, the driver's head forward, dust from the lintel, a chain link
  hitting the windscreen on the last hit. Cost S.
- **P23. The first scene cannot be skipped** by a team that starts again (25 to 46 s). Let all hold Space, as on the tape. Cost S.
- **P24. Cards.** "Evening" comes after "21:40", so time seems to run back; "Again." is shown on the first death; the title says "The Station", the story
  bible says "The beginning". Cost S. Owner decides the words. My suggestion: a second clock, "23:10", in the same corner.
- **P25. The kill leaves the eyes at once.** `kill_camera.gd:9`. Hold the first person for the first 0.8 s (claws close on your own chest), then a hard cut
  outside on the wrench. A cut hides more and costs less than a flying camera. Cost S.
- **P26. The arrival title** covers the escape under the fence (`farmstead_story.gd:180`). Hold it until the bell has rung behind them. Cost S.

---

## 4. The five scenes to re-make first

Build a small kit first (about 1 to 2 days, used by all five):

| Tool | What it is | Exists today |
|---|---|---|
| **Gaze** | `LookLock` with a soft mode: eases in and out, the mouse can win, each player's own condition (near enough, not in danger). Hard mode only for the cow reveal. A setting "guided view: on / weak / off" | `look_lock.gd`, hard mode only |
| **Quiet HUD** | curtain that leaves speech; queue for checkpoint and objective lines | `hud_curtain.gd` |
| **Acting** | speech moves the speaker's body, heads turn, Arman can point and flinch | clips and `HeadLook` exist |
| **Eyelids** | shut and open, for sleep, waking, the steppe opening | `shut` in the dream's screen shader |
| **Film strip check** | one command that records a scene and gives 12 frames for review | `tools/capture_cutscene.gd` still loads the retired chapter 1 and has to be pointed at the new levels |

Rule for all five: a **soft** pull in play, never a stolen camera while somebody can die.

### Shot list 1. Cow versus farmer (live, from the seats, ~15 s + drive)

Stays live, as the owner decided. Bring him nearer: `NEARER` 0.33 to 0.55, so he is caught 9.7 m from the truck instead of 14.4 m, and she stands up at
about 8.5 m. With the view narrowed to 50 degrees she fills about 40 % of the height instead of about 17 % [C].

| Time | Picture | Acting | Sound, light |
|---|---|---|---|
| before | far lightning since the first starter try, clouds closing | | thunder every 20 to 30 s, nearer each time |
| 0.0 | dashboard dies, headlights sink to a third | driver's hand on the key | rain on the roof is suddenly loud |
| 1.2 | eyes stay in front: two coughs | | his roar far behind, then running boots in mud |
| 2.0 | soft pull back to `marker_exit_look_back`, view 75 to 50 | passengers' heads turn too | line "Look behind us!" |
| 2.5 to 8.0 | only a swinging lantern at 45 m, growing | he runs from where he really stood in the gate, no jump | lightning at 5.5 shows all of him, 3.2 m tall |
| 8.0 to 9.0 | he is 9 m away, slows, lifts the lantern to see who is in there | he looks **at you** | rain and music sink: one second of near silence |
| 9.0 | corn on the left bursts, she crosses the frame and hits him out of the middle | the lantern flies, lands, keeps burning | one heavy blow |
| 10.0 to 12.6 | **the held shot**: she lifts him over the burning lantern, black shapes against fire | he fights, then hangs | his voice, her breath, nothing else |
| 12.6 | tear, everything dark between two flashes | | wet crack, bell |
| 13.8 | bolt, white: she stands on two legs and turns her head to the truck | one full second without movement | thunder with the light |
| 14.8 | gaze let go, headlights jump back onto the road | engine catches **because** the picture needs to leave, not before | starter, engine |
| drive | she is never seen walking: each flash she is some metres nearer | patience stays 9 s | |
| end | last flash in the rear window: a tall figure on the track, not running | one short line | thunder cuts to black, two rattles, breathing |

Solo: the same; the pull is what saves a lone driver, who now misses all of it. Four: the bed seats 4 and 5 already face back and get the best view.
Missing art: a pose "lifts the lantern and looks", a standing S4 that turns only its head. Cost M.

### Shot list 2. The cow transforms (7.5 s, then the stalk)

Trick of the edit: the light goes out in the middle, so nobody has to believe legs growing in 1.8 s, and she can be nearer when it returns.

| Time | Picture | Acting | Sound, light |
|---|---|---|---|
| 0.0 | HUD gone, speech stays | | wind and insects stop **0.6 s before** the moo |
| 0.6 to 1.8 | eyes turn, slow start and slow end, view 75 to 40 | | one moo |
| 1.8 to 4.0 | wide and lonely: a small, ordinary cow walks into the cone at 26 m and stops | chews, one ear moves | hooves on asphalt, bell once; whisper "is that just a cow?" |
| 4.0 to 4.8 | view to 32 | she stops chewing; the head lifts, a little too high | the lamp begins to buzz |
| 4.8 to 5.8 | **black road** | | bones, three cracks, then steps that are not four hooves |
| 5.8 to 6.8 | three short flickers, each a new picture: claws out of the back; body in the air; full height, **18 m**, head down | no movement inside a flicker, only between them | flicker 0.2 s, dark 0.25 s |
| 6.8 to 7.6 | light stays: hold the whole shape 0.8 s | she looks at the nearest player | roar, the lamp bursts, only the red glow on her is left |
| 7.6 | control back, view back in 0.5 s | "GET ON THE BIKES!" | thunder of legs has not begun |
| to 14 s | she **stalks** instead of standing: 0.6 m/s, stops to scream every 5 s | nobody can be taken before the head start is over | each step heard |

At 18 m and 32 degrees she fills more than half of the height [C]. Works the same for one and four; everybody is already on foot and within 9 m of the bikes.
Risk: the chase numbers start from her place, so `SteppeChase` needs its distance checked again. Cost M.

### Shot list 3. Goodbye, scream, find, tape (one scene in four parts)

**A. Goodbye.** Thorns: handlebar jerks once for each wheel, hiss, bikes sag. Arman says the whole line standing, to the nearest player. Then the clip: turn, wave, look
back (4.8 s at 1.0 m/s). At the edge of the fog he stops, turns the camcorder to them for a second: **this shot is on the tape later**. Then only his lamp in the fog, and
his humming. The scream already waits until he is in place (`steppe_story.gd:376`), so the slower leaving is safe; check it against the 6 s repair.

**B. Scream, 5 s.** Soft pull to the tree. We never see him, only his light: the glow jerks up, the beam sweeps through the fog over the players' faces, falls, lies low, flickers.
The owner's rule holds: his death is not shown. After the cut voice: 3 s of nothing, no HUD line.

**C. Find.** One light tells the order. The fallen camcorder already lies with its lamp on and already looks at the place where he stood. Lay the things in its beam: backpack, jacket,
blood, bushes, each farther and darker. The line comes when somebody **looks** at the blood, not at 5.5 m. The banner comes only if nobody has found the camera after 12 s. Real models
for the jacket and a decal that soaks into the grass instead of the flat shapes.

**D. Tape, 20 to 22 s instead of 28.**

| Time | Picture | Sound |
|---|---|---|
| 0 to 4 | the ride, happy, 4 to 6 frames a second | motor of the tape, laughter as blips |
| 4 to 7 | they mend the bikes, somebody waves: the goodbye shot | "One minute" |
| 7 to 11 | fog, trunk, focus hunting | he hums; an even whistle **answers in the same rhythm**; he stops humming, the whistle goes on |
| 11 to 13 | the camera turns round slowly: fog only | whistle stops |
| 13 | jerk, sky, grass | cry, blow |
| 13 to 19 | grass on its side. At 15 the stalks bend from something that passes; at 17 the light of a lantern slides over the grass and is gone | cloth dragged, quick steps |
| 19 to 21 | nothing. The focus settles on his empty sleeve | wind, click, STOP |

The part after the fall can be rendered live on each machine from the place of the lens at 12 to 15 frames a second: it needs no pictures over the network. Show the skip hint only
after somebody presses a key. **Owner's yes needed:** the lantern light in the grass (it names the farmer earlier than now), and the date on the tape.
Cost M for all four parts together.

### Shot list 4. The bridge

| Time | Picture | Acting | Sound, light |
|---|---|---|---|
| at the tip | Arman stops, arm out: "wait" | leans over the edge | creak, one stone falls, counts two seconds to the water |
| all on it | deck shivers, dust runs in lines | he looks back, not ahead | bolts pop one after another, nearer and nearer |
| 0.0 | soft pull back to `marker_bridge_collapse_look` for 0.8 s: the pier folds | | low groan |
| 0.8 | let go, deck drops 2 m | "MOVE!", he waves them past and runs last but one | crash, sparks, the weak moon |
| run | tilted deck, planks hit behind them | | steps and metal |
| last one over + 1 s | feet held, soft pull to the gap (`GAP_AT`), view 75 to 55, 3.5 s | they stand where they stopped | near end slips; pieces go from their feet outwards, the last three slower (0.17 s to 0.45 s) |
| then | hold the empty gap 1.5 s | hands on knees | only water; one last piece falls late |
| after | the three lines, spoken with bodies; he remembers the camcorder | he films, walks sideways along the edge | beep |

Solo: "Arman?! You okay?!" works as it is. Four: nobody is in danger in this moment, so holding the feet is fair; whoever lies dead watches through a friend. Cost S
for the two pulls and the timing, M with the acting.

### Shot list 5. The man with the sack (~45 s, cannot be missed)

| Time | Picture | Acting | Sound, light |
|---|---|---|---|
| trigger | as now | | the crickets stop; the garage lamp dips once |
| 0 to 8 | inside the garage nothing is seen yet | | the whistle, far, at normal level; the player says the tape line |
| 8 to 14 | **light first**: stripes of lantern light come through the gaps of the wall and wander over the truck and over the players | | boots, something heavy |
| 14 | soft pull to the back door, only for those inside and not in the cab | | |
| 14 to 20 | he crosses the doorway 7 m away, first time whole: 3.2 m, lantern, sack | stops, shifts the load; a sleeve slides out and he tucks it back | whistle stops when he stops |
| 20 to 23 | he turns his head to the garage. Three seconds | nobody dares to move | breath, lantern squeaks |
| 23 | goes on, whistles from the same note | | |
| to 45 | into the barn, door shuts behind him | later he comes **out of that door** without the sack | thud, bolt |

Seen by him only below 4 m or with a light on. If he sees somebody the sack **falls** as a real thing, stays there, and he runs from that very place. **Owner's yes needed:** the sleeve
(his yellow jacket would say who is in it; the body now lies in the cowshed, not in the barn). Cost M.

---

## 5. The next three, short

**Everybody taken and the basement (M).**
1. Lamp dies. 2.5 s of dark: the starter clicks, lantern light under the gate, all the way round the building.
2. The catch stays as it is. Give the bolting back to the player: sleep starts at the end of `SHUT`, not at its beginning. 1.2 s of him outside the bars, then the eyelids, then the dream.
3. The dream of this moment is shorter (45 s at most): in solo it can be the third dream in a row.
4. Waking together: the first who wakes sets the others' wake pressure, all are awake within about 10 s.
5. The shared shot, seen from all four cages: a bulb, a drip, a bell. He crawls past on all fours, gaunt, keys ringing on his back, looks into one cage, goes into the hole. 6 s. Now everybody
   knows the goal without a text.

**Cashier (S).** P18, and turn the heads of all in the shop to the toilet door by a soft pull for 0.7 s: today only those who reached the exit are turned to him.

**Death loop (M).** P6, P12, P19, P25 together: first death long, later ones short, one body, retry in the saddle.

---

## 6. What works well: keep it

- The 21:40 cut: a sentence broken by the beep, black at once, a clock, night, already rolling.
- The change from the steppe to the farm without a loading screen.
- The farmer's catch in first person, and the 2.7 s of the third catch.
- The leap over the riders' heads, with cows thrown by real physics. Its arc passes through the view of somebody who simply rides on.
- The tape made from what the camcorder really saw.
- Arman turns his camcorder to each player who is there, by name.
- The builders' fence: a short, honest action with a hand that holds what it moves.
- Same seconds on every machine, late joiners, away-from-keyboard players: solved.
- Live finale with a consequence: nine seconds of staring are deadly.

## 7. How much of this is cheap

One short round (all S, three or four days together) already changes the impression: P3, P4, P7, P12, P13, P15, P16, P18, P21 to P26, plus steps and voice for the farmer's last run. The five
shot lists with the kit are about two to three weeks of Claude work. I would do the kit and lists 1 and 4 first: the bridge is the cheapest win, the finale the most important one.

## 8. Corrections to older documents

- `docs/CUTSCENES.md`, table in section 1, describes the retired five-chapter story. Only its section 4 (the live finale) is about the present game.
- `docs/research/GENRE_ANALYSIS.md` says a scene of the last death was not found: it exists now (`death_scene.gd`).
- `docs/research/FUN_PASS.md` asks for the tape to show the happy ride: that is built. What is still missing is movement in the picture and a goodbye.

## 9. Optional questions to the owner

1. May a lantern's light pass over the grass at the end of the tape?
2. May a sleeve slip out of the sack?
3. "Evening" after "21:40": change to a second clock, for example 23:10?
4. Shorter kill film after the first time, and a key to skip it?
5. May two or three short new lines be written (end of chapter 2, muffled words in the toilet)?
6. The date 1998 on the tape: keep the joke, or set 2006?

## 10. Not checked

- I did not run the game. No scene was watched in motion; four or five statements marked [G] need a look.
- Sounds: levels, taste, whether the farmer's roar carries through the rain.
- Loading times on the target laptop, so the real length of the "Evening" cut and of a restart is unknown.
- Two or more real computers: whether a soft pull feels the same with delay.
- Whether the flat black cashier in full light really looks like a fault, and how the cow looks in the leap.
- Chapters 3 and 4.
