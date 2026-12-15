# Kill scene (branch `feat/kill-cutscene`, 2026-12-16)

When Zorka catches a player in her combat (tentacle) form, a short scene plays instead of the instant death: the
claws grab the victim, wrench them round to face her if they stood sideways or with the back to her, tear an arm off,
stab the belly, and she bites the head off; the body drops and stays. Then the victim is dead (spectator, doom) as
before. Code: `game/kill/`. Tests: `tests/test_kill_scene.gd`, `tests/test_kill_net.gd`. Capture tool (not shipped):
`tools/kill/capture_kill.tscn`.

## 1. Stages and timing (`KillTimeline`)

| Stage | Seconds | What happens | Moment |
|---|---|---|---|
| CATCH | 0.9-3.5 | Claws close on the chest, the body is dragged to 1.25-1.6 m in front of her, lifted 12 cm, struggles. Longer when her legs are not out yet (she finishes the decay in the victim's face). A cow caught before decay 2.1 s jumps to her full form at the grab | grab: roar, flash, hit |
| TURN | 0.6, only if the victim looked more than 35 deg away from her | The body is wrenched round to face her | wrench |
| ARM_RIP | 1.7 | A claw pulls one arm (left or right from the seed) out, tears it off at 0.95 s; the arm flies, a jet from the stump | rip |
| GUT_STAB | 1.5 | Both claws wind up and go into the belly at 0.4 s; the body doubles over and is lifted | stab |
| HEAD_EAT | 2.1 | She holds the body out, tipped toward her jaw (her mouth is lower than a standing neck); bite at 1.05 s, jet from the neck | bite |
| DONE | 1.8 | Claws let go, the body falls on its back (0.45 s) and becomes the corpse; then the host kills the victim and lets her go | drop, land |

Total 8.6 s (fully decayed cow, no turn) to 11.8 s. Point of no return: the rip.

## 2. Network: one event, local playback

- The host (in `KillDirector._on_caught`) takes the victim out of a vehicle seat (`Vehicle.release_rider`, the victim's
  own peer stands up beside it as for any seat release), drops what they carried, keeps Zorka in HOLD for the scene
  (`Zorka.extend_hold`, new) and sends ONE reliable RPC with every number: kill id, victim peer and character, cow path,
  victim position and yaw (the exit point when riding), cow position and yaw, seed, CATCH length, which arm.
- Every peer builds `KillScene` from those numbers and runs it on its own clock. Nothing else is sent for the scene.
  A client starts half its ping late (at most 0.3 s) to line up with the host. The two-peer test measures every stage
  change within 0.2 s on both sides and the body in the same place within 10 cm in the middle of the stab.
- The victim's real body is hidden on every peer and a copy of their model (`KillBody`, the same glb as the player) is
  posed: procedural pose (`KillPose`, both rigs) over the `idle_scared`/`idle` clip, positions from pure functions of the
  event and the time. Claws: `ZorkaForm.reach_for(target)` called on each peer with a local marker (no RPC).
- The victim's peer: controls locked, inventory input off, flashlight off, HUD hidden, kill camera (third person, from
  the side of the torn arm, closer for the bite, above the body at the end; pulled in front of walls; shake from the
  "Camera shake" setting). It keeps the camera until the host's death message arrives (max 2.5 s), then the spectator
  view takes over as before.
- End (host): `DeathDirector.kill(victim)` and `Zorka.release_hold()`. Early ends: the host decides on its own clock and
  sends the ending once; clients never judge it themselves (a client a few ms ahead that already tore the arm off takes
  that arm back on a rescue):
  - the victim's peer disconnected: CANCELLED (no corpse, she lets go; remains already made stay);
  - she left HOLD (flare, Director, backstage, a doom that killed the victim) before the rip: RESCUED, the victim lives
    (their real body comes back, controls back; what they carried lies on the floor);
  - the same after the rip: COMMITTED, the body drops dead at once (the skipped stab and bite happen silently).
  - A level change mid-scene frees the scene with the level; the victim gets the body, camera and controls back.
  - On a rescue what the victim carried stays on the floor and the torch stays off (dropped in the struggle).
- While she holds a victim, noise no longer pulls her away and a second `_catch` of the same victim (the doom hunt
  calls it every tick) does nothing: two guards in `Zorka._on_noise` / `Zorka._catch` (HOLD now lasts the whole scene,
  8-12 s, instead of 4 s, so a teammate's footsteps or a running car would otherwise "rescue" almost every victim).
- Only the combat form uses the scene. The farmer and a cow with `combat_enabled = false` still kill at once
  (`caught_player` is emitted only in the combat form; that is chat 4's rule and was left as it is).

## 3. Remains (`KillRemains`)

- One store per level, `Level/KillRemains`, created on every peer the moment a level loads (and on demand).
- Torn arm: a `RigidBody3D` with the arm cut out of the character's own skinned mesh (`KillPieces`: triangles whose
  corners the arm bones carry at least 50 %, rest pose, own materials) and a raw stump cap. Layer 0, mask 1: it lands on
  the level, players and monsters do not bump it. The host simulates it and sends its pose 20 times a second; the
  others hold a frozen copy that follows; when it sleeps (or after 6 s) the host freezes it and sends the final pose,
  so it lies in exactly the same place everywhere (the test: < 1 cm), with a small dark splat under it.
- Body: built from (character, arm side) on its back, the arm and head gone (bones shrunk to nothing, red stump caps),
  limp; feet towards where she stood; a dark pool under it. The head is eaten: it does not remain.
- Nothing is removed by a timer. Remains stay while the level is loaded.
- **Limit: 40 live remains per level** (`MAX_LIVE`). Above it the oldest become inert: frozen where they lie, collision
  shape off, still drawn. Nothing is deleted. (A body never had physics: it only counts.) Each kill adds two.
- Saves: the store is `stateful`; `get_state()` is the list (id, kind, character, arm side, transform, settled, inert).
  A checkpoint reload rebuilds the level, so the store is put back exactly as the checkpoint had it: remains made after
  the checkpoint are gone, remains made before it come back where they lay (an arm still flying when the checkpoint was
  taken lands again on the host and the others follow). An empty or missing list clears the store.
- Late join / a new level copy: a client's store asks the host for the whole list in `_ready` and rebuilds it (tested:
  a corpse and a settled arm in place at once, an arm still falling lands in the same place for the newcomer).
