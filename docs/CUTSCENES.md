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

## 4. End of chapter 2: the cow kills and eats the farmer (2026-12-22)

Owner's request: as the team drives the pickup out of the farm, the cow on huge tentacles walks in, fights the giant
farmer, kills him, eats him whole from the feet to the head and turns into her stage 4 body.

* Scene `f2_cow_vs_farmer` (`FarmsteadScenes.COW_VS_FARMER`), 33.5 s, takes the camera, skippable (every player holds
  Space). `FarmsteadStory._finish` plays it instead of the plain fade `f2_to_village`, then the chapter completes as before.
  Without scenes (tests, tools) the chapter completes at once, as before.
* Network: only the id and two positions (gate, truck) go over the wire; every peer builds the same steps and spawns the
  same figures, which pose themselves from the scene's clock (`CowFarmerBeats` is pure time -> pose).
* The real farmer (`Farmer`) and the corn cow (`Zorka`) are hidden and the farmer's processing stops at the first frame;
  those steps also run on skip, so he stays dead.
* Figures (`CowFarmerFight`, a prop kind chapters register with `CutsceneProps.register_kind`): her S3 spider body at
  2x size with its own short legs hidden, carried by four `FleshTentacle` legs (11 m) stepping in diagonal pairs, and two
  flesh arms (12 m). The farmer is the real giant rig (`FarmsteadFarmer.dress`, `GiantStride`) with his lantern.
* Beats: 0 s he stands in the gate with the lantern up, a bell; 3 s she comes out of the dark; 8 s she steps over the
  fence; 10 s he roars, runs, grabs a leg and drags her; 12.45 s an arm throws him across the yard, the lantern lands
  in the gateway still burning; 14.3 s he comes again, two arms coil round him; 15 s she lifts him; 17.5 s she points her
  mouth up and swallows him feet first in three gulps (`swallow_cut.gdshader` cuts away what is inside her); 21.7 s the
  crunch; 23 s she shakes, the flesh limbs go back into her, she sinks down; 25 s red flash, scream, S4 body (1.3x);
  26.2 s seen from the road, she stands in the gate; 29 s fade, engine rattle in the dark.
* Capture: `tools/capture_cow_vs_farmer.tscn` (`--write-movie`, frame N = N / fps). Tests: `tests/test_cow_vs_farmer.gd`.

Not done or not checked:
* **Sounds are unheard** (the author cannot hear): all 25 cues and her steps reuse existing files (cow roar/growl/step
  takes, farmer roar/grunt/body_drop/choke/neck_snap, wood and metal hits, `cow_transform_1/2`). The gulps are
  `body_drop` pitched down; there is no real swallow sound. Levels and pitches need the owner's ear.
* Real two-peer run not done (offline capture only).
* S4 is drawn at 1.3x after the meal (`CowFarmerBeats.S4_SCALE`): set it to 1.0 if she must match later chapters.
* She does not reuse the `monsters` session's stage 3.5 (scaled S3 legs) because it was not committed yet; the long legs
  here are `FleshTentacle`s. When stage 3.5 lands, the four legs can be swapped for it.
* The capture level has the gate unbroken (the real run has it broken), so the last shot shows her behind the gate.
