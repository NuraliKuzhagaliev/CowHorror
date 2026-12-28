# A11. The cow, the farmer, the director of fear: how they feel now and what to do

**Кратко (RU)**
1. Погоня в поле кажется лёгкой, потому что она и есть беспроигрышная: код считает путь коровы так, чтобы едущий на полной скорости никогда не был задет. Игрок только держит W. За поездку около 5 волн.
2. «Тишины» между волнами нет: корова в кукурузе считается охотящейся, поэтому ревёт примерно раз в пять секунд, и играет музыка погони. Настоящее предупреждение тонет в этом шуме.
3. Рывок перед фермой: кадр 0,35 с при смене карты, потом метров за 85 до забора корова на миг почти встаёт (1,4–1,9 м/с), а дальше просто бежит сзади в 16 м. Кульминации нет.
4. Превращение коровы у фонаря происходит за один кадр, хотя готовая анимация на 5,6 с и звук ломающихся костей уже есть в игре.
5. Фермер похож на машину: ходит от точки к точке, стоит 2 с, не поворачивает голову на шум, ищет, вращаясь на месте. Нет стадии «кажется, он меня заметил», поэтому нет и моментов «чуть не попался».
6. Режиссёр страха на ферме почти не работает: отдыха не даёт, посылает фермера к клетке с пойманным, пугающих событий для глав 1–2 нет. Половина правок дешёвые (до дня каждая).

---

## 0. How this was checked

| Mark | Meaning |
|---|---|
| **[code]** | read in the code of `main` at commit 67033c4, line given |
| **[sim]** | I copied the rules of `field_hunt.gd`, `field_wave_draw.gd` and `ArrivalChase.pace` into a small Python script outside the repository (session scratch folder) and played 300 rides for one rider and 300 for four, at a steady 6.5 m/s. The random numbers are not Godot's, the ranges are the same |
| **[calc]** | arithmetic from constants in the code |
| **[idea]** | my proposal, not tested |

I did **not** start the game, so nothing here was seen or heard in motion. I looked at a few old captures (22 December) of the
transformation and the field. Every "a player sees" line below follows from the code and needs one look in the game.

Paths are from the repository root. Numbers for the farmer are "four players / solo" where they differ.

---

## 1. What the two monsters really are today

### 1.1 The cow in chapters 1 and 2 has no brain

`Zorka` (1910 lines) has senses, search, hiding checks, charge, escalation. In the current chapters **none of it runs**. The cow
is `N1Zorka`: sight returns 0, noise is ignored, "backstage" is ignored (`game/story/n1/n1_zorka.gd:156-165`). A script tells
her where to run and how fast. That is a fine choice for a set piece. But it means all her life must come from the script,
and the script only knows "goal" and "speed".

| Part | Script | What she does | Can a rider at full speed lose? |
|---|---|---|---|
| Under the lamp | `cow_reveal.gd` | walks 5 m into the light, at 3.0 s becomes the monster, over at 5.4 s | no |
| Road | `steppe_chase.gd` | keeps 10 m behind, never slower than 5.9 m/s | no (bike 6.5) |
| Leap over the team | `steppe_chase.gd:445-483` | 1.9 s arc, 14 m high, lands in the herd, 1.7 s of tearing | no |
| Corn, about 385 m | `field_hunt.gd` | waves: across in front, feint, head-on, beside and across | **no, by design** |
| Last 100 m | `arrival_chase.gd` | trails behind, waits if near | no (only after 20 s of standing) |
| Farm corn | `farm_hunters.gd` | a bell sound walks along the fence; in the deep corn she runs in at 13 m/s and kills | yes, if you walk out there |
| Finale | `farm_finale_show.gd` | eats the farmer, stands on two legs | only after 9 s of waiting |

### 1.2 The farmer has a real brain

| State | Pace, m/s (4 / solo) | What the player gets | What is missing |
|---|---|---|---|
| PATROL | 2.4 / 1.8 | whistle every 9 to 40 s, heavy steps, lantern, lamps falter near him | stops 2 s at a marker, looks at nothing, does nothing |
| ALERT | 0 | whistle breaks off, a sniff | he does not turn to the sound |
| INVESTIGATE | 3.9 / 2.9 | walks to 2 to 4 m from the sound | no caution, no lantern lifted |
| CHASE | 5.4 / 4.05 | roar, panting, eyes on you | begins with no "he noticed" moment |
| lunge | 8 / 6 for 0.6 s | a burst every 2.5 / 4.4 s | no tell |
| SEARCH | 3.9 / 2.9 | four places near, up to 45 s | turns on the spot like a plate |
| indoors, folded | x0.55 | he bends under ceilings, very good | |
| underground | crawl 2.2, hunting 2.7 | scratching, bell of the keys | |

