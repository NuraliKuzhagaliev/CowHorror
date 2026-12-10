# CowHorror — Roadmap

Version 1.0 · 2026-12-10 · Stages are ordered to **reduce risk first**: networking, voice and AI come before content and polish, and the chapters aren't built in story order. The scope labels ([MVP], [MUST], [SHOULD], [LATER]) come from `GDD.md` §17.

---

## How to use this roadmap

- **One task = one working session** (about 2–3 hours). Your answer A2 ("as needed") means some sessions run longer; that's fine.
- **Every session follows the same steps:**
  1. You tell me which task we're on. I read `PROJECT_CONTEXT.md` and the task.
  2. I give exact steps: what to click and which file to create. I write the code in small pieces.
  3. You run it (F5 in Godot) and tell me what you see.
  4. We check the task's result. If it works, we commit to Git.
  5. At the end of a stage, an independent reviewer agent checks the work, and I update `PROJECT_CONTEXT.md`.
- **If a check fails, send me:**
  1. what you expected and what you saw;
  2. the red errors from Godot's **Debugger > Errors** tab and the **Output** panel (copy the text);
  3. a screenshot if it's visual.

  Don't try random fixes; we find the cause together. If the same thing fails twice, we stop and rethink the approach.
- **Session estimates are honest guesses.** After Stage 2 and Stage 7 we compare them with reality and re-plan.
- **Your brief's stages map to ours like this:** your first stage (project setup + player) = our Stage 0 + Stage 1; your second stage (networking for 1–4) = our Stage 2.
- **From Stage 11 on, tasks are listed as small bundles with a session count.** At the start of each of those stages I split every bundle into single-session tasks; by then we know our real speed, so the split is more accurate.
- **Art and voice estimates are the least certain** (your modeling skill is 1 and rigging 0). Expect them to take up to 1.5–2× longer; the cut list in `GDD.md` §17.5 says what goes first.

## Timeline at a glance

Assumes 20+ h/week, about 7 sessions a week, plus about 30% buffer for learning, bugs and life. Starts the week of 14 Dec 2026.

| Stage | Name | Sessions | Target finish |
|---|---|---|---|
| 0 | Tools and project setup | 6 | Dec 2026 |
| 1 | Player controller and low-res view | 11 | Jan 2027 |
| 2 | Networking for 1–4 players (direct IP) | 16 | Jan 2027 |
| 3 | Steam connection and voice chat | 10 | Feb 2027 |
| 4 | Core gameplay systems | 23 | Mar 2027 |
| 5 | Cow AI, herd, Director | 18 | Apr 2027 |
| 6 | Vertical slice "Barn — East Wing" | 26 | May 2027 |
| 7 | **MVP playtests → GO / NO-GO gate** | 6 | **Jun 2027** |
| 8 | Vehicles (arcade first, physics attempt) | 14 | Jun 2027 |
| 9 | Farmer AI and two-monster Director | 14 | Jul 2027 |
| 10 | Characters and creatures (art) | 28 | Aug 2027 |
| 11 | Chapter 4 — The Barn (full) | 42 | Oct 2027 |
| 12 | Chapter 3 — The Hunt | 18 | Nov 2027 |
| 13 | **Steam store page ("Coming Soon")** | 10 | **Nov 2027** |
| 14 | Chapter 5 — The Escape + endings | 24 | Jan 2028 |
| 15 | Chapters 1 and 2 | 28 | Feb 2028 |
| 16 | Story, voice recording, localization | 22 | Mar 2028 |
| 17 | Menus, settings, accessibility, gamepad | 14 | Apr 2028 |
| 18 | Alpha: whole-game balance and polish | 14 | Apr 2028 |
| 19 | Beta: Steam Playtest, optimisation, bugs | 24 | Jun 2028 |
| 20 | Release preparation and launch | 10 | **Release window: Jul–Sep 2028** |
| 21 | After launch | — | ongoing |

