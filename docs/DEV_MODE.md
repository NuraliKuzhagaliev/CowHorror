# Developer mode (free camera, jumps, immortality)

| Where | How |
|---|---|
| The released game | only when it is started with `-- --dev`: double-click `CowHorror_dev.bat` |
| Development builds (the editor, a debug export) | always; with `-- --dev` the line with the keys is shown too |

`CowHorror_dev.bat` (`tools/release/CowHorror_dev.bat`) stands next to `CowHorror.bat`, beside the `CowHorror` folder. It does not
look for updates: start `CowHorror.bat` once first to get the newest build. Nothing inside the game, and no other player, can
switch the mode on. Code: `core/dev_mode.gd`.

The released game ends after chapter 2 ("To be continued"). In developer mode the farm goes on into the drafts of chapters 3
and 4 (`Chapters.last`).

## F6: the panel

Jumps to every chapter, map and checkpoint, and "Nobody dies" (whoever would have died is put back where they last stood
safely). In a game with friends only the host can use it, and everybody goes along. F6 or Esc closes it. It needs a running game:
press Play first.

A jump to a checkpoint makes the save up on the spot (`core/dev_jumps.gd`): the story goes on from there, but what the team
would have carried, bought or filmed on the way is missing, and starting items lie at the start of the map. Such a jump
overwrites Continue at the next checkpoint, as playing does. `tools/qa` scenario `dev_jumps` tries them all.

## F4: the free camera

| Key | What it does |
|---|---|
| F4 | turn on / off; it starts at your eyes, your body stays and is locked |
| W A S D | fly along the view; Space or E up, Q or Ctrl down |
| Shift / Alt | fast (x4) / slow (x0.2) |
| Mouse wheel | change the speed (0.5 to 400 m/s) |
| F | fog off / on |
| B | even light everywhere (for dark places) |
| T | put your body where the camera is, and go on playing from there |
| C | copy the position to the clipboard |

The camera passes through walls and ground (no collision). Only you see it: in a game with friends the others
keep playing and see your body standing still. Esc frees the mouse as everywhere; the camera looks only while it
is captured. F3 shows the numbers (frame rate, position). Code: `core/dev_fly_cam.gd`.

Tests: `tests/test_dev_fly_cam.gd`, `tests/test_dev_mode.gd`. A picture from the real game: `tools/maps/fly_view.tscn`.