Player: walk 3.74, sprint 5.2 (about 7 s of stamina), crouch 1.4.

Senses **[code]** `farmstead_farmer.gd:26-38, 143-155, 455-484`:
sight 28 m in the dark and 55 m with a torch (solo 18 / 36), cone 140 degrees (solo 91), feels anybody not crouched within 4 m
(12 m if running). Hearing: ignores every noise with a radius under 6 m.

### 1.3 The director of fear

`MonsterDirector` is one node for the whole game and it runs on the farm. What it does there:

| Rule | On the farm |
|---|---|
| End a chase that is too long (40 s) or too hot | calls `go_backstage`, which the farmer has emptied (`farmstead_farmer.gd:533`). **Nothing happens** |
| Send the monster to the player who was left alone longest | every 14 to 20 s; also counts players in cages |
| Small scary events when it is quiet | the list for chapters 1 and 2 is empty (`monster_director.gd:26-31`) |
| Harder after two escapes | starts at chapter 3 (`escalation_tracker.gd:13`) |

`DreadDirector` adds a far call or a gust of wind every 35 to 80 s. That is all of the "fear" direction on the farm.

---

## 2. What works well (keep it)

- **The farmer's walk.** `GiantStride` computes the pose from his real speed: feet stay planted, walk grows into bounds, he folds
  under ceilings and goes on all fours. This is above the level of the genre.
- **His sounds are tied to real steps** and to his state; the whistle that breaks off mid-tune is an excellent tell (`farm_voice.gd:105-110`).
- **Lamps falter near him** (`farm_voice.gd:204-217`): readable, needs no interface.
- **He never teleports** and is always somewhere real.
- **The catch**: scream in the face, thrown over a shoulder or dragged by a leg, the victim looks back over the yard. Shareable already.
- **The key on his belt** with the cow bell: sneaking up behind a busy giant is the best stealth idea in the game.
- **The cow never pops in or out of view** (`CowStage`, `CowSight`).
- **The herd leap** and rigid-body cows are a strong picture.
- **The transformation animation** (cow, torn ribs, face falls off, claws unfold) is finished and good on the old captures. It is just not shown (see M3).
- **Fair warnings**: nobody is killed on the bike without at least 1 to 1.6 s of roar.
- **Dead cows' heads turn** in the cowshed, crows give you away.
- **Tests and seeds**: the field ride is pure logic, so new rules can be checked in seconds.

---

## 3. Problems, ranked by how much they hurt the feeling

### M1. The field chase cannot be lost and gives nothing to do
**Player:** holds W, steers a little (the handlebar even pulls itself back to the track), the monster always misses. By the third
wave it is a light show.
**Cause [code]:** the rule is written down: `field_hunt.gd:7-8`. Her crossing point is solved so that the first rider is still 3 to
5 m short of it (`:315-320`); head-on she takes the free side (`:336-337, 347-349`); beside the team she jumps to where the last
one *was* (`:367-369`). `tests/test_field_hunt.gd` even asserts "never touched".
**Numbers [sim]:**

| | solo | four |
|---|---|---|
| time of the wave part | 53 s | 53 s |
| waves | 4 to 5 | 4 to 5 |
| closest, across in front and feint (median) | **6.7 m** | 5.1 m |
| closest, head-on (median) | 3.2 m | 3.3 m |
| closest, beside and across (median) | 3.6 m | 3.7 m |
| share of time she is up and visible | 43 % | 43 % |

Two waves of four pass almost 7 m ahead of a solo rider at night.
**Fix [idea]:** keep "a good rider gets away", but make *good* mean more than W.
1. Every wave threatens a **lane** (left, middle, right of the track). The tell shows which: the red glow and the shadow of a claw fall on that part of the track at least 1 s before.
2. Who stays in it is **clipped**, not killed: wobble, speed down to 60 % for 1.5 s, torch goes out, fear +15. Clipped twice within 10 s, or stopped: caught.
3. New wave **"straddle"**: she stands over the track, her body hangs about 4 m up. You ride **between her legs**. The legs are 5 m already; this is the picture people will clip.
4. Solo: 1.3 s of tell instead of 1 s, one clip more.
5. Cut the handlebar pull to what is needed at the map's edge (it starts at 12 m now, that is fine).

