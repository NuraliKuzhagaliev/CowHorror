# A12. Ledger: what was decided, done, dropped, still open

> **Кратко (RU).**
> 1. Из 25 идей GENRE_ANALYSIS сделана 1, частично 12, не сделано 5, отменена владельцем 1, одна наполовину сделана и наполовину отменена (P12), ещё 5 касаются только глав 3 и 4. Из 24 идей FUN_PASS сделано 3, частично 8, не сделано 5, отменено 3, ещё 5 относятся к главам 3 и 4.
> 2. Все 25 правок плейтеста 23 декабря и все сцены сценария 25 декабря влиты в `main`. Почти всё из старых аудитов механик закрыто.
> 3. Причина «фонарик выскакивает снизу» найдена в коде: купленный фонарик лежит в руке как предмет, а при F он мгновенно прячется, и из бедра поднимается вторая модель. При выключении всё наоборот, и горящая копия уходит через левую руку.
> 4. Причина «телефон искажается»: при Q угол обзора сразу сужается с 75 до 48 градусов, а телефон ставится в 18 см от глаз, пока прежний свет ещё опускается.
> 5. Самое заметное из открытого: после фермы игра сама уходит в черновые главы 3 и 4; шаг выглядит как бег трусцой, назад и вбок ноги скользят; на велик садятся рывком, хотя готовые анимации лежат в моделях; на ферме нечем отвлечь фермера, и герои там почти молчат.
> 6. Ждут слова владельца: конец сборки после главы 2, петарды на ферме, новые реплики, модель Тимура, правило «луч держит корову 3 секунды», концовка с собакой, авторство 23 звуков художника.

Date: 2026-12-28. Code read: `main` at `67033c4` (the released build `build-20261226-67033c4`). Nothing was run: no Godot, no
Blender, no tests. "Seen in code" means I read the lines. "Guess" is marked. Line numbers are for that commit.

Status words: **done**, **partly**, **not done**, **overruled** (the owner decided otherwise), **ch3-4** (only touches the raw drafts).

---

## 1. GENRE_ANALYSIS, ideas P1 to P25

