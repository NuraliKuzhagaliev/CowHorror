---
name: gd-export-pipeline
description: "Exporting a Windows build of a Godot 4.7 GodotSteam game - export preset, GDExtension and steam_appid handling, CLI export, shader baker, version stamping, pre-release test checklist and Steam release lead times. Use when making or fixing an export build or planning the Steam release."
---

# Export pipeline (Godot 4.7.2, Windows x86_64, Steam)

Windows only. Never export from the editor you are mid-edit in without committing first; build output goes to `builds/` (git-ignored, `.gdignore`).

## 1. Preset

Project > Export > Add > **Windows Desktop**. Settings that matter:

- **Export templates** for exactly the same version as the editor (4.7.2 stable): Editor > Manage Export Templates. A mismatch refuses to export or crashes.
- Resources > Export mode: "Export all resources". **Filters to export non-resource files**: list every non-Godot file the game reads at runtime (`*.txt, *.json, *.csv, THIRD_PARTY_NOTICES.txt`); these are NOT exported by default. **Exclude filters**: `docs/*, art_source/*, audio_source/*, tests/*, addons/gut/*, steam_appid.txt` (a GUT test dir and dev notes must not ship; files and folders starting with `.` are never exported).
- Options > Binary Format: `Embed PCK` is convenient for one `.exe`; with GDExtension DLLs the folder will contain more files anyway. Architecture `x86_64`. Debug "Export Console Wrapper" is useful for a debug build (separate console exe), off for release.
- Options > Application: icon (the exporter converts the project icon to ICO; or supply an `.ico`), `file_version`, `product_version`, `company_name`, `product_name`, `file_description`, `copyright`: filled in, they are written into the exe's metadata by the exporter (in 4.5+ no external rcedit step is needed).
- Code signing: Options > Codesign needs a certificate and a signing tool; optional for Steam. Secrets live in env vars (`GODOT_WINDOWS_CODESIGN_IDENTITY`, `GODOT_WINDOWS_CODESIGN_PASSWORD`) or `.godot/export_credentials.cfg`; never in `export_presets.cfg`.
- `export_presets.cfg` is committed; `.godot/export_credentials.cfg` is never committed (passwords, encryption keys). Do not hand-edit `export_presets.cfg` while the editor is open.
- Renderer: project uses Forward+ with D3D12 on Windows; if the Steam overlay fails with D3D12 try `--rendering-driver vulkan` or change `rendering/rendering_device/driver.windows` and re-test the export.
- **Shader Baker** (preset > Shader Baker > Enabled, Forward+/Mobile only): pre-compiles shaders for the target `rendering/rendering_device/driver`, so with D3D12 selected it bakes D3D12 (needs a Windows exporter). It shortens first-launch compile and loading; it does not remove pipeline-compile hitches (see gd-optimization warm-up). Bigger PCK, slower export.

## 2. GodotSteam GDExtension and Steam files

- The addon's `.gdextension` lists the DLLs per platform; the exporter copies the libraries for the target next to the exe. After every export open the build folder and check the Steam DLLs are present and nothing for other platforms is. Run the exe once outside the editor.
- `steam_appid.txt` (app 480 during development) is for local runs only. Launching through Steam supplies the real app id. Make sure it is not in the build folder or the depot. Replace 480 by the real App ID only when Steamworks gives it to you.
- GodotSteam needs the Steam client running; the game should start without it (offline/ENet path) and show a clear message, not crash.
- The Steamworks SDK is not redistributable: keep it out of public repos. Only the redistributable DLL that comes with the addon ships.
- Steam overlay requires the game to be launched via Steam (or a non-Steam shortcut) and the graphics API to be hookable: test it in an exported build, not the editor.

## 3. CLI export

```
godot --headless --path <project> --import                       # make sure imports are up to date
godot --headless --path <project> --export-release "Windows Desktop" builds/windows/CowHorror.exe
godot --headless --path <project> --export-debug   "Windows Desktop" builds/windows_debug/CowHorror.exe
godot --headless --path <project> --export-pack    "Windows Desktop" builds/CowHorror.pck
```

