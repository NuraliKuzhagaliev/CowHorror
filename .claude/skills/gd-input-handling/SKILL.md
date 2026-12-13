---
name: gd-input-handling
description: "Input in Godot 4.7 for a first-person co-op game - Input Map actions, event propagation (_input vs _unhandled_input vs GUI), polling vs events, mouse capture and look, gamepad and deadzones, runtime key rebinding with ConfigFile, input while menus or the notebook are open, and 4.7 device-ID changes. Use when adding controls, rebinding or fixing input that fires in the wrong place."
---

# Input handling (Godot 4.7)

Project context: 34 actions defined in `project.godot` with **physical keys**; a pad layout is added in code by `core/control_bindings.gd` (left stick move, right stick look through `look_*` actions read every frame at 900 px/s, A jump, B crouch, X use, Y flashlight, bumpers slots, RT use item, Start pause, Back notebook); rebinding saved in `user://bindings.cfg` for 13 actions (Esc/pause cannot be rebound; taking a key from another action unbinds the other). The pause menu does not pause the world in co-op. Related skills: gd-player-controller, gd-ui, gd-hud-system, gd-save-load, gd-localization.

## 1. Propagation order
```
OS event -> InputEvent
  _input()                 first; every node, reverse tree order (last child first)
  GUI: Control._gui_input  focused/hovered controls consume
  _shortcut_input()        shortcuts (ShortCut / button shortcuts)
  _unhandled_key_input()   keys not consumed by GUI
  _unhandled_input()       gameplay; only events nobody handled
```
- Gameplay actions (interact, drop, flashlight, slots) -> `_unhandled_input`, so open menus, text fields and the keypad consume keys first.
- Mouse look and global hotkeys that must work regardless of focus -> `_input` (guard with the mouse mode and a "UI open" check).
- Continuous input (movement, sprint, crouch hold) -> poll in `_physics_process` (`Input.get_vector`, `is_action_pressed`).
- Stop an event: `get_viewport().set_input_as_handled()`. `Control.accept_event()` inside GUI.
- While `get_tree().paused`, only nodes with `process_mode` ALWAYS/WHEN_PAUSED receive input (the pause menu uses ALWAYS). In this co-op game "pause" is a menu, not a freeze: a UI-open flag blocks gameplay input instead.
- Do not read the same action in two callbacks (double triggers). Checking `event.is_action_pressed(action)` also fires for key echo only if `allow_echo = true`.

