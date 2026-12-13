# Running Blender work

Two ways to execute bpy. Prefer headless; use a live MCP session only to inspect or iterate quickly.

## 1. Headless (default, reproducible)

```bash
python .claude/skills/blender-core/scripts/run_in_blender.py --blend asset.blend --tool <tool> -- <args>
python .claude/skills/blender-core/scripts/run_in_blender.py --expr "import bpy; print(bpy.app.version_string)"
# or directly:
"$BLENDER_EXE" --background --factory-startup --python build.py -- --out out/
```

Rules:
- Keep the build as a re-runnable script (`build_<asset>.py`) that opens or creates the file, rebuilds what it owns, and saves. Do not hand-patch results that a script produced.
- Print results as text or JSON lines; the caller reads stdout.
- Save the `.blend` before any destructive step; keep a backup collection hidden, not deleted.
- Long renders and bakes: run in a background shell and poll, not inside one blocking tool call.

## 2. Live session through an MCP server

Two servers exist; check what is actually connected before relying on a tool name (list the tools the server reports).

| Server | Tools relevant here |
|--------|---------------------|
| mcp-for-blender (ahujasid) | `execute_blender_code` (run Python in the live Blender), `get_scene_info`, `look` (viewport / camera / angles / rendered view as image), `get_addon_status`, asset and generation tools (not needed here) |
| Blender Lab official `blender_mcp` | `execute_blender_code`, `execute_blender_code_for_cli` (background Blender), `get_objects_summary`, `get_object_detail_summary`, `get_screenshot_of_area_as_image`, `get_screenshot_of_window_as_image`, `render_viewport_to_path`, `render_thumbnail_to_path`, `search_api_docs`, `get_python_api_docs` |

Generic pattern that works with either: send Python through `execute_blender_code`, `print()` what you need, then get an image by rendering to a file (`bpy.ops.render.render(write_still=True)` with `scene.render.filepath`) and reading the PNG. Each call is an independent exec: re-import helpers at the top of every call. Viewport screenshots need the GUI; headless `look`-style tools do not exist, so render instead.

## 3. Habits

- Query before editing: object names, tri counts, dimensions, materials, collections.
- One focused change per step; re-measure after each.
- Never describe UI clicks when code can do it.
- Check API names against the running Blender (`bpy.app.version_string`; Blender 5.x: EEVEE id is `BLENDER_EEVEE`, `Material.use_nodes` is deprecated, actions are layered). Notes: `blender-core/references/api-changes-5x.md`, `blender-image-to-3d/references/blender-5-notes.md`.