- The preset name must match `name=` in `export_presets.cfg` exactly (quotes for spaces). The output folder must already exist. Relative paths resolve from the project directory.
- Use the Godot console executable on Windows so you can read the output; keep the log (`--log-file`). Read errors: a missing template, an invalid filter, or a script parse error prints and the export may still produce a broken build, so verify the file's time and run it.
- `--export-pack` writes only the PCK/ZIP (PCK is the default and faster; ZIP is compressed and readable by tools).
- `.pck` encryption (`encrypt_pck`, key in the credentials file) is only obfuscation; do not rely on it for secrets.

## 4. Version stamping and builds

- `application/config/version` in Project Settings holds the version (`0.4.0`); show it in the main menu and the F3 overlay; read with `ProjectSettings.get_setting("application/config/version", "dev")`.
- Tag releases `vMAJOR.MINOR.PATCH`; `git describe --tags --always --dirty` identifies a build. If you stamp the version automatically, do it with a small script extending `SceneTree` run by `--script`, and review the diff of `project.godot` afterwards (it saves the whole project file).
- Custom feature tags (preset > Features) let you gate code: `OS.has_feature("demo")`, `OS.has_feature("debug")`/`"release"`; defaults include `windows`, `template` (an export), `editor`, `debug`, `release`. Override settings per feature in `project.godot` (`setting.release=...`) and read overridden values with `ProjectSettings.get_setting_with_override()`.
- Debug builds keep the debugger, `breakpoint`, assertions and F3 overlays; release strips them. Ship release; test both. Debug-only cheat/kill buttons must be behind `OS.is_debug_build()`.

## 5. Pre-release test of an exported build (not the editor)

- Cold start on a machine that has no Godot: no missing DLL errors, the main menu, a new game, a checkpoint save/load, quit.
- Text, translations (EN and RU), fonts with Cyrillic, credits screen (reads `THIRD_PARTY_NOTICES.txt` from the export filter), audio, voice files, all levels.
- Settings file and saves written to `user://` on a clean profile (rename `%APPDATA%\Godot\app_userdata\<name>` or the custom user dir to test first run).
- Steam: lobby create/join, invite, voice, overlay, achievements (ids must exist in Steamworks) with at least two real machines. Windows Defender/SmartScreen behaviour for an unsigned exe.
- Performance numbers and shader hitches come from this build (gd-optimization).
- Output/log has no `ERROR` lines on a normal run.

## 6. Steam release planning (facts to re-check before committing to a date)

Verified against Steamworks docs (partner.steamgames.com) when this skill was edited; Valve changes them, so re-read the page before promising a date.
- App fee: USD 100 per app, recoupable after USD 1,000 adjusted gross revenue (non-refundable). **21-day waiting period** between paying the fee and releasing that app (onboarding page); tax/identity verification can take up to 30 days. Pay the fee after confirming the payout country and route.
- **Coming Soon page public at least two weeks** before release. Submit the store page for review at least **7 business days** before you want it live. A build review also exists; the docs give no turnaround, so leave margin and submit early.
- Launch discount: at most 40%, running 7-14 days; no discount for 30 days after release or after a price increase, and 30 days between discounts (seasonal sales exempt from the last rule). Launch discount cannot be added after release; set it up before.
- Store assets (check the current "Graphical assets" page): header capsule 920x430, small capsule 462x174, main capsule 1232x706, vertical capsule 748x896, at least 5 gameplay screenshots 1920x1080 or larger, library capsule 600x900, library hero 3840x1240, library logo 1280 wide or 720 tall (transparent PNG).
- A demo is a separate App ID and its own build; Next Fest allows one edition per game and requires a public store page and demo. Project decision: no public demo unless wishlists stall (developer's call).
- Steam Auto-Cloud: point at the real `user://` path (print `OS.get_user_data_dir()` from the exported build to be sure).

## Checklist

- [ ] Templates match editor version; preset name matches CLI; output folder exists.
- [ ] Non-resource files in filter; dev files excluded; `steam_appid.txt` absent; Steam DLLs present.
- [ ] Release build run outside the editor, no errors in the log, fresh `user://` tested.
- [ ] Version string updated and shown in the menu; git tag matches.
- [ ] Debug cheats unreachable in release (`OS.is_debug_build()` gates).
- [ ] Third-party licences listed in `THIRD_PARTY_NOTICES.txt` and shipped.
- [ ] Steam lead times checked against the planned date.
