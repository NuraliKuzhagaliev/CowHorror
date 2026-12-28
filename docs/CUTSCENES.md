# Cutscenes: the scripted scenes and the system that plays them

Sources: `SCRIPT.md` 3 to 9, `GDD.md` 2 (never show a monster in a cutscene before the players met it), 8, 15.
Everything is raw graybox: placeholder shapes, the existing Arman rig, no new art, sounds are existing placeholders.

## 1. Every scripted scene of the script and where it stands

| # | Scene (script) | Before | After |
|---|---|---|---|
| 1 | Opening card, typewriter date and Perseids (SCRIPT 3) | Only the fading `ChapterCard` ("Chapter 1") | Scene `ch1_opening`: black, the two card texts typed, fade in on the sunset road with Arman on his bike |
| 2 | 1.1 The ride, Arman's lines | In-level beat (done) | unchanged (gameplay) |
| 3 | 1.2 Camp, Arman's blanket | In-level beat (done) | unchanged |
| 4 | 1.3 Arman is lost: last lines, the bell, silence | Lines on the HUD, he hides behind trees (no death shown) | Scene `ch1_arman_taken`: camera through the windbreak gap, Arman with his torch, "Somebody lost a cow", the bell, he falls (tween pose), the torch lies in the grass, fade. No monster is shown |
| 5 | 1.4 to 1.5 Search, phone, ridge silhouette | In-level (done) | unchanged |
| 6 | 1.6 Night ride, arrival, "Fade, Chapter 2" | Instant load | Scene `ch1_to_ch2`: 2.2 s fade to black (camera stays with the rider), then the chapter changes |
| 7 | Ch2 hide event (the visitor) | In-level scripted, non-lethal (done) | unchanged |
| 8 | Ch2 end, cut phone wire, ride to the farm | Instant load | Scene `ch2_to_ch3`: the same fade |
| 9 | Ch3 first sight of Zorka, bike chase, bridge crash | In-level (done); first meeting is gameplay by design | unchanged |
| 10 | Ch3 end, cows turn their heads | In-level (done) | unchanged |
| 11 | Ch4 TV advert, farmer reveal | In-level; the reveal is gameplay by design (no cutscene) | unchanged |
| 12 | Ch4 "the farm wakes up" | In-level (done) | unchanged |
| 13 | Ch5 first key turn fails, barn fire, farmer into the fire | In-level (done) | unchanged |
| 14 | Ch5 finale: the head-on hit at the bridge | In-level (done, `Ch5Finale`) | unchanged |
| 15 | Ending A "Dawn": truck, driver, the eye blinks, bell | Dawn light and a truck, 6 s, then cards | Scene `end_a`: camera work, driver and player subtitles, the eye in the slats, black, the bell (27 s) |
| 16 | Ending B "Ashes": fire glow, TV news, scorched cow on the kurgan | Fire glow, 6 s, then cards | Scene `end_b`: glow, black with the announcer's lines, the scorched cow on the kurgan against the dusk, the bell (26 s) |
| 17 | Ending C "The Truth": desk close-ups, cards, steppe under stars | Nothing (cards only) | Scene `end_c`: steppe at night under falling stars and a far bell (15 s), then the cards. The desk close-ups stay cut (GDD cut list) |
| 18 | Chapter cards (2 to 5) | `ChapterCard` (done) | unchanged |
| 19 | Credits and stats | `EndingScreen`, `CreditsScreen` (done) | unchanged |

Order deviation: SCRIPT puts the steppe shot of ending C after the epilogue cards; here it comes before them
(the ending screen is shared and shows the cards right after the 3D beat).

## 2. The system (`game/cutscene/`)

* `CutsceneScript`: a list of timed `CutsceneStep`s written with a cursor (`at()`, `wait()`, then `camera`, `camera_back`,
  `subtitle`, `sound`, `fade`, `title`, `spawn`, `npc`, `world`). Pure data. `signature()` is a text of the whole scene.
* `CutsceneRunner`: plays a script against a clock, each step once and in time order; `skip()` returns only the steps
  that must still run (world changes, figure removal).
