# Generated sounds for chapter 1 (AI_SOUNDS_CH1)

Date: 2026-12-18. Branch `feat/ai-sounds-ch1`. Every sound below was made with the ElevenLabs sound-effects API
(`POST /v1/sound-generation`, model `eleven_text_to_sound_v3`, mp3 44.1 kHz), then cut, trimmed and levelled locally.
I cannot hear: the choices were made from prompts, spectrograms, waveforms and loudness numbers. The owner listened to
the three test calls (A, B, C) and approved them; everything else is unheard.

## Facts measured on this account

- Billing is 10 credits per requested second (`duration_seconds`), not 40 as the docs say, and it counts the requested
  length, not the audible part. 38 requests (3 tests + 35) cost 3 085 credits; balance after: 36 242 of 40 000.
- The usage counter (`GET /v1/user/subscription`, `character_count`) lags about a minute behind a request.
- Plan: Starter. ElevenLabs pricing lists "Commercial License" from Starter up (read 2026-12-18). Steam still wants the
  AI content disclosed: the ship gate lists every `ai-elevenlabs` row under "disclosure owed".
- Counts in a prompt ("three moos", "eight steps") are only partly followed: the moos came back as one call each, the
  bell gave five clanks for four, the steps came back as eight. Long takes with one sound and a long tail are the norm.

## How the credits were kept low

1. Several takes in one request where the game needs variants: eight footsteps in 6 s, three growls in 8 s, the bell
   clanks in 6 s, cut apart afterwards (the cheapest way to get variants).
2. The duration is set to the sound's own length; the prompt says what happens in order so the clip is filled.
3. Trimming silence, fades and levels are done locally for free (`process.py` in the scratch folder, recipe below).

## Processing recipe

Decode, then one of: loop (kept whole, the generator's own seam), whole (trimmed where the level falls 50 dB below the
loudest 20 ms, 5 ms fade in, longer fade out), cuts (split at silences, the strongest kept), peaks (footsteps: the loudest
10 ms points at least 0.4 s apart, cut 50 ms before to 380 ms after). Level: integrated LUFS per category (far calls -16,
moos and bellows -15, growls -18, bell -20, beds -26, loops of the bike as the files they replace) with a -1 dBFS peak
ceiling; footsteps matched per surface to the old set's loudest-50-ms level. Mono for 3D sounds, stereo for the beds.
WAV where an old WAV path is kept, Ogg Vorbis q6 for new files.

## Where each sound plays

| Sound | File(s) | Played by |
|---|---|---|
| Far call of the cow (B style) | `sfx/ai/cow_far_1..3.ogg` | `StoryNarrator.MOO` ("ai:cow_far"): cow blocking the road, prowling the corn edge; `DreadDirector` far calls |
| Plain moo (A style) | `sfx/ai/cow_moo_1..2.ogg`, `sfx/cow_moo.wav` | `SteppeStory` cow at the bikes and on the hill; herd cows |
| Bellow before the charge | `sfx/ai/cow_alert_1..2.ogg` | `Zorka` bellow (ALERT, WINDUP) for every cow monster; `SteppeStory` the cow shown at the bikes |
| Close growl | `sfx/ai/cow_growl_1..3.ogg` | `SteppeStory` (breaking the bikes, the charge, caught without a kill scene) |
| Cow bell | `sfx/ai/cow_bell_1..4.ogg`, `sfx/cow_bell.wav` | `Zorka` bell, `StoryNarrator.BELL` ("ai:cow_bell"); older scenes keep the single WAV |
| Chase breathing and growl (loop) | `sfx/cow/cow_chase_loop.wav` | `Zorka` while hunting (CHASE, CHARGE, RECOVER, SEARCH) via `CowSfx` |
| Gallop (loop) | `sfx/ai/cow_hooves_loop.ogg` | `Zorka` while she runs faster than 3 m/s |
| Night field, evening river (loops) | `sfx/ai/amb_night_field.ogg`, `amb_dusk_river.ogg` | `RiversideAmbience` (Ambience bus), dusk before the time skip, night after |
| Wind gusts (loop) | `sfx/ai/amb_wind_gusts.ogg` | `RiversideAmbience`, level follows `WindField.strength_now()` (the same curve bends corn, grass and trees) |
| Corn rustle (loop) | `sfx/ai/amb_corn_ride.ogg` | `RiversideAmbience` while the team is led through the corn, level and pitch from the rider's speed |
| Wind gust (test C) | `sfx/ai/wind_gust_1.ogg` | `DreadDirector` |
| Something in the corn | `sfx/ai/corn_stalker_1.ogg` | `DreadDirector`, only from the walk to the tree on |
| Dying lamp buzz (loop) | `sfx/ai/lamp_buzz_loop.ogg` | `LampFlicker` (every flickering riverside lamp), drops out when the light does |
| Bridge edge breaking | `sfx/ai/bridge_break_1.ogg` | `BridgeCollapse` (replaces bang + wood hit) |
| Scream behind the toilet door | `sfx/ai/scream_toilet_1.ogg` | `RiversideStory._scare` (replaces the pitched `hurt`) |
| Cry cut off behind the tree | `sfx/ai/scream_far_1.ogg` | `RiversideStory._silence` |
| Body dragged through thorns | `sfx/ai/drag_1.ogg` | `RoadScenes` camcorder tape (replaces three wood hits) |
| Bike tyres, freewheel, chain (loops) | `sfx/vehicles/bike_*_loop.wav` | `VehicleRideSound` (same paths; freewheel and chain pitch retuned to the measured 21.3 ticks/s and 2.3 strokes/s) |
| Bike bell | `sfx/ai/bike_bell_1.ogg` | `Vehicle._play_signal` for bikes (the car horn is unchanged) |
| Rim brake squeal | `sfx/ai/bike_brake_1.ogg` | `VehicleRideSound`, a hard stop above 2.5 m/s, at most every 1.5 s |
| Footsteps, 7 surfaces x 6 | `sfx/steps/step_<surface>_1..6.wav` | `FootstepBank` (same paths) |
| Own breathing, boy and girl, heavy and exhausted (loops) | `sfx/ai/breath_<male/female>_<heavy/exhausted>.ogg` | `breathing.gd`: heavy grows with effort, gasping comes in above 55 % effort; Alina and Kira breathe with the girl's voice |

