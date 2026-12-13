---
name: gd-ui
description: "Menu and screen UI in Godot 4.7 with Control nodes - containers and anchors, themes and StyleBox, focus and gamepad navigation, main/pause/settings/lobby/loading/notebook screens, input capture and mouse mode, localization (EN/RU), accessibility and contrast, and 4.7 Control additions. Use when building or fixing menus, dialogs and other non-HUD UI."
---

# UI (Godot 4.7, Control nodes)

Project context: the 3D world renders at 640x360 inside a SubViewport; all UI lives in a full-resolution `CanvasLayer` named `UI` outside it (HUD, notebook, reader, menus, loading, debug overlay). Screens: main menu (solo, continue, host through Steam, join by address, settings, quit), pause (Esc: resume, settings, multiplayer, quit), settings (volumes, mouse, FOV, invert Y, crouch toggle, head bob, shake, subtitles, PS1 effects, quality), controls/rebinding, credits, lobby (4 character slots, Ready, host Start), loading, notebook, keypad. Languages EN + RU; text via keys. Related skills: gd-hud-system, gd-input-handling, gd-responsive-ui, gd-localization, gd-tween-animation, gd-save-load.

## 1. Control basics
- `Control` positions by anchors + offsets inside the parent rect; containers override that and lay children out. Prefer containers over manual `position`.
- Anchors in code: `control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)` (also `PRESET_CENTER`, `PRESET_TOP_RIGHT`, `PRESET_BOTTOM_WIDE`...; optional `resize_mode`, `margin`). Full-rect root for every screen.
- Sizing: `custom_minimum_size`, `size_flags_horizontal/vertical` (`SIZE_FILL`, `SIZE_EXPAND_FILL`, `SIZE_SHRINK_CENTER`...), `size_flags_stretch_ratio`. 4.7 adds `custom_maximum_size` (default `Vector2(-1, -1)`, wins over the minimum) and `propagate_maximum_size`.
- Containers: `VBoxContainer`, `HBoxContainer`, `GridContainer` (`columns`), `MarginContainer` (theme constants `margin_left/top/right/bottom`, override with `add_theme_constant_override`), `PanelContainer` (draws a StyleBox), `ScrollContainer`, `TabContainer`, `CenterContainer`, `FlowContainer`, `FoldableContainer` (4.5+: `title`, `folded`, `folding_changed`). 4.7 deprecated `TabContainer.all_tabs_in_front` (no effect).
- `mouse_filter`: STOP (default for buttons; consumes), PASS, IGNORE (set IGNORE on decorative full-screen overlays so they do not block clicks).
- Visual-only juice (shake/pulse) without re-triggering container layout: 4.7 `offset_transform_enabled` with `offset_transform_position/rotation/scale`. Before 4.7 use `pivot_offset` + `scale`/`rotation`, which can fight containers.
- `clip_contents`, `layout_direction`, `tooltip_text`, `accessibility_name`/`accessibility_description` exist on Control.
- A `Control` under a `Node3D` is not positioned in 3D; world-space labels use `Label3D`/`Sprite3D` or a projected position from `camera.unproject_position()` (check `camera.is_position_behind()`).

## 2. Screens as scenes
```
UI (CanvasLayer, layer 10)
  Menus (Control, Full Rect, mouse_filter = IGNORE when none open)
    MainMenu / PauseMenu / Settings / Lobby / Credits   (each its own scene, process_mode as needed)
  Loading (Control, topmost layer)
  Notebook, Reader, Keypad
```
- Each screen: root `Control` (Full Rect) -> `ColorRect` backdrop (optional) -> `CenterContainer` -> `PanelContainer` -> `MarginContainer` -> `VBoxContainer`. Build with scenes in the editor where possible; scripts that build UI in code must give nodes unique names.
- A **screen manager** (one script) owns a stack: `push(scene)`, `pop()`, `close_all()`; it counts open UIs for mouse capture (`MOUSE_MODE_VISIBLE` when count > 0, `CAPTURED` at 0), blocks gameplay input and focuses the first control. Do not scatter `Input.mouse_mode = ...` calls through screens.
- Pause: in co-op, the pause menu does not stop the world (`get_tree().paused` stays false online); in solo you may pause. Menus that must work while paused need `process_mode = PROCESS_MODE_ALWAYS`.
- Dev/debug menus are hidden in release builds (`OS.is_debug_build()`), and never shown through the main-menu backdrop.
- Loading screen: show before the level swap, hide after the "all peers ready" handshake; progress by `ResourceLoader.load_threaded_get_status(path, progress_array)`.

## 3. Themes
One `Theme` resource at the UI root (`theme` property) applies to all descendants Controls (lookup walks up through Controls/Windows to the nearest theme, stops at a non-Control parent such as a `CanvasLayer`; set the theme on the first Control under the CanvasLayer). Content:
- Fonts (`default_font`, `default_font_size`), colours, constants, `StyleBox`es per type and state (`normal`, `hover`, `pressed`, `disabled`, `focus`).
- `StyleBoxFlat`: `bg_color`, `border_width_*`, `border_color`, `corner_radius_*`, `content_margin_*`, `shadow_*`. For the PS1 look use zero radius, hard borders, limited palette; `StyleBoxTexture` with a 9-slice for pixel frames and `texture_filter = NEAREST` on the root Control.
- Type variations: `theme_type_variation = &"DangerButton"` reuses a type with different styles.
- Overrides on one node: `add_theme_color_override`, `add_theme_font_size_override`, `add_theme_stylebox_override`; read with `get_theme_color(&"font_color", &"Label")`.
- Fonts need glyph coverage for both languages: the project uses PT Sans, PT Mono and Caveat (Cyrillic OK). Test long Russian strings (they are ~20-30 % longer) in every layout. Use font fallbacks (`FontVariation`, `Font.fallbacks`) for missing glyphs.
- Contrast: text/background >= 4.5:1; do not rely on colour alone for state (add icons/text). "Clean" accessibility preset: no dither/vignette/shake, big subtitles.
- Text effects: `LabelSettings` (outline_size, outline_color, shadow_size, shadow_color, shadow_offset, font, font_size) on `Label`; readable subtitles need an outline or background panel. `RichTextLabel` BBCode for coloured speaker names (`[color=#e0b060]Name[/color]`); 4.7 changed `add_image()`/`update_image()` sizing (`width_unit`/`height_unit`).

