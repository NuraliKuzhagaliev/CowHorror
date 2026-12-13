# Blender recipes for the PS1 / low-poly look (Blender 5.x bpy)

Run through `../../references/execution.md`. `ob` is the active mesh object.

## Flat shading (works in 4.1+ without auto smooth)

```python
me = ob.data
me.polygons.foreach_set("use_smooth", [False] * len(me.polygons))
me.update()
```

## Nearest-neighbour texture on the material

```python
import bpy
mat = bpy.data.materials.new("MAT_Wood_Dirty")
nt = mat.node_tree                                   # nodes are always on in 5.x; mat.use_nodes is deprecated
bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
tex = nt.nodes.new("ShaderNodeTexImage")
tex.image = bpy.data.images.load("//tex/T_Crate_BC.png")
tex.interpolation = 'Closest'                        # no filtering
nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = 1.0
ob.data.materials.append(mat)
```

On Blender 4.x call `mat.use_nodes = True` first (guard with `bpy.app.version < (5, 0, 0)`).

## New 128 px texture to paint or bake into

```python
img = bpy.data.images.new("T_Crate_BC", 128, 128, alpha=False)
img.pack()          # or img.filepath_raw = "//tex/T_Crate_BC.png"; img.file_format = 'PNG'; img.save()
```

## Vertex colours (exported as COLOR_0)

```python
me = ob.data
attr = me.color_attributes.new(name="Color", type='BYTE_COLOR', domain='CORNER')
n = len(me.loops)
attr.data.foreach_set("color", [0.55, 0.5, 0.4, 1.0] * n)   # RGBA, linear
me.color_attributes.active_color = attr
```

Per-face tint or baked AO: write per loop, multiply with the texture in the shader (`Color Attribute` node x image). In Godot the material needs `vertex_color_use_as_albedo` (a material named with the `-vcol` suffix gets it automatically on import). Vertex-colour export flags: `bl-godot-export`.

## Snap vertices to a grid (optional baked wobble)

```python
g = 0.02   # metres
for v in ob.data.vertices:
    v.co = (round(v.co.x / g) * g, round(v.co.y / g) * g, round(v.co.z / g) * g)
ob.data.update()
```

## Count triangles after modifiers

```python
dg = bpy.context.evaluated_depsgraph_get()
me = ob.evaluated_get(dg).to_mesh()
tris = sum(len(p.vertices) - 2 for p in me.polygons)
ob.evaluated_get(dg).to_mesh_clear()
```

## Review render at game resolution

```python
sc = bpy.context.scene
sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = 640, 360, 100
sc.render.engine = 'BLENDER_WORKBENCH'
sc.display.render_aa = 'OFF'
sc.display.shading.light = 'FLAT'          # or 'STUDIO' for clay shape review
sc.display.shading.color_type = 'TEXTURE'  # 'VERTEX' to see vertex colours
```
