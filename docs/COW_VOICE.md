# The cow: what is heard, and how she comes and goes (COW_VOICE)

Date: 2026-12-20. Branch `claude/cow-sounds-a9b16c`. Covers the riverside road (night), the steppe road and the farm.
I cannot hear: everything below is numbers, spectrograms and frames. The list for the owner's ear is at the end.

## Why nobody ever heard her

| Cause | Evidence |
|---|---|
| The dread sounds were under the wind. `StoryNarrator.cue` speakers are at full level at 4 m only; the far call came from 90-160 m | measured in the engine: the call reached the ear at -38 LUFS (its first 3 s; -32 at its loudest), the night bed is at -28.7 |
| The gallop and the chase breathing were under it too | at 25 m: -37.0 and -34.7 LUFS |
| On a screen faster than 60 Hz the host's gallop faded out: her speed was measured from frame to frame, and between two physics steps she does not move | `test_the_gallop_is_heard_at_any_frame_rate` |
| A standing cow made no sound at all: the bell needs walking, the bellow needs the states ALERT or WINDUP, which the story's cow never enters | `N1Zorka`: HOLD is PATROL without movement |
| `DreadDirector` is off while the cow is shown, and on the road her silhouette stands there for the whole walk | `SteppeStory.dread_cow_shown` |
| `cow_moo` (2 takes) was played by nobody; `CowSfx.play_idle`, `play_alert`, `play_transform` had no caller | search of the code |
| On the farm Zorka was silent until she charged; only single bell cues | `FarmHunters` |

Not the cause: the SFX bus (0 dB), the listener (on in the SubViewport), `area_mask` (only reverb zones), the RPCs (every
peer plays a cue).

## What the research says, and what was done with it

| Finding | Source, how far it was checked | Here |
|---|---|---|
| Rough sounds (fast loudness modulation, 30-150 Hz) are rated more frightening (r = 0.65) and drive the amygdala | Arnal et al. 2015, https://pmc.ncbi.nlm.nih.gov/articles/PMC4562283 (read) | roughness is kept for the hunt: new roars, harsh and broken; the moos stay smoother |
| Rising loudness, a sound that comes nearer, works as a warning | Bach et al. 2008, https://edoc-vmtest.ub.unibas.ch/30439/1/bhm040.pdf (search summary only; the page did not open). The link to threat is debated: https://ora.ox.ac.uk/objects/uuid:cb620af0-c1ab-40b0-8ce9-d044f8195a24/files/rf4752j85x (summary only) | sounds follow her body, so a charge swells by itself |
| Layers by distance, with a layer of its own for the chase | Dead by Daylight, https://deadbydaylight.wiki.gg/wiki/Terror_Radius (read): three equal parts of the radius, a fourth layer in a chase; radius 24-32 m | FAR, ROAM, NEAR, HUNT; NEAR starts at 30 m |
| Wrong sound cues did not raise fear overall (30 players, p = 0.38 and 0.11). Players who first had reliable cues and then unreliable ones were more afraid afterwards (p = 0.04, one group of 15) | Amnesia experiment, https://theses.liacs.nl/pdf/20152016-KockesenG.pdf (read) | the cues are honest: the bell always means where she is, its silence always means she comes. No fake warnings |
| A sound that is hard to place, and one from behind, was judged scarier | Ekman and Kajastila, as reported in the thesis above | the far call comes from any side; she appears where nobody looks |
| The creature's presence empties the room of other noise | Alien: Isolation, https://www.pcgamer.com/uk/the-audio-of-alien-isolation (search summary only) | the beds sink by 7 dB within 30 m of her |
| Music tied straight to the monster's distance gives it away | Alien: Isolation, https://audiotechnology.com/?p=29542 (search summary only; the page refused) | not used: our bell is meant to give her away, the owner's script asks for it |

## The layers (`game/audio/cow_voice.gd`, child "Voice" of every cow, not of the farmer)