## 4. Focus and gamepad/keyboard navigation
- `focus_mode`: `FOCUS_NONE` (labels), `FOCUS_CLICK`, `FOCUS_ALL` (buttons, sliders, line edits). When a menu opens call `first_button.grab_focus()` (deferred if the node was just added: `grab_focus.call_deferred()`).
- Neighbours: automatic by position; set `focus_neighbor_top/bottom/left/right` and `focus_next/previous` explicitly for grids, tabs and key-binding tables. 4.8 adds a different automatic strategy; this project is on 4.7, so test explicit neighbours.
- Built-in actions: `ui_accept`, `ui_cancel`, `ui_up/down/left/right`, `ui_focus_next/prev`. Map pad A/B and D-pad/left stick to them in the InputMap (`core/control_bindings.gd` does for gameplay actions, verify `ui_*` too). `ui_cancel` should close the top screen (handle in the screen manager, `set_input_as_handled`).
- Show a visible focus style (`focus` StyleBox) as the only cue for pad/keyboard users; keep the mouse hover style distinct.
- LineEdit/keypad: the screen consumes keys in `_gui_input`; gameplay uses `_unhandled_input` so typing never moves the player. Release focus (`release_focus()`) on close.
- The code lock keypad: the code never leaves the host; the UI sends the attempt to the host by RPC and shows the result when the host answers; wrong tries lock it for 10 s (server-authoritative, UI only reflects).

## 5. Settings screens
- Controls: `HSlider` (volumes 0..1, `step 0.05`), `OptionButton`, `CheckButton`/`CheckBox` or the project's On/Off toggle buttons (plain `CheckBox` with the default theme can be invisible against a dark custom theme; use a theme with visible `checked`/`unchecked` icons or text toggles), `SpinBox`, key-capture buttons.
- Apply changes immediately through a `Settings` service (`Settings.apply()`), save to `user://settings.cfg` (`ConfigFile`), emit one `settings_changed` signal; the screen reads current values in `_ready()` and reflects them, without re-emitting while it sets the values (`set_value_no_signal()` on sliders/buttons).
- Volume sliders use linear values; `AudioServer.set_bus_volume_linear()` (see gd-audio-system). Sliders for sensitivity/FOV show the numeric value in a label.
- Validate loaded values (NaN, ranges) so a damaged config cannot break the UI; "Reset to defaults" button.
- Key rebinding screen: capture the next key press, reject Esc and modifiers alone, show conflicts (see gd-input-handling).

## 6. Localization in UI
- Put keys, not text, in scenes and code (`"MENU_PLAY"`); `Label.text` is auto-translated (`auto_translate_mode` on Node) when a key matches the translation; use `tr(&"KEY")` / `tr_n()` in code and `"%s" % tr(...)` for formatting. Translations from `localization/strings.csv` (keys, en, ru).
- Switch language at runtime with `TranslationServer.set_locale("ru")`; refresh code-built strings on `NOTIFICATION_TRANSLATION_CHANGED`.
- Never concatenate sentence fragments; use placeholders: `tr("MSG_LOCKED") % item_name`.
- Controls with long text: `autowrap_mode = TextServer.AUTOWRAP_WORD_SMART`, `text_overrun_behavior`, minimum sizes; avoid fixed widths.

## 7. Multiplayer UI
- Lobby: peer registry (name, character, ready, alive) lives in `Net`; the UI reads it and sends requests (pick slot, ready) to the host; refused/failed joins show a reason (host full, game started, version mismatch).
- Show connection state and ping in a small status line; handle disconnects with a message and return to the menu (free the multiplayer peer first).
- Host-only buttons (Start, Next room, Reload checkpoint) are hidden/disabled on clients; the host still validates the RPC.
- Names of remote players (Steam persona names) are untrusted text: do not use BBCode from them (`RichTextLabel.bbcode_enabled = false` or escape with `[lb]`), limit length.

## 8. Accessibility and QA
- Keyboard-only and pad-only paths for every screen; text scale option; subtitles with speaker name and size slider; no information by sound alone.
- 4.7 added `Control.accessibility_*` properties for screen readers; fill `accessibility_name` on icon-only buttons when practical.
- Test at 1280x720, 1920x1080, 2560x1440, with stretch mode `canvas_items` + aspect `expand` (4.7 new-project default) or the project's setting, and a Russian locale. Take screenshots (SubViewport and root) and look at them.

## 9. Pitfalls
| Symptom | Fix |
|---|---|
| Buttons not clickable | A full-rect Control above with `mouse_filter = STOP`; set IGNORE on decorative overlays |
| Theme not applied under CanvasLayer | Theme lookup stops at non-Control parents; set the theme on the first Control child |
| Focus lost after opening a menu | `grab_focus()` deferred, after the node is visible |
| Gameplay input leaks into menus | Gameplay in `_unhandled_input` + UI-open flag |
| Cursor stuck visible/hidden | Central mouse-mode manager with counter |
| Slider feedback loop | `set_value_no_signal()` when updating from code |
| Text cut off in Russian | Autowrap, minimum sizes, test with RU |
| Nodes with the same name crash tests/scenes | Unique names when adding by script |