**Done when:** in the simulation a rider who only holds W is clipped 1 to 3 times and is not killed; one who reacts in 0.5 s is never clipped.
Severity: breaks the feeling. Cost M. **Needs the owner** (his rule: "full speed gets away").

### M2. There is no silence between the waves
**Player:** hears roar, gallop, breathing and chase music from beginning to end. The roar that means "now" sounds like all the others.
**Cause [code]:** while she creeps low in the corn she is driven faster than 4.5 m/s, and `n1_zorka.gd:179` then puts her into CHASE
(`is_calm` is set false at `field_ride.gd:146, 170` and never true). In CHASE: `CowVoice` layer HUNT roars with gaps of 0.3 to
1.6 s (`cow_voice.gd:39, 162`), the chase loop and hooves play (`zorka.gd:413-424`), the music goes to the chase layer within 30 m
(`music_director.gd:71-83`). A roar lasts about 4 s, so one starts about every 5 s.
**[sim]:** 94 to 95 % of the "silent" time she moves faster than 4.5 m/s.
This contradicts the story bible (5.6: "only the rustle is heard") and `field_ride.gd:4-5`.
**Fix:** a real STALK voice. No roar, no gallop loop, no chase music. Only the corn breaking and **her bell**. When the bell stops,
she strikes a second later. That teaches the rule of the farm ("the bell went quiet") before it can kill there. Needs one flag
from `FieldHunt.is_up` to the voice, the loops and the music.
Breaks the feeling. Cost S. Owner's ear.

