# A2. Toolbox: what the code can already do for the first half of chapter 1

> **Кратко (RU)**
> 1. Велосипед уже умеет больше, чем видно: столкновения с друзьями по массе, падение с седла, качание одной рукой, рывок руля, заезд на бордюр 30 см, скорость на горках. В парке почти ничего из этого не случается.
> 2. Упасть, врезавшись в стену, в главе 1 нельзя: порог 9 м/с, а велосипед едет не быстрее 6,5 (с горки 8,75). Просто снизить порог опасно: каждый удар отнимает прочность, и седьмой ломает велосипед насовсем.
> 3. Своим велосипедом управляет компьютер самого игрока, хозяин решает только места, толчки и падения. Поэтому трюки (прыжок, занос, «козлик», без рук) по сети дешёвые, а всё, где важны сантиметры между двумя велосипедами, рискованное.
> 4. Помахать, кинуть, есть в седле нельзя из-за нескольких проверок в коде, а не из-за физики. Бросок с велосипеда на стороне хозяина уже учитывает скорость.
> 5. Почти бесплатно: машины со звуком (сейчас они едут молча), ответ Армана на звонок, метеоры, вороны, новые сидящие и едущие люди, камешки, бутылки, хлопушки, мамина СМС.
> 6. Первый монтажный переход сам сажает каждого на свой велосипед. Поэтому в парке можно ронять, бросать и меняться велосипедами: следующая сцена не сломается.

Read in the code on 2026-12-30 (`docs/chapter1-alive`). **Nothing was run.** [calc] = worked out from constants, [guess] = judgement. Paths are from `game/`.
Cost to use it in the first half: **S** under 1 h of AI work, **M** 1-4 h, **L** more (all guesses).

## 0. Two corrections to the brief

- **The phone has no camera.** Its apps are calls, SMS, contacts, clock, calculator, FM radio, snake, settings (`phone/apps/`). `evidence/phone_video_tool.gd` belongs to an older phone item.
- **"The host decides" is not true for riding.** The rider's own machine simulates the bike and sends its pose (`vehicle.gd`, `_simulate`, `_apply_pose`). The host decides who sits where, bumps, throws, bells and lamps.

## 1. Limits that decide everything

| Limit | Where | Meaning for new ideas |
|---|---|---|
| The town is already the heaviest place: 1355-1385 draw calls, 107-118 fps on the developer's laptop (older measurement) | `upgrade_2026-12/a06`, 2.4 | Add people and props by the handful. LOW still needs a measurement on a weak laptop |
| At most 24 one-shot sounds at once; more are silently dropped | `audio/sfx.gd:14` | Fireworks of small sounds eat the important one |
| Traffic is **not synced**: every machine drives its own cars | `riverside/city_traffic.gd` | "Did you see that car?" can fail. A story car needs its own synced mover |
| Arman's real footage: the host renders 160x120 every 0.4-0.5 s and sends PNGs on their own channel | `story/road/arman_footage.gd` | More filming costs the host only. Keep clips short |
| Other riders are shown smoothed (12 per second) from 30 poses a second | `vehicle.gd` SMOOTHING | At 6.5 m/s a friend is drawn about 0.5 m behind his true place, plus network delay: often 0.7-1.2 m [calc] |

**Safety net worth using:** at the cut to 21:40 `_move_team()` puts every bike back and every player in a saddle (`levels/riverside_road/riverside_road.gd`). Whatever chaos the park made ends there. The next such reset is the steppe level.

## 2. The bike now