| # | Idea | Status | Evidence |
|---|---|---|---|
| P1 | Cow freezes 3 s in a flashlight beam; a close last sound before she can kill | **not done** | No such rule in `game/monsters/zorka.gd` (flashlight only makes a player "lit", line 1205). The rule is still in the newest script: `SCRIPT_2026-12-25_V23.md:281`. In the bike chases there is a roar at least 1 s before a strike, so there the tell exists |
| P2 | Short scene for survivors, and why you died | **partly** | Scene: `DeathScene`, `e9a3187`, but only when the last one dies. Reason: never told. `localization/strings.csv:83-84` only says who died and when they return |
| P3 | Something to do for the dead and the caged | **partly** | Spectator sees through a living friend's eyes (`spectator.gd`). The dead hear everybody (`voice_chat.gd:119`), but a voice comes from where that body died and fades out at 30 m, so two dead players far apart do not hear each other. Sleepers play a dream (`aa6d57e`) |
| P4 | Co-op correctness pass | **partly, most of it** | 23 Dec (`3f93828`, `692a60e`, `bf5cdec`), 25 Dec (`9985e97`), 26 Dec (`ed41e60`, `caaba6f`, `244ad65`, `5d01133`). Not proven with 3-4 real people after the last fixes |
| P5 | Narrator voice, chapter interludes | **overruled** | 25 Dec script: no narrator and no voice acting, typed text with blips (`SCRIPT_CH1_2026-12-25.md`, top) |
| P6 | Each part raises danger, and the game says so | **partly** | Danger rises: he looks at the truck every 100, 75, 55, 40, 30 s and whistles less (`farmstead_rules.gd:27-28`). Nothing tells the players (`farm_hunters.gd:288`) |
| P7 | Cage fairness | **partly** | Anti-camp done: he runs 45 m away and is deaf there for 16 s (`farmstead_farmer.gd:45-49, 777-791`). No "last life" mark and no protection after a rescue |
| P8 | A friend breaks the farmer's carry | **partly, dead in play** | The code exists: a burning flare makes him drop (`farmstead_farmer.gd:546`). No flare can be got in chapters 1-2 since 25 Dec |
| P9 | Teach "they hear your voice", mic setting | **partly** | Setting done (`settings_menu.gd`, row `mic_detection`). No moment teaches it |
| P10 | Reward filming the monster, show the score | **partly** | The scorer counts subject, size, light (`clip_scorer.gd`); stars in the gallery (`ui/tape/gallery.gd:168`); it records by itself (`10ebe1b`). In chapters 1-2 the score is used for nothing |
| P11 | Export stills to a folder | **not done** | Stills are 160x120 PNG in the save folder (`tape_stills.gd:4-11`), no button, no player folder |
| P12 | Voice Arman, bond on the ride | voice **overruled**, bond **done** | Voice: 25 Dec script. Bond: ride talks and names (`19d1b26`, `0bc5299`) |
| P13 | Fear meter feeds pacing | **not done** | `monster_director.gd` never reads `StressDirector` |
| P14 | Menace per player, relax phases in minutes | **partly** | Menace per player exists (`monster_director.gd:222-236`). On the farm its result is thrown away: `go_backstage` is empty (`farmstead_farmer.gd:533`) |
| P15 | Solo audit | **partly** | Pace x0.75 and sight x0.65 (`difficulty_table.gd:27-28`), half fear (`d63729d`), solo lines. No written walk-through of every goal alone was found |
| P16 | Fog colour by time of day | **partly** | Steppe fog changes along the road (`road_fog.gd:17-21`). The first ride keeps one sunset picture; the jump to night is a cut (`riverside_road.gd:422-423`) |
| P17 | Chapter 3 truck continuity | **ch3-4**, not done | Still a UAZ: `n3_village.gd:23, 73` |
| P18 | Police watch party | **ch3-4** | Draft only |
| P19 | Assist option | **not done** | No row in `settings_menu.gd` |
| P20 | Split information on the switchboards | **ch3-4** | Not done |
| P21 | Finale tests only taught rules | **ch3-4** | Permanent death is off since 22 Dec (`chapters.gd:35`) |
| P22 | One viewfinder-only sight per chapter | **partly** | The camera picture tears when a monster is near (`camera_strap.gd:27-29`), and its files tell a story. Nothing in the world is visible only through the lens |
| P23 | Dreams while stunned | **done** | `aa6d57e`, `dc11e67`, `348f02c` |
| P24 | Endings that pay off the tape | **ch3-4** | Not done; the ending screen is text and numbers (`ending_screen.gd:29-41`) |
| P25 | Streaming policy, licences, October | **not done** | No store page yet; 89 sound files have no licence row (section 6, L29) |

Count: done 1 (P23), partly 12, not done 5 (P1, P11, P13, P19, P25), overruled 1 (P5), half done and half overruled 1 (P12), ch3-4 only 5.

## 2. FUN_PASS, ideas 1 to 24

