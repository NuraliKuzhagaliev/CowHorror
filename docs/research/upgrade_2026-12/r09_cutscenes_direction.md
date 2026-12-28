# R09. Directing scenes in a first-person co-op horror game

> **Кратко (RU).**
> 1. Мы уже делаем правильно: почти все сцены идут «вживую», глаза остаются у игрока. Отдельная камера включается только для записи Армана, смерти последнего и убийств крупным планом. Не хватает не новых инструментов, а постановки.
> 2. Главное правило для 1–4 игроков: **позвать → дождаться взгляда → мягко повернуть → всё равно продолжить**. У Valve для этого был готовый «триггер взгляда». Нужная проверка у нас уже есть в коде (`CowSight`), её надо применить к туалету, мосту, мешку и финалу.
> 3. Кто говорит, тот должен двигаться: лиц почти не видно (голова рассказчика около 5 % высоты кадра), поэтому играют жест, поворот головы и пауза. Анимация «говорит на велике» готова, но в нынешней главе 1 нигде не включается.
> 4. Найдена дыра в сцене с туалетом: игрок, который сам видел клешни, потом говорит «тут ничего нет, хватит угарать». Реплику должен говорить тот, кто их не видел.
> 5. Дешёвые правки текста: паузы на точках и запятых (сейчас их нет) и не больше 84 букв в строке. У нас 29 строк из 155 длиннее, самая длинная 253 буквы.
> 6. Дополнение Phantom Camera не нужно, чёрных полос сверху и снизу не нужно, переходить на Godot 4.8 ради сцен не нужно. Внизу: чек-лист, таблица секунд и шаблон раскадровки.

Date: **2026-12-28**. Code read: `main` at 67033c4. Nothing was run, nothing was heard.

This note is about **craft**: what other people do and how to use it here. The inventory of our scenes and five shot lists are in `a05_cutscenes.md`;
I do not repeat them. Section 9 says where I disagree with that note.

Marks: **[S]** page opened by me (web pages reach me as a summary by a small model, so the wording is paraphrase). **[2]** second-hand or only a search
snippet. **[V]** read in our code. **[C]** computed. **[G]** my own judgement, to be tuned by eye.

---

## 1. The short answer

1. **Live scenes are the right choice for co-op.** The Outlast team gave up many scripted moments when it went to four players [S1]. We should not add film-like cutscenes; we should direct the live ones.
2. **An event may not start before somebody can see it**, and it may not wait for ever. That is one small component (section 3).
3. **Bodies must act, because faces cannot.** Metal Gear Solid did this in 1998 with no eyes and no mouths [S2].
4. **Cuts are for time, never for danger.** One or two hard cuts per chapter, cut in the middle of a sentence, with sound across the cut. We already have one perfect example (21:40).
5. **Silence and holding still are the cheapest tools we own**, and we use too little of them.

---

## 2. What others do, and what it means here

### 2.1 Hard cuts

| Game | What they do | Source |
|---|---|---|
| Thirty Flights of Loving (2012) | About 15 minutes, no dialogue. Jumps ahead in time and lets the player fill the gap. Early viewers did not understand how the characters were related, so a montage was added | [S3] |
| Virginia (2016) | The next scene is already loaded, so the cut happens on one frame. Each cut skips travel. The end of one picture resembles the start of the next. Order and length of scenes were still changed late | [S4] [S5] |
| Paratopic (2018) | Black for a set time, or a sound that belongs to the old or the new scene carried across the cut. Talk is cut in the middle of a sentence. A long wait in a lift, then suddenly upstairs | [S6] |
| Mouthwashing (2024) | Glitches that look like a crash as time jumps. Most reviewers liked them, one said they broke the flow | [S7] [S8] |

**The price.** Virginia was criticised for taking away the freedom to look around [S9]. Paratopic was criticised as short and abrupt [S10]. Mouthwashing is easier to follow than Thirty Flights and Paratopic
because a text says **when** each scene happens [S11].

**For us.**
- 21:40 already does everything on this list: broken sentence, beep, black, clock, already rolling (`riverside_story.gd:633`, `riverside_road.gd:34, 183`) [V].
- The second cut (after the bridge) does none of it: slow fade, the word "Evening", loading. Give it the same grammar. **[OWNER: the word]**
- Never a hard cut while somebody can die, and never inside the farm. The farm works because it is one place without cuts.

### 2.2 Several players, one scene