| Layer | When | What | Silence between |
|---|---|---|---|
| FAR | beyond 70 m | `cow_far` (4 takes) | 22-50 s |
| ROAM | 30-70 m | `cow_moo` (5), bell, hoof steps as she walks | 10-24 s |
| NEAR | within 30 m, not hunting | `cow_breath` (2) 55 %, `cow_growl` (3) 35 %, a moo 10 %; bell, steps | 1.8-5 s |
| HUNT | she runs at somebody | `cow_roar` (3) 75 %, `cow_alert` (2) 25 %, over the gallop and the chase loop; **no bell** | 0.3-1.6 s |

- The host picks the moment, take and pitch and sends one call; every peer plays it from her mouth. Steps are each
  peer's own, from how she moves there. No take twice running.
- Unseen on the farm: `FarmHunters` walks a point (`CowVoice.ghost`) to and fro in the corn along the side the team is
  on; the bell (two to five clanks, then 75-190 s of nothing; at the edge of her corn 12-26 s), seldom a moo (7 times the
  silence; both rarer since 2027-01-01, docs/AUDIO_PASS.md section 9) come from there. When somebody goes too far the bell
  stops. While the story keeps a quiet (`dread_quiet`: the meeting, the escape) the unseen cow is silent.
- With no cow on the map or in sight `DreadDirector` plays every 80-210 s; at least every third sound is her call. Where
  she walks unseen she calls for herself and it plays only the wind: there is one cow.
- The change into the combat form now has its sound (`CowSfx.play_transform`).
- Superseded and left unused: `sfx/cow/cow_idle_*` (28 LUFS, too quiet to carry) and `sfx/cow/cow_alert_*`.

## Levels at the ear

`python tools/audio/cow_levels.py GODOT OUT_DIR` plays everything through the engine and records the Master bus (loudest
400 ms, LUFS). Night bed: -28.7.

| Sound | Distance | At the ear | Over the bed |
|---|---|---|---|
| far call | 90 / 150 m | -16.8 / -22.3 | +11.9 / +6.4 dB |
| moo | 60 / 35 m | -19.9 / -14.5 | +8.8 / +14.2 |
| bell | 40 / 15 m | -19.1 / -15.1 | +9.6 / +13.6 |
| breath, growl | 15, 20 m | -16.6, -18.5 | +12.1, +10.2 |
| hoof step | 15 m | -20.1 | +8.6 |
| roar | 30 / 8 m | -11.5 / -10.3 | +17.2 / +18.4 |
| gallop, chase loop | 25 m | -15.3, -18.7 | +13.4, +10.0 |
| **before:** far call at 125 m; gallop, chase loop at 25 m | | -38.2; -37.0, -34.7 | -9.5; -8.3, -6.0 |

The same formula is checked in `tests/test_cow_voice.gd`, without an audio device.

## Nobody sees her come or go

`CowSight` (the rule): a place is watched when for any living player one of five points of her body is within 72 degrees of
the view (a 100 degree view on 16:9 reaches 68 in the corners), nearer than 170 m, with nothing solid between. Invisible
walls (map bounds, the barrier at the herd, the track end of the farm) do not count as cover. Corn does: 20 m along the rows or a few rows across
them; so does the thicket at the tree. The dead look through living eyes, so they need no check of their own.

`CowStage` (the entrances and exits, host):
- she appears at the wanted place only when it is unwatched and at least 9 m from everybody;
- else she starts at the nearest unwatched place with open ground between and walks or runs in;
- she goes when nobody has seen her for 0.4 s; while she is looked at she walks off (runs when somebody is within 25 m)
  until nothing of her is seen;
- a place change is an exit and an entrance. Only behind a black screen (the card after a death, a checkpoint) is she
  simply moved;
- a charge that gets nowhere ends and she makes off for a few seconds before she tries again from elsewhere;
- on the other peers she is put in place at once (`Zorka.snap_to`), poses sent before that are dropped: without it she
  would glide into view from where she was last;
- she leaps over a low barrier such as the guardrail (`N1Zorka.can_vault`).