| # | Idea | Status | Evidence |
|---|---|---|---|
| 1 | One whistle motif from ride to farmer | **partly** | Tape and farmer use the same file `whistle.wav` (`road_scenes.gd:13`, `farmstead_farmer.gd:54`). It is never heard in the calm part, at the toilet or live at the tree |
| 2 | Arman films, the tape starts with the happy ride | **done** | `224aefc`, `29ae492`, `c8f7bfb` |
| 3 | Living banter by four characters | **partly** | Chapter 1: about 95 script lines (140 rows with the variants for one, many and by name), picked by who is in the game (`conversation.gd`, `19d1b26`). Chapter 2: 14 lines in all |
| 4 | "Look and say" spots | **not done** | One case only: the newspaper on the counter (`S3_FLYER`) |
| 5 | Hang-out before Arman comes | **overruled** | 25 Dec script: he introduces everybody, walking is locked (`bridge_intro.gd`) |
| 6 | Shop choice, race loser pays, drink for Arman | **partly** | Shop with one purse done (`cd782c8`, `b0d52da`). No race, no drink for him |
| 7 | Whistle key | **not done** | No such action |
| 8 | Steppe: silence, lamps fail, bell answered | **partly** | Silence is noticed (`S8_QUIET`), lamps burst in the chase (`658aaee`). Nothing answers a bike bell |
| 9 | Toilet: only the nearest hears the tune, dog growls | **overruled** | 25 Dec evening: limbs at the window (`bd8094d`) |
| 10 | Missing-cow posters x3 | **partly** | One notice in a newspaper and a talk about tag 0417. No payoff |
| 11 | Race to the bridge | **not done** | |
| 12 | SMS, then no network | **done, larger** | Everybody has a phone (`b3f1d8b`, `cc7de82`). No message arrives during play |
| 13 | Radio news in the shop | **not done** | No radio in shop code |
| 14 | Talk to Arman with E | **not done** | `road_friend.gd` and `arman_npc.gd` have no `Interactable` |
| 15 | Stray dog | **done** | `f1bc004`, `ffa6b0c`. "Refuses the bridge" is overruled: 23 Dec point 7, it keeps up |
| 16 | Firecrackers as decoys | **overruled in effect** | Were sold from 22 Dec (`f45e84f`). 25 Dec: only the script's goods. Asked whether to lay them on the farm, no answer yet |
| 17 | Farmer's routine that breaks | **partly** | Checks grow with parts. No visible habit first: the script's "sometimes sits in the bedroom" is not in the code |
| 18 | House radio, cassette and horn | **partly** | The truck has a horn. No radio, no cassette |
| 19 | Arman's things lead to his body, silly prop | **partly** | Body in the calf pen (`ca6e495`). No trail on the farm |
| 20-23 | Watch party, voicemail, TV, Stepanych | **ch3-4** | Not done |
| 24 | End reel with cards per player | **ch3-4** as written, not done | Could close chapter 2 now, see L01 and L21 |

Count: done 3 (2, 12, 15), partly 8, not done 5 (4, 7, 11, 13, 14), overruled 3 (5, 9, 16), ch3-4 only 5.

## 3. Binding decisions of the owner

The last word wins. Struck-out rows are history, listed because old documents still repeat them.