## 2. Actions
Define actions in the Input Map (never raw keycodes in logic). Names describe intent: `move_forward`, `interact`, `drop_item`, `throw`, `flashlight`, `crouch`, `sprint`, `hold_breath`, `notebook`, `push_to_talk`, `slot_1..4`, `pause`. Keep names in constants or use `StringName` literals (`&"interact"`).
- Key events in the project use **physical keycodes** (position-based WASD works on AZERTY and Russian layouts). When creating events in code: `ev.physical_keycode = KEY_E`, not `keycode`.
- Reading: `Input.is_action_pressed`, `is_action_just_pressed`, `is_action_just_released`, `get_action_strength`, `get_axis(neg, pos)`, `get_vector(neg_x, pos_x, neg_y, pos_y, deadzone = -1.0)` (circular deadzone; -1 uses the actions' own deadzones).
- Deadzone per action: `InputMap.action_set_deadzone(&"look_left", 0.2)`; new actions default to 0.2 (4.4+).
- `just_pressed` in `_physics_process` is true for the tick in which the press occurred, so several taps inside one tick merge; for presses that must not be lost catch them in `_unhandled_input` and set a flag.
- Hold vs tap (interactions: tap, hold with ring, co-op hold): track `event.is_action_pressed` / `is_action_released` in `_unhandled_input`, accumulate hold time on the **host** or authority; cancel on release, looking away or UI open. Toggles (crouch toggle vs hold) come from settings: `if Settings.crouch_toggle: ... else: pressed = Input.is_action_pressed(...)`.
- Buffering (jump just before landing): set a timer/flag from `_unhandled_input` (0.1 s), consume it in `_physics_process`.

## 3. Mouse
```gdscript
func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _look(event.relative)
```
- Modes: `MOUSE_MODE_VISIBLE`, `HIDDEN`, `CAPTURED` (locked, `relative` still reports motion), `CONFINED`, `CONFINED_HIDDEN`. Capture when gameplay starts and after every menu/notebook/reader/keypad closes; release when any of them opens. Use a counter ("open UI count") so nested panels do not recapture early.
- Do not multiply `relative` by `delta`. Sensitivity as radians per pixel; invert-Y option. `Input.use_accumulated_input` (default true) batches motion per frame; leave it on unless you need every event.
- Capturing fails when the window is unfocused; re-capture on `NOTIFICATION_APPLICATION_FOCUS_IN` / `Window.focus_entered`.
- Wheel: `InputEventMouseButton` with `button_index == MOUSE_BUTTON_WHEEL_UP/DOWN` (or map wheel to actions `slot_next`/`slot_prev` in the Input Map).
- Hold-to-charge throw: act on press start/release of `throw`, with 0.2-1.0 s charge time.

## 4. Gamepad
- Pad actions share the same action names as keyboard (add joypad events to the same actions), so gameplay code does not care.
- Sticks are `InputEventJoypadMotion` with `axis` (`JOY_AXIS_LEFT_X`...) and `axis_value`; triggers are axes `JOY_AXIS_TRIGGER_LEFT/RIGHT`. Buttons: `JOY_BUTTON_A`, `B`, `X`, `Y`, `LEFT_SHOULDER`, `RIGHT_SHOULDER`, `START`, `BACK`, `DPAD_*`.
- Right-stick look is an analog rate: `look = Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")`, apply `look * rate * delta` in `_process`, with a small response curve (e.g. `sign(v) * v * v`) for fine aim.
- Detection: `Input.get_connected_joypads()`, signal `Input.joy_connection_changed(device, connected)`, `Input.get_joy_name(device)`. Switch UI prompts (key glyph vs button glyph) by remembering the device type of the last `InputEvent` (`InputEventKey`/`MouseButton` vs `InputEventJoypadButton`/`Motion`).
- Vibration: `Input.start_joy_vibration(device, weak, strong, duration)` / `stop_joy_vibration(device)`; respect a setting.
- 4.7: keyboard and mouse events now report `InputEvent.DEVICE_ID_KEYBOARD` / `DEVICE_ID_MOUSE` instead of device `0` (some pads use 0). Never test `event.device == 0` to mean keyboard/mouse; check the event type or compare against the constants.
- Menu navigation with a pad needs focus: give the first control `grab_focus()` when a menu opens and rely on the built-in `ui_*` actions (see gd-ui). Not verified on real hardware in this project: test with a physical pad before claiming support.

## 5. Rebinding at runtime
```gdscript
const SAVE_PATH := "user://bindings.cfg"
const REBINDABLE: Array[StringName] = [&"interact", &"flashlight", &"drop_item"]

func rebind(action: StringName, event: InputEvent) -> void:
    if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
        return                                           # Esc cancels / is reserved
    for other in REBINDABLE:                             # steal from other actions deliberately
        if other != action and InputMap.action_has_event(other, event):
            _erase_matching(other, event)
    _erase_keyboard_events(action)                       # keep the pad events
    InputMap.action_add_event(action, event)
    _save()

func _save() -> void:
    var cfg := ConfigFile.new()
    for action in REBINDABLE:
        for ev in InputMap.action_get_events(action):
            if ev is InputEventKey:
                cfg.set_value("keys", String(action), (ev as InputEventKey).physical_keycode)
    cfg.save(SAVE_PATH)

func _load() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(SAVE_PATH) != OK:
        return
    for action in REBINDABLE:
        var code: int = int(cfg.get_value("keys", String(action), 0))
        if code > 0:
            var ev := InputEventKey.new()
            ev.physical_keycode = code as Key
            _erase_keyboard_events(action)
            InputMap.action_add_event(action, ev)
```
- Capture UI: a button that enters "press a key" mode, then take the next `InputEventKey` with `pressed` and not just a modifier (skip `KEY_SHIFT/CTRL/ALT/META` alone); accept it in `_input` and `set_input_as_handled()` so it does not also trigger the UI.
- Show names with `event.as_text()` or `OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(code))` so a physical key shows its label for the user's layout.
- Validate loaded values (type, range); a hand-edited file must not crash or leave an action unbound; provide "Reset to defaults" (`InputMap.load_from_project_settings()`).
- Store as plain ints/strings, never serialise whole events as variants from untrusted files.
- `InputMap.add_action` / `action_erase_events` are global: do it once on the main thread at startup.

## 6. Multiplayer and input
- Only the owning peer reads input for its player (`is_multiplayer_authority()`); remote copies ignore `_unhandled_input`.
- Send **intent** (interact pressed, throw released with charge) or compact state, not raw events; the host validates range and state.
- Debug-only inputs (kill, doom, spawn) are guarded by `OS.is_debug_build()`.
- Push-to-talk (`V`) is polled locally; voice modes (hold / always / off) live in settings.

## 7. Testing
Unit tests can inject input: `Input.action_press(&"interact")` / `action_release`, or `Input.parse_input_event(ev)`; the project's tests check the InputMap contents. Real pad/menu navigation cannot be tested headless: say so in reports.

## 8. Pitfalls
| Symptom | Fix |
|---|---|
| Player moves while typing in a keypad/text field | Gameplay in `_unhandled_input`; block polling when UI open |
| Cursor stays visible/captured wrongly | Central cursor manager with UI-open counter; recapture on focus |
| Pause menu ignores input | `process_mode = PROCESS_MODE_ALWAYS` when the tree is paused |
| Rebinding grabs Shift alone | Filter modifier-only keycodes |
| Works on QWERTY only | Use `physical_keycode` |
| Stick drift | Deadzone 0.2+, per action |
| Action fires twice | Same action in `_input` and `_unhandled_input` |
| Pad menu not navigable | No focus owner; call `grab_focus()` |
