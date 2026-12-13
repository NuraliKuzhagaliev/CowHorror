---
name: gd-assets-pipeline
description: "Importing Blender glTF models, low-res PS1 textures, audio, fonts and animations into Godot 4.7 - import settings, node-name suffixes, git hygiene, runtime and threaded loading. Use when adding or fixing assets, import settings or loading screens."
---

# Assets pipeline (Godot 4.7, Blender -> glb, low-poly PS1 look)

## 1. How import works

- Source file (`model.glb`) + sidecar `model.glb.import` (settings) in the project; compiled cache in `.godot/imported/`.
- Commit the source and the `.import` file. Never commit `.godot/`. Never edit the cache.
- Change settings in the **Import** dock, press **Reimport**; for 3D scenes **Advanced...** opens Advanced Import Settings (per-node and per-animation options, material extraction, LODs, collision).
- Large binaries (glb, png, ogg, wav) go through Git LFS as set in `.gitattributes`; source files (`.blend`, `.kra`, audio projects) live outside `res://` or in a folder with a `.gdignore` so Godot does not import them (`art_source/` in this project).
- File names: lowercase, snake_case, no spaces; renaming/moving files in the OS (not in the editor) breaks references and UIDs. Move assets inside the editor's FileSystem dock so `.uid`/`.import` follow.
- Check the **Output** panel after every import for warnings (missing textures, unsupported features).

## 2. 3D models (Blender -> glTF)

Use `.glb` (binary glTF). Export from Blender with the glTF 2.0 exporter, +Y up, apply modifiers, one material per texture atlas, no cameras or lights. Direct `.blend` import needs Blender configured in Editor Settings and ties the project to it: avoid.

Scale and orientation: 1 Blender unit = 1 m, forward axis consistent across all assets (apply scale/rotation in Blender; `Ctrl+A` all transforms), origin at the floor centre for props and characters. Check by dropping the scene next to the player capsule.

Node-name suffixes in the source object name (case-insensitive, separators `-`, `$` or `_`) are applied on import:

| Suffix | Result |
|---|---|
| `-col` | Keeps the mesh and adds a static trimesh collision (accurate, static level geometry only) |
| `-convcol` | Keeps the mesh, adds a convex collision |
| `-colonly` / `-convcolonly` | Removes the mesh, keeps only trimesh / convex collision (invisible walls, simplified collision) |
| `-rigid` | Imports the mesh as a `RigidBody3D` |
| `-navmesh` | Converts to a navigation mesh, removes the mesh |
| `-occ` / `-occonly` | Builds an occluder from the mesh (keeps / replaces the mesh) |
| `-noimp` | Removed on import |
| `-loop` / `-cycle` | Animation clip imports as looping |
| `-vehicle`, `-wheel` | Under `VehicleBody3D` / `VehicleWheel3D` (not used for arcade vehicles) |

Import dock options worth setting:
- **Root Type / Root Name** (`nodes/root_type`, `nodes/root_name`): e.g. a prop imports as `StaticBody3D`.
- **Meshes > Generate LODs**: leave off for 500-2,500 triangle PS1 models (LOD generation is wasted work and can alter silhouettes); use visibility ranges instead.
- **Meshes > Light Baking**: Static for level geometry that will be lightmapped, Disabled/Dynamic for movers.
- **Meshes > Create Shadow Meshes**: fine on; helps shadow edges.
- Material extraction (Advanced Import Settings > Materials > Save to file) when you need to edit materials; the project's `PsxMaterial.apply_to` swaps plain `StandardMaterial3D` for the PS1 shader at load, so keep source materials simple (albedo texture only, no alpha unless needed).

Budgets from the art docs apply (e.g. 800-1,500 triangles and one 256x256 atlas per character); check the triangle count before commit with the editor's Information overlay.

Characters and animation:
- Skeleton + clips in the same glb. Clip names stable (`idle`, `walk`, `run`, `crouch_idle`, ...) because code selects them by name.
- Split a single-timeline file into clips in Advanced Import Settings > Animations; set loop mode per clip or use the `-loop` suffix.
- Edits to imported animations are lost on reimport unless you save the animation or `AnimationLibrary` to a `.res`/`.tres` file from Advanced Import Settings.
- Import dock Animation: **Import** on, **FPS** matching the source (24/30), **Trimming** on, **Remove Immutable Tracks** on.
- Share animations between different skeletons by retargeting: `BoneMap` on the `Skeleton3D` node with a `SkeletonProfileHumanoid` (Advanced Import Settings > Skeleton3D > Retarget).
- Held-item attachment points: add a `BoneAttachment3D` on a named bone (project reads a point on `forearm.r`), not a hard-coded offset.

## 3. Textures