### M3. The great transformation is skipped
**Player:** camera locked, an ordinary cow under the lamp, and between two frames another creature stands there. Then only the legs grow.
**Cause [code]:** `cow_reveal.gd:119` calls `set_combat(true, false)`; `false` means "jump to the end". The 5.6 s timeline
(`zorka_combat.gd`: hide tears, ribs, the face drops off, claws unfold) is not played. The sound made for it (`cow_transform_1/2.wav`,
4.5 s, bones and flesh) plays only with the animated version (`zorka.gd:1502-1513`), so the scene uses a creaking bridge
at a lower pitch instead (`cow_reveal.gd:13, 123`). `keep_her()` at `:149-150` would also cut an animated version short.
The animated way is used only in `_update_combat`, which in these chapters means the last 10 m of a run in the corn, under a second.
**Fix:** play the timeline about 1.6 times faster (3.5 s) from 1.9 s on, let the legs grow in its last part, play the transform sound,
one beat of silence before it. Lengthen the scene from 5.4 to about 6.5 s.
Breaks the feeling. Cost S. (The owner's script asks for about 2 s of change "before your eyes", so this is his scene, only shown.)

### M4. The farmer never "almost" notices you
**Player:** he walks and whistles, then roars and runs. No moment of "did he see me?". Being caught feels like a switch.
**Cause [code]:** the brain does have a filling sight meter, but nobody can see it. It fills in 0.46 s at 5 m and 1.2 s at the edge
of sight for solo, 0.33 to 0.9 s for four (`farmstead_farmer.gd:467-468`, `difficulty_table.gd:60-66`). Nothing in his body, voice or
lantern reads it. The whistle stops only when the state changes. `_stares_at()` returns "straight ahead" unless he already hunts
(`farmstead_farmer.gd:375-379`).
**Fix [idea]:** three visible steps. The tools exist: `rig.look_at`, `rig.show_light`, sniff, the breaking whistle.

| Meter | He does | Player learns |
|---|---|---|
| 0.25 | the tune breaks off, his head turns to you, the body goes on | freeze |
| 0.5 | he stops, lifts the lantern towards you, sniffs, 1 to 2 s | get out of the light |
| 0.8 | two slow steps to you, leaning forward | last chance |
| falls to 0 | a grunt, lantern down, walks on, tune starts again later | **near miss** |
| 1.0 | roar, run | |

Beyond 8 m the meter must fill in 2 to 3 s, near him stay fast. The value goes to the clients with his pose.
**Done when:** a bot run through the farm gives at least three near misses for each chase.
Breaks the feeling. Cost M. This is the single best change for the farmer.

### M5. The jerk before the farm, and a flat ending
**Player:** the picture stops for a moment in the corn; later the monster behind nearly stands still, then trots after. The last
hundred metres are the calmest of the ride.
**Causes [code, calc]:**
1. The change of level under the wheels: the longest frame is **0.35 s**, measured by the team on an RTX 4060 (`docs/MAP_EDGES.md`, section 4). A weaker laptop will show more. A camera jolt covers it (`seamless_cut.gd:29, 175-177`).
2. `FieldEnd` hands her over 11 to 17 m behind the last rider (`field_end.gd:51-59`, `field_hunt.gd:167-168`). `ArrivalChase.pace()` gives **1.4 m/s** at 13 m or nearer (`arrival_chase.gd:195-196`). **[sim]**, 300 rides: about 83 m before the fence her speed drops at once from about 6 to **1.4 to 1.9 m/s** (median, four and solo), stays under 4.5 for about 0.7 s, and then she settles **16.5 m** behind for good.
3. Below 4.5 m/s her state flips to PATROL: chase breathing off, **the calm bell on**, and back again a moment later.
   While she gets behind the team she sometimes runs straight through a rider and nothing happens (3 rides of 300 solo, 8 of 300 with four **[sim]**): in FOLLOW nobody can be touched (`field_hunt.gd:146-149`).
4. On that stretch there is no warning, no shake, no red light, no wave. She can take somebody only after 20 s of waiting (`arrival_chase.gd:30, 178-191`).
**Fix:** (a) her pace on the last stretch is never below the last rider's speed minus 0.5, with acceleration (M8); (b) hide the long
frame in a chosen moment: she crosses close by, a wall of corn and dirt fills the screen for 0.4 s, the level changes behind it; also
split the entry of the model into several frames; (c) give the arrival a peak: one last wave at 60 m, and at the gap she slams into the
fence and **a claw comes through the bars** after the last one crawling. No kill, only a touch.
Breaks the feeling. Cost M ((a) alone is S). (c) needs the owner.

### M6. Nobody lives on this farm
**Player:** watches him from the hayloft: marker, two seconds, marker, two seconds. No reason to be here.
**Cause [code]:** `zorka.gd` `_patrol` (`:868`: `_patrol_until = _clock + 2.0`) and `_pick_patrol_goal`
(`farmstead_farmer.gd:708-726`). No chores, no places, no poses except carry and choke. The owner's script says he sometimes sits
in the bedroom; that is not built. Before the sack scene he does not exist at all.
**Fix [idea]:** 7 or 8 **chores**: a place, a pose from `GiantStride`, a sound, 10 to 30 s.

| Chore | Pose needed | Sound | Use for the player |
|---|---|---|---|
| chops at the block in the slaughterhouse | arm up and down | chop, heard over the yard | you know where he is; he hears worse |
| feeds the dead cows, talks to them | reach, bend | mutter, bucket | key and belt job |
| sits on the bed | sit | springs, slow breath | the keys hang by that door |
| **stands at the upstairs window with the lantern** | stand, look | silence | you see him seeing you |
| counts the cows with a finger | point | numbers mumbled | the diary says he counts them |
| washes his hands at the trough | bend | water | |
| looks under the tarp of the truck | bend, light | grunt | danger grows |

First two parts of the truck: a loop players can learn. After the third the loop breaks: he skips the bed, stands in the dark
without whistling. (This builds on FUN_PASS 2.1.)
Breaks the feeling. Cost L for all, M for the first four.

### M7. A near miss has no weight
**Player:** a five-metre-legged thing passes three metres away, and the handlebar does not even tremble.
**Cause [code]:** the only shake in the field comes with the roar (`field_ride.gd:190-192`), up to several seconds before she passes.
Nothing happens at the closest moment.
**Fix:** one event `passed_by(player, distance, side)` when she is nearest and within 7 m: camera pushed away from her, a rush of air
with a pitch drop, leaves and clods across the view, handlebar kick, torch flickers, the hero gasps, fear +8, gamepad rumble. Use the
same event for the farmer's missed lunge (within 2.5 m) and for a wardrobe he walks past.
Breaks the feeling. Cost S to M.

### M8. The cow has no weight
**Player:** a creature as high as a bus starts, stops and turns like a mouse pointer; her legs flicker and slide.
**Cause [code]:** `n1_zorka.gd:186-190` sets the velocity directly: no acceleration, no braking, turning 344 degrees a second at any size.
**[sim]:** about **16 times a ride** her speed changes by more than 3 m/s within one tick.
Legs: strides are widened 1.45 times for the long legs (`zorka_leg_growth.gd:23, 96`), but the clip speed is still chosen for the short
ones (`zorka_clips.gd:223-228`, nominal 8 m/s). So planted claws slide back about 45 % too fast, and at 14 m/s the cycle takes 0.23 s
**[calc]**. That is an insect, not a giant. The thunder is a loop that does not know the steps; the `stride` signal of the body has no listener.
**Fix:** 1) speed ramp (about 18 m/s² up, 14 down), a crouch of 0.3 s before a strike, lean into turns (S). 2) Clip pace divided by the
stride factor (S). 3) Planted legs: a claw stays where it hit the ground until the body has passed, then swings high; each landing
gives a thud, dirt and a shake by distance (M). The finale already has stepping long legs (`cow_farmer_beats.gd:151-169`), reuse the idea.
Clearly noticeable. Cost M.

