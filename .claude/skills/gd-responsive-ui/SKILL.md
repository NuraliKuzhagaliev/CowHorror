---
name: gd-responsive-ui
description: "Resolution and layout handling for a low-res SubViewport 3D game with a full-resolution UI layer in Godot 4.7 - stretch settings, integer scaling of the 640x360 view, anchors and containers, UI scale, gamepad focus, resolution testing. Use when HUD or menus break at other window sizes or when changing the render/UI scaling."
---

# Responsive UI and scaling (Godot 4.7, PC, 16:9 base)

Setup in this project: the 3D world renders into a **640x360 SubViewport** shown with integer scaling; HUD and menus live in a normal 2D layer at window resolution (or are drawn into the low-res view for a diegetic look; pick per element and keep it consistent). Windows only: no safe areas, touch or orientation.

## 1. Window stretch settings

Project Settings > Display > Window. Base window 1280x720.

| Setting (`project.godot` key) | Value for this project |
|---|---|
| `display/window/stretch/mode` | `canvas_items` when the UI is authored at 1280x720 and must scale (text stays sharp). `disabled` if you size everything yourself |
| `display/window/stretch/aspect` | `keep` to letterbox a strict 16:9 layout, `expand` if the HUD anchors to screen edges and can tolerate ultrawide |
| `display/window/stretch/scale_mode` | `fractional` (default) or `integer` (rounds the scale down to a whole number, black bars fill the rest) |

Runtime equivalents on the `Window` (`get_window()`): `content_scale_mode`, `content_scale_aspect`, `content_scale_size`, `content_scale_factor`. Project-setting changes via `ProjectSettings.set_setting` after startup do not re-apply; set the Window properties at runtime (e.g. from the settings menu).

Meanings: `disabled` = no scaling, one unit = one pixel. `canvas_items` = base size stretched to the screen; 3D unaffected, 2D rendered at screen resolution. `viewport` = whole root viewport rendered at base size then scaled (everything pixelated). Aspect: `keep` letterboxes, `expand` grows the visible area, `keep_width` / `keep_height` fix one axis, `ignore` stretches (distorts).

Newly created 4.7 projects may have different stretch defaults than old ones; set both explicitly and verify in `project.godot`.

## 2. The 640x360 world view

Two ways to show the SubViewport:

1. `SubViewportContainer` with `stretch = true` and `stretch_shrink = N`: the SubViewport renders at (container size / N) while the container fills its space. At 1280x720 `N = 2` gives 640x360; at 1920x1080 `N = 3` gives 640x360. Choose `N` from the window height: `N = maxi(1, int(round(window_h / 360.0)))`. With `stretch` on, you cannot set the SubViewport's `size` yourself. This is also the quality knob: a low preset uses a bigger `N` (cheaper, blockier).
2. Fixed `SubViewport.size = Vector2i(640, 360)` with `stretch = false`, and show it scaled by an integer factor chosen in code: container size `Vector2(640, 360) * k`, centred; do not use `Control.scale` on the container (the docs say it distorts contents: change size/offsets instead). Nearest-neighbour filtering on the container (`texture_filter = TEXTURE_FILTER_NEAREST`) keeps pixels square.

Rules:
- Integer scale only (k = floor(min(window_w / 640, window_h / 360)), at least 1) to avoid uneven pixels; the bars around are black. Recompute on `get_window().size_changed`.
- Set the SubViewport's `audio_listener_enable_3d = true` (see gd-camera-system) and give it a camera.
- Do not use `Viewport.scaling_3d` on top of this unless you want a second resolution change; for a pixelated look the SubViewport is the scaling.
- Mouse input in the 3D view is captured/relative; the container forwards input to the SubViewport. Menus that need the mouse pointer sit in the full-res 2D layer above, not inside the SubViewport.
- Post-process (dither/vignette) applies to the displayed image; sizes in that shader are in screen pixels or low-res pixels, state which.

## 3. Layout with anchors and containers

- Root each screen in a full-rect `Control` (anchors preset Full Rect). Place HUD elements by anchor presets (corners, edge centres), not fixed positions.
- Use containers (`MarginContainer`, `VBoxContainer`, `HBoxContainer`, `GridContainer`, `CenterContainer`, `PanelContainer`) to lay out text and buttons; children control their share with `size_flags_horizontal` / `size_flags_vertical` (`SIZE_FILL`, `SIZE_EXPAND_FILL`, `SIZE_SHRINK_CENTER`, `SIZE_SHRINK_END`).
- `custom_minimum_size` on buttons, slots, bars so they do not collapse; enable `autowrap_mode` on labels (Russian text is longer; see gd-localization).
- Safe margin for TVs/overscan is not needed on PC; keep 24-32 px margins for readability.
- React to window changes through `get_viewport().size_changed` or `Control` `resized` signals only where layout code is manual; containers need nothing.
- Use a single `Theme` resource for fonts, colours, stylebox; assign to the root Control. Font sizes in whole numbers; pixel fonts at integer multiples.
- Contrast: text vs background at least 4.5:1; subtitles with a dark backing panel; subtitle size from the accessibility setting.

## 4. UI scale option

`get_window().content_scale_factor` multiplies the UI size (it applies in `canvas_items` and `disabled` modes). Expose a 0.75-2.0 slider ("UI scale") saved in settings and apply to the window; a higher value on 4K screens. Optionally derive a default from `DisplayServer.screen_get_dpi()` (about 96 is the desktop reference) rounded to 0.25 steps, but verify on a real 4K/high-DPI display, DPI reporting is unreliable.

## 5. Gamepad and keyboard navigation

- Every menu must be usable without a mouse: first control gets `grab_focus()` when the screen opens (deferred if just shown: `button.grab_focus.call_deferred()`); set `focus_neighbor_*` or rely on container order; `Control.focus_mode = FOCUS_ALL` on interactive elements; visible focus style in the Theme.
- Use the `ui_*` actions for navigation (`ui_accept`, `ui_cancel`, `ui_up` ...); map the pad (d-pad, left stick, A/B) to them. Pause with Start; Esc/B closes.
- When the mouse is captured for look, release it (`Input.mouse_mode = MOUSE_MODE_VISIBLE`) while any menu is open and restore on close. Pause menus use `process_mode = PROCESS_MODE_ALWAYS`.
- Show input prompts according to the last used device (keyboard vs gamepad glyphs); detect with `Input.joy_connection_changed` and the type of the last `InputEvent`.

## 6. Testing resolutions

```
godot --path <project> --resolution 1280x720
godot --path <project> --resolution 1920x1080 --windowed
CowHorror.exe --resolution 2560x1080      # exported build
```

Test: 1280x720 (minimum), 1920x1080 (main), 2560x1440, a 21:9 ultrawide (2560x1080), a small laptop (1366x768, forces fractional/integer bars), a 4K (3840x2160: UI scale), windowed resize by dragging, fullscreen toggle, and the F11/Alt+Enter path. Take screenshots of the main menu, HUD with notebook open, subtitles in Russian, and the pause menu at each. Check text overflow, element overlap, black bar placement, blurry text, and pixel squareness of the 3D view.

## Checklist

- [ ] Stretch mode/aspect/scale mode set explicitly and verified on a fresh run.
- [ ] 3D view integer-scaled; recomputed on window resize; nearest filtering.
- [ ] HUD anchored to edges; containers over manual positions; labels wrap.
- [ ] UI scale setting applied via `content_scale_factor`; saved in settings.
- [ ] All menus operable with keyboard and gamepad; focus visible; mouse released in menus.
- [ ] Tested at the resolutions above, with RU text.