| Date | Decision | File | In force |
|---|---|---|---|
| 11 Dec | Tests with other people come last, never block work | memory `cowhorror-test-with-people-last` | yes |
| 11 Dec | Own scripted low-poly characters, no photo on a face | memory `cowhorror-prototype-models` | yes, but see L20 (Timur is a scan) |
| 12 Dec | CC0 sound, music, effects, animations may be downloaded, credits recorded | memory `cowhorror-free-assets-allowed` | yes |
| 13 Dec | One difficulty, harder with more players, solo the gentlest | `difficulty_table.gd:3-4` | yes |
| 14 Dec | New 4-chapter story replaces the 5-chapter one | memory `cowhorror-story-replaced` | yes |
| 16 Dec | Script chapters 1 and 2 are the game's chapter 1 | memory `cowhorror-script-2026-12-16` | yes |
| 16 Dec | Start near sunset; the toilet scare is not shown to players | `SCRIPT_2026-12-16.md`, top | sunset yes; the scare can be seen through the gap since 25 Dec |
| 19 Dec | Sunset like his photo; at night the flashlight must matter | `PROJECT_CONTEXT.md`, "Light" | yes |
| 20 Dec | Farmer is a 3.2 m giant, carries people to cages, never vanishes, third catch kills | `ch2_farmstead.md` | yes |
| 21 Dec | He never stops in a chase; solo must not die again and again | `ch2_farmstead.md`, `difficulty_table.gd:23` | yes |
| 22 Dec | Arman films; one hand slot and a backpack; dog food and the following dog; the cow eats the farmer | memory `cowhorror-decisions-2026-12-22` | yes |
| 22 Dec | ~~Tentacle takes Arman in view~~ | same | no, removed 23 Dec |
| 22 Dec | A dead player watches until the next checkpoint; reload only when all are dead | `SCRIPT_2026-12-22.md` point 8, repeated 25 Dec | yes |
| 22 Dec | English default, Russian optional, printed labels English | `SCRIPT_2026-12-22.md` point 4 | yes |
| 22 Dec | Farm finale is played live: storm, stall, about 9 s | same, point 3 | yes |
| 22 Dec | Our additions stay on new maps: dog, vases, washbasin, baskets, bench couple, fear meter | same, point 5 | yes |
| 23 Dec | 25 changes, among them: no gun, no vote, no tentacle scene, fear 10 % slower, nothing of the cow before the bridge, Arman leads and waits, slow riders die, return to a checkpoint, rejoin a running game | `PLAYTEST_2026-12-23.md` | yes, all merged |
| 23 Dec | Every story change goes into the story bible first | `STORY_BIBLE.md`, top | yes |
| 25 Dec | No narrator, no voice acting; typed lines with blips | `SCRIPT_CH1_2026-12-25.md`, top | yes |
| 25 Dec | Bench couple's lines stay as they are | `SCRIPT_CH1_2026-12-25_DIFF.md` | yes |
| 25 Dec | Shop sells only the script's goods (6, then kurt with map set v23) | same, and `V23_DIFF` | yes |
| 25 Dec | Solo hero is any character, Arman uses the name | same | yes |
| 25 Dec | From the change on she stands on 5 m limbs | same, point 4 | yes |
| 25 Dec morning | ~~Purse 1000, no lighter~~ | same | no, changed the same evening |
| 25 Dec evening | Lighter is back for everybody, 2.5 minutes | `SCRIPT_2026-12-25_V23_DIFF.md` point 1 | yes |
| 25 Dec evening | Purse 500, and 200 more per further player | point 2 | yes |
| 25 Dec evening | No gun | point 3 | yes |
| 25 Dec evening | Limbs at the toilet window are shown, inside it is empty afterwards | point 5 | yes |
| 25 Dec evening | Fear bar still appears after the tape | same file: he did not answer, so it stayed | yes, by default |

One small tension: "no voice acting" is in force, but Arman's cry at the tree and on the tape is a generated voice recording
(`tree_loss.gd:18-19`), and so is one line of the farmer (`farmer_no_more.ogg`). The script asks for a cry there, so this may be
fine. Worth one question, not a change.

## 4. In the newest script, not found in the game (chapters 1 and 2)

| Script | Game |
|---|---|
| Cow freezes in the beam for at most 3 s (`V23.md:281`) | Not in code |
| The farmer sometimes sits in the bedroom, where the keys are | Only a patrol point at the bedroom door (`farm_hunters.gd:31`) |
| Holding R puts a stuck or fallen bike back on the road (`SCRIPT_CH1`, Anti-Break 3) | Not found; there is "I am stuck" for the player in the pause menu |
| The couple's blips come softly from the bench in 3D | The blip player is flat, not 3D (`speech_label.gd:17, 45`) |
| Fed dog returns in the best ending, else a strange scene | Flag `dog_fed` is stored, nothing reads it for a scene (`STORY_BIBLE.md` section 11) |

## 5. Older audits: what is left of them

**MECHANICS_AUDIT (MA-01 to MA-46).** Fixed with tests by 13 Dec, except:

- MA-10 escalation: built, but starts at chapter 3 (`escalation_tracker.gd`, `FIRST_ESCALATION_CHAPTER = 3`). The farmer lives only in
  chapter 2, so his "weak cue" check can never happen.