### M9. His search is a turntable and a dice roll
**Player:** he comes to the wardrobe, spins once on stiff legs, leaves. Or he saw you climb in and walks past anyway. Or he grabs you
through the closed door.
**Cause [code]:** `farmstead_farmer.gd:675-678` rotates the whole body at 1.8 rad/s while the feet stand. If he **saw** you go in there is
still only a 60 % (solo) to 90 % chance that he checks (`zorka.gd:959-966`, `difficulty_table.gd:60-66`). When he does check, he takes
you as soon as he is within 2.3 m (`zorka.gd:1030-1041`): no hand on the door, no door opening.
**Fix:** saw you = always checks. Search = head and lantern sweep, small steps. At a hiding place: he stops, breathes, light falls
through the gap, hand on the door 1.5 s, then opens **or** lets go. Four beats from the same bricks (`rig.reach`, `show_light`).
Clearly noticeable. Cost M.

### M10. The director sends him to the cage
**Player (friend):** the farmer has just gone away from the barn, turns round and comes back. **Player (alone):** wakes, works the bolt
for 12 loud seconds, and he is near again.
**Cause [code]:** `monster_director.gd:308-316` picks the living player who was left alone longest and does not skip those in a cage or
asleep. The caged one is soon that player; alone he is the only one. `_dispatch` (`:277-286`) then overrides "goes at least 45 m away"
(`farmstead_farmer.gd:777-791`) within 14 to 20 s. It also overrides the visit to the truck (`farmstead_story.gd:302-306`): after some
40 m of walk he is sent elsewhere, so "he checks the truck more often with every part" hardly works.
**Fix:** skip the caged, carried and sleeping; do not dispatch while he is on an errand, on the way to the truck or leaving a cage.
After a rescue give the freed one 8 s in which he does not see them.
Clearly noticeable (for solo close to breaking). Cost S. I read this, I did not see it run: check it first with a log of his goals.

### M11. No rest, no false safety, no feeling of being watched
**Player:** pressure is always the same. He is always near, never strangely absent. Nobody ever looks at you from afar.
**Cause [code]:** section 1.3. Rest rule empty on the farm, no event list for chapters 1 and 2, 60 % of his walks go to 9 to 34 m from
a player and the director adds the nearest marker every 14 to 20 s.
**Fix [idea]:** give the director a **curve**: build up (2 to 3 min), peak (chase), rest (60 to 120 s: his whistle is far, on purpose), and
now and then a **false rest** (whistle stops, nothing comes). And a list of **sightings** which only show, never attack, each once a game:
- his lantern in the upstairs window; next look, dark;
- he stands in the open barn door with his back to you;
- wet footprints that were not there;
- in the steppe, before the tree: one cow by the road too many;
- two eyes shine back in the corn when your torch crosses them (cattle eyes really do that), then they are lower, then gone.

Rule: seen by one player only when possible, so he has to convince the others.
Clearly noticeable. Cost M. Sightings of the cow at the farm need the owner (his script: "only heard, not seen from the yard").