| Ability | Numbers and place | State in the first half |
|---|---|---|
| Speed | 6.48 m/s (Arman's 6.0 x 1.08); full speed in 2.0 s, brakes to a stand in about 1.3 m [calc]. | One speed, always. **Shift does nothing on a bike** |
| Arman's top speed | 8.5 m/s (`ride_lead.gd` BIKE_TOP) | Room for a player sprint up to about 8 without breaking his lead |
| Hills | slower up, up to x1.35 down (`vehicle_rules.gd`) | The park path has only a gentle hump of 1.6 m |
| Surfaces | grass 8, dirt 12, ruts 9, corn 3.5 m/s caps | At 6.48 only corn is felt: **leaving the path costs nothing and feels like nothing** |
| Kerbs | rolls up 30 cm, loses 7 % speed, rattles | Works, no camera kick, no landing |
| Balance | with a light in one hand the bike leans, pulls aside, the rider steers against it or puts a foot down for 0.9 s (`bike_balance.gd`) | Best hidden toy. Only the torch starts it |
| Bell (R) | everybody hears it, 25 m noise, once a second | **Nobody on these maps reacts** |
| Lamp (F / L), tremble | `bike_lamp.gd`; `tremble()` dips the light on a jolt | Tremble is used only in the corn |
| Handlebar pull | `pull_handlebar(rate)`: a push the rider can fight | Used only in the corn. Good for wind, sand, a dog, a near lorry |
| Bumps | `ride_bump.gd`: momentum by mass, 85 kg rider, 70 kg walker | Works. Riders need 4.6 m/s of closing speed to fall [calc]; all have the same top speed, so only head-on or into a braking friend |
| Hitting a walker | he flies at 4.6 m/s and lies 2.1 s; the rider is thrown too [calc] | Works, funny, never invited |
| Hitting a wall | throws the rider from **9 m/s** | **Cannot happen in chapter 1** (6.48, or 8.75 downhill) |
| Falling | `knock(push, seconds)`: body slides, lies, view low; get up, press E | Works |
| Tyres, tape, pump | `bike_tyres.gd`: seen and heard work, two hands twice as fast | First seen at the thorns; could be **taught** earlier |
| Hold back | `hold_back(limit, way)`: slows who is 12-30 m ahead | Kills a race unless switched off for it |
| Sound | tyres, freewheel, chain, 3 rattles, brake squeal (`audio/vehicle_ride_sound.gd`) | Good |

Keys free in the saddle: Shift, G, both mouse buttons, H (blocked now). **Space is the brake**, so a hop needs another key or a short tap.

## 3. What the bike could do

Net classes. **A: own machine only** (the pose or one small flag tells the others): safe. **B: rider asks, host confirms** (like the bell): safe. **C: two moving bikes must agree**: risky.

| Trick | What the code makes easy | What is missing or risky | Net | Cost |
|---|---|---|---|---|
| **Sprint, standing on the pedals** (Shift) | `max_speed` is a plain number read by the driver's machine; `Stamina` exists | Keep it under 8.5 (Arman). Standing pose: raise the hips in the plan. Ride scenes only, or the later chase must be re-tuned | A | S-M |
| **Skid** | Space already stops hard and squeals; heading and speed are separate, so the bike can slide 20-30 degrees for 0.4 s | Slide angle, dust (`Vfx.burst`), a black line, gravel sound to make. Others see turn and slide for free, dust needs a flag | A | M |
| **Bunny hop** | Height is in the pose already. 3.7 m/s up gives 35 cm, 0.37 s, 2.4 m of flight [calc] | `_simulate` sets `velocity.y = -1` on the floor: needs a hop flag. The rider's own view is smoothed by up to 20 cm (`camera_feel.gd`), so the hop would hardly be seen without a camera kick. Recheck the map edges | A | M |
| **Ramps, planks** | Steep ground is ridden, step-up exists, slope speed exists | For the same reason there is probably **no real take-off** from a lip: it needs a launch from the slope and a landing (dip, rattle, wobble). Test first | A | M |
| **Wheelie** | The model leans separately from the body (`_bike_look.rotation`); saddle and grips are marks on the model, so hands and hips follow | Rider's trunk, camera height, one flag for the others. Balance = `BikeBalance` turned to pitch | A | M |
| **No hands** | `BikeBalance` with stronger numbers; each arm has its own weight | Two code paths: Alina, Danil, Kira use baked clips plus hands; **Timur's skeleton has no bike clips** and uses the older planner. Do and look at both | A | M |
| **Wave / point / finger to the lips in the saddle** | Gesture and network message exist | Three gates: `HandSignals.may_wave`, `CharacterAnimator.gesture` (returns when seated), and for Timur `_plan_gesture`, which cancels every gesture while riding. One hand off = wobble, already written | B | S-M |
| **Throw while riding** | The host already adds the bike's speed to the throw (`inventory.gd` `_release_throw`) | `hands_free()` is false in a seat, so nothing can be held. Allow light things in the right hand; the left keeps the bar. Items do not hurt or push players: a hit needs a cheap reaction | B | M |
| **Bell answers** (friend, Arman, dog, bench couple) | `NoiseSystem.noise_made` gives place, radius and who, on the host | Only listeners. Ringing a rhythm: the 1 s cooldown is too slow, 0.25 s would do | B | S |
| **Crash into things, get up** | `_throw_rider`, `knock`, `bike_pile` sound, lying body | Lower the bike's limit to about 5.5. **First take the damage away:** a crash costs 10 of 70, so the seventh wrecks the bike for good, against the owner's "bikes stay whole", and could stop the story. The gate is the driver's own check; `_report_crash` on the host only takes the damage | B | S-M |
| **Bumping friends for fun** | Done and tested (`tests/test_ride_fixes.gd`) | A soft shoulder bump (wobble, grunt, laugh line) below the falling limit is missing: call `pull_handlebar` on both. Each sees the other 0.7-1.2 m off, so be generous and never punish | C, softened by the host's check | S-M |
| **Drafting** | Distances are known | Feels random with the drawing lag. Use a wide zone (2-6 m behind, 1.2 m aside) decided by the rider's own machine, bonus 8 %, shown by wind sound dropping | A if own machine decides | S-M |
| **Race to a pillar** | `RideLead.progress()` gives metres along the way; host names the winner | Switch `hold_back` off for it; declare a tie inside 1 m | B | S |
| **Passenger on the rack** | Seat lists take any number of seats; `RELEASE`, late join and audit are there | `mode_for()` returns the same riding pose for every seat of a bike (two bodies on one saddle); no seat mark; the rider's fall leaves the passenger on a driverless bike; bumps, pushing and cuts assume one rider per bike | B | **L** |
| **Hold a friend's shoulder / be towed** | - | Two machines simulate two bodies: jitter | **C** | L, avoid |

**Order I would take:** wave and bell answers, sprint, crash without damage, race, skid, hop, throw. Wave and throw share one enabling job: *one hand off the bar for something other than a torch*.
Write one small `BikeTricks` helper beside `BikeBalance`: `vehicle.gd` has 2204 lines and also drives the farm pickup.

## 4. People, animals, traffic

| Tool | File | What it does | Use | Cost |
|---|---|---|---|---|
| Arman on the move | `story/road/road_friend.gd`, `ride_lead.gd` | Leads, waits, passes riders, stops, points at a place (`reach_for`), films a chosen player (`film_whom`), walks his bike, stands on any ground | Detours, stopping at a sight, filming whoever does a trick | S per beat |
| Arman's clips | `player/human_rig.gd`, `p5` model | 24 shared + walk-away wave, at the tree, panic run. `bike_mount`, `bike_dismount`, `idle_scared`, `talk` | He still changes bike and foot in one frame | S-M |
| Path mover | `ch1/scripted_mover.gd`, `ch1/path_walker.gd` | Anything along a line, synced by the host | Runner with a dog, cyclist coming the other way, boat | S mover + body |
| Sitting people | `npc/bench_couple.gd`, `npc/sitting_pose.gd` | Heads and bodies of our models mixed, new clothes by texture, hold hands, talk with subtitles fading by distance | **Cheapest new faces**: fishermen, card players, a boy on a wall. About 15 benches are on the map | S-M each, new texture |
| Walking people | `player/gait/npc_gait.gd` | Real steps and footstep sounds from any movement | Passers-by, up to about 6 | M |
| Aside lines | `StoryNarrator.aside`, `Conversation` (`put_in`, `add`) | Speech that is not to the team; interruptible talks with stand-ins for missing heroes | Reactions to what players do, put into a running talk | S |
| Cashier | `npc/cashier_npc.gd`, `shop/counter_show.gd` | Next line on E, gestures, till, goods drawn over | Asking him about what the team did on the way | S |
| Dog | `npc/stray_dog.gd` | Sleeps, eats, is petted, follows a trail, runs beside a bike up to 11 m/s, whines, sits, flees | Meet it in the park (chases tyres, fetches), so the station is a reunion. Fixed to the station's map props now | M |
| Traffic | `riverside/city_traffic.gd` | 6 cars per lane, lights, brakes for people, solid for bikes | Buses, a police car, a tanker drive already | - |
| **Car sound** | `VehicleRideSound`, kind CAR | Works from movement alone, needs no `speed` | **The cars have no sound at all.** Put it on the 2-3 nearest; horn when one brakes hard | **S** |
| Crows | `farmstead/farm_crows.gd` | Fly up from a runner or a beam, synced | Birds on a railing or kiosk that burst up from a bell. Places come from farm marks: make them a parameter | S-M |

## 5. Things, talk, picture

| Tool | File | Use in the first half | Cost and limit |
|---|---|---|---|
| Throwables: stone, glass bottle (breaks), soda, seeds, firecrackers (2 s fuse), hand flare | `items/data/*.tres`, `items/world_item.gd` | Stones at tins, signs or into the river; bottles lying about. `water_splash.wav` exists and I found **no code that uses it** | S to place. Firecrackers were taken off the shop's list: ask **[OWNER]** |
| Usable things | `riverside/station_things.gd`, `farmstead/openables.gd`, `world/mesh_cut.gd` | Cut a piece out of the artist's mesh and make it move: kiosk shutter, bin lid, swing, phone box | S-M each. Pattern gives hand, sound and refusal |
| Look-at props | `ch1/story_prop.gd` | One E, one line by the one who looked; saved, late-join safe | S |
| Reading | `papers/`, `riverside/shop_notes.gd`, `village_sign.gd` | Notices on poles, graffiti the heroes comment on. The map has 14 murals in the town part | S; needs the owner's lore |
| SMS and calls | `phone/phone_post.gd`, `phone/apps/phone_mail.gd`, `phone_call.gd` | Mum writes during the ride; answering costs a hand and the balance. Today only players' messages travel: a story sender is needed | S-M |
| FM radio | `phone/apps/phone_radio_fm.gd` | 4 stations, one named "? ? ?". Only the owner hears it, all play the same loop, dead past the bridge | Per station a sound S; heard by friends M |
| Two-person hold | `ch3/push_interactable.gd`, `repair/repair_point.gd` `assisted` | Move the builders' fence **together** instead of watching Arman | S-M. Solo needs his help |
| Meteors | `ch1/ch1_story.gd:664` `_apply_meteor` | Streaks over the night ride, one Arman misses because he films the road | **S**; one box and a tween, synced |
| Camcorder clips | `story/road/arman_footage.gd` `film_clip`, `arman_reel.gd` | A trick or a fall filmed now is on the camera found at the tree. **Strongest pay-off already built** | S per clip, host cost |
| Team camcorder, tape score | `evidence/tape_log.gd`, `clip_scorer.gd` | Judges what is in frame. Refused to a driver in two places, and the team has no camcorder yet | L, and breaks "one camcorder" **[OWNER]** |
| Lamps | `lamp_flicker.gd`, `rendering/lamp_dip.gd`, `lamp_hum.gd`, `steppe/road_lamps.gd` | Lamps that come on one after another at dusk, or dip as they pass | S. `RoadLamps` belongs to the steppe's lamps |
| Weather | `rendering/storm.gd`, `after_rain.gd`, `wind_field.gd` | Far thunder, sheet lightning over the steppe seen from the bridge | S-M. LOW draws no mist |

**Also there, one line each.** Late joiners and rejoins need `send_state(peer)` for every new lasting state. Seats change only through `_broadcast_seats` (poses carry a seat revision). `vehicles/bike_push.gd`: walk any bike (T), a friend's too, S. `player/look_lock.gd`: turns the eyes softly to a point, S, never at speed [guess]. `world/search_spot.gd`: coins to find, S-M, but the purse is fixed **[OWNER]**. `ch2/radio_set.gd`: shared radio dial with a hidden channel, for the shop, M. `items/phone_radio.gd`, `radio/walkie_*`: voices with static, nothing for solo. `vehicles/vehicle_breakable.gd`: a barrier a fast bike bursts, S-M. `stress/stress_director.gd`: keep hidden until the tape. `monsters/herd_cow.gd`: not before the bridge **[OWNER]**. `notebook/`: a "what we did tonight" page, S-M. `rendering/vfx.gd`: dust, sparks, local, S. `puzzles/`, `power/`: codes, sockets, levers, fuses, S-M, optional only, a lock stops the flow. `ch1/campfire.gd`: branches and matches, M, too slow here. `fuel/`, `vehicles/pickup_truck.gd`, `farmstead/dreams/`: leave for the farm.

## 6. Sound families

| Family | There | Silent or missing |
|---|---|---|
| Bike | tyres, chain, freewheel, rattle, brake, bell, pile-up, stand | `bike_creak` x4 and `bike_crash_far` unused; no skid, no landing |
| Ambience | river dusk, night field, insects, 3 single crickets that fall silent when you come near, gusts | no children, music from a window, distant train, dogs, swimmers |
| Station | bell, doors, fridge, tap, till, nozzles, vending machine | shop radio |
| Dread | `story/road/dread_director.gd`: before the bridge only wind, every 35-80 s | anything human and slightly wrong |
| Music | one drone, chase, hall (`audio/music_director.gd`) | **No calm music.** A node in the group `scene_without_music` stops the drone at once: S |
| Speech | typed blips per speaker and mood (`dialogue/speech_voice.gd`) | laugh, gasp, "hey!" as short blip shapes: S, not voice acting |

I cannot hear any of these; levels need the owner's ear.

## 7. What I would build on

1. **One hand free in the saddle** opens waving, pointing, throwing, eating and reading an SMS. Highest return for one job.
2. **Everything answers the bell.** One listener on the host; Arman, couple, dog, birds, a cyclist. Later silence after a ring is horror for free.
3. **Falls that cost nothing** in the park, filmed by Arman, shown again on the tape.
4. **Speed with a price**: Shift, wobble, kerbs, sand, skids. The ride gets a skill before it gets a threat, and the chase gets its missing one (`upgrade_2026-12/a07`, D4).
5. **A town that moves and sounds**: car sound, 4-6 people from existing parts, crows, lamps coming on.

**Would not touch:** passenger seat, towing, real two-body contact games, player camcorder before the tree, locks on the way.

## 8. Not checked

- No trick was tried; the ramp claim (no take-off) is from reading. First test: a plank at 15 degrees at 6.48 m/s.
- How far one can ride into the town: the bounds file is wide, but the artist's invisible walls were not walked. One kiosk stands about 35 m from the path, across the road; the playground is farther.
- Whether the other stages changed the frame rates of note a06 since 28 December.
