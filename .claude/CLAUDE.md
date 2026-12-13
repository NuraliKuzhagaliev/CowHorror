# CowHorror: how to use the project skills

Skills live in `.claude/skills/` (installed from `D:\claude-skills`). The user never types slash commands:
**load the matching skill yourself, with the Skill tool, before doing the work.** Skills override generic habits;
the project's own docs (`docs/PROJECT_CONTEXT.md`, stage plans) override skills.

## Blender / 3D assets
- Any request to make, fix, texture, rig or export a 3D asset: load `bl-director` FIRST, then the skills it names.
- Style: `bl-lowpoly-style` (PS1 or premium low poly), `bl-horror-psx`, `bl-stylized-style`.
- Run Blender headless only through `blender-core` (`.claude/skills/blender-core/scripts/run_in_blender.py`, run from the
  project root). Blender is `D:\SteamLibrary\steamapps\common\Blender\blender.exe`.
- After modeling: `bl-critic` (renders and numeric gates), then `bl-qa-review`, then `bl-godot-export`.
  Never call an asset done without rendered evidence you have looked at.
- Assets are for Godot 4.7: `.glb`, +Y up, apply transforms, one material per mesh (see `blender-export-pipelines`).

## Godot systems
Before writing or changing code, load the matching skill:
player/movement `gd-player-controller`, `gd-camera-system`, `gd-input-handling` | monsters/AI `gd-ai-navigation`,
`gd-state-machine` | networking `gd-multiplayer-basics`, `gd-multiplayer-sync` | look `gd-rendering-pipeline`,
`gd-shader-basics`, `gd-3d-essentials`, `gd-particles-vfx` | UI `gd-ui`, `gd-hud-system`, `gd-responsive-ui` |
audio `gd-audio-system` | data/save `gd-resource-pattern`, `gd-save-load` | structure `gd-scene-organization`,
`gd-component-system`, `gd-event-bus` | quality `gd-gdscript-patterns`, `gd-testing`, `gd-code-review`,
`gd-debugging`, `gd-optimization` | build `gd-export-pipeline`, `gd-assets-pipeline`, `gd-localization` |
visual effects `gd-vfx` (effects as JSON, render-look-revise loop, horror recipes), `gd-vfx-review` (judge an effect
from rendered frames), `gd-shader-vfx` | sound effects, footsteps, ambience, stingers `gd-sfx`, then `gd-audio-system`
for in-engine playback | any third-party sound or music `gd-sfx-licensing` (CC0 only by default, record credits).

Effects and sound: build, render or capture, LOOK at the result (frames, spectrogram, loudness numbers), revise; you
cannot hear, so tell the user which sounds are unheard and need their ear. `gd-vfx` needs its addon copied into
`addons/` and shader globals in project settings: ask the user before doing that.
Blender weather (rain, snow, lightning, wet masks) is `blender-weather-fx`.

## When the user says "continue the plan"
Read the current stage in `docs/`, list the tasks, load the skills for those tasks, then implement.
After a change: run GUT (`gd-testing`), lint with `godot-toolkit`, and for anything visual take screenshots with
`gd-capture` and look at them before reporting.

## Precedence
For CowHorror prefer these project skills over the global `blender-3dsmax`, `game-dev-unity-unreal` and
`roblox-game-dev` skills; load those only if the user asks for 3ds Max, Unity, Unreal or Roblox.