### M12. On the road she is behind you and you never know it
**Player:** rides at full speed, hears thunder, sees lamps die behind. Whoever does not look back never sees her.
**Cause [code]:** she settles 10 m behind; roar, red light and shaking start at 7 m (`steppe_chase.gd:22, 39`), which a full-speed rider never reaches.
**Fix:** throw her onto the road **ahead**: from 14 m her red glow and leg shadows run past you on the asphalt; every 8 to 12 s a surge to
5 m with the full warning, then she falls back at a guardrail or a lamp post she smashes; one lamp post falls beside the road. No new danger, only presence.
Clearly noticeable. Cost S to M.

### M13. He cannot hear you talk
**Player:** friends talk next to him in normal voices; he does not care. The genre's best trick is lost.
**Cause [code]:** normal speech is a noise of 4 m, 2 m with the default setting "Reduced" (`voice_chat.gd:25-28, 153`,
`settings.gd:45`); a shout is 6 m. He drops everything under 6 m (`farmstead_farmer.gd:32`, `zorka.gd:725`). Only a full shout gets through.
The panting of an exhausted player (4 m, `breath_noise.gd`) is dropped the same way.
**Correction:** `GENRE_ANALYSIS.md` counts "monsters hear voice chat" as done. For the farmer it is not.
**Fix:** a threshold per kind of noise: voice and breath from 1.5 m, footsteps as now. Normal talk heard at 5 to 6 m, whisper not. Tell
it once in play: he stops whistling when somebody speaks. Keep the setting "Off".
Clearly noticeable. Cost S, then a playtest with microphones.

### M14. The corn warning says the opposite of what you hear
**Player:** text "The bell has gone quiet. Go back." and at the same moment a bell rings beside him.
**Cause [code]:** `farmstead_story.gd:437-439` shows the message and plays `ai:cow_bell` 6 m away; the walking bell also goes on, because
she is silent only when she is already there (`farm_hunters.gd:417-437`).
**Fix:** at the warning strip the bell stops in the middle of a clank, 1.5 s of nothing, then one breath from the corn. Then the text, first time only.
Clearly noticeable (it breaks her only rule). Cost S.

### M15. He hears something and looks the other way
**Player:** drops a jack behind him; he freezes for a second facing the wall, then walks off to the place.
**Cause [code]:** ALERT only counts down (`zorka.gd:760-762`), no turn of body or head.
**Fix:** head first (0.2 s), then shoulders, lantern up, then steps. Direction with an error, so he may look *past* you.
Clearly noticeable. Cost S (part of M4).

### M16. Nobody can help a friend
**Player:** the giant runs past with my friend on his shoulder; I can only watch. In a chase I shout and he does not turn.
**Cause [code]:** in CHASE noise is ignored (`zorka.gd:722-739`); a noise counts only in the choice between *visible* players. He
lets go only when stunned (`farm_carry.gd:227`), and flares, the only thing that stuns him on foot, are gone from the game since
25 December. The story bible 6.5.4 describes a rule nobody can use.
**Fix [idea], one of:** (a) a hard thrown thing at his head or lantern makes him drop the friend, once per carry; (b) two seconds of
holding on to the friend's arm (E) slows him, two players free the friend; (c) slam the barn door before him.
Clearly noticeable. Cost M. **Needs the owner.**

### M17. In the field the fear bar is full and the picture is mud
**Player:** soon after the start the view sways, doubles and is hazy, and stays so. The monster is hard to see, and nothing in the bar answers to a wave.
**Cause [code, calc]:** she counts as hunting all the time (M2), so fear grows by about 2.3 a second at 17 m (solo half) up to the cap of 90
(`stress_director.gd:26, 141-144, 311-313`). At 90 the haze is about 0.9 and double vision 0.74 (`stress_fx.gd:102-113, 161`).
**Fix:** slow growth only while she is up; +10 at the tell, +15 when clipped, +8 for a near miss, and it falls in the silences. Haze during a chase at most half.
Clearly noticeable. Cost S.

### M18. The man with the sack is a train on rails, and the sack disappears
**Player:** shines a torch at him from 7 m: no reaction. Steps nearer: he roars and the heavy sack is gone. Follows him to the barn: no sack there either.
**Cause [code]:** `sack_walk.gd:103-115` moves along fixed points; the only check is 6 m (`farmstead_story.gd:255-257`). The sack is a
child of that figure and is hidden with it (`sack_walk.gd:88-93`); no code leaves one.
**Fix:** a torch on him or a noise under 15 m: he stops, the whistle breaks off, he turns his head, stands 2 s, walks on. Near: he throws the
sack down (it stays, it is heavy, it is wet). Delivered: it lies in the barn and can be looked at.
Clearly noticeable. Cost S. What is in the sack: owner.