- MA-32 hand flare: still no flame or light, and no flare can be found in chapters 1-2.
- MA-33 the 38 % sticky target lead was left on purpose.

**MECHANICS_REVIEW_2.** M-01 fixed. M-03 fixed: `HideSpot.kind_from_name` (`hide_spot.gd:29-39`) now gives wardrobes, beds and hay their
kind. Two farm places still count as "other", though a big man should not reach in: under the truck in the hangar and under the
stairs. m-02 (`_saw_enter_spot` is not cleared when a player re-enters unseen, `zorka.gd:1005-1010`) is still there, harmless on the farm. M-02 and
m-01, m-03, m-07, m-08, m-14 belong to retired levels.

**CHARACTER_AUDIT, "still not good".** Fixed: five-finger hands, grips, Timur's hands. Open: walk clip drawn for 1.4 m/s (L05), feet do
not tilt on slopes, the throw reads as "hand raised", wrist bends up to 55 degrees on low bars.

**PHYSICS_AUDIT.** Fixed: void rescue, seat jumps, layers. Open: items in flight are sent 20 times a second and not smoothed on
clients (L17); a carried heavy thing passes through walls for the others to see.

**Known limits of the network** (memory `cowhorror-playtest-2026-12-23`): a friend who reconnects at once to a full game is refused
for about 10 s (`net.gd:25-26`); the last slow loader is dropped after 30 s (`level_loader.gd:21`); one farm test hang was never explained.

## 6. Still open, ranked by how much it hurts the feeling

Cost: S under a day of Claude work, M 1-3 days, L a week or more. "Owner" = needs his word first.

### Breaks the feeling

**L01. After the farm the released game runs on into the raw drafts.** The strongest scene of the game (storm, cow eats farmer) fades
to black and the player lands in gray boxes. Cause: `chapters.gd:29-41` still lists chapters 3 and 4, `farmstead_story.gd:521-522` completes
chapter 2 and `chapter_director.gd:128-135` loads the next. Fix: end the public build after chapter 2 with "To be continued", the
summary and the team's own stills; keep 3 and 4 behind developer mode. S. **Owner.**

**L02. Pressing F with the flashlight in the hand swaps two flashlights.** A bought or found flashlight goes into the hand as an item. F on:
that item is hidden in one frame (`world_item.gd:107, 131-133`) and a second model starts at the hip and rises (`held_hands.gd:212`). F off:
`_held_item()` returns the item again (`player_sync.gd:135-141`), its own draw never went down (`world_item.gd:103`), so it is back at
once in the right hand; and because the right hand is now "busy", `torch_side()` (`held_hands.gd:59-64`) sends the sinking copy to the
left hand. This is what the owner describes. Fix: one model only. F clicks the beam of the flashlight that is already in the
hand and moves nothing but the thumb. S. (From code; look at it frame by frame before and after.)

**L03. Everything comes from one point at the hip and goes back there in a straight line.** One constant for all things,
`HeldPose.POCKET` (`held_pose.gd:16`), 0.2 s for items (`world_item.gd:25, 118`), 0.25 s for lights (`character_animator.gd:39, 448`). A picked-up thing
does not travel from the table: `_apply_held` sets the draw to 0, so it jumps to the hip and hops up (`world_item.gd:385-388`). The beam
is on in the first frame, before the torch is up (`flashlight.gd:150-151, 387-389`). Fix: a home for each thing (torch on the belt, phone
and lighter in the jeans, food and tape over the shoulder from the backpack), the empty hand goes there first, a curved way
with a turn, the light on at the click; a picked-up thing flies from where it lay into the closing hand; quick presses are
queued, never restarted. M.