| Scene | Before | Now |
|---|---|---|
| The bikes | popped up at the bikes, vanished after 2.4 s | runs in out of the dark when they are watched, stands 2.4 s, makes off |
| The cow on the hill, the watch points (18) | put right into the view; "unseen" meant outside 38 degrees, while the screen shows 54 to the side | stands where the player will see her when he turns; gone once she is out of every view |
| Out of the dark (19-20) | silhouette swapped in and out | the same rule; a charge that fails ends with her walking off |
| The herd (21) | the nearest herd cow was swapped for her in plain view | she is a herd cow nobody looks at; if all are watched she runs out from behind them |
| The corn of the farm | always 22 m to one side | 18-40 m away, out of sight in the corn; leaves the same way |

Known limits: windows of the house are solid to the rule, so a cow outside a window counts as hidden. When every way to a
watched place is in view she waits; at the bikes the wreck then happens without her after 15 s. The older maps
(`n1_station` with `N1Chase`, `barn_east`, chapters 3-5) keep their own ways of hiding her (`go_away`, `go_backstage`).

## She repeats what she has heard (2026-12-31)

The rule of `docs/SCARES.md`: what she hears she says again, a little lower and out of tune. It never replaces the layers above, and it is
as honest as they are: whatever is repeated comes from where she is.

| What | Where | When | Honest how |
|---|---|---|---|
| Two rings of a bike's bell (`bell_cow_far`, then `bell_cow_near`), after somebody rang and Arman answered with two | the ride after the locusts, `ThirdBell` | 2 s after his answer; at most twice in an evening, 52 m and then 17 m behind the last of them, beside the road where no lamp stands | on this ride she walks behind them: the two steps at the bus stop are hers too. She does not come closer and does not hunt yet, so nothing is announced that then does not happen |
| Arman's phone (`arman_ring_body_loop`, dull, as through a body) | the corn, `PhoneInHer` | once by itself between metre 44 and 84, only while she just listens (closeness under 0.45), 10.7 s; at once for whoever dials 261806 there (three times at most; that one call gets through although there is no network) | it hangs on her body every frame, on every peer; it breaks off at closeness 0.86, before the claw (1.0) and before she comes for anybody, and with every other act. The hunt does not know of it: one warning more, never less |

Nothing of the deck comes in the corn, not in the lull either: every stalk that moves there is hers. (Two cards that waited for the lull were taken
out on 2026-12-31: it lasts four seconds on that level and lies in the calm after the locusts, so they hardly ever came.)

**Never her cowbell**: that one is real, it hangs on her neck and means where she is (HUNT is its silence). A repeated sound is always
a thing of theirs: a bike's bell, a phone.

At the ear, in the dead air after the bus stop (bed -36 dB RMS over half a second): Arman's own rings -20, the far pair -26, the near one is 3 dB
louder than measured first (-28). The phone at 20 m: 4 to 12 dB over the bed between 250 and 1000 Hz, nothing above. Nobody has heard them yet.

## New sounds (2026-12-20)

`tools/make_cow_voice.py` holds the prompts and the cutting. 55 s in 7 requests, 550 credits; 2 895 of 40 000 left
this month. `cow_roar_1..3`, `cow_breath_1..2`, `cow_step_1..5`, `cow_moo_3..5`, `cow_far_4`.

## For the owner's ear (unheard by me)

1. `cow_roar_1..3`: frightening, or comic? 2. `cow_moo_3..5`: wrong enough? They end rather abruptly on the spectrogram.
3. `cow_breath_2` has a groan in it: a breath or a moan? 4. `cow_far_4` beside the older calls. 5. `cow_step_*`: hooves, or thumps?
6. In the game: is the far call too often or too loud, does the bell on the farm tire, do the roars pile up over the chase loop?

## Кратко (RU)

Корову не было слышно, потому что далёкий крик, топот и дыхание погони приходили к игроку тише ветра, топот у хоста
пропадал при частоте выше 60 кадров, стоящая корова молчала, а режиссёр страха был выключен, пока она видна. Теперь у неё
четыре слоя голоса: далеко, бродит, близко, погоня. Колокольчик звенит, пока бродит, и замолкает, когда она идёт к вам. На ферме
она ходит в кукурузе вдоль забора и её слышно. Появляется и исчезает только там, куда не смотрит ни один игрок; если на неё
смотрят, приходит и уходит своим ходом, через отбойник перепрыгивает.
