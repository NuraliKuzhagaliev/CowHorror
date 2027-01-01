# CowHorror — Player, Movement and Controls

Version 1.0 · 2026-12-10 · All values are starting values: we tune them in playtests and write the new value here. The monster values that these numbers interact with are in `GDD.md` §9.

---

## 1. Player body

| Property | Value |
|---|---|
| Node | `CharacterBody3D` (our own controller, not physics-driven) |
| Collision | Capsule: height 1.75 m, radius 0.30 m |
| Eye height | 1.62 m standing, 0.95 m crouched |
| Crouch height | 1.10 m (capsule shrinks; standing up is blocked if there is a ceiling above) |
| Step-up | Climbs steps up to 0.30 m without jumping |
| Slopes | Walkable up to 45° |
| Mass feel | Fast to accelerate, short slide. Grounded, not floaty. |

## 2. Movement

| Action | Speed | Notes |
|---|---|---|
| Walk | 3.74 m/s | Default. Raised from 2.8 on 2026-12-10 in two feel checks |
| Walk backwards | 2.81 m/s (×0.75) | |
| Strafe | 3.37 m/s (×0.9) | |
| Sprint | 5.2 m/s | Hold. Forward and diagonal only. Uses stamina. |
| Crouch walk | 1.4 m/s | Toggle or hold (setting). Quietest movement. |
| Carrying a heavy item | ×0.7 of the above | No sprint, no jump |
| In water or mud (canal) | ×0.6 | Splash noise |

- **Acceleration** 12 m/s² on the ground and 3 m/s² in the air. **Deceleration** 14 m/s².
- **Jump:** 0.9 m high (doubled from 0.45 after the 2026-12-11 feel check), costs 10 stamina. You can't jump while crouched, carrying a heavy item or exhausted.
- **Climb (context action):** marked ledges up to 1.2 m (fences, window sills, crates) show "[E] Climb". The camera moves smoothly over the ledge in 0.7 s. It makes a 4 m noise.
- **Fall:** landing after a fall over 2 m makes an 8 m noise. A fall over 5 m does not exist in our levels: they are designed so that you can't fall that far.

## 3. Stamina and breathing

| Property | Value |
|---|---|
| Maximum | 100 |
| Sprint drain | 14/s (about 7 s of sprint) |
| In the saddle (Shift, 2027-01-01) | The legs pay, not the breath: 22 s, rested in 5.5 s, no panting (`Stamina.tick_legs`) |
| Jump | −10 |
| Hold breath (while hiding) | 12/s (about 8 s) |
| Regeneration | 20/s, starting 1.2 s after the last use |
| Exhausted | At 0: you can't sprint until stamina is back to 35. **Heavy breathing for 4 s = a 4 m noise.** |
| Out of breath while holding it | A loud gasp, which counts as a 6 m noise cue for hiding checks (`GDD.md` §9.7) |

- **Feedback without a HUD bar:** breathing sounds get louder, the screen edges darken slightly below 30%, and the camera sways a little when exhausted (camera shake can be turned off).
- **Winded (2026-12-21, the developer):** the breathing sound and the darkened edges start only after **7 s of sprinting without a break** (`Stamina.is_winded`), or when held breath runs out. Short dashes, even ones that empty the bar with jumps, are silent. Winded ends once stamina is back above 70%.
- **Optional setting:** "Show stamina bar" (off by default).

## 4. Camera

| Property | Value |
|---|---|
| View | First person |
| Field of view | 75° default; setting 60–100° |
| Pitch limits | ±85° |
| Mouse sensitivity | Setting 0.1–10 (default 2.0), plus "Invert Y" |
| Head bob | Small vertical bob tied to footsteps. Setting: On (default) / Off |
| Camera shake | On roars, rams and falls. Setting: On / Reduced / Off |
| Lean / peek | None |
| Body visibility | **You see your own body and legs** when you look down (the same model, without the head). A separate arms model for held items comes later. Teammates see your **full body**; their view of your **head turns first, then the body**. |

## 5. Flashlight