`DreadDirector` (host): at night, while the cow is not shown and outside the silence behind the tree and the tape, every
45-110 s one of: far call 90-160 m away (45 %), wind gust 20-35 m (30 %), something in the corn 16-28 m (25 %, past the
bridge only). One cue for all peers.

Not replaced: the bike rattles (the take had one usable bump), the whistle, the farmer's voice, the kill sounds.

**Warning:** `tools/make_audio_pass.py` and `tools/make_cow_sounds.py` still write the old synthesised footsteps, bike
loops, chase loop, cow bell and moo to the same paths. Running them again overwrites the generated files.

## Prompts (one request each)

The recipe: what makes the sound and how it behaves in time, then the space, then the mood; no negations; several takes
in one request where variants are needed.

| Take | s | influence | loop | Prompt |
|---|---|---|---|---|
| cow_call_A (test 2) | 8 | 0.7 |  | A huge sick cow bellowing in the dark, recorded outdoors at night. One extremely long, agonised moo that lasts about six seconds, very low and guttural, the pitch slowly sagging downward and cracking into a rasping growl, throaty shaking vibrato, wet gurgling breath in the chest, then a ragged choking exhale. Cold empty open field, quiet wind, a long dark echo trailing away. Dread, horror film sound design. |
| cow_call_B (test 2) | 8 | 0.6 |  | A monstrous creature that is half cow and half human throat, bellowing slowly in the night. A deep drawn-out cow moo with a second hoarse, groaning, almost human voice underneath it, no words, the pitch sinking and breaking, wet gurgling rattle in the throat, a faint bone-like creak, ending in a long dying wheeze. Heard across a dark open field with a long cold reverb tail. Oppressive, uncanny, horror film sound design. |
| cow_call_C (test 2) | 11 | 0.6 |  | Standing in a dark field at night, hearing something terrible far away. Cold wind over empty land. A distant long low cow bellow begins faintly, swells slowly, sags in pitch and breaks into a hoarse rasp, then fades into a huge cold echo. A long silence with only wind. Then a second bellow, lower, deeper and closer, with a wet throaty rattle, trailing off into the dark. Dread, horror film sound design. |
| z_far_1 | 10 | 0.6 |  | Two separate long, sorrowful bellows of a sick, monstrous cow, heard from far away across a dark open field at night. Each bellow is deep and drawn out, its pitch sagging and cracking into a hoarse, almost human groan with a wet rattle in the throat, a few seconds of cold wind between them. Wide open air, distant, long cold reverb tail. Dread, horror film sound design. |
| z_far_2 | 10 | 0.6 |  | Far away in the dark, a creature that is half cow and half human throat calls out across an empty field: a low wavering moan that rises into a strained, broken bellow and collapses into a wheeze, then after a pause a second shorter, lower call that trails off. Distant, wide open air, long cold echo. Uncanny, oppressive horror. |
| z_moo | 10 | 0.5 |  | Three separate long, low moos of a big old cow standing alone on an empty country road at night, heard from about thirty metres away, with a pause of silence after each. A natural cow voice, but very deep, slow, mournful and slightly hoarse. Quiet open air, faint wind, soft echo. Uneasy and ominous. |
| z_alert_1 | 5 | 0.7 |  | A huge monstrous cow suddenly notices its prey: a sharp wet snort, then a furious rising bellow that tears into a distorted guttural roar with a deep chest rumble, ending in a heavy exhale. Close, outdoors at night, short echo. Aggressive, terrifying horror creature sound. |
| z_alert_2 | 5 | 0.7 |  | A sick cow-like beast bellows a warning: a low choking groan that swells into a long, rasping, broken moo-roar, bones creaking in its throat, ending in a wet snarl. Close, outdoors at night, short echo. Menacing horror. |
| z_growl | 8 | 0.6 |  | Three separate low, wet growls of a large cow-like monster right next to you in the dark, each about two seconds long with a short silence after it: a guttural rumbling growl, a snorting snarl with saliva, a deep rattling breath that turns into a growl. Very close and intimate, dry. Menacing horror creature. |
| z_chase_loop | 10 | 0.5 | yes | Continuous heavy, ragged breathing and low growling of a huge beast running right behind you: fast wet snorts, deep chest rumble, saliva, grunts in rhythm with its gallop. Close, outdoors at night. Relentless, frightening. |
| z_hooves_loop | 6 | 0.6 | yes | Heavy hooves of a large cow galloping fast on a packed dirt road, a steady four-beat gallop, thudding impacts with gravel crunching, heard from a few metres away. Outdoors at night. |
| z_bell | 6 | 0.7 |  | An old dented iron cowbell hanging from a cow's neck clanks four separate times with gaps between: a dull, hollow metallic clonk with a short rattle of the clapper. Outdoors at night in an open field, faint distant echo. Eerie and lonely. |
| amb_night_field | 30 | 0.5 | yes | Night in an empty steppe field in late August: a cold steady wind moving through dry corn stalks and tall dry grass, leaves rustling and scraping, sparse lonely crickets far away, a faint low hum of a distant power line. Wide open space, nobody around. Desolate, tense and quiet. |
| amb_dusk_river | 30 | 0.4 | yes | A late summer evening by a calm river at the edge of a small town: gentle water lapping against the bank, crickets starting to chirp, a few birds settling in the trees, distant traffic and a dog barking far away, a light warm wind in the leaves. Peaceful and slightly melancholic. |
| amb_corn_ride | 10 | 0.6 | yes | Pushing steadily through a dense field of tall dry corn: stalks and long dry leaves brushing, scraping and slapping continuously, rustling all around, close and loud. Outdoors at night. |
| amb_corn_stalker | 8 | 0.6 |  | Something large moving through a dry cornfield nearby in the dark: three separate bursts of stalks being pushed aside and snapping, rustling leaves and heavy steps, each burst stopping abruptly into silence. Close, unseen, tense horror. |
| amb_lamp | 8 | 0.6 | yes | A dying fluorescent tube light in a small tiled toilet room: a constant electric buzz with an unstable flicker, irregular ticking and crackling of the starter, the hum dropping out and stuttering back. Close, small room. |
| ev_bridge | 7 | 0.6 |  | The broken edge of an old concrete bridge gives way: a sharp crack, concrete crumbling and grinding, steel rebar groaning, chunks of concrete tumbling down and splashing heavily into a river far below, small debris trickling after. Outdoors at night, open air echo. |
| ev_scream_toilet | 3 | 0.7 |  | A teenage boy screams in sudden terror inside a small toilet room behind a closed wooden door: one short, sharp, shocked scream, muffled by the door, heard from the next room. |
| ev_scream_far | 3.5 | 0.7 |  | Far away in a dark field at night a teenage boy lets out a desperate scream of terror that is suddenly cut off. Distant, wide open air, a cold echo trailing after. |
| ev_drag | 6 | 0.6 |  | Something heavy, like a body, being dragged slowly through dry grass and thorny bushes: rustling and scraping, small branches snapping, with short pauses. Close, outdoors at night. |
| bike_tyres | 8 | 0.6 | yes | Close recording of a bicycle rolling steadily on smooth asphalt at a moderate speed: only the soft continuous hum and whir of the rubber tyres on the road. Outdoors, quiet evening. |
| bike_freewheel | 5 | 0.7 | yes | Close-up of a bicycle rear hub freewheel while coasting: a fast, steady, crisp mechanical ticking of the pawls, about twenty clicks a second, at a constant speed, only the ticking. |
| bike_chain | 6 | 0.6 | yes | Close-up of an old steel bicycle being pedalled at a steady relaxed pace: only the drivetrain, the chain running over the sprockets with a soft metallic rattle and a light rhythmic creak of the cranks once per turn. |
| bike_rattle | 5 | 0.6 |  | An old steel bicycle rolls over three separate bumps on a road: each one a short loud metallic rattle of the mudguards, a chain slap and a faint bell ding, with a silence after each. |
| bike_bell | 3 | 0.7 |  | Two rings of an old chrome bicycle thumb bell, a bright metallic double ring, outdoors. |
| bike_brake | 5 | 0.6 |  | A bicycle braking hard on asphalt twice: each time the rim brakes squeal for about a second while the tyre skids briefly, then a silence. Outdoors. |
| step_concrete | 6 | 0.6 |  | Close recording of one person in sneakers walking at an even pace on rough asphalt and concrete, eight separate footsteps with a clear short gap after each, the steps start immediately. Only the footsteps, outdoors. |
| step_grass | 6 | 0.6 |  | Close recording of one person in sneakers walking at an even pace on dry grass and packed earth, eight separate footsteps with a clear short gap after each, the steps start immediately. Only the footsteps, outdoors. |
| step_gravel | 6 | 0.6 |  | Close recording of one person in sneakers walking at an even pace on loose gravel, eight separate footsteps with a clear short gap after each, the steps start immediately. Only the footsteps, outdoors. |
| step_wood | 6 | 0.6 |  | Close recording of one person in sneakers walking at an even pace on old wooden floorboards, eight separate footsteps with a clear short gap after each, the steps start immediately. Only the footsteps, indoors in a small room. |
| step_metal | 6 | 0.6 |  | Close recording of one person in sneakers walking at an even pace on a steel plate floor, eight separate footsteps with a clear short gap after each, the steps start immediately. Only the footsteps, outdoors. |
| step_hay | 6 | 0.6 |  | Close recording of one person in sneakers walking at an even pace on dry straw on a barn floor, eight separate footsteps with a clear short gap after each, the steps start immediately. Only the footsteps, indoors in a barn. |
| step_water | 6 | 0.6 |  | Close recording of one person in sneakers walking at an even pace on ankle-deep water in a shallow puddle, eight separate footsteps with a clear short gap after each, the steps start immediately. Only the footsteps, outdoors. |
| breath_male_heavy | 8 | 0.6 | yes | A teenage boy breathing heavily through his mouth after running: steady deep in and out breaths, slightly shaky, very close, only breath and no voice. |
| breath_male_exhausted | 8 | 0.6 | yes | A teenage boy completely out of breath after a long sprint: fast ragged gasping breaths with a slight wheeze, very close, only breath and no voice. |
| breath_female_heavy | 8 | 0.6 | yes | A teenage girl breathing heavily through her mouth after running: steady deep in and out breaths, slightly shaky, very close, only breath and no voice. |
| breath_female_exhausted | 8 | 0.6 | yes | A teenage girl completely out of breath after a long sprint: fast ragged gasping breaths with a slight wheeze, very close, only breath and no voice. |