**L04. The phone on Q bends the whole picture.** The view angle narrows from 75 to 48 degrees in 0.28 s, starting with the key
(`pocket_light.gd:72`, `camera_feel.gd:70`, `phone_pose.gd:6-12`), while a burning flashlight still needs 0.25 s to go down before the phone's
model even exists (`character_animator.gd:444-448`). So the world zooms first and the phone shoots up into a spot 18 cm from the
eye afterwards. Fix: start the lift only when the phone is in the hand, hold it at 28-32 cm, narrow the view to about 62 at most, or
draw hands and phone with their own angle in the shader so the world does not zoom. S.

**L05. Walking looks like jogging, and backwards or sideways the feet slide.** Above 2.3 m/s the run clip plays (`human_rig.gd:52, 105`); players
walk at 3.74 m/s (`player.gd:66`), so nobody is ever seen walking. The choice uses only the length of the speed
(`character_animator.gd:604-620`) and the body faces the look (`body_turn.gd`), so a friend who steps back plays a forward run. Turning on the
spot rotates the body without steps. Fix: a brisk walk clip for 3.7 m/s, backward and side clips (or legs turned to the
way of travel with the trunk to the look), a turn step. Same for all four, Arman and the cashier. M.

**L06. Getting on a bike or into a wardrobe is a jerk, though the animations exist.** `bike_mount`, `bike_dismount`, `locker_enter`, `locker_exit`,
`phone_check`, `hold_phone`, `caught` and `climb_ladder` are in the models of Alina, Danil, Kira and Arman, and no code plays them (I listed
the clips in the files and searched the code). Players slide onto the saddle in 0.3 s (`character_animator.gd:521`), Arman changes from standing to sitting in
one frame while the parked bike is deleted (`road_friend.gd:614-623`), a friend who hides is inside at once (`hide_controller.gd:145-146`). Fix: use the
clips, short for players (0.6-0.8 s, instant when hunted, as the script asks), full for Arman. M.

### Clearly noticeable

**L07. Whoever speaks does not move.** A line appears and blips play flat in both ears (`speech_label.gd:17, 45-48`; `story_narrator.gd:121-126`). Only Arman, the cashier and
the couple gesture. In the first scene Danil says "get that lens out of my face" and stands still. Fix: on `said`, the speaker's body plays `talk`
or a head nod, others look at them, blips come from the mouth in 3D. M.

**L08. The farm is almost mute.** About 95 lines in chapter 1, 14 in chapter 2 (`localization/n2.csv`, `F2_GRP_*`), five of them "the part is in". Finding
Arman dead gives one flat sentence and no fear, no music, no silence (`farmstead_story.gd:407-411`). Fix: 30-40 short lines, a real beat at the
body, whispers near the farmer, relief after a rescue. M. **Owner** (text).

**L09. Nothing can be done against the farmer but run and hide.** The bible says "distract them" (`STORY_BIBLE.md` 3), but firecrackers, flares and batteries
are nowhere in chapters 1-2 (`shop_goods.gd:8-14`, `farm_supplies.gd:11-33`), there are no bottles or stones, and food cannot be thrown because the left button eats it (`inventory.gd:79-86`).
Fix: bottles and stones on the farm (they exist as items, 20 m and 8 m), one pack of firecrackers in a hard place, maybe one flare to save a carried friend. S. **Owner** (asked on 25 Dec, no answer).

**L10. The farmer never lets go of the pressure.** The Director's rule "a chase over 40 s ends with a pause" calls `go_backstage`, which is empty for him (`farmstead_farmer.gd:533-534`,
`monster_director.gd:262-266`), and fear is not read at all. The farm has one level of tension. Fix: a relax phase he can play: he
gives up, sits down in the bedroom or carries a sack for 60-90 s, whistling, seen from afar. That also gives the script's bedroom habit. M.

**L11. Nobody is told why they died.** `strings.csv:83-84`, `death_director.gd:64-87`, `hud.gd:198-200`. Fix: a cause passed to `kill()` and one line for the dead: "She hears running.",
"You left the track.", "Third time: he does not lock you up any more." S.