| Property | Value |
|---|---|
| Light | `SpotLight3D`, **casts shadows**. Range 18 m, angle 30°, warm white. |
| Battery | 100% = 12 minutes switched on (x1.5 since 2026-12-22). It only drains: it never recharges by itself. Each spare battery adds 50%. At 0% a dim, flickering last-ditch beam (4 m) remains, so you're never in total darkness. |
| Low battery | Below 15% the beam dims and flickers |
| Monster warning | Flickers when a monster is within 10 m (diegetic warning) |
| Detection | While on, you count as "lit" for monster sight (`GDD.md` §9.2–9.3). Pointing it at the herd makes them moo. |
| Teammates' flashlights | Visible to everyone. Remote flashlights cast shadows only within 20 m of the viewer (to save performance). |

## 6. Noise radii (base values; monsters multiply them by their hearing setting)

| Source | Radius |
|---|---|
| Crouch walk | 1 m |
| Walk (dirt or grass) | 5 m |
| Sprint | 14 m |
| Jump landing / fall over 2 m | 6 m / 8 m |
| Surface multiplier | metal ×1.5 · gravel ×1.3 · wood ×1.1 · concrete ×1.0 · grass ×0.7 · hay ×0.6 · water ×1.4 |
| Door: open normally / slam (sprinting into it) | 6 m / 15 m |
| Item dropped | 6 m |
| Thrown stone / bottle smashed | 8 m / 20 m |
| Firecracker | 35 m |
| Exhausted breathing | 4 m |
| Gasp after holding breath | 6 m |
| Voice: normal talk / shout (measured loudness, see §11) | up to 4 m / up to 12 m |
| Walkie-talkie crackle | 6 m at both the speaker and every listener |
| Bike bell | 25 m |
| Car engine / horn | 20 m continuous / 60 m |

## 7. Interaction

- **Ray:** cast from the camera centre, **2.2 m** long. The object you're looking at gets a soft outline and a prompt, for example "[E] Open", "[E] Pick up Fuse".
- **Interaction types:**
  - **Tap:** doors, pickups, switches.
  - **Hold:** long actions. A ring fills up and the action is cancelled if you let go or look away. Durations are in `GDD.md` §11.
  - **Co-op hold:** needs 2 players at once (choke + cord, lever + watch, pushing the barn doors). There is always a solo alternative.
  - **Boost:** a marked spot. Player A presses "[E] Give a boost" and crouches; player B presses "[E] Climb" on A within 2 s.
- **Doors:** tap = open or close normally (6 m noise). Running into a closed door = slam (15 m noise). Locked doors say what they need ("Locked. Needs a key.").
- **Reading notes:** opens the reader (the game keeps running in co-op). The text is added to the notebook.

## 8. Inventory and items