### M19. Every door is kicked in, by nobody's hand
**Player:** he strolls through the house whistling, and doors crash open before him by themselves.
**Cause [code]:** `farmer.gd:196` calls `monster_open`, which always slams (`door.gd:268-278`, noise 15 m). `rig.reach` is used only for people.
**Fix:** calm: hand out, slow creak, he bends through. Hunting: slam with the shoulder. A shut door costs him 0.7 s in a chase, so shutting
it behind you is worth something. He shuts the bedroom door behind him.
Clearly noticeable. Cost S to M.

### M20. He never learns, and nobody knows it is their last life
**Cause [code]:** escalation starts at chapter 3 (`escalation_tracker.gd:13, 58-59`), so the farmer of chapter 2 never changes to your habits.
The number of catches (`farm_cages.gd:35, 128-130`) is shown nowhere.
**Fix:** switch it on for the farm: after two escapes in the same building he looks into that kind of hiding place first, and mutters
about it. Mark the caught in the world: torn sleeve, bloody handprint on the shoulder, breath that stays rough after the second catch.
Clearly noticeable. Cost S to M.

### M21. Holding your breath only harms you
**Cause [code]:** hidden and out of breath you are never heard by the farmer (4 m is under his 6 m). If you hold your breath until it runs out you
gasp (6 m, a cue): that he hears (`hide_controller.gd:103-109, 212-226`). So the button is a trap unless you use a microphone.
**Fix:** with M13: when he stands within 3 m of the place, your breath counts; holding it hides you; show it with heartbeat and a dark edge.
Clearly noticeable. Cost S.

### M22. Few voice takes
One whistle (2.95 s, always the same start), one mutter, one cough, one sniff, one grunt, one chuckle, two roars, for a chapter of
half an hour or more. After ten minutes it is a sample.
**Fix:** whistle in 4 phrases, sometimes broken off or wrong; 5 mutters, 3 sniffs, 3 grunts, a laugh when he loses you. ElevenLabs effects, no words.
Clearly noticeable. Cost S. Owner's ear.

### M23. The fear bar sees through walls
**Cause [code]:** a monster within 18 m adds fear if you *face* it; walls are not checked (`stress_director.gd:314, 390-393`). Turn round in a
closed room and the bar shows where he is.
**Fix:** a line of sight, or "hears him near" at a quarter of the strength in every direction. Polish. Cost S.

### M24. She never looks at anybody
No code turns the cow's head or body language to a player in any form (searched `game/monsters`, `game/story/steppe`, `game/story/field`). Running beside you
she looks straight ahead. **Fix:** the same small head modifier as the farmer's; in RUN she turns her skull to the rider for the last second
before the lunge. Clearly noticeable. Cost S to M.

### M25. In the farm's corn an ordinary cow turns into the monster at the touch
**Cause [code]:** she runs in with her own body; at the catch `set_combat(true, false)` swaps the model (`farm_hunters.gd:479`).
**Fix:** come out of the corn already changed, low, legs folded; or start the change when she sets out. Polish. Cost S.

### M26. The herd moves like toys
Cows that shy off slide 3.5 m in the direction away from her without turning (`herd_scatter.gd:267-275`); a cow that was thrown gets up by
turning like a book, 0.9 s (`:251-262`). **Fix:** turn first, then trot with a head toss; get up in two halves (front knees, then back). Polish. Cost S.

### M27. His eyes follow rules nobody can learn
He sees 28 m in the dark, farther than a player sees him without his lantern. Crouching does not shorten it
(`farmstead_farmer.gd:455-456`). A lighter or a phone in the hand does not count as light at all (`zorka.gd`, `_candidates`: torch or lit
area only). **Fix:** crouched in the dark: half the range; lighter and phone: 1.4 times; standing in his lantern light: at once.
Clearly noticeable. Cost S, then the bot `farmer_chase`.

### M28. Alone, he is hardly a threat in a chase
4.05 m/s against a walk of 3.74 and a sprint of 5.2; bent low under a ceiling down to 2.2. After one sprint he needs almost half a minute to catch up
**[calc]**. The owner asked for a fair solo, so this is only a question: same speed as with two players, but a longer "almost" (M4) and
longer rests (M11)? Polish. Cost S. **Needs the owner.**