| Way | Example | Good for us? |
|---|---|---|
| Give up staging, let systems make the moments | The Outlast Trials: chases come by themselves [S1] | Partly: the corn and the farmer do that |
| Wait for the look | Valve's `trigger_look`: fires when the player has looked at a target long enough; the clock restarts if he looks away [S12]. One source describes a timeout as well [2]. The bridge collapse of Half-Life 2: Episode Two starts from such a trigger [2] | **Yes.** Best fit |
| Make the place do the pointing | Half-Life 2: a tall object with a loud screen makes you look up, and the tower is behind it; birds fly towards the point of interest, but the trick wears out [S13] | Yes: light, sound, crows |
| One plays while the other watches | A Way Out: one may be in a cutscene while the other still has control [S14] | Yes: the caught player and the free ones |
| Two players see different things | Dead Space 3: one partner has visions, the other sees the plain truth [S15] | **Yes.** The toilet is exactly this |
| Forced view | One 2008 article counts it among the things that break the spell [S13] | Only once per chapter, and never in danger |

I found **no developer text** about what Phasmophobia, Lethal Company or R.E.P.O. do when a player misses a scripted moment. That is a gap.

### 2.3 Camera language of horror

- **Wide, still, everything sharp.** It Follows used mostly wide, static, long shots with deep focus, so that the audience searches the whole picture and sees the danger come from the background [S16]. The cameraman wanted
  the eye to be able to scan the frame, and used a slow zoom only to make one opening shot uneasy [S17].
- **Longer shots than other genres.** In one crowd-sourced set of films from 1997 to 2016, horror shots last 15.7 s on average, **8.4 s** without one extreme film; action 4.0 s [S18]. Use 8 s, not 15.7.
- **For first person:** we cannot move the camera, but we can choose the frame. Doorways, windows, the gap of a door, bars of a cage, headlights, the back window of the truck are our frames. Put one thing in it, leave the rest empty.
- **Empty space is a promise.** A dark doorway beside the speaker works harder than a monster in it [G].

**No depth of field.** Godot 4.7 has it in Forward+ (our renderer) and Mobile [S19], but it costs time, does not fit the PS1 look, and takes away the searching of the frame.

### 2.4 Characters without faces

- Metal Gear Solid: no eyes, no mouths; heads always move while talking, big theatre gestures carry the feeling [S2].
- Night in the Woods: people **do something** while they talk (sit on the counter, eat, throw something off a roof). Lines are short because the author did not want people to read much [S20].
- Mouthwashing: stiff, simple animation, people often simply appear in place, and it still works because the writing carries it [S7]. So we need a few right gestures, not a big animation budget.
- Thirty Flights was praised for framing and gestures instead of dialogue [S3].

**Our numbers [C].** Height in the picture = height of the thing / (1.53 x distance) at our 75 degree view.

| Thing | Distance | Share of the picture height |
|---|---|---|
| Arman in the first scene (1.7 m) | 3.1 m | 36 % |
| **His head** (0.24 m) | 3.1 m | **5 %** |
| Arman across the road | 8 m | 14 % |
| Farmer with the sack (3.2 m) | 7 m | 30 % |
| Farmer when the cow gets him, now | 14.4 m (`a05`) | 15 % |

A head of 5 % is some 18 to 27 dots high in our coarse picture. Nobody can read a face there. The hand, the turn of the head and the pose can be read.

### 2.5 Text instead of voices

- Undertale: every speaker has an own sound. The timing does the acting: a robot's line with a forced pause has weight; a nervous talker runs on without waiting; one threat types slowly and cannot be skipped [S21].
- People answer each other after about **0.2 s**. When the answer takes about **0.5 s**, the listener already suspects a "no" [S22]. So 0.25 s between lines sounds like friends. A gap of 0.6 to 1.0 s means doubt.
- Reading limits: at most 20 letters a second for adults, 42 letters a line, two lines [S23]. Microsoft: avoid lines over 40 letters, at most two lines, name the speaker, show the direction if he is not on screen [S24].

**Our numbers [V] [C].**
- `SpeechTyper.advance` types every letter at the same speed. **No pause at a full stop, comma, "..." or "—".** So a frightened, broken sentence and a calm one have the same rhythm.
- Time on screen = letters / speed + 0.9 + 0.013 per letter (`speech_voice.gd:52-58`). With Arman's speed (38) that crosses 20 letters a second at exactly **84 letters**: the same as two lines of 42.
- **29 of 155 English lines are longer than 84 letters.** The longest is the plan in the first scene: 253 letters in 10.9 s, 23 a second. (`a07` says 261; I counted 253, as `a05` does.)

---

## 3. The one mechanic to build: the look gate

```
CALL   a sound or a light at the place
WAIT   until enough living eyes rest on it for 0.3-0.5 s
PULL   if nobody looked in time: a soft turn of 0.8-1.2 s, only for players who are near and safe
GO     the event happens, whatever they did
```