- Every list from a save or the network is checked (`read_list`): ids, kinds, characters, sides, finite non-degenerate
  transforms, at most 400 entries.

## 4. Sound and effects

- `CowSfx` (chat 1): roar at the grab, `kill_hit` (body blow, crushed bone, wet bite, chomps) at the wrench (-9 dB),
  rip (0 dB), stab (0 dB) and bite (+2 dB); the old `hurt` grunt from the victim at the grab, rip and stab; a low
  `hit_wood` thud when the body lands. **Not heard by anybody yet**: the levels and whether the same kill_hit file on four
  moments gets repetitive (it picks another of its 3 variants each time) need the developer's ears.
- Blood (`KillVfx`, own, no addon): dark-red unlit 4.5 cm specks on ballistic arcs, a burst per wound (10-34 specks),
  pulsing jets from the arm stump (1.4 s) and the neck (2.2 s), hard-edged 32 px pool decals (thin projection box, floor
  only). Seeded from the event: the same spray on every peer. The `gd-vfx` addon was not installed (it needs the
  developer's approval).

## 5. What is not pretty (honest list)

1. The claws only turn at the root (`ZorkaLegReach`): they point at the arm, the belly and the chest but do not always
   touch; the arm is not visibly held by a claw before it tears.
2. The torn arm appears in the rest pose (straight), so for one frame it does not match the stretched arm it replaces.
3. Her bite is her generic `attack_spider` clip: the jaw does not close on the neck exactly; the body is tipped into her
   face and the head shrinks away at the bite.
4. Bodies pass through her (no collision between the copy and her mesh); from some angles her head hides the victim.
5. The corpse is one generic pose (on the back, limp); it does not follow the ground's slope.
6. The kill camera can be crowded by her flank when the victim stands close to a wall; it is pulled in front of walls,
   not steered around them.
7. The kill camera is a side shot: her flank still fills much of the picture (moving it further behind the victim did
   not change much); a shot from over her shoulder would show the victim's face but hide the claws.
8. Not tried with two real game processes or over Steam (the two-peer test runs both in one process over ENet), not
   with lag, and not in a real chapter level (a bare yard in the capture tool).

## 6. Checks

- `tests/test_kill_scene.gd` (13): timeline order with and without the turn, moments, point of no return, the event's
  round trip and refusals, remains built/saved/restored through JSON, the limit (43 arms: 3 inert, none deleted), a
  broken list, a whole solo kill (every stage in order, victim dead, she lets go, two remains that stay), the kill
  camera held until the death, rescue/commit, a peer ahead of the host's rescue, noise and a second catch during HOLD.
- `tests/test_kill_net.gd` (4): victim on the client and the host watching (one event, same stages within 0.2 s, same
  body pose mid-stab, same corpse, the arm at rest in the same place), the victim disconnecting (cancel, nobody killed),
  she lets go before the rip (rescued on both, no remains), a late joiner (all remains in place, a falling one lands the
  same).
- Also run, unchanged and passing: test_zorka, test_zorka_combat, test_zorka_combat_net, test_zorka_script,
  test_flow_hygiene, test_features. The full suite was not run (the laptop overheats).
- Frames: `docs/images/kill_scene/victim_view_stages.jpg` (the victim's kill camera, Danil) and
  `observer_view_stages.jpg` (a bystander, Timur on the old rig), from `tools/kill/capture_kill.tscn` with Movie Maker.
- An independent review (QA agent, code and frames) found: the host's rescue judged differently on a client ahead of
  it, the end RPC sent every frame after a commit, noise and the doom's repeated catch ending the hold, the body left
  hidden after a mid-scene level change, freed scenes kept in the director, settles arriving before an arm exists,
  renamed nodes after a restore, a store at the wrong path without the cow, blood vanishing with the scene, an
  over-long list wiping everything. All fixed; the first three have tests.

## Кратко (RU)

Когда Зорька в боевой форме ловит игрока, играет сцена убийства: щупальца хватают, разворачивают лицом (если стоял боком
или спиной), отрывают руку, протыкают живот, корова откусывает голову, тело падает. Хост рассылает одно событие со всеми
числами, каждый игрок проигрывает сцену у себя детерминированно (одинаково и в одно время, проверено тестом с двумя
игроками). Рука — RigidBody3D, физику считает только хост, остальные повторяют; тело лежит, где убили; ничего не
пропадает по таймеру; лимит 40 «живых» останков, старые становятся статичными, а не удаляются; останки сохраняются в
чекпоинте и приходят опоздавшим игрокам. Звук не прослушан. Список того, что выглядит не идеально, — в разделе 5.
