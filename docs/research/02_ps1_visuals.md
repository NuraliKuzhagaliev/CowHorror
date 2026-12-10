# 02 - PS1-style visuals in Godot 4.7 (research)

Researched: 2026-12-10. Engine target: Godot 4.7.2, Forward+, GDScript, Windows.
Docs quoted are the official **4.7** docs unless noted. "Unconfirmed" means no primary source was found.

**Short answer.** Every PS1 trait can be built in Godot 4.7 with one custom spatial shader (vertex snapping + affine UVs), nearest texture filtering, a low-res render target and a 2D dither shader. Two traps matter for CowHorror. First, Godot's built-in per-vertex lighting **cannot receive omni/spot shadows in Forward+**, so keep per-pixel lighting. Second, Godot 4.7 has **no `noperspective` qualifier**, so affine mapping needs a workaround. Volumetric fog and shadows do not get cheaper at low resolution, so they need quality settings.

---

## 1. Emulating PS1 traits in Godot 4.x

**Vertex snapping (jitter)**
- In `vertex()`, compute the clip-space position, divide by `w`, round `x/y` to a coarse grid, multiply by `w` again and write `POSITION`. In the docs, `POSITION` "overrides final vertex position in clip space" ([Spatial shaders 4.7](https://docs.godotengine.org/en/4.7/tutorials/shaders/shader_reference/spatial_shader.html)). `VIEWPORT_SIZE` is available in `vertex()`, so the grid can follow the internal resolution.
- MenacingMecha's demo snaps to a 160x120 grid scaled by a `precision_multiplier` uniform (`shaders/psx_base.gdshaderinc` in [godot-psx-style-demo](https://github.com/MenacingMecha/godot-psx-style-demo)).
- Shadows: users report that snapping shaders produce "glitched" shadows ([Godot Forums thread](https://godotforums.org/d/33421-can-i-make-shadows-work-with-this-vertex-snapping-shader)). Godot has a global built-in `IN_SHADOW_PASS` ("true when the shader is being rendered in a shadow mapping pass") ([4.7 docs](https://docs.godotengine.org/en/4.7/tutorials/shaders/shader_reference/spatial_shader.html)). Skipping snapping when it is true is a plausible fix, but it is **unconfirmed**, so test it.

**Affine texture mapping**
- The 4.7 shading language lists only two interpolation qualifiers, `flat` and `smooth`. **There is no `noperspective`**, although the Godot **3.0** docs had one ([4.7](https://docs.godotengine.org/en/4.7/tutorials/shaders/shader_reference/shading_language.html), [3.0](https://docs.godotengine.org/en/3.0/tutorials/shading/shading_language.html)).
- Workaround A (MenacingMecha): `POSITION /= abs(POSITION.w)` makes the GPU interpolate every varying linearly, which warps lighting varyings too. I suspect polygons that cross the camera's near plane may break (**unconfirmed**), so test it close to walls.
- Workaround B (UV-only): multiply UV by depth in `vertex()`, pass it in a varying and divide in `fragment()`. Used by the CC0 "PS1 Shader" by Mighty Duke (2021, written for Godot 3). A commenter added an intensity uniform ([godotshaders](https://godotshaders.com/shader/ps1-shader/)). This option is easier to control. Subdivide big floors and walls to limit warping.

**Low internal resolution - three options**

| Option | How | Pros | Cons |
|---|---|---|---|
| A. Scaling 3D mode **Nearest** (new in 4.7) | Project Settings > Rendering > Scaling 3D, mode Nearest, scale < 1 | Simplest. 2D/UI is not scaled. Works in Forward+, Mobile and Compatibility | Scale is a fraction of the window, so uneven pixels and shimmer at non-integer ratios. FXAA/SMAA "don't work correctly". Changing the scale at runtime is slow (buffers are recreated). Minimum 0.1 |
| B. **SubViewport + SubViewportContainer** | `stretch = true`, `stretch_shrink` = integer | Square, integer-scaled pixels. A dither shader on the container runs after tonemapping. UI stays native | More scene setup. The editor viewport does not show the low-res look |
| C. Stretch mode **viewport** | Window > Stretch > Mode = viewport, Scale Mode = integer | One setting. Docs recommend 640x360 + integer scaling for pixel art | UI and text are also low-res |

- Sources: Viewport enum `SCALING_3D_MODE_NEAREST` ([Viewport 4.7](https://docs.godotengine.org/en/4.7/classes/class_viewport.html)). PR [#79731](https://github.com/godotengine/godot/pull/79731) was merged on 2026-04-02 ([4.7 dev 4 article, 2026-04-09](https://godotengine.org/article/dev-snapshot-godot-4-7-dev-4/)). `stretch_shrink` "divides the sub-viewport's effective resolution" ([SubViewportContainer](https://docs.godotengine.org/en/4.7/classes/class_subviewportcontainer.html)). Stretch modes: [Multiple resolutions](https://docs.godotengine.org/en/4.7/tutorials/rendering/multiple_resolutions.html).
- When the 3D scale is below 1.0, Godot automatically applies a **negative mipmap bias** (sharper but grainier textures). The bias can be tuned with `texture_mipmap_bias` ([Resolution scaling](https://docs.godotengine.org/en/4.7/tutorials/3d/resolution_scaling.html)).

**Color depth reduction + ordered dithering**
- A screen `canvas_item` shader does `round(color * levels + (bayer - 0.5)) / levels` using a tiled Bayer texture. This is MenacingMecha's `pp_band-dither.gdshader`, which uses `col_depth = 15.0`, i.e. 16 levels per channel. The PS1 used 15-bit color, which is 32 levels per channel (31.0), and it supported hardware dithering ([PlayStation specs](https://en.wikipedia.org/wiki/PlayStation_technical_specifications)).
- **CompositorEffect** is Forward+/Mobile only and marked experimental. Its latest callback, `POST_TRANSPARENT`, runs "before any built-in post-processing effects" ([CompositorEffect](https://docs.godotengine.org/en/4.7/classes/class_compositoreffect.html), [Compositor](https://docs.godotengine.org/en/4.7/tutorials/rendering/compositor.html)). That means quantizing there happens **before tonemapping and glow**, which then smear the bands. Docs do not say this outright, so it is my inference. Recommendation: dither in a 2D shader after the 3D image (option B container material, or a full-screen ColorRect on a CanvasLayer below the UI).

**Nearest filtering, mipmaps, compression**
- Per material: Sampling > Filter. In shaders: `filter_nearest_mipmap` (also `filter_nearest`, `filter_nearest_mipmap_anisotropic`) ([Shading language](https://docs.godotengine.org/en/4.7/tutorials/shaders/shader_reference/shading_language.html)).
- Import: "Detect 3D" switches textures to VRAM Compressed + mipmaps. Docs: "Even in 3D, 'pixel art' textures should have VRAM compression disabled". Use **Lossless** and **keep mipmaps**, which prevent graininess in the distance ([Importing images](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/importing_images.html)).
- `rendering/textures/default_filters/use_nearest_mipmap_filter` defaults to `false`, and anisotropic level defaults to `2` ([ProjectSettings](https://docs.godotengine.org/en/4.7/classes/class_projectsettings.html)).

**Per-vertex lighting**
- Vertex shading returned in **4.4** through PR [#83360](https://github.com/godotengine/godot/pull/83360) (merged 2024-09-28; [4.4 dev 3 article](https://godotengine.org/article/dev-snapshot-godot-4-4-dev-3/)). It works in all three renderers. Enable it per material, with `render_mode vertex_lighting`, or with `rendering/shading/overrides/force_vertex_shading` (default `false`).
- **Limitation in Forward+ and Mobile:** only the first directional light is used, and **omni and spot lights cannot cast shadows on vertex-shaded materials**. Compatibility is the exception. Issue [#97995](https://github.com/godotengine/godot/issues/97995) was relabelled "documentation" (expected behavior) on 2024-12-21 and is still open. Fix PR [#100503](https://github.com/godotengine/godot/pull/100503) covers lighting math only, not shadows, and is still open.
- Result: a flashlight would cast **no shadows** on vertex-lit surfaces, so CowHorror should use per-pixel lighting.

**Fog and draw distance**
- Environment fog modes are Exponential (default, `fog_density 0.01`) and Depth (`fog_depth_begin 10`, `fog_depth_end 100`, `fog_depth_curve 1`), plus height fog ([Environment](https://docs.godotengine.org/en/4.7/classes/class_environment.html)). MenacingMecha's README says Godot 4 lost fog start/end. That is outdated, because 4.7 has Depth mode.
- Limit draw distance with Camera3D `far` set just beyond `fog_depth_end`, plus per-object visibility ranges.

## 2. Open-source Godot 4 PSX projects and addons

| Name | License | Godot | Last date seen | Notes |
|---|---|---|---|---|
| [MenacingMecha/godot-psx-style-demo](https://github.com/MenacingMecha/godot-psx-style-demo) | MIT | 4.x (v1.x branch = 3.x) | not shown; 746 stars | Snapping, affine, color depth, dither, fog, metal, billboards. Shaders use `shadows_disabled` |
| [scolastico/psx_visuals_gd4](https://github.com/scolastico/psx_visuals_gd4) ([Asset Library](https://godotengine.org/asset-library/asset/4687)) | MIT (port) | 4.x | 2026-01-25 | Global uniforms `psx_snap_distance` (0.025), `psx_affine_strength`, `psx_bit_depth`, `psx_fog_color`. Auto-converts StandardMaterial3D |
| [wyvernbw/godot-psxlike](https://github.com/wyvernbw/godot-psxlike) ([80.lv, 2026-09-11](https://80.lv/articles/try-this-authentic-ps1-style-rendering-add-on-for-godot)) | MIT | 4+ | not shown; 92 stars | "Accurate" PS1: custom lighting system (lights must be in group `psx_light`) |
| [PSX Look Free](https://github.com/Spyridon-Pikoulas/godot-psx-look-free) ([Asset Library](https://godotengine.org/asset-library/asset/5493)) | **CC BY 4.0** (credit required) | 4.3-4.7, all renderers | 2026-09-29 | PSXScreen low-res with sharp UI, vertex-lit material. Very new (5 commits, 2 stars) |
| [Zorochase/ultimate-retro-shader-collection](https://github.com/Zorochase/ultimate-retro-shader-collection) ([Asset Library](https://godotengine.org/asset-library/asset/2989)) | MIT | 4.2 | 2025-03-12 (>1 year old) | PS1/N64 shaders, per-vertex fog, dither, all renderers |

- **godotshaders.com:** each author picks CC0, MIT, GPLv3 or "Shadertoy port". A Shadertoy port keeps the original license, which by default is CC BY-NC-SA 3.0 (**non-commercial, do not use**). The license covers code only, not images ([license page](https://godotshaders.com/license/)). Check each page. GPL code in a commercial closed game is risky.

## 3. "Modern retro": which modern features fit

- **Volumetric fog** is Forward+ only. Defaults are `volume_size 64`, `volume_depth 64` and filter on ([ProjectSettings](https://docs.godotengine.org/en/4.7/classes/class_projectsettings.html)). Environment `volumetric_fog_density 0.05` and `length 64` m. Temporal reprojection is on by default (amount 0.9) and causes **ghosting trails behind moving lights** such as a flashlight. Fog can cause **color banding**, which our dither helps hide. Shadowed lights show their shadows inside the fog, which gives light shafts ([Volumetric fog](https://docs.godotengine.org/en/4.7/tutorials/3d/volumetric_fog.html)). The froxel grid does not depend on screen resolution, so low internal resolution **does not make fog cheaper**. The fog stays soft while pixels are crisp; this contrast looks good if the fog is dense and dark.
- **Dynamic shadows:** spot shadows are "significantly cheaper" than omni shadows (1 map vs 6 faces, or 2 with Dual Paraboloid). The default positional atlas is 4096, and docs suggest 2048 for low-end. Use **Normal Bias** rather than Bias against acne. Use light Distance Fade to cull far lights ([Lights and shadows](https://docs.godotengine.org/en/4.7/tutorials/3d/lights_and_shadows.html)). At 640x360 even soft-low shadows look crisp enough. Hard shadows also suit the era.
- **AA:** TAA "works by jittering the camera and accumulating" frames ([Viewport](https://docs.godotengine.org/en/4.7/classes/class_viewport.html)), so it will smear pixels and fight vertex snapping. FSR 2 is temporal too. FXAA/SMAA break with nearest scaling (PR #79731). **Turn all AA off**; the defaults are already off.
- **Glow** (default off) is fine if restricted to emissive and HDR highlights. **SSAO** runs in Forward+ and Compatibility and has a Half Size option. **SSIL** is Forward+ only and its cost grows with scene complexity, so skip it. **Adjustments/LUT** run after tonemapping and are a cheap way to grade the image ([Environment and post-processing](https://docs.godotengine.org/en/4.7/tutorials/3d/environment_and_post_processing.html)).
- **Film grain, chromatic aberration, lens distortion, vignette** are not among the Environment features in the 4.7 docs, so they need a custom 2D shader. Apply them on the low-res pixel grid and keep chromatic aberration to 1 low-res pixel or less.

**Reference games (techniques only)**
- *Employee of The Month*: Projeckt Skeleton on Steam, released 2022-09-21. The itch.io page credits Rib Cage, Crayon, keV and Kuba and is tagged PSX and Unity. Steam lists "retro-inspired graphics" and a minimum GPU of GTX 1050 ([Steam](https://store.steampowered.com/app/1957230/Employee_of_The_Month/), [itch.io](https://rib-cage.itch.io/employee-of-the-month-full)). No technical breakdown was found.
- *Puppet Combo* (Ben Cocuzza): low poly plus a full "80s/90s package" beyond a VHS filter ([Bloody Disgusting](https://bloody-disgusting.com/interviews/3639670/interview-love-slashers-vhs-survival-horror-fuels-work-developer-puppet-combo/)). Players can adjust scanlines and color gels for readability ([Retroware, 2020](https://articles.retroware.com/2020/10/19/horror-comes-home-in-scary-tales-vol-1/)).
- *Mouthwashing* (Wrong Organ, 2024): low-poly, PS1-inspired; the art designer credits Puppet Combo ([summary](https://www.wikiwand.com/en/articles/Mouthwashing_(video_game))). Engine claims come from secondary sources only.
- *Iron Lung* (David Szymanski): the player sees almost nothing directly; vision is restricted to grainy camera photos ([Destructoid](https://www.destructoid.com/review-iron-lung-pc-horror-game/)). Szymanski on low-fi as "impressionist" ([Vice](https://www.vice.com/en/article/the-undeniable-beauty-of-low-fi-gaming/)).
- *Haunted PS1*: a low-res horror dev community started by Breogán Hackett, with free Demo Disc compilations since 2020-02-06 ([Wikipedia](https://en.wikipedia.org/wiki/Haunted_PS1)).
- Shared pattern: limit what the player can see (fog, darkness, low resolution), use few strong light sources, and offer toggles for heavy filters.

## 4. Asset specs and workflow

- **PS1 facts:** 1 MB VRAM. Textures were 4-bit (16-color) or 8-bit (256-color) indexed, or 15-bit direct. Resolutions ran from 256x224 to 640x240 progressive ([PlayStation specs](https://en.wikipedia.org/wiki/PlayStation_technical_specifications)). The maximum texture size was 256x256 ([PSXSplash docs](https://psxsplash.github.io/docs/components/textures)). Per-character triangle counts of the era are **not reliably documented**. One forum claim puts MGS Snake at about 600 tris, which is unverified.
- Our budgets are **aesthetic choices, not hardware limits**: an RTX 4060 can draw far more. See Recommendations.
- **Krita:** paint at the final size. Resize with Image > Scale Image to New Size using the **Nearest Neighbour** filter; it was once named "Box", and an old bug made it blend colors when shrinking below 50%, so check the result ([KDE bug 401788](https://bugs.kde.org/show_bug.cgi?id=401788)). Reduce colors with **Filter > Map > Palettize** (it has a dither option) or Filter > Artistic > Index Colors ([Krita Map filters](https://docs.krita.org/en/reference_manual/filters/map.html)). Use Wrap Around Mode to make tiling textures.
- **Blender to Godot:** use 1 unit = 1 m and apply transforms. Export `.glb` or import `.blend`. In the Godot import dock, choose **Extract Textures**, set each texture to Lossless with mipmaps on, and save it as the default preset. Change materials through the Advanced Import Settings or an `EditorScenePostImport` script that swaps in the PSX ShaderMaterial ([Import configuration](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/importing_3d_scenes/import_configuration.html)).
- **Restyling free assets:**
  - Licenses checked today: Poly Haven "CC0... effectively Public Domain" ([license](https://polyhaven.com/license)). Kenney CC0 ([support](https://kenney.nl/support)). **Quaternius now uses its own "Quaternius Asset License v1.0", not CC0**: no attribution needed and commercial use is fine, but the assets cannot be resold as assets ([license](https://quaternius.com/license.html)). Record each pack's license.
  - Poly Haven textures: take the 1k albedo, multiply AO in, downscale to 64-128 px (smooth filter first, then Palettize to 16-32 colors), and drop the normal and roughness maps.
  - Kenney and Quaternius models are already low-poly but too clean. Give them a 64-128 px grime texture or vertex colors.
  - Photogrammetry models: reduce them with Blender's Decimate modifier (Collapse / Un-Subdivide / Planar), then fix the UVs. The Blender manual returned HTTP 403 when fetched, so these mode names are from memory and were not verified today.

## 5. Performance and accessibility

- **No public benchmarks** were found for Godot Forward+ with volumetric fog on a GTX 1050 Ti/1060, an integrated GPU or the Steam Deck (**unconfirmed**). Facts and reasoning:
  - Forward+ has the "highest base cost, low scaling cost" ([Renderers](https://docs.godotengine.org/en/4.7/tutorials/rendering/renderers.html)).
  - The Steam Deck GPU has 8 RDNA 2 CUs at 1.6 TFLOPS, and its screen is 1280x800 ([Steam Deck tech](https://www.steamdeck.com/en/tech)).
  - 640x360 is about 9x fewer pixels than 1080p, so per-pixel work (lighting, SSAO, post) shrinks a lot. Fog (froxels), shadow maps and draw calls do not shrink and will dominate on weak GPUs.
- RTX 4060: expect a large headroom at 640x360. This is an estimate; measure it.
- Forward+ needs Vulkan, D3D12 or Metal. Volumetric fog is unavailable in Compatibility, so the scene must still read well with plain depth/height fog.
- Runtime APIs (confirmed): `RenderingServer.environment_set_volumetric_fog_volume_size(size, depth)`, `environment_set_volumetric_fog_filter_active(active)`, `directional_soft_shadow_filter_set_quality(quality)` and `Viewport.positional_shadow_atlas_size`. `positional_soft_shadow_filter_set_quality` is likely to exist but is unconfirmed.
- **Accessibility:**
  - Xbox Accessibility Guideline 117 says to allow disabling camera shake, head bob and motion blur, and to offer an FOV slider ([XAG 117](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117)).
  - gameaccessibilityguidelines.com advises avoiding flicker and **regular repetitive patterns**; Bayer dither is one ([GAG](https://gameaccessibilityguidelines.com/avoid-flickering-images-and-repetitive-patterns/)).
  - Indie devs report adding dither toggles after players complained ([itch.io](https://itch.io/post/2701942)).
  - No game with a specific "vertex jitter" toggle was found, but the toggle is trivial with a global uniform.

---

## Recommendations for CowHorror

1. **Pipeline:** use option B (SubViewportContainer, `stretch = true`, `stretch_shrink = max(1, round(window_height / 360))`, texture filter Nearest). UI goes outside the container at native resolution. Spend one day prototyping option A (4.7 Nearest scaling) and compare.
2. **Internal resolution presets:** Crunchy 480x270 / **Classic 640x360 (default)** / Clean 960x540. 360 lines scale by integer factors to 720p, 1080p, 1440p and 4K. On the Deck, 1280x800 with shrink 2 gives 640x400.
3. **Lighting:** per-pixel lighting (do **not** use vertex shading). Flashlights are **SpotLight3D with shadows**. Use few omni lights; shadowed ones use Dual Paraboloid on Low. Soft shadow filter: Hard on Low, Soft Low on Medium and High. Positional atlas 2048/4096. Set Normal Bias first and keep Bias small.
4. **One master shader** (`psx_lit.gdshader`) with global uniforms:
   - `psx_snap_grid = vec2(320, 180)` (half the internal resolution; 0 = off)
   - `psx_affine_strength = 0.6` (UV-only method)
   - `filter_nearest_mipmap`
   - no snapping when `IN_SHADOW_PASS` (test this).
5. **Post (2D, after tonemap):**
   - 4x4 Bayer dither with `levels = 31`, aligned to the low-res pixel grid
   - grain 0.04
   - vignette 0.3
   - chromatic aberration at most 1 px, off by default
   - no lens distortion
   - Tonemap Filmic/AgX with a 3D LUT for the dusty steppe grade
   - AA: all off. Debanding off.
6. **Fog:**
   - Volumetric fog: density 0.03-0.05, length 40-64, albedo grey-ochre, small emission so shadows are not pitch black. Set temporal reprojection to 0.7-0.8 to reduce flashlight ghosting.
   - Fallback: depth fog with begin 8, end 45, plus height fog.
   - Camera `far` = 60 m outdoors, 30 m indoors.
7. **Textures:**
   - Tiling environment textures 128x128, small props 64x64, unique large surfaces (barn, police desk set) 256x256.
   - Cow 256x256 atlas; hulk 256x256 (512 maximum, for the face and body).
   - Texel density about **64 px/m** for the world and 96-128 px/m for characters. At 640x360 with about 75 degrees FOV this gives chunky texels within about 2 m. This is my own estimate.
   - 16-32 colors per texture from a shared steppe palette (ochre, dust olive, rust, faded police blue, bruise purple, blood red). Avoid pure black and white.
   - Import as Lossless with mipmaps.
8. **Triangle budgets (style targets):**
   - first-person arms 300-800
   - co-op partner body 800-1,500
   - cow 800-2,000
   - hulk 1,500-3,000
   - small props 20-200, furniture and vehicles 200-1,500
   - one police-station room shell 500-2,000
   - barn exterior 1,000-3,000
9. **Settings menu:**
   - Resolution preset
   - Fog quality: Off (depth fog only) / Low (48/48, filter on) / Medium (64/64) / High (96/96)
   - Shadow quality
   - SSAO on/off (Half Size), Glow on/off
   - **Vertex jitter** 0/50/100%, **Affine** on/off, **Dither** on/off, Grain/CA/Vignette sliders
   - Head bob and camera shake off, FOV 60-100
   - A "Clean" accessibility preset that disables all filters.
10. **Test hardware:** Steam Deck or a GTX 1050 Ti-class PC early, with a target of 60 fps on Low.

## Confidence / open questions

- **High:** no `noperspective` in 4.7; the vertex shading shadow limitation; Nearest scaling in 4.7; volumetric fog being Forward+ only; import and filter settings; addon licenses as listed on the dates above.
- **Medium:**
  - CompositorEffect runs before tonemapping; this is inferred from "before any built-in post-processing".
  - Near-plane artifacts with `POSITION /= w` (expected, not confirmed).
  - The `IN_SHADOW_PASS` fix for snapped shadows (not confirmed).
- **Low:** all fps expectations on low-end GPUs (no benchmarks found); historic PS1 triangle counts; the texel-density and budget numbers, which are my own style targets.
- **Open:**
  - Measure fog cost per quality preset on the RTX 4060 and on a weak GPU.
  - Check whether glow and SSAO run at internal or output resolution with option B (they should run at internal resolution because they render inside the SubViewport).
  - Re-check each addon's last commit date on GitHub before relying on it.
  - Confirm Blender Decimate behavior in the current Blender manual (the fetch returned 403).
