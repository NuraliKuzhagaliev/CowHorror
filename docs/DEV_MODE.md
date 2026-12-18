# Developer mode (free camera)

Only in development builds (the editor, or a debug export): `OS.is_debug_build()`. A release build for players has
no such mode. Code: `core/dev_fly_cam.gd`, started by `core/main.gd`.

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
is captured. Tests: `tests/test_dev_fly_cam.gd`. A picture from the real game: `tools/maps/fly_view.tscn`.
