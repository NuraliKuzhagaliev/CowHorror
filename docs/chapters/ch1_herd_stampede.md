# Chapter 1: the herd breaks (2026-12-21)

The owner after a playtest: "there is no moment of fear with the cow: she just appears, comes running from nowhere and does
not run after you". The script (`docs/story/SCRIPT_2026-12-16.md`, the road after the tree) and the owner's list ask for: she
appears, vanishes and flickers; then she breaks out of the herd, throwing the other cows aside; she runs after the team, who
flee through the corn; if she can she gets one of them, depending on her speed and on whether they hesitate.

Code: `game/story/steppe/herd_stampede.gd` (`HerdStampede`, node `Story/Stampede`), wired in `SteppeStory`.

| Beat | What happens |
|---|---|
| Watch points (camlock 02, 03) | as before she stands where they will see her; looked at for 2.6 s she flickers (eight blinks in 0.9 s) and is gone before their eyes |
| The turn (anyone within 8 m of `trigger_herd_cow_burst`, `trigger_turn_right_field` or `trigger_herd_warn`) | one cow of the herd on the road, 22-48 m away (up to 80 m when the team is already in the field) and with as many cows as possible between it and the team, twitches and flickers for 1.4 s with her call; then it is gone and she is there |
| The run | she runs at the nearest living player (`N1Zorka.drive_to`, the run clip, roar, breathing, hooves). Cows in her way (2.4 m of her line, 3.2 m ahead) are thrown 4.5 m aside and 1.3 m up, land on their side with a thud and a moo, lie 3 s and get up; cows within 9 m shy away at a trot |
| The corn | when the one she runs after is past `path_field_guide_03` (deep in the corn), after 40 s, or when she has made less than 2 m in 4 s (stuck on something), she runs off |
| A catch | three or four players with nobody dead yet: that one dies (the kill scene), she stays 9 s and goes, the others go on; the dead are raised at the next checkpoint. Solo, two players, or a death that would doom the team: everybody starts again on the road 24 m before the turn and the herd stands as it stood |

**Her speed** is 6.8 m/s for four living players and `DifficultyTable.pace_for` of it for fewer: solo 5.1 m/s, a little
under a sprint (5.2). A sprint runs out after about 7 s, so whoever runs at once and keeps to the strip gets into the corn with her a few
metres behind; whoever stares at her for a few seconds is caught.

**QA bot** (`tools/qa/qa_bot.tscn`, `run=stampede`): `until=dawdle` stares for 4 s first, `until=film` adds a camera over the
shoulder for a video. Runs of 2026-12-21, solo: running at once, she starts 37 m behind, comes within 6.3 m and loses the player
in the corn after 24.7 s; staring for 4 s, she catches the player 6.3 s into her run, at the turn. Tests: `tests/test_herd_stampede.gd`.

Not done: no separate four-player bot run of the stampede (the speed rule is unit-tested only); the herd cows have no
fall clip of their own (they are turned onto their side as a whole); nobody has listened to the thuds.

## Кратко по-русски

Теперь на повороте к полю одна из коров стада дёргается и мерцает, исчезает, и на её месте Зорька. Она вырывается, коров на
пути отбрасывает в стороны (они падают на бок и поднимаются), остальные шарахаются, и гонится за ближайшим игроком через
вытоптанную полосу в кукурузу. Глубоко в кукурузе она теряет игроков. Скорость зависит от числа живых игроков: соло примерно как
бег игрока. Кто побежал сразу, тот уходит; кто засмотрелся на неё секунды на четыре, того она ловит. На точках, где она стоит и
смотрит, она теперь мерцает и пропадает прямо на глазах.

**Flicker out**: stared at for 2.6 s in plain view she blinks for 0.9 s and is gone (`CowStage.vanish`), keeping whatever
the story wants of her next (the silhouette after the tape still comes).
