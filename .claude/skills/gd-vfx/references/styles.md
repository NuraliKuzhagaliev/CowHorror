# Styles (the three staged ones)

A style is a JSON file that restyles an effect without editing it: it can drop, scale, retime, reblend and reskin
layers by `role`, draw passes over every material, and swap kit textures. A style cannot change a shape: author the
shapes for the look, then set `"style": "<name>"` in the spec (or `--style <name>` on the render command to try one).

Staged in `addon/maneki_vfx/styles/` (the other nine upstream styles, pixel art, anime, ink and so on, were deleted):

| Style | What it does | Use for |
|---|---|---|
| `realistic` | Soft edges, smooth time, 1.6x more and smaller sparks that fall, 1.5x more smoke, dim glows, faint flashes. Rules: sparks need gravity, smoke needed, no hold eases. | default for gore, smoke, impacts, bangs |
| `dark_fantasy` | Replaces the palette (bone, moss, bruise-violet), cores drawn translucent and dark, 1.6x more mist, fewer sparks, slow starts. | cursed/unnatural effects, ghost mist |
| `retro_3d` | Vertex snap to a 6 px grid, 2 px blocks, 5-bit dithered colour, 4-step opacity, low-res nearest kit textures, no distortion, no bloom. Rules: `max_stretch` 0, no `distortion` role. | effects drawn outside the posterised viewport; see the warning below |

**Warning for CowHorror (untested):** the world is already snapped, quantised and dithered by `psx_lit.gdshader` and
`psx_post.gdshader` inside/over the 640x360 viewport. Effects drawn inside that viewport inherit the look, so a
`retro_3d` style would dither twice. Start with no style or `realistic`; try `retro_3d` only on effects rendered outside
the post shader, and compare two renders before keeping it.

Print a style's brief (direction, rules, roles, passes): `VALIDATE --style realistic` with no spec (command in SKILL.md).

## Roles

Every layer has a `role`: `core`, `glow`, `smoke`, `sparks`, `debris`, `flash`, `distortion`, `ground`, `ambient`,
`trail`, `light`. Styles treat layers by role, so set it on every layer. Inferred when missing: `mesh_shell` -> `core`;
`sprite` -> `glow` (`ground` when laid flat, `smoke` with blend mix); `burst` -> `sparks` (`smoke` with shape smoke or
blend mix; `ambient` with a rate in a loop); `trail`; `screen_flash` -> `flash`; `distortion`; `light`; `decal` -> `ground`;
`beam` -> `core`; `screen` -> `flash` (one-shot) or `ambient` (loop). `debris` is never inferred: chips that fall must be
set by hand. Speed lines, rain sheets and vignettes on a `screen` layer: `ambient` if they last, `flash` for a beat.

## Passes (drawn over every material and burst, in list order)

`dither` (Bayer 4x4, snaps colour/alpha to `levels`), `pixelate` (sample once per block), `vertex_snap` (grid in game
pixels), `alpha_steps`, `chroma_split` (red/blue offset, evaluates the material three times), `glitch` (horizontal bands
shift, `rate` per second), `scanlines`, `grain`, `edge_darken`, `outline`, `halftone`. Sizes are in game pixels of a frame as
tall as the project's window. These act on the effect's own materials, not on the whole screen: for a full-screen
VHS/CRT look use the post shader recipe in `ps1-horror-recipes.md`.

## Style rules the validator checks

Printed as `WARNING: Style rule (<style>): ...` with the field to change: `max_softness`, `hit_stop_flash`, `min_hit_stop`,
`max_stretch`, `max_colors`, `max_gradient_stops`, `max_emission`, `spark_gravity`, `no_hold_ease`, `no_add`, `max_layers`,
`max_particles`, `forbid_roles`, `require_roles`, `forbid_shapes`. Fix every one or consciously drop the style.

## A house style

Put it at `vfx/styles/<name>.json`, start from the closest built-in, and validate it like a spec
(`VALIDATE vfx/styles/<name>.json`). Useful fields: `palette` (replaces those names in every effect), `grade`
(`saturation`, `value`, `hue_shift`, `tint`), `edge_hardness` 0..1, `frame_step` (0 = smooth), `exaggeration`,
`emission_scale`, `flash_scale`, `shake_scale`, `glow` multipliers, `blend`, `roles` rules (`enabled`, `scale`, `opacity`,
`emission`, `count`, `size`, `stretch`, `shape`, `texture`, `blend`), `passes`, `kit`. A horror house style might grade
`saturation` 0.5, `tint` cold, `flash_scale` 0.6, and drop `distortion` if the post shader already warps the picture.

Keep a house-style folder convention: `vfx/styles/` (one style), `vfx/<name>.vfx.json` (approved effects). Before a new
effect read both and start from the closest approved effect, not a built-in example. Delete variant files once one is picked.

What a style never changes: curve keys and times, event times, node graphs, meshes, launch directions, `preview`, and any
literal hex/array colour in a layer. Write `$core`, `$primary`... for colours that should follow the style, and keep some
`bloom` in the effect's `glow` (a style multiplies it).
