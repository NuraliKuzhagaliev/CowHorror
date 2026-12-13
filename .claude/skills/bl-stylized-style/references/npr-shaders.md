# NPR setups (Blender 5.x)

## Cel shading in EEVEE (works in game-review renders)

```
Diffuse BSDF -> Shader to RGB -> Color Ramp (interpolation Constant, 2-3 stops) -> multiply with Base Color -> Emission -> Material Output
Stops: shadow (dark, cool), mid, highlight (bright, warm)
```
The Toon BSDF node is Cycles-only; use the chain above in EEVEE.

## Outline: inverted hull

```
Solidify modifier: thickness -0.02 m, Flip Normals ON, material offset for the outline slot
Outline material: black Emission, Backface Culling ON (Material > Settings)
```
Freestyle or Line Art (Grease Pencil) give render-only outlines.

## Rim light

```
Layer Weight (Fresnel, Blend 0.3-0.5) -> Color Ramp (Constant) -> Add to Emission. Warm #FFAA66 for heroes, cool for villains.
```

## Specular and shadows

Specular 0-0.2 (or hard ramp). Sun angle 0 degrees for hard shadows, small area lights for a sharp terminator.

## Export to a game engine

Only Principled BSDF and image textures survive glTF export. Bake the toon result to a texture set, or rebuild the shader in the engine (for Godot: `gd-shader-basics`).