## Кратко (RU)

Для первой главы сгенерировано 35 звуков ElevenLabs (плюс три тестовых крика, одобренных владельцем), всего 3 085
кредитов, по 10 кредитов за секунду заказанной длины. Нарезано и выровнено 79 файлов. Подключено:
- голоса Зорьки по фазам: далёкий крик, обычное мычание, рёв перед атакой, рык, колокольчик, дыхание в погоне, топот;
- фон вечера и ночи, шелест кукурузы, гудение лампы;
- обрушение моста, два крика, волочение на записи;
- велосипед: шины, трещотка, цепь, звонок, тормоз;
- шаги на 7 поверхностях;
- дыхание игрока (мужское и женское).

Новый «режиссёр страха» ночью раз в 45–110 с включает далёкий крик, порыв ветра или шорох в кукурузе. Звуки я не
слышал, их должен прослушать владелец. Старые скрипты `tools/make_audio_pass.py` и `tools/make_cow_sounds.py`
перезапишут новые файлы, если их запустить.

## Added later (2026-12-18, wind)

| set | seconds | influence | loop | prompt |
|---|---|---|---|---|
| amb_wind_gusts | 16 | 0.55 | yes | Cold night wind moving over an open dry steppe and cornfields. A steady low airy rush with long gusts that swell slowly, peak and fade away, dry corn leaves and tall grass hissing and rustling in each gust, a soft hollow rumble underneath, lonely and uneasy, continuous from the first second to the last. |

Cost 160 credits (10 a second). The file holds one swell; the in-game level follows the wind curve. Unheard.

## Added later (2026-12-20, the cow)

The cow's voice is now `CowVoice`, with new takes and other levels: see `docs/COW_VOICE.md`. Where it differs from the
table above (who plays the far call, the bell, the growl, the dread gaps), that file is right.
