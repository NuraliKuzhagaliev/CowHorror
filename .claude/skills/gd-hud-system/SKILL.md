---
name: gd-hud-system
description: "Minimal diegetic HUD for a first-person horror game in Godot 4.7 - CanvasLayer outside the low-res viewport, interaction prompts and hold rings, hotbar, subtitles, notifications, world-anchored name tags and talk icons, damage/fear feedback, debug overlay, and replicated-state binding. Use when adding or changing on-screen gameplay UI."
---

# HUD (Godot 4.7, first-person, co-op)

Design rules from the project: minimal HUD (no health bar; stamina shown through breathing sound, screen-edge darkening and sway, optional "Show stamina bar" setting off by default); a prompt for the object in view; a four-slot hotbar; subtitles with the speaker's name in colour; a hold-ring for long actions; talk icons/name tags for teammates; notebook on hold Tab; debug overlay on F3 in development builds. Related skills: gd-ui, gd-input-handling, gd-event-bus, gd-tween-animation, gd-localization.

## 1. Architecture
```
Main
  PSXScreen (SubViewportContainer 640x360, dither)   <- 3D world only
  UI (CanvasLayer, layer 1, full resolution)
    HUD (Control, Full Rect, mouse_filter = IGNORE)
      Crosshair (TextureRect / small dot)
      Prompt (Label or PanelContainer)
      HoldRing (TextureProgressBar, radial)
      Hotbar (HBoxContainer of 4 slots)
      Subtitles (VBoxContainer, bottom centre)
      Notifications (VBoxContainer, top right)
      NameTags (Control)             <- projected 3D positions
      Vignette / DamageFlash (ColorRect with shader, IGNORE)
    Menus, Notebook, Reader, Loading (higher layers)
```
- The HUD is outside the low-res SubViewport so text is sharp and not dithered; the world/post-process styling (dither, vignette) is a separate concern (gd-shader-basics).
- A `CanvasLayer` renders independently of the 3D camera; a `Control` child must be Full Rect with `mouse_filter = IGNORE` on every non-interactive node, or it swallows clicks/keys meant for menus.
- One `Hud` script owns the children and exposes small methods (`show_prompt(text)`, `set_hold_progress(r)`, `show_inventory(...)`, `show_subtitle(...)`). Gameplay nodes do not reach into HUD children; they call the HUD through signals/the event bus or a group lookup (`get_tree().get_first_node_in_group(&"hud")`).
- HUD state comes from the **local player** and replicated game state (objective, notebook, teammates). It does not run on dedicated logic; solo and host/client use the same code.
- Visibility: hide the HUD in cutscenes, spectator mode (show whose view you watch, switch hint), and when the notebook/reader is open. Respect settings: subtitles on/off + size, hints on/off, HUD opacity.

## 2. Interaction prompt and hold ring
```gdscript
func update_prompt(target: Interactable) -> void:
    if target == null or not target.enabled:
        _prompt.hide()
        return
    var key := _key_text(&"interact")
    _prompt.text = "[%s] %s" % [key, tr(target.prompt_key)]    # e.g. "[E] Open"
    _prompt.show()

func _key_text(action: StringName) -> String:
    for ev in InputMap.action_get_events(action):
        if ev is InputEventKey:
            var code := (ev as InputEventKey).physical_keycode
            return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(code))
        if ev is InputEventJoypadButton:
            return _pad_glyph((ev as InputEventJoypadButton).button_index)
    return "?"
```
- The interaction ray (2.2 m) runs in the player (physics tick); the HUD only receives "current target" changes (signal), not every frame. Update text only when the target or its state changes ("Locked. Needs a key.").
- Show the key for the **current device** (keyboard vs pad) and the current binding; refresh on `Settings`/bindings change.
- Hold actions: `TextureProgressBar` with `fill_mode = TextureProgressBar.FILL_CLOCKWISE`, `radial_initial_angle`, `radial_fill_degrees = 360`, `max_value = 1`, `step = 0` (smooth), set `value` from the host-measured progress that is replicated to the actor, hide on cancel; co-op hold shows both players' contributions.
- Prompt text outline: `LabelSettings` or theme `outline_size` 3-4 with a dark colour; avoid pure white-on-bright.
- Distance fade/short delay (0.05 s) prevents flicker when sweeping across objects.

## 3. Hotbar
Four slots + hands: `HBoxContainer` of `PanelContainer` slots (number, name or icon), selected one lifted/bright (tween ~0.15 s), heavy item shows one wide slot, empty slots dimmed. Feed it from the inventory's `changed` signal, not by polling. Items without icons use the name only; add icons later through `ItemData.icon` (`Texture2D`) using NEAREST filtering.