- Import dock > **Compress > Mode**: for small low-res PS1 textures (64-256 px) use **Lossless**. The docs advise against VRAM compression for low-res/pixel-style textures (artifacts, no meaningful gain at these sizes). Godot's "Detect 3D" switches a texture used in a 3D scene to VRAM Compressed with mipmaps automatically; set Compress > Mode to Lossless afterwards (or change "Compress To") and reimport.
- **Mipmaps > Generate**: on reduces shimmer at distance and costs about 33% more memory; the authentic PS1 look has none, so decide per project and keep the choice consistent in one place (a material/shader sampler setting: `texture_filter` on `BaseMaterial3D`, or the hint on the `sampler2D` uniform of the PS1 shader, e.g. `filter_nearest` vs `filter_nearest_mipmap`).
- Filter and repeat are material settings in 3D (not import options). The project's `psx_lit` shader uses nearest filtering.
- Normal maps (rarely in PS1 style): Compress > Normal Map = Detect; Godot expects OpenGL-style normals (set Normal Map Invert Y for DirectX-style).
- Keep power-of-two sizes and consistent texel density across objects; atlas where possible (fewer materials).
- UI/HUD textures: Lossless, mipmaps off.
- Alpha-cut textures (fences, grates): use alpha scissor in the material; transparency is expensive (see gd-optimization).
- Fix Alpha Border stays on.

## 4. Audio

| Use | Format | Notes |
|---|---|---|
| Short SFX (steps, doors, clicks) | WAV | Cheap to play; import **Force > Mono**; Compress mode Quite OK Audio (default) is fine; set **Max Rate** (e.g. 22050-44100) and **Edit > Trim** to cut silence |
| Music, ambience, long loops | Ogg Vorbis | Set **Loop** and **Loop Offset**; check the seam by ear |
| Voice lines | Ogg Vorbis, mono, about 22 kHz is usually fine | Files are named by line id under `assets/audio/voice/<locale>/<id>.ogg` (project convention; the line id is also the subtitle key) |

- Sounds used with `AudioStreamPlayer3D` must be mono; stereo does not spatialise.
- Reverb comes from audio buses (`AudioEffectReverb`), not from baked-in files.
- Keep a licence/credits file for third-party audio and models (project: `assets/audio/CREDITS.md`, `RISKS_BUDGET.md` licence table).

## 5. Fonts

Cyrillic support is mandatory (EN + RU): check the font has the glyphs, load in a test label. Import dock for fonts: **Antialiasing**, **Hinting**, **Subpixel positioning**, **MSDF** (for scalable large text), **Allow system fallback**; pixel fonts want hinting off and nearest filtering at integer sizes. UI renders at 640x360 in the SubViewport or at full resolution in the 2D layer: pick one and keep font sizes whole numbers.

## 6. Resource formats

- Scenes `.tscn` and custom data resources `.tres` as text (diffable in git). `.res` / `.scn` binary only for generated data (baked navigation mesh, lightmaps, large meshes).
- Item definitions are `Resource` scripts saved as `.tres` under `res://` (not loaded from `user://`).
- Files that are not Godot resources (JSON, CSV, `.txt` credits) are not exported unless listed in Export > Resources > filters to export non-resource files (e.g. `*.txt, *.json`) - credits and translation CSV pitfalls show up only in an export.

## 7. Loading at runtime

```gdscript
const DOOR_SCENE: PackedScene = preload("res://game/world/door.tscn")   # path known at edit time

func load_level_async(path: String) -> void:
	var err: Error = ResourceLoader.load_threaded_request(path)
	if err != OK:
		push_error("load request failed: %s" % path)
		return
	_loading_path = path
	set_process(true)

func _process(_delta: float) -> void:
	var progress: Array = []
	var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(_loading_path, progress)
	match status:
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_bar.value = float(progress[0]) * 100.0
		ResourceLoader.THREAD_LOAD_LOADED:
			set_process(false)
			_on_level_loaded(ResourceLoader.load_threaded_get(_loading_path) as PackedScene)
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			set_process(false)
			push_error("load failed: %s" % _loading_path)
```

- `preload` is resolved at parse time (constant path). `load` for data-driven paths, cached by path.
- Loading screen between levels: request threaded load, show progress, then instantiate on the main thread (instantiating and `add_child` are main-thread). In multiplayer, every peer loads its own copy and reports ready to the host before the level starts (see gd-multiplayer-basics).
- Assets that must exist in an export but are only loaded by computed path (`load("res://assets/audio/voice/%s/%s.ogg")`) are still exported if they are imported resources in the project; test it in an actual export, not only the editor.

## Pitfalls

| Symptom | Cause | Fix |
|---|---|---|
| Texture blurry or banded | VRAM compression or linear filter on a low-res texture | Lossless; nearest filter in the material |
| Texture swims/shimmers at distance | No mipmaps | Enable mipmaps, or accept as PS1 look |
| Model has no collision | No `-col` suffix and no collision node | Add suffix in Blender, or build shapes in the scene |
| Model 100x too big/small | Wrong unit scale in Blender export | Fix in Blender; do not scale the root in every scene |
| Animation missing or renamed after reimport | Edited imported animation not saved to its own file | Save animation to `.res`; keep clip names in the source |
| Imported material overwritten | Edits on the imported scene are reset on reimport | Extract materials, or inherit the scene and edit there |
| Audio pops at loop | Loop point mid-waveform | Fix Loop Offset or the file's ends in the editor |
| Works in editor, missing in export | Non-resource file not in export filter | Add its pattern to export filters |
| Hitch when a monster first appears | Material/pipeline compile on first draw | Warm up behind the loading screen (gd-optimization) |