**Ongoing tracks:**
- **Backups:** the project is backed up by pushing to GitHub. `art_source` / `audio_source`: no separate backup (developer's decision, 2026-12-10). If the disk fails, the editable originals are lost, but the game-ready exports survive on GitHub. Revisit when art work starts (Stage 6).
- **Short clips:** one every 1–2 weeks, from Stage 6.
- **License table:** a row added before each new asset, from Stage 0.
- **PROJECT_CONTEXT.md:** updated at the end of every stage.

---

## Stage 0 — Tools and project setup (6 sessions)

**Goal:** a clean, backed-up Godot project in `D:\CowHorror` and a tested art pipeline.

**Tasks**
- **0.1 Install and check the tools.**
  - **Godot 4.7.2 Standard, Windows 64-bit** from godotengine.org/download/archive (not .NET). The engine can live anywhere, for example `D:\Tools\Godot_4.7.2\`; only project files must be in `D:\CowHorror`.
  - **Git for Windows** (it includes Git LFS): in the installer, keep the defaults.
  - Check that Blender and Krita open.
  - Check: in PowerShell, `git --version` and `git lfs version` both print a version.
- **0.2 Create the project.**
  - Godot Project Manager → **Create** → Project Path `D:\CowHorror` (Godot warns that the folder isn't empty because `docs` is there; that's okay) → Renderer **Forward+** → Version control: **Git** → Create.
  - Add empty `.gdignore` files to `docs\`, `art_source\`, `audio_source\` and `builds\`.
  - Create the folder tree from `TECH_ARCHITECTURE.md` §2.
- **0.3 Project settings.**
  - Typed-code warnings (`TECH_ARCHITECTURE.md` §1).
  - Physics: tick rate 60 and Physics Interpolation on.
  - Window size 1280×720 for development.
  - Every input action from `MOVEMENT_CONTROLS.md` §12, with keyboard keys only for now.
- **0.4 Git and GitHub.**
  - Write `.gitignore` and `.gitattributes` (LFS patterns) together.
  - Make the first commit.
  - Create a **private** repository on github.com, connect it and push.
- **0.5 Quality tools.**
  - Install GUT 9.7.1 from the AssetLib tab and run its sample test from the GUT panel.
  - Check the GUT command-line run.
  - Optional: Python + `pip install "gdtoolkit==4.*"`; test `gdformat` on one script.
  - Write the project `README.md` (how to run it, the folders, the architecture in 10 lines).
- **0.6 Pipeline test.**
  - In Blender: a 1 m cube with a bevel → export `.glb` to `assets\models\props\`.
  - In Krita: a 64×64 texture → `assets\textures\props\`.
  - In Godot: set import Lossless and mipmaps on, and the material's texture filter to Nearest Mipmap (Godot 4 sets the filter on the material, not on import); put the cube in a test scene with the texture.
  - Download the PT Sans, PT Mono and Caveat fonts and check that Russian text shows correctly in a Label.

**Done when (what you should see)**
- Godot opens the project with **0 errors** in the Output panel.
- Pressing F5 shows the textured cube with **sharp, square pixels**.
- A Label shows "Привет, Zorka!" correctly.
- The GUT sample test turns green.
- On github.com you see the project files, and `docs` is **not** visible in Godot's FileSystem dock.

**You provide:** about 1 hour of installs and a GitHub login.

**Risks:**
- Git LFS isn't set up before the first binary is committed. Fix: create `.gitattributes` before adding any image or model.
- gdtoolkit may not support 4.7 syntax. Then we skip it (it's optional).

---

## Stage 1 — Player controller and low-res view (11 sessions)

**Goal:** solo first-person movement that feels good, seen through the low-resolution view. The full PS1 shader and fog come in Stage 6, after networking.

**Tasks**
1. **Sandbox level.** A grey-box room built with CSG: floor, walls, stairs, 30° and 50° ramps, a low ceiling, a 1.2 m ledge, a door frame and a dark corridor.
2. **Player scene.** Capsule, head, camera, mouse look and walking (`MOVEMENT_CONTROLS.md` §1–2).
3. **Sprint and stamina,** plus the exhausted state and breathing placeholder sounds. Write a unit test for the stamina maths.
4. **Crouch and jump.** Crouch works as toggle or hold, with a ceiling check.
5. **Camera feel.** Head bob, FOV, a camera-shake helper, and a `Settings` autoload stub.
6. **Flashlight.** A SpotLight3D with shadows, battery drain, low-battery flicker and a test "monster near" flicker.
7. **Interactor.** A raycast, the prompt label, and a test Interactable (a switch that turns a lamp on and off).
8. **Doors.** Open/close by tapping, slam when sprinting into them, and locked doors with a message.
9. **Climb action** on marked ledges.
10. **Low-res view v1.** SubViewport + container (640×360, integer shrink, Nearest), with `audio_listener_enable_3d` on so 3D sound works inside it. This decides the scene structure that networking builds on.
11. **Wrap-up.** Clean up the code, run the tests, independent review, commit, update `PROJECT_CONTEXT.md`.

**Done when**
- You walk, sprint (stamina runs out in about 7 s), crouch under the low ceiling and climb the ledge.
- The flashlight casts moving shadows.
- Doors open with E.
- The picture is low-res with sharp square pixels, and a test sound placed in the room is heard from the right direction.
- The FPS counter shows 120+ on your PC.

**You provide:** playtime and feel feedback ("too fast", "too floaty").

**Risks:**
- 3D audio may not play inside a SubViewport until its listener setting is on. Test it in task 10.

---

## Stage 2 — Networking for 1–4 players, direct IP (16 sessions)

**Goal:** up to 4 players can join, move together and open doors together, all on the same code as solo.

**Tasks**
1. **`Main` scene structure** (World, the three spawners, UI) plus the `Game` state-machine skeleton.
2. **`Net` autoload.** Offline / ENet host / ENet join, and a development menu (Host, Join IP). Set up **Debug > Customize Run Instances** to start 2–4 windows with `--host` / `--join`.
3. **Player registry and lobby UI.** 4 slots, character pick, Ready, Start (host only).
4. **PlayerSpawner.** Authority in `_enter_tree`; the camera only for the owner; a visible body for others (capsule placeholder).
5. **Movement sync** and the `NetInterpolator` (100 ms buffer). Compare it with raw snapping to see why we interpolate.
6. **Remote animation state.** A placeholder Mixamo test character, or bobbing.
7. **Flashlight sync** (on/off and aim) and the rule that remote flashlights cast shadows only within 20 m.
8. **Networked interaction.** `request_interact`, host validation, doors synced for everyone.
9. **Level loading handshake** with a loading screen. Switch between 2 sandbox levels with everyone connected.
10. **Disconnects.** A client leaves, the host leaves, refuse joining after Start, refuse a 5th player. Show messages.
11. **ENet timeouts, ping display,** and the F3 debug overlay v1.
12. **Internet test** with a friend through **Radmin VPN**, then fix what breaks.
13. **4-player test:** 4 windows on your PC + friends.
14. **Wrap-up:** registry tests, cleanup, review, docs.
15–16. **Buffer** for fixes.

**Done when**
- 4 windows on your PC all see each other walk smoothly, with no teleport jitter.
- A door opened by one player opens for all.
- A friend joins over Radmin VPN and plays 15 minutes without disconnecting.
- Closing a client window → the others continue. Closing the host → clients return to the menu with a message.
- No red errors in the Debugger.

**You provide:** 1–2 friends with Radmin VPN installed, for about 1 hour.

**Risks:**
- "Node not found" errors from mismatched names or authority. Follow the rules in `TECH_ARCHITECTURE.md` §5 strictly.
- The first internet tests may show jitter. Fix: tune the interpolation delay.

**Re-estimate:** after this stage we compare the planned and real session counts and update the timeline.

---

## Stage 3 — Steam connection and voice chat (10 sessions)

**Goal:** friends join through Steam invites (no IP, no port forwarding), and you hear each other in 3D.

**Tasks**
1. **Install GodotSteam GDExtension v4.24+** (Codeberg or AssetLib).
   - Check that the `SteamMultiplayerPeer` class exists.
   - Put `steam_appid.txt` (480) in the project folder for development, and write the `SteamService` start-up.
   - **Test the Steam overlay (Shift+Tab) with Direct3D 12 and Vulkan;** if D3D12 fails, switch to Vulkan.
2. **Steam lobby.** Friends-only, maximum 4, lobby data key "cowhorror", the overlay invite dialog, the `join_requested` signal and `+connect_lobby` handling. Add an in-game "Invite friends" list as a backup for the overlay.
3. **Steam transport in `Net`.** Lobby → game, then test with a friend over the internet.
4. **Voice spike.** Steam voice capture → RPC → decompress → AudioStreamGenerator. First goal: hear your friend (not 3D yet).
5. **3D proximity voice.** A `VoiceSpeaker` at the mouth, 10 m → 30 m fade, push-to-talk / open mic with a gate.
6. **Loudness.** RMS loudness on the host, a mic meter in settings, the mic-detection setting, and the voice → noise event (stub).
7. **Dead/alive voice routing,** tested with a debug "dead" toggle.
8. **Friend test (2–4 players).** Measure bandwidth (F3) and note choppiness. **Decide:** Steam Voice, or the TwoVoip fallback. Record the decision.
9–10. **Fixes and docs.**

**Done when**
- A friend joins from a Steam invite without typing an IP.
- Their voice comes from their character, and fades as you walk away.
- The mic meter moves when you talk.
- The overlay opens.
- The voice decision is written in `PROJECT_CONTEXT.md`.

**You provide:**
- Steam running, and friends who own nothing extra (app 480 is free test access).
- A microphone.
- Windows mic access on: *Settings > Privacy & security > Microphone > Let desktop apps access your microphone*.

**Risks:**
- Choppy voice from Steam's echo cancellation. Fix: the Steam client setting, or TwoVoip.
- The overlay may not work with D3D12. Fix: switch to Vulkan.

---

## Stage 4 — Core gameplay systems (23 sessions)

**Goal:** everything the player does except fighting monsters works, networked, in the sandbox.

**Tasks**
1. **`ItemData` resources and `WorldItem`** (IN_WORLD / HELD / CONSUMED), networked.
2. **Inventory:** 4 slots, selecting, held visuals for teammates, unit tests.
3. **Drop and throw:** host physics, landing noise.
4. **Heavy items:** two-hand carry, speed penalty, and two-person carry.
5. **Footsteps and `NoiseSystem`** (2 sessions): floor surface metadata, CC0 placeholder footstep sounds with random pitch, debug noise spheres, and footstep noise from synced movement and surface.
6. **Hiding spots:** locker, under bed, hay. Networked, plus hold breath.
7. **Interactable kinds:** HOLD, COOP_HOLD and Boost.
8. **Code lock UI** (3–4 digits), generic puzzle state, `SeedService` (codes from the seed) + tests.
9. **Notebook and reader,** plus `strings.csv` scaffolding (en/ru keys).
10. **`DialogueDirector`:** subtitles and the bark rate limiter, with placeholder voice.
11. **Checkpoints:** the `stateful` group, the snapshot, atomic JSON saving, round-trip tests.
12. **Checkpoint loading:** level reload, apply state, the Continue button, broken-save handling. Continue loads the last checkpoint.
13. **Death:** a debug kill command → first-person spectator view and switching between teammates.
14. **Doom:** the half-team rule (`GDD.md` §13.3), respawn at the next checkpoint + tests.
15. **Menus v1:** the pause menu (an overlay in co-op) and the settings menu (volumes, sensitivity, FOV, PSX toggles).
16. **Hint ladder:** timers and notebook hint lines.
17. **Tools:** the flare pistol and flares (stun interface `on_stunned`), firecrackers, bottles.
18. **Network test** of all systems with friends.
19–22. **Fixes,** tests, an independent review, docs.

**Done when** (in the sandbox with 2–4 players)
- Items can be picked up, dropped, thrown and carried by two players.
- Hiding in a locker works and others can't enter it.
- A code lock opens with the code from a note, and **a new seed changes the code**.
- Reach a checkpoint → quit → Continue → doors and items are as they were.
- With 2 players: `kill` on one → they spectate the other → doom → everyone reloads. With 4 players: the first `kill` → spectating, the second → doom.

**You provide:** playtests; reading and checking placeholder notes.

**Risks:**
- Save/restore bugs, because checkpoints touch everything. Mitigation: the round-trip unit tests and the "stateful" rule for every new object.

---

## Stage 5 — Cow AI, herd and Director (18 sessions)

**Goal:** Zorka hunts fairly and scarily in a test arena, solo and in co-op.

**Tasks**
1. **Placeholder Zorka:** import the Quaternius cow (record its license first), the AnimationTree, the base `Monster` scene.
2. **Cow navmesh layer** (agent radius 0.7, height 1.9) and patrol points.
3. **Brain state machine** skeleton and the debug label.
4. **Hearing** → Alert → Investigate (with the position error).
5. **Sight:** cone, raycasts, the lit factor, the sight meter → Chase.
6. **Chase and Charge:** straight line, recovery, attack → death flow.
7. **Search and give up;** backstage points.
8. **Bell behaviour:** rings when moving, silent when listening. Bellow and breathing.
9. **Hiding checks with cues;** the locker headbutt.
10. **Counters:** flare stun, flee, immunity; distraction lures.
11. **Target selection:** scoring with stickiness + unit tests.
12. **Director v1:** menace, the peak rule, backstage pauses, zone dispatch, scare events.
13. **Herd cows:** head look-at and the alarm moo → noise.
14. **`DifficultyTable` by player count** + tests.
15. **Network:** interpolation, animation state and sounds on clients.
16. **Friends playtest in the arena;** tune the numbers and write them into `GDD.md` §9.
17–18. **Fixes,** independent review, docs.

**Done when** (in the test arena)
- Zorka patrols, hears you sprint, goes to check, chases, and charges in straight lines that you can dodge.
- She loses you if you hide quietly, and a flare stuns her.
- In co-op she doesn't flip between targets every second.
- **After 10 minutes, testers can explain her rules out loud.**

**You provide:** 2–3 test sessions with friends and honest "was it scary or annoying" notes.

**Risks:**
- The AI feels either dumb or unfair. Mitigation: debug views + data-driven numbers + many short tests.

---

## Stage 6 — Vertical slice "Barn — East Wing" (26 sessions)

**Goal:** 15–20 minutes of real game (`GDD.md` §17.3) that looks and sounds like CowHorror.

**Tasks**
1. **Paper layout** (a top-down sketch) plus metrics: doors for players 1.0 m; barn doors for Zorka ≥ 1.6 m; ladder spots.
2. **Graybox** the east wing and part of the yard (CSG).
3. **Navmeshes,** AI zones, backstage points, hiding spots.
4. **Puzzle chain:** P7 (ear tags), P8 (hayloft), the fuse box (P11, simplified), barn gate = win.
5. **Checkpoint** and the slice start/end screens.
6. **First graybox playtest** (solo + 2 players) → fix the flow.
6a. **`psx_lit` shader v1:** vertex snapping, UV-only affine warp, nearest-mipmap filtering, global parameters. Check that flashlight shadows still look right; skip snapping in the shadow pass if they don't.
6b. **Atmosphere:** environment, volumetric fog, the dither post shader v1 and the LUT slot. Measure FPS with fog on and off.
7. **Art:** the Krita palette file + texture set 1 (wood, whitewash, hay, concrete, metal).
8. **Barn modular kit in Blender** (walls, stalls, beams, doors). I guide you step by step.
9. **Replace the graybox** with kit pieces.
10. **Props pass:** Quaternius/Kenney/own props, restyled (license rows added first).
11. **Lighting pass:** light through board gaps, lamps; tune the fog.
12. **Post-processing tuning:** dither, grain, LUT grade.
13. **Zorka restyle v1:** reshape plus a 256 px texture (Blender + Krita).
14. **Audio:** ambience, reverb zones (set `area_mask` = 1), footsteps per surface.
15. **Zorka sounds v1:** record or design the bell, breathing and bellow in Audacity.
16. **Music:** the drone + chase layer, `AudioService` tension link.
17. **Minimal main menu** (Solo, Host, Join through Steam, Settings, Quit) and lobby polish.
18. **Performance pass** and the graphics presets.
19. **Full slice run solo** → fixes.
20. **Full slice run with 4 players over Steam** → fixes.
21. **Record the first short clip** with OBS for social media (the marketing habit starts here).
22–24. **Buffer,** independent review, docs.

**Done when**
- You can play the slice from the start to "power on, gate open" in 15–20 minutes, solo and with friends over Steam.
- It looks clearly PS1-like.
- 60+ fps.
- No bug blocks the way to the end.

**You provide:**
- Blender modeling sessions (guided).
- Krita textures.
- A cowbell recording, if you can get a real bell (otherwise we use CC0).
- Your first music drone.

**Risks:**
- The art takes longer than planned. Mitigation: use CC0 props more and model less; the gate judges fear and fun, not prettiness.
- Vertex snapping can glitch shadows. Fix: skip snapping in the shadow pass, or reduce it.
- Volumetric fog may ghost behind the flashlight. Fix: lower temporal reprojection.

---

## Stage 7 — MVP playtests → GO / NO-GO gate (6 sessions)

**Goal:** find out, with real players, whether the game is scary, fun and works in co-op.

**Tasks**
1. **Prepare.** A playtest plan, a short questionnaire (a free Google Form), and a list of what to watch: where people get stuck, die, laugh or say "nope".
2–5. **At least 6 sessions:** 2 solo, 2 duo, 2 with 3–4 players. Friends first, plus 1–2 strangers from a horror or indie Discord if possible. Record them with OBS if testers agree.
6. **Analyse and decide.**
   - **GO:** continue as planned.
   - **ADJUST:** change named mechanics and then continue.
   - **RETHINK:** a bigger change, discussed together.

   Update `GDD.md`, this roadmap and the timeline.

**Done when:** the gate criteria in `GDD.md` §17.3 are met, **or** a written decision on what changes is in `PROJECT_CONTEXT.md`.

**You provide:** testers and time to watch them. Don't help them while they play.

**Risks:**
- Friends are too polite. Mitigation: watch behaviour, not only answers (do they lean in? do they want "one more try"?).

---

## Stage 8 — Vehicles: arcade first, then a physics attempt (14 sessions)

**Goal:** bikes for 4 and a car for 4 that work over the network. **Decide arcade vs physics using measured results.**

**Tasks**
1. **Arcade bike** (kinematic): feel, lean visuals, crash rule.
2. **Networked bike:** driver authority, interpolation, get on/off.
3. **Arcade car:** 4 seats, seat-request RPCs, authority transfer on all peers.
4. **Passengers attached locally;** throwing from the window; network test.
5–7. **Physics car attempt** (`VehicleBody3D` on Jolt): 3 sessions.
8–9. **Physics bike attempt** (a stabilised custom body): 2 sessions.
10. **Network test of both versions with friends,** with simulated lag (the "clumsy" tool).
11. **Decision.** Physics wins only if:
    - passengers see **no visible stutter at 100 ms ping**;
    - testers rate driving at least as good as arcade;
    - there are **no tipping or stuck bugs in a 20-minute test**.

    Otherwise ship arcade. Record the decision in `PROJECT_CONTEXT.md` and `MOVEMENT_CONTROLS.md` §10.
12. **Car chase prototype:** Zorka speed matching, rams, car health.
13–14. **Fixes and docs.**

**Done when**
- 4 players ride bikes together.
- All 4 fit in the car, and the passengers see smooth movement.
- The decision is recorded.

**You provide:** 2 friend test sessions; your opinion on how driving feels.

**Risks:** high. This is the riskiest feature (research 01 §5). **The arcade version guarantees the game ships either way.**

---

## Stage 9 — Farmer AI and the two-monster Director (14 sessions)

**Goal:** the farmer works, and the two monsters never feel unfair together.

**Tasks**
1. **Placeholder farmer** (a scaled capsule or a rough MPFB body) and the farmer navmesh layer.
2. **Brain reuse with farmer stats:** sight first, stalk, hurry, lunge, memory.
3. **Doors:** open, duck under the frame (slow), break locked doors.
4. **Hiding checks with cues;** escalation counters.
5. **Light lure** (hand flares) and the flare stun reaction.
6. **Audio:** footsteps, breathing, humming placeholder.
7. **Two-monster Director:** hunter token, the no-pincer check, zones.
8. **Doom sequence** with both monsters.
9–10. **Arena tests** (2 monsters) with friends; tune.
11–14. **Fixes,** independent review, docs.

**Done when**
- In one arena both monsters are active but **never chase at the same moment**.
- The farmer feels slow but terrifying.
- Testers call it fair.

**Parallel admin task for you (important):**
1. **Confirm your Steam payout route** (country, bank account that accepts USD SWIFT, tax status). See `RISKS_BUDGET.md` §2.
2. Then **pay the $100 Steam Direct fee** and start onboarding. It can take 30–60 days, and Valve is slower than usual right now.

**Risks:**
- Two monsters double the tuning work. Mitigation: they share the `Brain` code and the Director enforces "one hunter".

---

## Stage 10 — Characters and creatures (28 sessions)

**Goal:** all final characters and monsters, animated, within budget. *(Low-confidence estimate: at your current skill level, art may take up to 1.5–2× longer.)*

**Tasks**
1. **Install MPFB2** in Blender (Blender Extensions) and create the first body (Timur). Guided.
2. **Timur:** low-poly clothes and hair, a 256 px texture (Krita).
3. **Rig and animate Timur:** Mixamo auto-rig (free Adobe account), download the animation set (`ART_AUDIO.md` §8), import and retarget in Godot, AnimationTree.
4–9. **Alina, Danil and Kira:** a body session and a clothes/texture session each.
10–11. **Arman:** model and animations.
12. **First-person arms:** the drillimpact pack (record the license), sleeves per character, first-person animations.
13–16. **The farmer:** body scaled to 2.5 m, sculpted bulk (beginner-level sculpting), texture, Mixamo rig, animations (`ART_AUDIO.md` §8).
17–19. **Final Zorka:** reshape, broken horn, bell, texture. Check the clips; pose any missing clips (listen, ram) by hand.
20. **Herd colour variants.**
21. **Lobby portraits,** rendered in Godot.
22. **Integration:** network animation sync test with 4 players.
23–28. **Buffer.** Art always takes longer; triangle and texture budget check; independent review.

**Done when**
- 4 different-looking characters animate correctly for their teammates (walk, run, crouch, carry, throw).
- The monsters are final.
- The budgets in `ART_AUDIO.md` §4 are met.

**You provide:** most of the modeling and texturing work, with my step-by-step guidance; a free Adobe account for Mixamo.

**Risks:**
- Your rigging skill is 0. Mitigation: Mixamo auto-rigs humans, and Zorka keeps the Quaternius skeleton.
- The farmer sculpt is hard. Mitigation: start from the MPFB "heavy" body shapes.

---

## Stage 11 — Chapter 4 "The Barn", full (42 sessions)

**Goal:** the main 65-minute chapter, complete (`GDD.md` §8, `SCRIPT.md` §6).

**Tasks** (grouped; each line is 1–4 sessions)
- **Layout and graybox (6):**
  - layout of the whole farm (barn, yard, house, cellar) with metrics (1);
  - graybox (4);
  - navmeshes, zones, backstage, hiding spots (1).
- **Puzzles (8):**
  - P7–P8 upgrades from the slice (1);
  - P9 date lock (1);
  - P10 generator, choke and cord (2);
  - P11 fuse box (1);
  - P12 hoist (1);
  - every randomized spot (2).
- **Story and scares (7):**
  - scripted events: farmer reveal, "the farm wakes up", TV, grinder (4);
  - checkpoints CP4.1–CP4.7 (1);
  - evidence E5–E7 + documents D4-1 to D4-11 placeholders (2).
- **Art and sound (13):**
  - art kits: farmhouse, cellar, yard, machinery shed (8);
  - props and gore (3);
  - lighting and fog (2).
- **Polish (8):**
  - audio: ambience, reverb, the generator and machines (3);
  - playtests and tuning (3);
  - performance (1);
  - independent review (1).

**Done when**
- The chapter can be played from the barn doors to escaping the cellar, solo and in 4-player co-op.
- First-time testers take about 55–70 minutes.
- No one gets stuck for more than 10 minutes with hints on.

**You provide:** art kits, textures, sounds and playtests.

**Risks:**
- Scope creep in the biggest level. Mitigation: graybox playtest **before** any art.

---

## Stage 12 — Chapter 3 "The Hunt" (18 sessions)

**Goal:** the first lethal chapter: the bike chase, then on foot, to the barn (`SCRIPT.md` §5).

**Tasks**
1. Layout and graybox: road, canal bridge, sunflower field, machinery yard, fence, barn approach (3).
2. Bike chase with rubber-banding and the scripted crash, reusing Stage 8 (3).
3. P5 fence and P6 barn doors (1).
4. Teaching beats: under the bridge, the sunflowers, the bell-stop hint (2).
5. Scares, E3/E4, checkpoints (2).
6. Art: sunflowers, grass, canal, combine (own model), tractor (CC BY license row) (4).
7. Audio and lighting (1).
8. Playtests (1).
9. Review (1).

**Done when:** first-time testers survive the chase on their first or second try and say the first encounter is memorable.

**You provide:** sunflower and grass art, the combine model, a bike-chase playtest with friends.

**Risks:**
- The chase is too hard or too easy. Mitigation: rubber-band values in data.

---

## Stage 13 — Steam store page, "Coming Soon" (10 sessions)

**Goal:** the page goes live about 8–10 months before launch to collect wishlists (Valve's minimum is 2 weeks; more time means more wishlists).

**Prerequisites:**
- The payout route is confirmed and the fee is paid (Stage 9).
- The **final title** is chosen (check that it's free on Steam and searchable).

**Tasks**
1. Steamworks: create the app and note the App ID; switch the project from 480 to our own ID (1).
2. **Capsule art:** key art staged in-game (posed models, fog, light) plus a logo in Krita, in all required sizes: header 920×430, small 462×174, main 1232×706, vertical 748×896, plus the library set. PG-13: no gore and no naked monster on capsules (3).
3. **At least 5 screenshots** at 1920×1080, gameplay only. Gory ones are not marked "all ages" (1).
4. **A 30-second gameplay trailer** that shows first-person co-op horror in the first seconds (2).
5. **Descriptions** in EN + RU (short and long), tags, system requirements (1).
6. **Content survey:** gore, cannibalism, non-sexual nudity → ask Valve support about the monster. AI disclosure: declare every AI-made item that ships (rule changed 2026-12-10) (1).
7. **Submit for review** at least 3 weeks before the planned date, then make it public. Plan the clip schedule (1).
8. **Test keys:** once we switch from app 480 to our own App ID, friends need keys for the unreleased game. Request test keys in Steamworks (Valve reviews key requests).

**Done when:** the Coming Soon page is public and the wishlist counter is running.

**You provide:** the title decision, capsule art work, trailer capture, Steamworks forms (your legal and tax info; I can't fill those in).

**Risks:**
- Weak capsule art kills clicks. Mitigation: try 3 versions and show them to friends.
- Valve's review backlog. Mitigation: submit early.

---

## Stage 14 — Chapter 5 "The Escape" and endings (24 sessions)

**Goal:** the escape and all three endings (`SCRIPT.md` §7, §9). Chapter 5 extends the farm level from Stage 11: one level for both chapters.

**Tasks**
1. Layout: yard to bridge, added to the farm level (2).
2. P13 battery hold-out (2).
3. Battery carry and install, car start (1).
4. P14 gate (1).
5. P15 "Ashes" option with the fire effect (3).
6. Car chase level and tuning (4).
7. Bridge finale (2).
8. Endings A/B/C: scenes, TV report, epilogue cards, truck (4).
9. Credits and stats screen, evidence tally (1).
10. Art and audio (2).
11. Playtests (1).
12. Review (1).

**Done when:**
- All 3 endings can be reached and trigger by the correct rules (C > B > A).
- The chase is tense but survivable.

**You provide:** the ending music variations, voices for the TV report and the truck driver (friends), chase playtests.

**Risks:**
- The fire effect is costly. Mitigation: simple particle fire plus light, at the PS1 level of detail.

---

## Stage 15 — Chapters 1 and 2 (28 sessions)

**Goal:** the slow-burn opening: the ride, Arman's disappearance and the empty police post (`SCRIPT.md` §3–4).

**Tasks**
- **Ch1 (11):**
  - steppe ride path and windbreak layout (2);
  - Arman's NPC bike path and camp scene (2);
  - P1 (1);
  - search, kurgan, phone UI (2);
  - scares, E1 and Arman's trip plan (D1-1) (1);
  - art: poplars, well, kurgan, sky with meteors (2);
  - audio (1).
- **Ch2 (13):**
  - police post kit and layout (3);
  - P2–P4 (2);
  - tape and radio systems (2);
  - documents D2-1 to D2-7 and evidence E2 (1);
  - the hide event (2);
  - scares, walkie-talkies [SHOULD] (2);
  - audio (1).
- **Menu and testing (4):**
  - main menu 3D scene (1);
  - playtests (2);
  - review (1).

**Done when:** a new player can go from the main menu → Ch1 → Ch2 → Ch3 without help.

**You provide:** steppe and police-post art, placeholder recordings of Arman's lines, playtesters who haven't seen the game.

**Risks:**
- The opening has about 35 minutes without real danger and may bore players. Mitigation: keep Ch1 at about 15 minutes, test the pacing, and trim beats if testers get restless.

---

## Stage 16 — Story, voice recording and localization (22 sessions)

**Goal:** the whole game in English and Russian, text and voice (about 200 lines per language; `SCRIPT.md` §1).

**Tasks**
1. Lock all English lines, barks (45 × 4) and documents (3).
2. **Write the Russian text together** (natural, not literal; ты/вы variants) (3).
3. A recording plan: actors, schedule, the line sheets per actor (1).
4. Recording sessions: you and friends, EN + RU (8).
5. Processing: clean, normalize to −16 LUFS, the radio filter for Bekov and walkie-talkies, file naming by line ID (3).
6. Import, timing and subtitle check in game (2).
7. Localization test: every key has en + ru; switch the language in game and play through (1).
8. Review (1).

**Done when:**
- The whole game can be played in English and in Russian.
- Every voiced line plays with matching subtitles.
- The unit test "all keys translated" passes.

**You provide:** voice actors (one female voice per language for Alina and Kira), a quiet room, and help with the Russian text.

**Risks:**
- Non-native English accents. Mitigation: short lines, radio filters, or a native-speaking volunteer for English barks (credited, with a consent note).

---

## Stage 17 — Menus, settings, accessibility, gamepad (14 sessions)

**Goal:** every menu and setting finished and accessible, and usable with a gamepad if we keep gamepad support (a [SHOULD]).

**Tasks**
1. Complete settings (`TECH_ARCHITECTURE.md` §14) (3).
2. Gamepad mapping and UI navigation with a gamepad [SHOULD] (3).
3. Key rebinding [SHOULD] (2).
4. Accessibility pass: the "Clean" preset, subtitle sizes, contrast check ≥ 4.5:1 (1).
5. Credits and third-party licenses screen (generated from the license table) + `THIRD_PARTY_NOTICES.txt` (1).
6. Chapter select and the profile (endings x/3) (1).
7. Steam achievements [SHOULD] (2).
8. Review (1).

**Done when:**
- Every menu works with mouse and keyboard, and with a gamepad if we kept gamepad support.
- Settings persist after a restart.
- The credits list every asset in the license table.

**You provide:** menu art in Krita, and an Xbox-style controller for testing.

**Risks:**
- Gamepad UI navigation takes longer than expected. Mitigation: it is [SHOULD] and can move to a patch (cut list).

---

## Stage 18 — Alpha: whole-game balance and polish (14 sessions)

**Goal:** the complete game, played from start to finish, tuned and with no blocking bugs.

**Tasks**
1. Full playthroughs: solo, 2, 3, 4 players (4).
2. Timing check (target 2–2.5 h) and pacing fixes (2).
3. Tune the hint ladder (1).
4. Tune the difficulty table (2).
5. Bug bash (3).
6. Performance pass over every chapter (2).

**Done when:**
- A full playthrough has no blocking bugs.
- Measured length is 2–2.5 h.
- Every chapter meets the performance budget on your PC.

**You provide:** 4 full playthroughs with friends (solo, 2, 3 and 4 players), about 2.5 h each.

**Risks:**
- The game comes out shorter than 2 h, which raises refund risk. Mitigation: add optional content (evidence, side rooms), not padding.

---

## Stage 19 — Beta: Steam Playtest, optimisation, bugs (24 sessions)

**Goal:** strangers play through Steam Playtest; we fix what they find and make the game run on weak PCs.

**Tasks**
1. Set up a **Steam Playtest** (limited mode) and invite testers in waves (2).
2. Feedback form; read every report (ongoing).
3. Min-spec test on a weak PC (a friend's GTX 1050 Ti-class or similar) → tune Low settings (3).
4. Crash and bug fixing (10).
5. Network edge cases: bad ping, leaving mid-chase, host alt-tab (3).
6. Final art and audio fixes (3).
7. A list of horror creators and their contacts; prepare keys (2).
8. Review (1).

**Done when:**
- Playtesters finish the game without blocking bugs.
- The crash rate is near zero.
- The min-spec PC runs at 60 fps on Low.

**You provide:** a friend with a weak PC, time to read feedback, the creator list.

**Risks:**
- Many bugs at once. Mitigation: crashes and blockers first; one simple bug list ranked by severity.

---

## Stage 20 — Release preparation and launch (10 sessions)

**Goal:** the game passes Valve's review and goes on sale.

**Tasks**
1. SteamPipe set-up (`steamcmd`, depot scripts) and the first upload (2).
2. Final store page: price **$2.99**, regional prices, launch discount 10–40% for 7–14 days, final screenshots and trailer v2 (1).
3. Final content survey and the release-date announcement (1).
4. **Submit the build for review 6–8 weeks before launch** (Valve can take up to 12 business days, plus possible resubmits). Give reviewers instructions for testing co-op (solo mode works too) (1).
5. Send keys to creators 2–4 weeks before launch (1).
6. Launch-day checklist (`RISKS_BUDGET.md` §5); press **Release App** (1).
7. Launch week: answer reviews, fix hotfix-level bugs within 48 h (3).

**Done when:** the game is on sale and the first 10 Steam-purchase reviews are in.

**You provide:** Steamworks access (your account), the final price decision, launch-week time for replies and hotfixes.

**Risks:**
- A build fails Valve's review. Mitigation: submit 6–8 weeks early and follow the build checklist in `RISKS_BUDGET.md` §5.

---

## Stage 21 — After launch (ongoing)

- **Patch plan:**
  - hotfixes within 48 h;
  - a quality patch after 2–3 weeks.
- **First discount:** 30+ days after release, then the seasonal sales.
- **Later decisions:** more subtitle languages, Steam Deck, rich presence, the downed/revive option.
- **Sequel:** as you said, if the game takes off, the next one can be a bigger 4-player game built on this code.