- **Who counts:** `one` (a scare), `near` (everybody alive within some metres), never `all` (somebody is always in a menu).
- **It is half built.** `CowSight.is_in_sight` already answers "does this player's view reach that place, with nothing solid between" for the host [V]. It uses the widest possible angle (72 degrees to a side) because it asks "could it be seen". For
  "is looking" use about 25 degrees. `RiversideStory._who_looks` is a hand-made case of the same idea.
- **Host only.** The host knows remote views a moment late; a look time of 0.3 s hides that.

| Scene | Look at | Who | Timeout | Now |
|---|---|---|---|---|
| Limbs in the toilet (`riverside_story.gd:931-954`) | the gap of the door, from within 5 m | one | 9 s, then they come anyway | start when he shuts the door; over after 4.6 s |
| Bridge, second fall | the gap (`GAP_AT`) | one | 3 s, then soft turn (nobody is in danger) | falls behind everybody's back (`a05` P3) |
| Man with the sack (`sack_walk.gd`) | the back door of the garage | one | waits up to 10 s in the dark and whistles, then goes on | walks at once |
| Cow stops at the fence | the place where she stops | one | 3 s | behind them (`a05`) |
| Cow and farmer (`farm_finale.gd:88-94, 135`) | the track behind the truck | one | 4 s after "Look behind us!", then soft turn for all in their seats | runs by the clock |

**If they look away again:** do not stop the event. Sound carries it on: every beat of a scene needs its own sound, so that a player with his back turned can still tell the story.

### The hole in the toilet scene

`_leave(ChapterOneTalks.EMPTY, looking...)` lets the player who looks into the room say "There's nothing in here. Stop messing with us." (`riverside_story.gd:1005`, `chapter_one_talks.gd:52`) [V].
If that same player saw the limbs through the gap, his hero calls Arman a liar about a thing the player has just seen. With a look gate this would happen **more** often.

Fix: the host remembers who had the limbs in view.
- Somebody did not see them: that person says the line. Now the friends really argue over the microphone, one against three. This is the Dead Space 3 trick for free.
- Everybody saw them, or solo: another line is needed. **[OWNER: one short line, for example a whispered "It was there. I saw it."]** Until then: nobody says the denying line, one second of silence stands in its place.

---

## 4. Seconds that work

| Beat | Time | Where from |
|---|---|---|
| Quiet before the event (music and insects down) | 0.6 to 1.5 s | [G] |
| Sound first, picture after it | 0.3 to 0.8 s | [G] |
| Turn of a head to a sound | starts after 0.2 to 0.3 s, takes 0.3 to 0.4 s, body follows 0.15 s later | [G]; that eyes and head usually go before the body: [2] |
| Answer between friends / answer with doubt | 0.2 s / 0.5 s and more | [S22] |
| Pause at a comma / full stop / "..." or "—" | 0.12 / 0.30 / 0.45 s | [G] |
| A gesture that must be read | 0.5 to 0.8 s move, 0.4 s held | [G] |
| Look time of the gate | 0.3 to 0.5 s | [G] |
| Soft turn of the view | 0.8 to 1.2 s, slow at both ends | [G] |
| First sight of a monster, held still | 1.0 s at least with no other event | [G] |
| Wide "search the frame" picture | 6 to 9 s | near the 8.4 s of [S18] |
| Hold after the last event, before any text on the HUD | 1.5 to 2 s | [G] |
| Black in a time cut | 1.0 to 1.6 s, sound never fully gone | ours is about 1.6 s (`a07`), it works |
| Fade in after sleep / after a hard cut | 1.5 to 2.3 s / 0.1 s | ours |
| Feet or eyes held | 6 s at most, once per chapter (the first scene is the exception) | [G]; the cow scene has 5.4 s now |
| Talk while standing still | 8 s at most, then somebody walks or works | [G] |
| New events in one shot | one per 1.5 s at most | [G]; the farm finale has six in 5 s (`a05`) |

---

## 5. Placing 1 to 4 players and the subject

1. **Arc, not line.** The first scene already does it: 3.1 m from him, 0.42 rad apart, about 1.3 m between people (`bridge_intro.gd:16-17`) [V]. Use the same function for other talks where we place people ourselves.
2. **Subject at least 25 % of the picture height** if it must be read as an action, 35 % if a gesture matters, 10 % and less only for a "lonely figure". All [G]. At 75 degrees, 25 % means: no farther than 2.6 times its own height.
3. **Nearer, not zoomed.** The owner dislikes how the picture bends when the phone narrows the view. The same trick in five scenes will look like the same fault. Keep narrowing for the cow under the lamp; elsewhere move the subject closer or change at most 10 to 15 degrees in 1.2 s or more.
4. **Free lane.** Nothing solid between the arc and the subject; friends stand in front of each other, so important things happen above 1.8 m or on a slope.
5. **One lamp says where to look.** The brightest spot is the first thing read, the next brightest the second. Lay the jacket, the blood and the bushes along the beam of the fallen camera in that order.
6. **Back to the light = shape, face to the light = person.** The farmer first as a shape, Arman always as a person.
7. **Solo:** the same marks; Arman or the dog stands where a friend would stand.
8. **Late, dead, away:** late joiners get the state and the seconds (built in the toilet, the cashier, the finale [V]); the dead see it through a friend; nobody waits for an absent player longer than the timeout.

