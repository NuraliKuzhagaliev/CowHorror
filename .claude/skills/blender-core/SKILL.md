---
name: blender-core
description: "Read before running any headless Blender tool or script: bpy runner (run_in_blender.py) for all blender-* skills, BLENDER_EXE setup, .blend inspection, context and API-version errors in Blender 5.3."
---

# Blender core: runner, environment, bpy rules

Target: Blender 5.3.1 (also OK on 5.2 LTS). Version differences: [api-changes-5x.md](references/api-changes-5x.md).

## One-time setup (Windows)

Blender here: `D:\SteamLibrary\steamapps\common\Blender\blender.exe` (5.3.1, verified with `--version`). Use `blender.exe` (console build), not `blender-launcher.exe`.

```bash
# current Git Bash session (the runner also finds Blender without this variable)
export BLENDER_EXE='D:\SteamLibrary\steamapps\common\Blender\blender.exe'
```
PowerShell for the current session: `$env:BLENDER_EXE = 'D:\SteamLibrary\steamapps\common\Blender\blender.exe'`.

Resolution order in the runner: `$BLENDER_EXE`, `blender` on PATH, then standard install dirs and `C:..G:\SteamLibrary\steamapps\common\Blender`. `--which` prints the one it will use.

## Runner

Skills are installed in `.claude/skills/`. Every tool is a script in `<skill>/scripts/`, run in a fresh `blender -b --factory-startup` process that prints JSON lines (`@@JSON@@{...}`):

```bash
RUN=.claude/skills/blender-core/scripts/run_in_blender.py   # PowerShell: $RUN = ".claude\skills\blender-core\scripts\run_in_blender.py"
python $RUN --which
python $RUN --list
python $RUN --blend input.blend --tool env_report -- --limit 20
python $RUN --tool qa_check -- --help          # JSON option list from the real parser
python $RUN --blend input.blend --tool qa_check --require-pass -- --objects Chair --profile game
python $RUN --empty --tool terrain -- --size 200 --save out.blend      # --empty: no default cube/camera/light
python $RUN --expr "import bpy; print(bpy.app.version_string)"
```

Other skills in this library write their commands as `python .claude/skills/blender-core/scripts/run_in_blender.py ...`.

- Runner flags go before `--`, tool flags after. `--user-prefs` only when add-ons or preferences are part of the job.
- Exit codes: 0 ran, 1 execution error, 2 bad request or Blender not found, 3 `--require-pass` and the last result had no `pass=true`. `ok` = executed, `pass` = check accepted.
- One process per job. `--save x.blend` writes a working copy; feed the returned `saved` path to the next call. A path starting `//` is relative to the **input** blend; for an unsaved scene use absolute paths. Git Bash path mangling (`//out` becoming `/out`) is undone by the runner; PowerShell and cmd are fine as is.
- A background process sees only the last saved file. Many tools default to "selected, else visible" objects; pass `--objects` explicitly.
- Check shared data, linked libraries, rigs and animation before applying transforms or editing a shared material.

## Tools by task

| Task | Skill | Tools |
|---|---|---|
| Units, paths, transforms, libraries | `blender-scene-setup` | `scene_audit` |
| Hard-surface bevel/boolean/weighted-normal stack | `blender-hardsurface-modeling` | `apply_stack` |
| Organic voxel/multires prep | `blender-sculpting` | `sculpt_ops` |
| Topology reduction, UVs, texel density | `blender-retopology-uv` | `auto_retopo`, `uv_pack`, `texel_density` |
| Principled PBR from texture sets | `blender-pbr-materials` | `build_pbr_material` |
| Wear, grime, decals, trim sheets, vertex-color blends | `blender-texturing` | `smart_material`, `decal` |
| High-to-low bakes, packed ORM | `blender-texture-baking` | `bake_maps` |
| Procedural node trees | `blender-geometry-nodes` | `gn_builder` |
| Armature, Rigify, skinning, stress poses | `blender-character-rigging` | `rigify_build`, `bind_mesh`, `stress_poses`, `rig_check` |
| Retarget, bake to game skeleton, loop check | `blender-animation` | `retarget`, `bake_action`, `loop_check` |
| Budgets, LODs | `blender-game-optimization` | `mesh_stats`, `make_lods` |
| GLB/FBX/USD export (Godot checklist) | `blender-export-pipelines` | `export_asset` |
| Re-import and compare a delivered file | `blender-interchange-qa` | `check_export` |
| Mesh defects, multi-angle review images | `blender-asset-qa` | `qa_check`, `review_shots` |
| Test renders and sequences | `blender-rendering` | `render_batch` |
| Terrain, scatter, modular kit checks | `blender-environment-kits` | `terrain`, `scatter`, `kit_check` |
| Folder-wide convert/report/script | `blender-pipeline-automation` | `batch_process` |
| Multi-stage jobs, Godot asset pipeline | `blender-workflow-recipes` | stage order |

Inspect the scene first with `env_report` (build, scene, camera, render size, units; filter with `--match "Hero*" --limit 10`).

## Handoff pattern

```bash
python $RUN --blend input.blend --tool uv_pack -- --objects Chair --method smart --save mapped.blend
python $RUN --blend mapped.blend --tool qa_check --require-pass -- --objects Chair --profile game
```

Read warnings and skipped work in the JSON, not just the exit code. For geometry, also look at a `review_shots` PNG; for deliveries re-import with `check_export`. Keep the source file; fix on copies.

## Writing your own bpy (live or via `--expr` / script path)

```python
import sys
import os
scripts = os.path.abspath(".claude/skills/blender-asset-qa/scripts")   # run from the project root
if scripts not in sys.path:
    sys.path.insert(0, scripts)
import qa_check
print(qa_check.run(objects=["Chair"], profile="game"))
```

- Prefer data APIs. Edit Mode: `bmesh.from_edit_mesh` + `bmesh.update_edit_mesh`. Operators: check `poll()`, context, `{'FINISHED'}`. Re-acquire references after depsgraph evaluation or ID removal.
- Look up nodes by type and enabled sockets, never by localized display name. Check scene unit scale before assuming meters.
- Save checkpoints with `bpy.ops.wm.save_as_mainfile(filepath=abs_path, copy=True)`.
- Examples (context overrides, evaluated meshes, arrays, actions, library link, handlers): [bpy-patterns.md](references/bpy-patterns.md).
- When an attribute is missing: `dir(obj)`, `T.bl_rna.properties.keys()`, `op.get_rna_type().properties`.