---

## 4. How one meeting should feel [idea]

| Second | Farmer | Player |
|---|---|---|
| 0 | tune behind the wall, chopping | knows where he is |
| 20 | chopping stops | "Where is he?" |
| 26 | a lamp in the yard falters | hides behind the cart |
| 30 | tune, near. It breaks off | freezes |
| 32 | he stands, lantern up, light crawls over the cart | holds the breath |
| 35 | sniff. One step nearer | |
| 37 | grunt, lantern down, goes | **near miss**, whispers to friends |
| 45 | the tune starts again, much nearer than expected | **false safety** |

Everything in this table except chopping can be built from parts that exist.

## 5. Moments people would tell friends about [idea]

1. **Riding between her legs** in the corn (M1).
2. **The eye in the wardrobe gap**: light, breath, a hand on the door, and it does not open (M9).
3. **The window**: he watches you from upstairs with the lantern while you fit the wheel. Next look: dark. (M6, M11)
4. **The claw through the fence** after the last one crawling (M5).
5. **The friend's radio**: he took your friend; a minute later that friend's phone hisses in your pocket and somebody breathes and
   whistles into it. The radio and the whistle exist. Needs the owner (new story beat). Cost M.
6. **He whistles back**: a player whistles in the voice chat or with a key; he answers from the dark (FUN_PASS 3.3).
7. **Eyes in the corn** that shine in the torch, then stand higher than a cow can (M11).

Only number 4 is close to a jump scare. The rest are slow.

## 6. Order of work

| Step | What | Cost | Check |
|---|---|---|---|
| 1 | M3 transformation, M2 silence, M14 corn bell, M10 cage bug, M17 fear in the field, M23 | about 2 to 3 days together | film of the reveal; log of his goals; sound levels |
| 2 | M4 + M15 noticing, M7 near miss event, M13 + M21 voice and breath | M | bot: three near misses per chase; playtest with microphones |
| 3 | M5 arrival, M8 weight and legs, M12 road, M24 head | M + M | film from the saddle, frame times on the weak laptop |
| 4 | M1 lanes, clip, straddle | M | simulation: only W = clipped 1 to 3 times; then friends |
| 5 | M9 search, M19 doors, M18 sack, M20 learning, M22 takes | M | wardrobe filmed from inside |
| 6 | M6 chores, M11 curve and sightings | L | two people watch him for 5 minutes and can say what he does |

Steps 1 and 2 change the feeling most for the least work.

## 7. Questions for the owner

1. May a rider at full speed be **clipped** (slowed, not killed) if he does not steer away? Now your rule says he always gets away.
2. May the cow be **seen for a moment** at the farm (eyes in the corn), or stay only a bell?
3. How can friends free somebody he carries, now that there are no flares: a thrown thing, or pulling?
4. A claw through the fence at the end of the ride: yes or no?
5. What is in the sack, if players can look at it?
6. Solo: may he be a little faster if he gives more time to hide?

## 8. Corrections to older documents

| Document | Says | Code says |
|---|---|---|
| `STORY_BIBLE.md` 5.6, `field_ride.gd` header | silence and rustling between waves | roars and chase music go on (M2) |
| `STORY_BIBLE.md` 6.5.4 | a flare makes him drop his victim | no flares in the game since 25 December |
| `GENRE_ANALYSIS.md` 4.4, 4.7 | bell and director rest rule work | the rest rule does nothing for either monster in chapters 1 and 2 |
| `GENRE_ANALYSIS.md` 4.5 | monsters hear voice chat | the farmer hears only a full shout (M13) |
| `ch1_bike_chase.md` | she vanishes near the herd and bursts out behind it | she leaps over the team now |

## 9. Not checked

- Nothing was run: no look at the current reveal, the waves or the farmer in motion; no sound was heard.
- How visible she is at 28 m in the low crops, in the real fog.
- Whether the farmer really comes back to the cage (M10): the rule is clear, the size of the effect is not.
- Frame time of the level change on a laptop weaker than RTX 4060.
- Network feel of the monsters for guests; the dreams; the finale; chapters 3 and 4.
- Length of the road part before the herd (positions are in the map file).
- The kill scene in detail (length 8.6 to 11.8 s from its document). For the third or fourth time that may be long.