---

## 6. Acting kit for simple bodies

**What exists [V].** Clips `talk`, `idle_scared`, `bike_ride_talk`, `phone_check`, `bike_mount`, `bike_dismount` in the shared human models (Timur's own model has no talk and no bike clips, see `a12` L20: his arm has to be moved by the arm solver); `HeadLook` on players and Arman; `reach_for` moves
Arman's hand to a point; `StoryNarrator.said(speaker, key)` fires on **every** machine for each line.

**What happens now [V].** Only the bench couple listens to `said`; the cashier moves his hands to his own lines through a signal of his own. Players' bodies do nothing. `ArmanNpc.talk_for` has one caller, the retired station story, so he never uses `bike_ride_talk` in the present chapter 1. On the bike his head always looks straight ahead (`road_friend.gd:438-462`).

**Build one listener** (`SpeechActing`, one per level):
1. The speaker plays `talk` (on a bike `bike_ride_talk`) for `SpeechVoice.seconds(...)`; his head nods on the blips.
2. Others within 6 m turn their heads to him 0.2 to 0.4 s later, each with another delay. Not the owner's own view, only what friends see.
3. The blip comes from his mouth in 3D (now it is flat: `speech_label.gd:45`). A line from behind is then really behind you.
4. A table `line key -> gesture`, only for lines that need one. Eight gestures are enough: **point, wave on, stop, flinch, look back, hands on knees, shrug, lift the camera.** Point and stop can be done with the arm solver, no new clip.

| Line | Gesture |
|---|---|
| `S2_COUSIN` "My older cousin drove past it..." | rides on and **looks back over the shoulder** at them; the front wheel drifts a little to the edge |
| `S2_EYES` "Arman, eyes forward! ..." | he jerks round and corrects. Today he looks ahead all the time, so the joke has nothing to stand on |
| `S2_TIED` "I tied it down tight" | slaps the camera behind him |
| `S4_HEY` (cashier) | Arman flinches, half a step back, free hand up |
| `S6_GONE` "my phone's got no signal" | the speaker plays `phone_check` |
| `S7_SIGN` "Hey, look — the sign!" | he points at it and keeps pointing 1 s |
| `S8_COW` "did you hear that?" | the speaker stops talking, head goes to the sound, the others follow |
| `S9_WHAT` "ARMAN?!" | everybody's head goes to the tree |

**Moods through timing, not through more words.** Keep PLAIN, WHISPER, PANIC, FADE_OUT. Add pauses at marks. In PANIC the pauses are a third as long. `SpeechVoice.seconds` must count them, because the stories time themselves by it.
About +0.4 s for each line; take 0.2 s of the 0.9 s hold back, so chapter 1 grows by some 10 s only [G].

**Long lines:** cut them into beats at the full stops, words unchanged. The plan becomes 32 + 50 + 79 + 35 + 53 letters. That takes about 4 s longer (15 instead of 11), so say the last two beats while he already walks to his bike and the feet are free.

---

## 7. Tools in Godot 4.7

| Tool | What it can do | For us |
|---|---|---|
| **Our `CutscenePlayer` + `CutsceneScript`** | steps on a clock, the same on every machine, skip when all hold a key, gives everything back, tested | **Keep.** In chapters 1 and 2 it plays only the tape, the death of the last player and one fade. Missing: roll, follow a figure, noise, wait for a look. Add them when a scene needs them |
| **`AnimationPlayer`** | tracks for properties, sound, method calls and for playing other AnimationPlayers, the docs name cutscenes as the use [S25]; named sections between markers (`play_section_with_markers`) [S26] | Good for one crowded place such as the basement waking: bulb, door, farmer, sounds on one timeline. Limits: method calls do not run in the editor preview [S25]; jumping to the end does not send "finished", `advance()` does [S26] |
| **`AnimationMixer` in manual mode** | we move the time ourselves [S27] | This is how all machines stay on the host's second |
| **`Path3D` / `PathFollow3D`** | moves along a curve | Not needed: `PathWalker` does it |
| **`LookAtModifier3D`** | turns a bone to a target with limits and a time [S28] | Not needed for people (`HeadLook`); useful for the cow's head and the dog |
| **`CameraAttributesPractical`** | blur by distance; auto exposure | No, see 2.3 |
| **Phantom Camera** | priorities, follow, framed view, shake | **No**, see below |
| **Blender cameras in `.glb`** | position and rotation arrive as a `Camera3D` with an `AnimationPlayer`; the track wants the same node name as in Blender [S29]. Keys of the lens are reported lost (Godot 4.5, thread without an answer) [S30] | Only for a filmed picture. Better: the friend who builds the maps sets **empties**: `marker_<scene>_look`, `_stand_1..4`, `_subject`. He has begun already: `marker_bridge_collapse_look` is in his notes (`docs/ASSETS_riverside.md:50`) and no code reads it [V] |

**Phantom Camera, checked.** MIT licence, Godot 4.4 and newer [S31]. Alive: v0.12.1.1 of 2 December (the page shows no year) [S32]; v0.11.0.3 of 19 July repaired a fault that came with Godot 4.7.1 [S33]. I found no promise for 4.7.2 and nothing about multiplayer.
Its README has a heading "AI / LLM Policy" that forbids AI use in any form [S34]; its contribution page speaks only of contributions [S35]. The MIT licence itself does not forbid it. As Claude writes our code, the polite and simple answer is to leave it alone.
The real reason is another: it moves **scene cameras**, and we hardly have any (the tape, the last death, and `KillCamera` for the killings).

**Godot 4.8** came out on 10 December 2026 [S36]; the "stable" docs already show it. I found nothing in it that our scenes need. Stay on 4.7.2 and read the docs under `/en/4.7/`.

### Shake and hand-held

`camera_feel.gd:99-103` takes a **new random number every frame** [V]. That is a buzz, not a shake: at 144 frames a second it trembles faster than at 60. The usual way (Eiserloh, GDC 2016) is a smooth noise read along time, strength = trauma squared, with rotation as well [S37] [2].
We already square the trauma.
- **Shake:** three noise tracks (`FastNoiseLite`), about 12 to 15 changes a second, at trauma 1.0 up to 1.2 degrees up and sideways, 1.5 degrees roll, shift 0.05 m. [G]
- **Hand-held** (only the tape and a raised camcorder): 0.4 to 0.7 changes a second, 0.3 degrees, plus a small jump every 4 to 7 s. [G]
- Never both at once. Everything times `Settings.camera_shake`.

### Comfort

Microsoft asks for a switch for shake and for automatic camera movement [S38]. Shake has one. `LookLock` has none. Add "Guided view: full / soft / off". With "off" the gate still waits and calls, it only never turns the view. The cow scene then uses fog and light alone.

---

## 8. Letterbox, HUD, skipping

- **No black bars.** Bars say "you may put the mouse down". In our scenes somebody can still walk or die. They also cover what a player could look at; that was a complaint about The Evil Within [2]. Our tape has a frame of its own (4:3, date, STOP), which says "film" better.
- **Instead: the quiet HUD.** Speech stays, everything else goes (`HudCurtain` exists). "Checkpoint" and "Objective updated" wait until 2 s after the scene.
- **Skipping.** All must hold the key: right, Elden Ring Nightreign does the same for its opening [2]. The opposite, waiting for friends who still watch, is a known complaint about Monster Hunter Wilds [2]. Missing here:
  1. the first scene (25 to 46 s) cannot be skipped by a team that starts again;
  2. show "Hold Space" only after somebody touches a key;
  3. a scene seen before on this computer runs short after a death (first time full, later 3 s).
- **A gate is never a wall.** Every wait has a timeout, and the timeout is tested with a bot that looks at the floor.

---

## 9. Where I differ from `a05_cutscenes.md`

1. **Wait first, turn second.** `a05` turns the eyes at fixed seconds. I would first call and wait; most players will look by themselves, and it feels like their own discovery.
2. **Less narrowing of the view.** `a05` uses it in several shot lists (75 to 50, 40, 32, 55). See section 5, point 3. If the finale brings the farmer to 9.7 m, he is 22 % at 75 degrees and 27 % at 62 degrees [C]. At 8 m and 65 degrees he is 31 %. Moving him is better than zooming.
3. **The toilet** needs more than an earlier start: see the hole in section 3.
4. Agreed and supported by the sources here: soft pull instead of hard, bodies that act, the second cut like the first, fewer beats in the finale, the shared waking in the basement.

---

## 10. Checklist: is this a good scene?

Before building:
- [ ] One sentence: what does the player **know or feel** after it that he did not before?
- [ ] Could it be a live scene? (Scene camera only for a film, a death, a time cut.)
- [ ] Who must see it: one, or those near?
- [ ] What calls the eye, and what happens if nobody looks?
- [ ] Subject at least 25 % of the height from the worst seat?
- [ ] One event per 1.5 s at most, one light that leads, one sound for each beat?

While building:
- [ ] Quiet before, hold after, a **last picture** that I could describe.
- [ ] Lead-in from play and lead-out into play: feet, hands, held things, view, speed of the bike.
- [ ] The speaker moves; the listeners look at him; somebody is busy with his hands.
- [ ] Lines of 84 letters at most; no HUD message during it and 2 s after.
- [ ] Nobody can die while his view or feet are held.
- [ ] Nothing pops: whoever comes or goes does it through a door, the dark, fog or corn.

Before it counts as done:
- [ ] Strip of 12 frames for solo and for the worst seat of four, looked at.
- [ ] Bot that looks at the floor; bot that runs away; a player who joins in the middle; a dead one; the host skips.
- [ ] Second time after a death: short?
- [ ] Sounds listed for the owner's ear.

---

## 11. Template of a shot list

Virginia was planned in a table with scenes, time of day, events and what the player does, not in a script [S5]. The same here:

```
SCENE  id, place, file                     WHY  one sentence
START  what starts it                      GATE look at / who / look time / timeout
EYES   free | soft turn | held | film      FEET free | held (max 6 s)
DANGER can anybody die now? (must be no while anything is held)
TEAM   solo: ...   four: ...   late: ...   dead: ...   away: ...
SKIP   no | all hold | short after the first time
MARKS  marker_<id>_look, _subject, _stand_1..4, _exit
LAST   the last picture                    OWNER  what needs a yes
```

| t | Picture (subject, % of height, where the light is) | Body (pose, gesture, look) | Sound | Text (max 84) |
|---|---|---|---|---|

### Example A. "Eyes forward" (the sunset ride, ~12 s, live, cost S)

WHY: we like Arman, and we learn that he does not look where he is going. START `S2_COUSIN`. GATE none. EYES, FEET free. DANGER no. LAST: he rides straight again, one hand up. OWNER: nothing, the words are his.

| t | Picture | Body | Sound | Text |
|---|---|---|---|---|
| 0.0 | Arman 6 m ahead, sun on his side | looks ahead, `bike_ride_talk` | chains, river | "Not like this one." |
| 1.5 | his face over the shoulder | head back 70 degrees, one hand off the bar | | "My older cousin drove past it two summers ago." |
| 4 to 9 | the bike drifts 0.5 m to the lamp posts | keeps talking to them | tyre on gravel, softly | the doors, the tables, the night |
| 10 | a post 3 m before him | still looks back | | "Arman, eyes forward! ..." |
| 10.6 | swerve | jerks round, both hands, wobble | brake, loose stone | |
| 12 | straight again | slaps the camera behind him | | "Relax, I tied it down tight!" |

Solo works the same (`S2_EYES_ALONE`). Without Kira the line goes to Timur (already in the table). With Danil his San Andreas joke comes in between: Arman stays turned to him and laughs, and all is 4 s longer.

### Example B. Waking in the basement (~10 s, shared, cost M)

WHY: we see where the key is, and what he has become, with no text. START: all are in the cages; the first who wakes brings the others up within some 10 s. EYES: turned to him **behind closed eyelids**, then free. FEET: the cage holds them. DANGER no. MARKS from the friend: `_subject` 4 m before the cages, bars as the frame. LAST: the empty hole and the sound of the bell going away. OWNER: nothing new.

| t | Picture | Body | Sound | Text |
|---|---|---|---|---|
| 0.0 | eyelids open slowly: bars, one bulb | friends lie, one moves | drip, own breath | |
| 1.5 | low shape under the bulb, his back to us, about 25-30 % | on all fours, still | bell: one small ring | |
| 3.5 | same, the ring of keys catches the light | he shifts, the ring swings | keys, bell | |
| 5.0 | he turns his head to **one** cage | one second without moving | everything stops | |
| 6.5 | he crawls into the hole | | bell, farther and farther | |
| 9.0 | the empty hole | friends' heads turn to each other | drip | "Now it rings on his belt." (exists) |

---

## 12. Lessons, in the order I would do them

| # | What | Where | Cost |
|---|---|---|---|
| L1 | Speech moves the body, blips from the mouth, eight gestures | new listener on `StoryNarrator.said`; `road_friend.gd`, `arman_npc.gd`, `player_sync.gd`, `speech_label.gd` | M |
| L2 | Look gate | new small class beside `CowSight`; five scenes of section 3 | M |
| L3 | Toilet: the one who saw nothing says "nothing here" | `riverside_story.gd:945-1007`, `toilet_scare.gd` | S, one line from the owner |
| L4 | Pauses at marks | `speech_typer.gd`, `speech_voice.gd` | S |
| L5 | Lines of 84 letters | `ch1_script.csv`, `chapter_one_talks.gd` | S |
| L6 | "Eyes forward" ride | `road_friend.gd:434-462` | S |
| L7 | Smooth shake | `camera_feel.gd:99-103` | S |
| L8 | Second cut like the first | `riverside_road.gd:215`, start of `steppe_story.gd` | S, owner |
| L9 | Quiet HUD, no bars, skip rules | `hud_curtain.gd`, `cutscene_player.gd`, `bridge_intro.gd` | S |
| L10 | Guided view setting, soft mode | `look_lock.gd`, `settings.gd` | S |
| L11 | Nearer subjects instead of zoom | finale, sack man | M |
| L12 | Quiet before, hold after, one lamp that leads | tree, tape, bridge, finale | M |
| L13 | Waking in the basement as one shared picture | `story_capture.gd`, `dream_director.gd`, `farm_cages.gd` | M |
| L14 | Talk while walking or working (fork, gap, thorns) | `riverside_story.gd:380-391, 734-767`, `steppe_story.gd` | S |
| L15 | Shot list and film strip for every scene before it counts as done | `tools/capture_cutscene.gd` (points at the old chapter now, `a05`) | S |
| L16 | Keep our own scene player; no Phantom Camera, no 4.8 for this; marks from the map friend | decision | S |

**Optional questions to the owner:** 1. A clock instead of "Evening"? 2. One line for a hero who saw the limbs himself? 3. May the talk at the sign begin on the way down to it?

---

## 13. Gaps and contradictions

- Nothing was run. The statements about Arman's head and the missing gestures come from reading the code; ten frames of the ride would prove them.
- Half-Life commentary: the wiki page came back empty, so the "look trigger" story is from a search snippet. The Valve page about `trigger_look` refused me (403); two modders' pages confirmed the look time, but not the timeout.
- Not opened: PopMatters on Thirty Flights, Filmmaker on It Follows, Giant Bomb on black bars, Kotaku on Nightreign, a Frictional article (all 403), Vice on Virginia (connection). The GDC talks of Benson (Night in the Woods) and Eiserloh are videos; I used articles about them.
- No developer of Mouthwashing, Fears to Fathom or Chilla's Art explains staging in any text I found.
- "Players walk towards light" in Left 4 Dead: snippet only. What I could open is about pale fog that makes shapes visible [S39].
- Most numbers in section 4 are my judgement. They need the owner's eye.
- The Undertale page contained a text addressed to automated readers. I ignored it.

---

## 14. Sources (opened 2026-12-28 unless marked)

- [S1] Film Stories on The Outlast Trials, 6 Jul 2023: https://filmstories.co.uk/features/the-outlast-trials-how-red-barrels-created-a-scarily-fun-co-op-experience/
- [S2] Goomba Stomp, Metal Gear Solid retrospective, 18 Oct 2022: https://goombastomp.com/?p=372863
- [S3] Wikipedia, Thirty Flights of Loving: https://en.wikipedia.org/wiki/Thirty_Flights_of_Loving
- [S4] Game Developer, editing in Virginia, 21 Sep 2016: https://gamedeveloper.com/design/cinematic-editing-techniques-in-90s-tv-drama-inspired-i-virginia-i- ; cuts that skip travel, 9 Sep 2019: https://www.gamedeveloper.com/design/how-virginia-keeps-the-player-moving-forwards
- [S5] Game Developer, Virginia without dialogue, 27 Dec 2016: https://gamedeveloper.com/design/silence-screams-i-virginia-i-tells-a-complex-story-without-dialogue
- [S6] Game Developer, camerawork in Paratopic, 1 May 2018: https://gamedeveloper.com/design/disturbing-players-with-unsettling-camerawork-in-i-paratopic-i-
- [S7] RPGFan, Mouthwashing: https://www.rpgfan.com/review/mouthwashing/
- [S8] Wikipedia, Mouthwashing: https://en.wikipedia.org/wiki/Mouthwashing_(video_game)
- [S9] Wikipedia, Virginia: https://en.wikipedia.org/wiki/Virginia_(video_game)
- [S10] Wikipedia, Paratopic: https://en.wikipedia.org/wiki/Paratopic
- [S11] AV Club, Mouthwashing: https://www.avclub.com/mouthwashing-review-lo-fi-horror
- [S12] `trigger_look`, modders' entity guides: https://freeslave.github.io/halflife-featureful/docs/entity-guide/entities/trigger_look and https://mapbase-source.dev/docs/ents/trigger_look
- [S13] Game Developer, How Designers Turn Heads, 9 Jul 2008: https://gamedeveloper.com/design/how-designers-turn-heads
- [S14] Wikipedia, A Way Out: https://en.wikipedia.org/wiki/A_Way_Out_(video_game)
- [S15] PC Gamer, Dead Space 3, 19 Dec 2012: https://pcgamer.com/dead-space-3-co-op-sanity
- [S16] Definition, It Follows: https://definitionmagazine.com/features/it-follows-shoot-story/
- [S17] Deep Fried Movies, Mike Gioulakis, 8 Apr 2015: https://deepfriedmovies.com/2015/04/08/five-frames-with-it-follows-cinematographer-mike-gioulakis/
- [S18] Stephen Follows, 3 Jul 2017: https://stephenfollows.com/many-shots-average-movie/
- [S19] Godot 4.7, CameraAttributesPractical: https://docs.godotengine.org/en/4.7/classes/class_cameraattributespractical.html
- [S20] Engadget, Night in the Woods, 17 Jun 2014: https://www.engadget.com/2014/06/17/night-in-the-woods-snappy-dialogue-inspired-by-twitter/
- [S21] The Solar Princess, Undertale dialogues: https://thesolarprincess.org/blog/en/undertaledialogue.html
- [S22] Scientific American, Let's Talk: https://www.scientificamerican.com/article/let-s-talk/
- [S23] Netflix, English timed text guide, change log to 19 Dec 2025: https://partnerhelp.netflixstudios.com/hc/en-us/articles/217350977-English-USA-Timed-Text-Style-Guide
- [S24] Xbox Accessibility Guideline 104 (archive copy; the live one moved to docs.xbox.com): https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/104
- [S25] Godot 4.7, animation track types: https://docs.godotengine.org/en/4.7/tutorials/animation/animation_track_types.html
- [S26] Godot 4.7, AnimationPlayer: https://docs.godotengine.org/en/4.7/classes/class_animationplayer.html
- [S27] Godot 4.7, AnimationMixer: https://docs.godotengine.org/en/4.7/classes/class_animationmixer.html
- [S28] Godot 4.7, LookAtModifier3D: https://docs.godotengine.org/en/4.7/classes/class_lookatmodifier3d.html
- [S29] Godot forum, camera actions from Blender, 18 May 2026: https://forum.godotengine.org/t/importing-camera-actions-from-blender/138882
- [S30] Godot forum, lens keys from Blender, 2 Jul 2026: https://forum.godotengine.org/t/import-fov-camera-keyframes-from-blender/141102
- [S31] Phantom Camera: https://github.com/ramokz/phantom-camera
- [S32] Phantom Camera releases: https://github.com/ramokz/phantom-camera/releases
- [S33] Phantom Camera v0.11.0.3: https://github.com/ramokz/phantom-camera/releases/tag/v0.11.0.3
- [S34] Phantom Camera README: https://raw.githubusercontent.com/ramokz/phantom-camera/main/README.md
- [S35] Phantom Camera, how to contribute: https://phantom-camera.dev/support/how-to-contribute
- [S36] Godot 4.8 release news: https://www.warp2search.net/story/godot-48-stable-release-putting-all-the-pieces-together-lands-december-10-2026/
- [S37] Bevy example of trauma shake with noise: https://bevy.org/examples/camera/2d-screen-shake/ ; about the GDC talk: https://gamedeveloper.com/programming/video-sprucing-up-cameras-with-math
- [S38] Xbox Accessibility Guideline 117 (archive copy): https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117
- [S39] Shacknews, Left 4 Dead lighting, 5 Jan 2009: https://www.shacknews.com/article/56603/left-4-dead-developer-illuminates

Second-hand [2], seen only in search results: Half-Life 2: Episode Two commentary (https://combineoverwiki.net/wiki/Developer_commentary/Half-Life_2:_Episode_Two), Giant Bomb on The Evil Within
(https://giantbomb.com/articles/the-very-very-large-black-bars-of-the-evil-within/1100-5055/), Kotaku on Nightreign (https://kotaku.com/elden-ring-nightreign-cutscenes-skip-watch-1851783610), Gfinity on Monster Hunter Wilds
(https://www.gfinityesports.com/article/fans-criticize-monster-hunter-wilds-co-op-for-lack-of-seamlessness), `trigger_look` timeout (https://src-ents.shoutwiki.com/wiki/Trigger_look), eye and head movement studies (https://pmc.ncbi.nlm.nih.gov/articles/PMC2637015).