**L12. The dead only look.** They see through a friend's eyes and hear other dead only if both bodies lie within 30 m of the watched friend (`spectator.gd:22-31`, `voice_chat.gd:14-16, 66-75, 119`). Fix: flat
voice between the dead, a free camera near the friend, and one small harmless act (flicker a lamp, creak a door). M.

**L13. The second catch gives no warning, a rescue no breath.** `farm_cages.gd:20, 128-130, 218-223`. Fix: after the second catch a mark that all see (torn sleeve, a line "Next time he kills
you"), 6-8 s after a rescue in which he cannot take the same one. S.

**L14. Danger rises with each part, but nobody can notice.** `farm_hunters.gd:288-289`, `farmstead_story.gd:302-315`. Fix: one sign per part, seen and heard by all: a lamp goes out, dogs far off, his whistle stops in the middle, a
door slams in the house. S.

**L15. Work is done with an empty hand.** Every hold on E plays one general "work" pose (`interactor.gd:57-62`). Mending a tyre has tape, lighter and pump as words and sounds; the flame hangs beside
the wheel by itself (`bike_tyres.gd:12-16, 125-156`). Fix: per step a thing in the hand and a move: winding tape, holding the lighter, pumping with both arms, turning a wrench. M.

**L16. Eating makes the thing vanish with a menu click.** `shop_service.gd:70, 90`. Fix: hand to the mouth, two bites or gulps with sound, the empty wrapper or can thrown away with the
existing `ThrownAway`. S.

**L17. Dropped and thrown things snap upright and fly like bricks.** `_apply_released` sets the turn to zero and no spin (`world_item.gd:417-420`); G has no hand move (`inventory.gd:388-398`); clients see
jumps of up to 0.65 m (`world_item.gd:449-452`, no smoothing). Fix: keep the turn from the hand, add spin, a letting-go gesture, blend between snapshots. S.

**L18. Looking a thing over pops it in front of the eyes and out again.** `item_inspect.gd:115-158`: no way there, no way back, no hands. Fix: 0.2 s flight from the hand or the table and back, the hand
holding it. S.

**L19. The people and animals of chapter 1 do not answer.** No E on Arman, the couple or the fed dog (`road_friend.gd`; `stray_dog.gd:169, 189` only feeds). Fix: Arman with 6-8 short answers that change by place, pet the
dog, the couple reacts when somebody stops or rings. M. **Owner** (text).

**L20. Timur does not belong to the same game.** He is the first slot. 6 852 triangles and two 941x1672 pictures against about 2 600 and one 256x256 for the others; 10 clips
instead of 24, no talk, no bike clips (measured in the files; `player.gd:59-64`, `docs/TIMUR_MODEL.md`). The script asks for 256 px. Fix: his look rebuilt on the shared skeleton with one 256 px atlas. M-L. **Owner.**

**L21. The camera has no reward in the two real chapters.** Clips are scored and starred, but the only use is the police of the draft chapter 3 (`tape_log.gd:624`, `clip_scorer.gd`). Fix: an end reel after chapter 2 with the team's own stills, a card per
player, and a button that saves them as pictures. M. **Owner** (ending).

**L22. Two threads are planted and not paid off.** Tag 0417 and "do not approach" are spoken twice (`ch1_script.csv`, `S3_FLYER`, `S5_ASK_FLYER`) and never seen again; the whistle first sounds on the
tape. Fix: tag 0417 on the ear of the cow under the lamp, or nailed up in the barn; the tune once, far off, on the calm ride. S. **Owner.**

### Polish

**L23. Wrong small sounds.** Every pick-up plays a light switch (`world_item.gd:388`), while the artist's `item_take.wav` is never used. A light thing thrown hard is heard less far than one put down
(`world_item.gd:485`: dog food 3 m thrown, 6 m dropped). S.

**L24. Wardrobes and drawers move by themselves.** The hand taps the front while the leaf starts at once (`interactor.gd:78-86`, `openables.gd:187-198`); doors already wait for the hand. Fix: the same handle gesture. S.

**L25. "They hear your voice" is never taught.** Only a settings row. Fix: one safe moment by the corn where the bell stops when somebody talks. S.

**L26. The script's beam rule is missing.** Cow frozen for at most 3 s in the light (`V23.md:281`). In today's chapters she only runs scripted hunts, so it matters at the farm's fence only. M. **Owner:** still wanted?

**L27. The best ending and the dog scene do not exist.** `STORY_BIBLE.md` section 11. M. **Owner.**

**L28. Never heard, never tried with four.** The sounds of 20-25 Dec were made without anybody listening (`COW_VOICE.md`, `CUTSCENES.md`, memory `script-ch1`); three and more over Steam after `ed41e60` is not confirmed in the documents. S. **Owner** (ears, friends).

**L29. 89 of 324 sound files have no licence row** in `assets/audio/SOURCES.csv`: 9 of `map_v15`, 9 of `map_v23`, 5 papers, 61 of `sfx/items`, 4 bike creaks, `whistle.wav`. For the first 23 the artist must say how they were made; `map_v15` is not even
named in `CREDITS.md`. The player notices nothing, but a paid release must wait for it. S. **Owner** (ask the friend).

**L30. Small script gaps.** A key that puts a fallen bike back on the road, the couple's voices from the bench, hiding under the truck and stairs safe from the farmer (`hide_spot.gd:29-39`). S.

## 7. What works and should not be touched

- Leading and waiting: Arman never leaves anybody behind, no votes, no invisible wall (`RideLead`, `TeamPatience`).
- Talks fit whoever is in the game (`Conversation`), typed with a voice of blips for each.
- One piece of ride from the steppe to the farm without a loading screen (`SeamlessCut`).
- The cow comes and goes only where nobody looks (`CowStage`, `CowSight`).
- Door handles: the hand closes on the handle and the leaf waits for it. This is the model for every other object.
- The strap camera: it hangs on the body, is raised and lowered. This is the model for the phone and the torch.
- The tape shows what Arman really filmed, with the players in it.
- Four dreams with one readable goal each.
- Whoever is carried sees the yard go by; nothing goes black.
- Dead ones return at the next checkpoint, with their flashlight.

## 8. Documents that are out of date

- `docs/PROJECT_CONTEXT.md` line 3 says "Stage 1, in progress"; its table still says 5 chapters and EN + RU voice.
- `docs/ROADMAP.md`: 21 stages of the old story, nothing ticked off. It is no plan any more.
- `docs/RISKS_BUDGET.md` section 4: nearly every asset row still says "planned"; the shipped files are not there.
- `docs/PLAYTEST.md`: "Chapter 1 ends at the field before the farm".
- `docs/story/STORY_BIBLE.md` 9.1 says the dead do not return in chapter 4; the code brings them back (`chapters.gd:35`). 6.5 point 4 describes a flare that nobody can get. 11 calls the whistle's origin open; `CREDITS.md` says it was made for this project.

## 9. Optional questions for the owner (nothing here is changed without him)

1. May the public build end after chapter 2 until 3 and 4 are real?
2. Firecrackers, bottles or a flare on the farm: yes or no?
3. Is the "beam holds her for 3 seconds" rule still wanted?
4. May Timur be rebuilt in the style of the other three?
5. Arman's cry is a voice recording although there are no voices otherwise: keep it?

## 10. Not checked

- Nothing was run. L02, L03 and L04 follow from the code; how they look was not filmed.
- Chapters 3 and 4 only where they touch chapters 1 and 2.
- `GDD.md`, `STORY_REVIEW.md`, `NEW_MECHANICS.md` and `NEW_STORY_SPEC.md` were searched, not read in full; `NEW_STORY_DIFF.md` in parts.
- Whether every goal can be done alone, step by step.
- Frame rate, memory, how anything sounds.
- Whether friends have played the build of 26 December.