## 4. Subtitles and barks
- A queue-driven label list: each line = speaker name (colour per character, `RichTextLabel` with `bbcode_enabled`, escape untrusted text) + text from a localization key; fade after `max(2.0, chars * 0.05)` s; limit lines on screen (3); size from `Settings.subtitle_size`; semi-transparent background panel for contrast >= 4.5:1.
- Lines are triggered by dialogue/bark director events (every peer plays the same event locally); skip when the setting is off.
- Do not use `await get_tree().create_timer()` per line if the HUD can be freed mid-wait; use a `Timer` child or a tween bound to the line node.

## 5. Notifications and objectives
Objective changes (`Events.objective_changed`) show a short toast and update the notebook; use a queue with `max_visible` (3) and a `Timer`/tween per toast; fade in/out 0.2 s. Pickup messages ("Picked up Fuse") only for the local player; teammates' pickups show as small name-tagged messages if at all.

## 6. World-anchored UI (name tags, talk icons, markers)
```gdscript
func place_over(control: Control, camera: Camera3D, world_pos: Vector3) -> void:
    var behind := camera.is_position_behind(world_pos)
    control.visible = not behind
    if behind:
        return
    var screen := camera.unproject_position(world_pos)          # in the camera's viewport pixels (640x360)
    control.position = (screen * _screen_scale + _screen_offset) - control.size * 0.5
```
- `unproject_position` returns coordinates in the **SubViewport** of the camera; the HUD is in the root viewport: multiply by the integer upscale factor and add the letterbox offset (read both from the `PSXScreen` container: `container.global_position + screen * (container.size / viewport.size)`).
- Anchor at the head (`global_position + Vector3.UP * 0.35`), hide beyond ~15 m or without line of sight if you want fairness, and fade by distance. Update in `_process` after the camera has moved (use the interpolated transform for the camera/target: `get_global_transform_interpolated()`), else tags jitter.
- Talk icon: show when `VoiceChat` reports the peer speaking (replicated), not from audio levels of the local mixer.
- Dead/spectated players have no tag; hidden players should not reveal their position to others if the design says so (tags show for teammates only).
- Pool the tag controls (4 players max); no per-frame node creation.

## 7. Feedback overlays
- Fear/damage: a full-screen `ColorRect` with a shader (vignette strength, red tint) driven by one uniform; set it from a "tension" value that rises near monsters and decays; tween short hits (0.1 s in, 0.5 s out). Respect the "Reduced effects" setting.
- Low stamina: edge darkening below 30 %, breathing audio, small camera sway (not a bar).
- Do not show monster health or exact distances; the diegetic cues are the design.

## 8. Stamina/status bars (optional setting)
`ProgressBar` (or `TextureProgressBar`) with `show_percentage = false`, `step = 0`, tween value changes (kill the previous tween first); bind to a `stamina_changed(current, max)` signal. Hidden by default; shown only when the setting is on.

## 9. Debug overlay
F3 toggles a `Label` (monospace) with FPS (`Engine.get_frames_per_second()`), draw calls, ping, peer list, monster states (from `Zorka.state`), noise radii (3D debug spheres in the world), memory (`Performance.get_monitor(Performance.MEMORY_STATIC)`). Build only in debug builds (`OS.is_debug_build()`), update at 4-10 Hz, never in release.

## 10. Multiplayer and localization
- HUD shows only what the local peer may know. Replicated objective/notebook data comes from the host; do not trust client-provided strings for display (names: limit length, strip BBCode).
- All text uses keys (`tr`), formatted with placeholders; both EN and RU must fit (RU ~25 % longer).
- Late joiners: HUD initialises from current state in `_ready()` (current objective, inventory), then listens for changes.

## 11. Pitfalls
| Symptom | Fix |
|---|---|
| HUD blocks menu clicks | A full-rect Control with `mouse_filter = STOP`; set IGNORE |
| Tags jitter or lag | Update after camera in `_process`, use interpolated transforms |
| Tags in wrong place | Forgot upscale/letterbox mapping from the SubViewport |
| Text blurry/dithered | HUD is inside the low-res viewport; move it out |
| Prompt flickers | Debounce target changes; update on change only |
| Progress ring jumps | Replicated progress arrives at network rate; interpolate locally |
| Tween stacks | Kill the previous tween before starting a new one |
| Hold ring stays after cancel | Hide on release, on look-away, on UI open, on death |