| Rule | Value |
|---|---|
| Hand | One thing at a time; a picked-up thing goes into the free hand, else into the backpack |
| Backpack | 6 places. I (pad: right shoulder) opens it over the game; click a thing to take it in the hand (the hand's thing takes its place), click the hand to put it away, 1–9 take by number. The camcorder takes no place. |
| Held item | Shown in your hands, and visible to teammates |
| Heavy items | Fuel canister, car battery, ladder. Held with both hands, take no place, can't go into the backpack. You can't use other items while carrying one. Drop with G. Speed ×0.7 (§2). |
| Two-person carry | Car battery and ladder: a second player presses E on the item and both carry it at full walking speed. |
| Drop | G: puts the item down in front of you |
| Give | Drop it in front of a teammate. There is no direct give, which keeps it simple and physical. |
| Throw | Hold the left mouse button to charge (0.2–1.0 s), release to throw. Range 6–18 m. Throwables: bottles, stones, firecrackers, hand flares. |
| Flare pistol | The left mouse button fires if you have flares (they are separate items, used automatically from the backpack). It hits the first target on a straight line up to 25 m. |

## 9. Hiding

- **Enter:** look at a hiding spot and press E. The camera moves inside in 0.8 s. **Exit:** E again (0.6 s).
- **While hidden:**
  - You can look around within a limited arc (about ±60°).
  - Hold **Space** to **hold your breath**: this silences your breathing and your voice-chat output to monsters.
  - The flashlight is forced off.
- **Occupancy:** one player per locker or bed; hay piles and the combine cab fit 2. Tall grass and sunflowers aren't "spots": crouching inside them is enough.
- The rules about when a monster checks a hiding spot are in `GDD.md` §9.7.

## 10. Vehicles

**The Stage 8 decision (`ROADMAP.md`) sets which implementation we ship:**
- **Arcade:** a kinematic body moved with simple speed and turn formulas.
- **Physics:** a `VehicleBody3D` car and a custom bike body.

The controls and the numbers below are the same for both.

### 10.1 Bicycle (Chapters 1–3)

| Property | Value |
|---|---|
| Get on / off | E near the bike (0.5 s) / E again |
| Pedal | W. **Decision 2026-12-13:** the arcade bike (GDD 17.2, approved first) tops out at 14 m/s (`Vehicle.max_speed`); chapters 1 and 3 are tuned on it (ch3 slows it on grass/soft ground itself, `Ch3Rules.BIKE_SOFT_SPEED`). The 6.5 / 4.0 m/s figures belong to the physics bike, only if the Stage 8 test demands it. |
| Pedal hard | Hold Shift. Top speed 8.0 m/s, uses stamina at 10/s. |
| Brake / reverse walk | S |
| Steer | A / D. It leans visually; **the bike can never tip over by itself.** |
| Bell | R: a 25 m noise (yes, it can attract the cow) |
| Lamp | Always on at night; its brightness follows speed (a dynamo lamp) |
| Crash | Hitting an obstacle faster than 4 m/s throws you off: the camera tumbles, you get up in 1.5 s, then get back on. |
| Look | Free look ±100° while riding |
| Arman | Rides a scripted path ahead of the group in Ch1 (an NPC, not physics). **Decision 2026-12-21:** he is never more than 16 m in front of the last player and stands for them; whoever rides on ahead he neither chases nor waits for, and stops along the way wait only for those behind him (`TeamPatience.is_ready_on`). **Decision 2026-12-22:** he films with a camcorder (on his rear rack while riding, in his right hand on foot); the tape is what it really filmed (`ArmanFootage`), the tentacle tears off his right arm with it, and the bikes stay whole. |
| Slopes (2026-12-21) | Up a hill the pace drops as a rider's would, never a wall: a 10 % rise keeps about 60 % of the flat pace, 20 % about a third, never below 1.8 m/s; speed carries up a short ramp; downhill up to +35 % (`VehicleRules.bike_slope_top`, `bike_on_slope`). |
| Bumps (2026-12-21) | A bike hits people on foot and other bikes by the share of momentum (`RideBump`: rider + bike 85 kg, walker 70 kg, a little bounce). A change of 2.5 m/s or more knocks a walker down (1.4–3 s, view low and rolled, others see them crouch); 3 m/s or more throws a rider off, the one who rode in too. The driver's peer feels the hit, the host decides. |
| Broken bike | Cannot be ridden or walked. Walking up to one, or E / the push key on it, shows "The bikes are broken. Go on foot." (`MSG_BIKES_BROKEN`). |

### 10.2 Car (Chapter 5)

| Property | Value |
|---|---|
| Seats | 4: driver + 3 passengers. E at a door enters the nearest free seat. Inside, keys 1–4 change to a free seat. |
| Driver | W/S throttle and brake/reverse, A/D steer, Space handbrake, H horn (60 m noise), L headlights. Top speed 70 km/h on the road, 40 km/h off-road. **Hold the right mouse button to look back** through the rear window (steering still works); the **left mouse button uses the held item** (fire the flare pistol, throw). This is how a solo driver fights back in the chase. |
| Passengers | Free look, flashlight, **throw items out of the window** (left mouse button), fire the flare pistol |
| Leave | E: only when the car is moving slower than 5 km/h |
| Car health | 100%. Each Zorka ram −25%, each hard crash into an obstacle −10%. At 0%: the car stalls, and in the Ch5 chase that means death → CP5.2. The host decides rams and damage (it owns Zorka). |
| Camera | First person from your seat, free look ±120° |

## 11. Voice chat

| Setting | Options |
|---|---|
| Mode | **Push-to-talk (V, default)** / Open mic with a voice gate |
| Input device | A list of microphones |
| Gate threshold | A slider with a live level meter |
| Mic detection by monsters | Off / **Reduced (default)** / Full |
| Voice volume | Master voice-chat volume and per-player volume in the pause menu |
| Walkie-talkie [SHOULD] | Hold B while holding a radio: everyone with a radio hears you, plus a crackle (§6) |

- **Proximity:** a teammate's voice comes from their character's head. It is clearly audible up to 10 m and fades out by 30 m. Walls muffle it slightly [SHOULD].
- **Monster hearing:** the host measures each speaker's loudness and turns it into a voice noise event (§6). With Reduced, the radius is halved.
- **Dead players:** they hear everyone, and only other dead players hear them.
- **Indicator:** a small speaker icon shows next to the name of whoever is talking (and next to your own name when you talk).

## 12. Controls

### 12.1 Keyboard and mouse (default; key rebinding UI is [SHOULD])

| Action | Key |
|---|---|
| Move | W A S D |
| Look | Mouse |
| Sprint | Left Shift (hold) |
| Crouch | Left Ctrl (toggle by default; hold is an option) — also C |
| Jump | Space |
| Interact / climb / hide / enter vehicle | E (tap or hold) |
| Flashlight | F |
| Use held item / throw (hold to charge) / fire | Left mouse button |
| Backpack | I |
| Drop item | G |
| Notebook (objectives, notes) | Tab (hold) |
| Phone | Q (raise or lower) |
| Push-to-talk | V |
| Walkie-talkie | B |
| Hold breath (while hidden) | Space (hold) |
| Bike bell | R (on the bike) |
| Horn / headlights | H / L (car driver) |
| Look back (car driver) | Right mouse button (hold) |
| Spectator: next / previous teammate | Left / right mouse button |
| Pause menu | Esc |

### 12.2 Gamepad ([SHOULD] for release; the input map is built for it from day one)

| Action | Xbox layout |
|---|---|
| Move / look | Left stick / right stick |
| Sprint | Left stick click (L3) |
| Crouch | B |
| Jump / hold breath | A |
| Interact | X (tap or hold) |
| Flashlight | Y |
| Use, throw, fire | Right trigger (RT) |
| Phone | Left trigger (LT) |
| Backpack | Right shoulder |
| Drop | D-pad down |
| Notebook | View button (hold) |
| Push-to-talk | Right bumper (RB) |
| Walkie-talkie | Left bumper (LB) |
| Pause | Menu button |
| In a vehicle: throttle / brake-reverse / steer | Right trigger / left trigger / left stick |
| Handbrake / horn / headlights or bike bell | A / left stick click / D-pad up |
| Driver: look back / use held item | Right stick click (hold) / B |
| Spectator: next / previous teammate | D-pad right / left |

**Rule for code:** gameplay code never checks keys directly. It checks **named input actions** (`move_forward`, `sprint`, `interact`…), defined once in Project Settings > Input Map. Adding the gamepad and rebinding then needs no gameplay changes.

## 13. How each mechanic works over the network

In this game the **host** is the player who created the game: their PC runs the monsters and the world. **Clients** are the other players. Full design: `TECH_ARCHITECTURE.md` §5.

| Mechanic | Who decides | What is sent |
|---|---|---|
| Your movement, crouch, sprint, jump, camera look | **Your own PC** (the owner), instantly, with no waiting for the host | Position, rotation, head pitch and movement state, about 30 times a second. Others smooth it out (interpolation). |
| Stamina, breathing, exhaustion | Your own PC | The movement state includes "exhausted" so the host can make breathing noise |
| Footstep noise for monsters | **Host**, calculated from your synced movement state and the surface | Nothing extra |
| Flashlight on/off and aim | Your own PC | The on/off state + the camera aim (already synced) |
| Flashlight battery | Your own PC | The battery level when it changes (for the flicker on other screens) |
| Interaction (doors, pickups, puzzles) | **Host** | Your PC sends a request ("I want to open door X"). The host checks distance and state, does it, and tells everyone. |
| Inventory | **Host** | The host owns all items and replicates each player's hand and backpack |
| Throwing items, flares | **Host** spawns and simulates the thrown object | A throw request with the direction and strength |
| Hiding (enter/exit, who is in which spot) | **Host** | A request → the host's answer. While you are hidden, your movement is locked. |
| Voice | Your PC records it; the host measures its loudness | Voice packets go to everyone. The host turns loudness into monster noise. |
| Death, spectating, doom, checkpoint reload | **Host** | Events to all players |
| Bike / car driving | **The driver's PC** simulates the vehicle | Vehicle position and rotation, about 30 times a second. Passengers are attached to their seat locally, so they never stutter. The host assigns seats and the driver. **Rams and car damage are decided by the host** (it owns Zorka) and sent to everyone. |
| Monsters, herd, Director | **Host only** | Monster position, rotation and animation state about 20–30 times a second, smoothed on clients |

**Why your own movement is decided by your own PC:** it feels instant even with ping. The trade-off is that cheating is possible, which doesn't matter in a game you play with friends.