* `CutsceneLibrary`: every scene as a pure function of its id and arguments (a few positions the host decides on).
* `CutsceneProps`: the placeholder figures (Arman rig, cow made of boxes, eye, mound, stars, ground, backdrop).
* `CutscenePlayer` (one per level, `CutscenePlayer.ensure(level)`, node name `Cutscenes` on every peer) and `CutsceneOverlay`.

Rules of the player:

* **Network:** the host calls `play(id, args)`; an authority rpc makes every peer build the same script from the same id and
  arguments and run it on its own clock. Nothing but the id and the arguments crosses the network. Players' bodies are not moved.
* **Stage:** while a scene that takes the camera runs, `input_locked` is set for all players (what each had before is
  put back), the HUD (group `hud`) is hidden, a scene camera is current, and the owner's head is drawn. A fade-only scene
  (`takes_camera = false`) leaves the player in control.
* **Skip:** only if the scene is `skippable` and EVERY connected player holds Space for 1.2 s; clients report to the host,
  the host counts and tells everybody. `force_skip()` is the host's own decision. A peer that leaves is not waited for.
* **Never kills:** the player calls no damage code. `CutscenePlayer.is_any_running()` lets other systems check; monsters
  and the death director are not wired to it (they belong to another work stream).
* **Cleanup:** `_exit_tree` (level freed), the host leaving, and `cancel()` all give back camera, HUD, input, head and
  figures; the `running_count` returns to 0.
* **Switch:** `CutscenePlayer.enabled` is false by default; `Main` turns it on (`Main.play_scenes`). A level built on its own
  (a test, a tool) has no scenes and the story runs on its own clock.
* The story waits while a scene runs (`Ch1Story.tick` returns early); `ChapterDirector.complete_chapter` for 1 and 2 and
  `ChapterDirector.finish_game` (via `Ch5Finale`) are called after the scene's `finished`.

## 3. Placeholders and open points

* Sounds: the cowbell is `assets/audio/sfx/cow_bell.wav`, the TV static and the dead line are `synth:static`.
  Nothing was heard by the author (no ears): the levels, timing and taste of all of them need the developer's listening.
* No cricket silence, no birds, no engine of the truck, no voices for the driver, the announcer or Arman's two lines.
* The announcer's TV set is a black screen with subtitles; the evidence desk of ending C is not built.
* Arman's fall is a tween of the model's rotation; there is no death animation.

## 4. End of chapter 2: live since 2026-12-22 (script of that day)

The scene of 33.5 s (`f2_cow_vs_farmer`) is gone: the team sees the end from the seats of the stalled truck, with their
own eyes. Only the plain fade `f2_to_village` is left for the moment the truck reaches the end of the track.

* Rules, host: `FarmFinale` (`game/story/farmstead/farm_finale.gd`). Out of the gate with everybody aboard: the storm
  (`Storm`, `game/rendering/storm.gd`, each peer its own). Some thirty metres on the engine dies and only coughs. The
  farmer runs up the track, stops, lifts his lantern and points at each head in the truck (`counted_now`); the rain stops
  in the air (`Storm.hush_db`); the cow bursts out of the corn and holds him up over his lantern, before the fire of its
  oil (clock 2.5 to 5.2); a bolt, she stands on two legs (S4), bends and takes the lantern (`LanternHand`, clock 7 to 7.8)
  and the engine catches at that moment. She follows the truck with it (`follow`), 14 m behind at the nearest, unlit but
  for the lightning, whistling. Eyes are drawn back to him twice (`FarmFinale.EYES`, `LookLock`). Nine seconds of standing
  still, or driving back to her: she is in every face at once, back to the checkpoint. At `marker_exit_end`: black, quiet,
  and `DarkLantern`: the light swings and the tune breaks off.
* Figures: `FarmFinaleShow` extends `CowFarmerFight` and plays the best seconds of `CowFarmerBeats` at its own pace
  (`BEATS`: this clock -> second of the long choreography). Every peer plays it by its own clock from one RPC.
* Pictures: `tools/farmer/capture_farm_story.tscn` (cases `end_driver`, `end_near`, `end_drive`, `dark`) and
  `tools/farmer/capture_finale.tscn` (`view=back|own|side`, `rush=SECOND`). Tests: `tests/test_farm_finale.gd`,
  the figures alone `tests/test_cow_vs_farmer.gd`.
* The sounds are unheard by whoever wrote it and need the owner's ear.
