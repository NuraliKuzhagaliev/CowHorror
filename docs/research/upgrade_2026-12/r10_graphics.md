# R10. Craft: how a PS1-style picture looks good and not cheap

**Коротко по-русски**
1. Дорого выглядит не фильтр, а свет: один сильный источник с тенью, слабая подсветка вокруг, понятный силуэт. Обзор Fear the Spotlight ругает именно это: сними плёночный фильтр, и останется обычная игра.
2. Valve в Left 4 Dead сначала сделала темно, и тестеры не видели силуэтов. Помог светлый туман. Наш туман у дерева почти чёрный. Менять его можно только с согласия владельца.
3. Виньетка у Valve темнит в основном верх кадра и ведёт взгляд к земле. Наша срезает треть света и внизу, где земля и так чёрная. Правка на несколько строк.
4. Под предметами нет теней. Автор Alisa советует простые круглые тени, документация Godot тоже. Лучше так плюс темнота в углах, запечённая в цвет вершин, чем lightmap.
5. Из нового в Godot 4.5–4.7 берём мало: свой угол обзора для рук, `Z_CLIP_SCALE`, shader baker. AreaLight3D, lightmap и общий объёмный туман нам не подходят.
6. В конце: рецепты кадра для семи мест, чек-лист «до и после» и список того, что открыть не удалось.

Date: 2026-12-28. Outside research plus a reading of our render code in the worktree `p23-station`. Nothing was run.
Our own frames were measured in `a06_graphics.md`. This note does not repeat that audit. It adds outside evidence, engine
choices and recipes. Problem numbers G01-G24 below are from a06.

Marks: **[read]** I opened the page. **[snippet]** I only saw it in search results. **[code]** I read our file.
**[mine]** my own judgement or number, to be checked by eye.

---

## 1. What separates loved lo-fi pictures from cheap ones

| Game | What the source says | What it means for us |
|---|---|---|
| Fear the Spotlight | A reviewer: the TV filter does most of the work, without it the game looks like an ordinary modern indie. The same reviewer praises the scenes with strong yellow spotlights [1, read] | The filter is not the look. The light is |
| The Tartarus Key | "Retro plus": under 480p and low poly, but **with** shadows and ambient occlusion. Important objects have about twice the texture resolution of the floor. Very large inventory text. Filter and wobble can be switched off [2, read] | The closest model for us |
| Hollowbody (one developer) | Colour textures only, no normal maps. Many weak tinted fill lights **without** shadows, plus key lights that point at what matters. Heavy colour grade, and the lights were tuned while the grade was on [3, read] | A recipe one person can keep up |
| Alisa | Light matters most. A plain transparent circle under each character, or they float. Common mistake: rich surroundings with much poorer characters. He is against dynamic light in this style [4, read] | Blob shadows; equal detail |
| Crow Country | Everything was modelled and textured while looking through the final low-res camera shader [5, read] | Judge art under the filter |
| Easy Delivery Co | Everything must read at 456x256. No sun, no shadows: one ambient colour by time of day, fog in the same colour, SSAO to separate things. Snow a bit darker than the background by day, brighter by night [6, read] | Fog and ambient must be one family of colour |
| Project Shadowglass (made in Godot) | Too much ambient destroys detail in a small palette. Default light falloff muddies where the shadow starts. Far things may need other versions or they become noise [7, read] | Less ambient indoors, harder falloff, mipmaps |
| Sorry We're Closed | Vivid neon colours on purpose, so that the mood is not always heavy. Puzzles always have something visually interesting, so nobody has to scan the whole room [8, read] | One saturated accent per place |
| Fears to Fathom | Seen on store pictures by R01: one warm lamp per picture, sky dark blue and never black, dark branches at the edges, one bright sign that says where to go | Our nearest neighbour does exactly this |
| Mouthwashing | Reviewers praise strong contrast, few colours, and rooms framed by coloured light [9, snippet]; Game Informer praises the picture-tearing change between places [10, read]. No artist's talk found | Few colours, strong frames |
| Left 4 Dead (not lo-fi, but the best open notes on dark co-op horror) | See section 2 | Fog, vignette, contrast |

**In one line:** the loved ones choose what is bright, what is a black shape and what is nothing. The cheap ones light
everything the same and put a filter on top.

**Not answered by sources:** Paratopic, Iron Lung, Voices of the Void, Bloodborne PSX, Signalis and Puppet Combo. I found no
page that opens and explains how their picture is made. See section 9.

---

## 2. Rules by topic, and where we stand

### Resolution
- A 16:9 window always gives 640x360: base 1280x720, half size (`main.tscn:26`), fractional stretch (`screen_mode.gd:67`) [code].
  At 720, 1080, 1440 and 2160 lines the pixels are even. At 768 and 900 lines and on Low they are not (G22).
- `project.godot` says "integer", but `ScreenMode` changes it at start. Read only the project file and you get this wrong. I nearly did.
- **Keep the SubViewport.** The new Nearest scaling of 4.7 [11, read] is simpler, but our dither has to work on the small picture
  after the light is done. That is what the SubViewport gives us [mine].

### Dither and the order of effects
- The real PS1 added a 4x4 pattern of -4 to +3 (out of 255) and then cut to 5 bits, **last**, when the pixel was written [12, read].
  Our strength is the same: 0.9 of one step (`psx_post.gdshader:25`) [code].
- Our order is wrong: cut and dither, **then** grade, **then** vignette (`:22-33`). The final colours are not on the 32-step grid any more.
  Right order: grade, vignette, dither and cut (also G21).
- Lucas Pope (Obra Dinn) found that a dither fixed to the screen is unpleasant when you look around, and tied it to the
  world [13, read]. His picture had two colours, ours has 32 steps, so it is a much smaller problem here. Keep the off switch.

### Vertex wobble and texture warp
- Ours fade out near the eye and are capped (`psx_material.gd:23-40`). a06 calls them well tuned. **Leave them.**
- A programmer of the old Final Fantasy games cannot see why people copy the warp he fought [14, read]. Small is right.
- Never wobble: hands and held things (true already, the fade starts at 2.5 m), text and signs, faces. For heads set
  `snap_vertices = false`, so a face at 3-6 m does not twitch in a talk [mine]. S.

### Texture size and density
- PS1: 256x256 was the limit and 128x128 the usual maximum, 16 or 256 colours [15, read]. Our rule (128 px world, 256 px people) fits.
- Our density is uneven (measured in a06): farm yard 32 px/m, asphalt 21, planks 99, people 150-170, Timur 278, fence iron 689.
- A ladder [mine, based on 2 and 4]: **world 64, things you can use 128, people 128-170, held things 256 and more.**
  Neighbours should not differ more than about 2-3 times.

### Generated and hand-made textures together
No good source found. My procedure:
1. Bring all to the ladder size with a smooth filter.
2. Cut each to 24-40 colours from **one** project palette.
3. Same direction of light: none. Remove baked shine and shadows.
4. Same contrast: lower the noisy ones until no floor is louder than a face.
5. Look at six neighbours side by side in one frame of the game.

### Light
- One key light with a shadow per picture. Fills are weak, tinted and without shadows [3].
- Linear tonemap clips bright values (Godot docs [16, read]). Ours is linear on purpose, to protect the painted sky (`sky_rig.gd:141-142`).
  So **do not change the tonemap; lower the lamps that burn**: the torch has energy 4.0 (`flashlight.gd:32`), see G06.

### Contact with the ground
- Godot's docs suggest decals as blob shadows for exactly this case: things look as if they float [17, read].
- SSAO touches only ambient light by default, half size is already the default [16, 18, read]. Most of our night light is ambient, so it should show.
- Sources disagree. The Tartarus Key uses AO. The developer of OK/NORMAL says a game with AO is hardly PS1-inspired any more [19, read].
  Blob shadows and baked corners are safe for both views. SSAO is a test, not a promise.

### Fog and silhouettes
- Left 4 Dead was much darker at first. Testers could not see zombie shapes in the middle and far distance, got swarmed and were
  frustrated. They wanted the "here they come" moment. The fix was **light-coloured fog** [20, read].
- Smoke in the air makes shapes stand out; edge light separates people from the dark [21, read].
- Firewatch puts fog and colour in clear layers, one per distance, with strong flat shapes [22, read].

### Vignette
- Left 4 Dead darkens **mostly the top**, to pull the eye down to the ground [21, read].
- Ours is nearly even. It takes 33 % at the bottom centre and 48 % in the corners (`psx_post.gdshader:31-33` with 0.3, calculated).
  The bottom is where a06 measured 73-100 % of the pixels nearly black.

### Fear on the screen
- Left 4 Dead raises contrast when the player is under stress, so edges pop [21, read].
- Ours does the opposite: from fear 30 a soft blur and grey (`stress_screen.gdshader:23-35`). The blur melts the pixels, and the
  style rule of the script says crisp pixels, no blur (`SCRIPT_2026-12-25_V23.md:25`).

### Colour script
- Draw all story moments as tiny pictures in a row, only big shapes and main colours. Then look for repeats and make them a language:
  in Beast Breaker yellow means safe and magenta means danger [23, read]. Firewatch did it by story moment [22].
- Our problem: **all lamps are the same orange.** Street lamp `d9893a`, park lamp `e8b070`, lantern on the farm's stakes `ff9440`, the
  farmer's own lantern (1.0, 0.68, 0.34), the cow's stage lamp (1.0, 0.66, 0.34) [code]. "Go there" and "run away" look alike.

### Foliage and corn
- Alpha-cut materials are joined by the engine by itself; truly see-through ones are not [24, read]. Ours are alpha-cut: right.
- The shader already knows how high each point of a stalk is (`rise`, `psx_foliage.gdshader:35`) but uses it only for the wind.

### Sky
- The painted skies are our best asset (a06). Night sky blue and never black, but **darker than the lamps** and lighter than the roofs.

### Faces
- Sources are thin. Alisa's author only warns about characters that are poorer than the room [4].
- [mine] Big dark eye sockets, one light pixel in the eye, brows and mouth drawn 2 px thick, 3 face pictures per person (calm, talk, fear)
  that swap at once, blink every 3-6 s. No bones in the face needed.

### Tape effects (VHS)
- Only when a camera looks: camcorder, tapes, dreams. R02 found the same complaint about games where the hero's own eyes glitch.
- Always with an off switch. One small developer wrote a whole post about players' heads hurting [25, snippet, page refused].

---

## 3. Godot 4.5 to 4.7: what to use

| Feature | Fact | Verdict for us |
|---|---|---|
| Own view angle for hands, `Z_CLIP_SCALE` | Made for arms and tools; light and shadows stay right, SSAO may break at low values [26, 27, read] | **Use.** Details and code in a02 section 5 |
| Shader baker (4.5) | Precompiles shaders at export. D3D12 is much slower than Vulkan at the first compile. Off by default. **Does not work with a `--headless` export** [28, read] | **Use.** We run D3D12 (`project.godot:258`) and `export_presets.cfg` has no baker line [code] |
| Light projector (beam picture) | Works **only if the light has shadows** [29, read] | **Use** for the torch. On Low we switch torch shadows off, so the picture would vanish there |
| Decal and projector filter | Default 3 = smooth with mipmaps. 0 or 2 = nearest [18, 30, read] | **Change both to 2.** Our blood pools are 32 px pictures drawn smoothly next to hard pixels |
| Spot shadows | 1 shadow picture; an omni needs 6, or 2 in the cheap mode. No shadows above 89 degrees [31, read] | **Use spots**, not omnis, for shadow lamps |
| SSAO | Forward+ and Compatibility; half size is much faster [16] | **Test one evening** |
| Interior ambient (probe or zone) | See G04 | Test |
| Nearest 3D scaling (4.7) | Same cost as bilinear [32, read] | Not needed |
| AreaLight3D (4.7) | The most expensive light. In Forward+ **one visible area light makes every object dearer** [31, 33, read] | **Do not use.** A tube is a spot plus a weak fill, as `flickering_lamp.gd:106-125` does |
| LightmapGI | Nearly free at run time, but needs UV2, is baked in the editor and cannot change afterwards [34, read] | **Do not use.** Our lamps burst, flicker and go out; our maps arrive as `.glb` again and again |
| Volumetric fog | Forward+ only, moving lights leave trails [35, read] | **Not for the whole map.** Drawn cones, mist cards and wisps already do it cheaper |
| TAA, FSR2, SMAA | They smear or fight hard pixels (see `02_ps1_visuals.md`) | Do not use |
| Stencil outline (4.5) | Built in; needs joined smooth edges [27] | Optional, for the item you look at |
| DrawableTexture2D (4.7) | Draw into a texture; marked experimental [36, read] | Wait |
| HDR output (4.7) | For HDR screens [32] | No use for 32 steps of colour |
| Glow | Since 4.6 it is mixed before the tonemap, in Screen mode [37, read] | Not needed, our halos are drawn |

4.7.2 brought 57 fixes and no known breaks against 4.7.1 [38, snippet].

---

## 4. Lessons for CowHorror

Cost: S under a day of Claude's work, M 1-3 days, L a week or more.

**L01. One key light per view. (M)** One lamp with a shadow does the work; the others are fills at a fifth of its light, tinted, no shadow;
the rest is dark. *Where:* `riverside_kit.gd:223-266`, `farm_lights.gd:52-62`. Make one table of lamps: type, role (key or fill), energy, falloff, shadow.
*Player:* sees at once where to go and where not. *Risk:* cost of shadows; keep to 1 on Medium and 3 on High. Same step as G02 and G03.

**L02. Fog is the wall behind the shape. (S, owner)** The figure must be darker than the fog behind it. In the closed fog (`road_fog.gd:21`) use a
dark grey-blue about 22-28 of 255 and keep the short sight. *Player:* sees a shape in the fog and is afraid of it, now he sees a
black screen. *Risk:* the script says the fog is dark and does not brighten the picture (`SCRIPT_2026-12-25_V23.md:167`), so show him two frames.

**L03. Repair the last pass. (S)** Order: grade, vignette, dither. Vignette from the top and the corners, almost nothing at the bottom.
*Where:* `psx_post.gdshader:20-35`.
```glsl
// after the grade, before the dither
vec2 c = UV - vec2(0.5, 0.64);                    // the clear middle sits lower
float edge = smoothstep(0.30, 0.80, length(c * vec2(1.0, 0.95)) * 1.15);
colour *= 1.0 - psx_vignette * edge * 1.4;
```
The numbers are a first guess [mine]. *Risk:* every place gets slightly brighter at the bottom; compare fixed frames.

**L04. Fear makes the picture sharper, not softer. (S, owner)** From 30: contrast up, colours down, edges darker. From 70: the ghost picture, moved in whole
640x360 pixels, and the red pulse as now. Drop the blur. *Where:* `stress_screen.gdshader:19-38`. *Player:* fear feels like alarm and he can still see
the way out. *Risk:* the bible's table says "haze" for 30-70, so it is his decision.

**L05. Everything stands on something. (S-M)** A dithered dark spot under people, cows, the dog, bikes, dropped items; a shadow on the lamp of the cow's reveal
(`cow_reveal.gd:69-78` has none). *How:* the `Decal` way of `kill_vfx.gd:63`, faded within 25 m. *Player:* bikes, bench and buckets stop
looking pasted on. *Risk:* too dark under a strong lamp that has a real shadow: fade the spot there.

**L06. Bake dark corners into vertex colours, not into lightmaps. (M per map)** A Blender script darkens inner corners and wall feet, and the export carries the
colours. Tomb Raider lit its rooms this way [15]. *Where:* `psx_lit.gdshader:79-81` reads them already; the material needs "vertex color as albedo" so that
`psx_material.gd:104` passes it on. Start with house, toilet, slaughterhouse. *Risk:* large walls need cuts near corners; the friend's next
map must go through the script again.

**L07. The torch is the main lamp of chapter 2, so it gets the budget. (S-M)** Lower energy and a flatter falloff (numbers in G06), a 64 px beam picture, and
**keep its shadow on Low too** (smaller shadow map, hard edge), because without a shadow there is no beam picture. Give up lamp shadows on Low instead.
*Where:* `flashlight.gd:101`, `settings.gd:229`. Also a small bug: `player_sync.gd:159` turns the shadow of a friend's torch on within 20 m without asking
for the quality setting, so on Low the friend's torch casts shadows and your own does not [code, not seen]. *Risk:* weak PCs; measure.
A forum post shows a broken beam picture in a 4.8 development build [39, read]; 4.7.2 is not named there.

**L08. Hard pixels for blood and beams too. (S)** Two lines in `project.godot` under `[rendering]`: `textures/decals/filter=2` and
`textures/light_projectors/filter=2`. *Player:* blood belongs to the floor. *Risk:* none seen; look at one pool near and far.

**L09. The ladder of texture density. (M)** World 64, usable things 128, people 128-170, held 256 px per metre. First: farm yard, asphalt, canopy (7 px/m), fence iron
(689), Timur (278). *Player:* what can be used looks a little finer than the rest, without an outline. *Risk:* repeats become visible on
big ground; break them with vertex colours. Timur needs the owner (G19).

**L10. Pale tips, dark feet: corn and grass. (S)** In `psx_foliage.gdshader` pass `rise` to the pixel step and multiply the colour from about 0.5 at the foot to 1.2 at the
tip. *Player:* in the chase he reads the edge of the path and sees where the corn moves; now it is a black wall. *Risk:* burnt tips in the
torch beam: cap it.

**L11. A colour script and a language of lamps. (S for the table, M to apply)** Proposal [mine]:

| Light | Means | Colour | Behaviour |
|---|---|---|---|
| Lamp of a place | a goal, some safety | warm yellow | steady |
| Street lamps | the way | sodium orange | steady, die near her |
| Farmer's lantern | run | deep red-orange, clearly redder than all others | moves, swings, trembles |
| Cow | run now | red | pulses |
| Phone | mine, weak | cold blue-white | steady |
| Dream exit | wake up | white | calls |

The lanterns that lead to the farm may have the farmer's colour on purpose: the way in was his. *Where:* `farmstead_farmer.gd:262`, `farm_lights.gd:8`,
`riverside_kit.gd:80-83`; three more numbers per sky in `SkyRig.Look` for the grade (now one grade everywhere, `psx_post.gdshader:11`). *Risk:* too many colours; one accent per place.

**L12. A thin cold edge on people at night. (S)** Only for characters and monsters: one or two steps of sky colour at the rim, dithered. *Where:* a
uniform in `psx_lit`, set by the character rigs. *Player:* friends and the farmer come off the background without lighting the ground. It can
replace part of the sourceless red glow of G23. *Risk:* looks modern if it is strong.

**L13. Judge every model and lamp under the real filter. (S)** One scene "gallery": put a `.glb` in, get six pictures (plain, and in the game's light: sunset,
station, torch, fog, yard). Send the map friend the pictures, so he paints for the picture players see. *Where:* next to `tools/maps/capture_maps.gd`. *Risk:* none.

**L14. No new overlay over the hero's eyes. (S, a rule)** Grain, tearing and colour fringe stay in camcorder, tapes and dreams. Before adding any filter ask: is the
frame good without it?

**L15. No stutter at the scares. (S)** Switch the shader baker on and export with the normal editor, not `--headless`. Keep one hidden copy of rare effects (lamp burst, blood,
claws) in the level from the start: the docs advise this [28]. *Player:* the cow's change does not hitch the first time. *Risk:* longer export.
I did not find out how our builds are exported.

**L16. Wet ground under the lamps. (S-M, owner)** Left 4 Dead uses a "just rained" look: dark, yet one sees the shape of the ground [21]. For us: pale stretched
streaks under the canopy lamps and near the river, drawn on the ground, no real reflections. *Risk:* the sky there is clear; it needs a reason
(washed forecourt, river damp).

---

## 5. Picture recipes

Brightness goals are 0-255 of the final picture, taken over from a06 where it has them, else [mine].

### Petrol station at night
- **Key:** canopy lamps as downward spots, one with a shadow. Ground under the roof 80-110.
- **Fill:** window light on the ground in front of the shop, pink neon only on the wall beside the sign.
- **Dark:** road and field 18-30, sky below the canopy in brightness.
- **Frame:** a black pump or the dog's kennel near the camera. **Accent:** one neon sign.
- **Ground:** pale concrete, oil stains, worn lines. **Avoid:** AreaLight, the chequer glass, a moon brighter than the shop.

### Sunset town
- **Key:** the sky. Low warm light from one side, long soft shadows, violet in the shade.
- **Fill:** none added. **Accent:** yellow jacket, first windows lit (15-25 %), switching on during the ride.
- **Layers:** near trees almost black, houses violet, far city nearly the colour of the fog. **Ground:** 40-110, a path lighter than the grass.
- **Contact:** spots under bikes, bench and people. **Avoid:** strong noise in sand and grass, any film filter.

### Foggy steppe road
- **Key:** a rhythm of lamps: pool, dark, pool. Pool 60-75, between 14-20. **Accent:** the bike beam with lit rags of fog.
- **Fog:** grey-blue, lighter than any figure in it; one colour family with the ambient. It hides distance, not the ground at your feet.
- **Towards the tree:** lamps die one by one. **Frame:** the black tree, seen before it is reached.
- **Avoid:** black fog, cones without pools.

### Corn field
- **Key:** clouds behind the corn. Pale tips, dark feet. **Accent:** her red, seldom, and the farm's lanterns far off.
- **Path:** one tone lighter than the corn, always readable at full speed. **Beam:** dust and the nearest leaves only.
- **Before a strike:** the corn moves, a black shape on the blue sky, then the red. **Avoid:** burnt leaves right at the eye, equal noise everywhere.

### Farm yard with one lamp
- **Key:** one working lamp with a shadow, pool 60-90. Fence and tools throw long shadows.
- **Dark:** ground 18-30, roofs as black shapes on a dark blue sky.
- **Landmarks:** one small light per building, each its own colour. The farmer's lantern is the only one that moves.
- **Paths:** paler than the mud. **Avoid:** five equal lamps, light through walls.

### Interior with a torch
- **Ambient:** 6-12, no outdoor blue. **Key:** the torch: hot middle, soft ring, dirt; less than 5 % of the spot burnt white at 1 m.
- **Fill:** weak light back from the wall that is hit. **One lamp per floor**, warm, with a shadow. Pale squares of window light.
- **Usable things:** twice the texture density. **Corners and wall feet:** baked dark. **Avoid:** an evenly lit room.

### Basement
- **Ambient:** nearly black, brown. **Key:** one bulb by the cages, bar shadows on the floor.
- **Threat:** his light or shadow comes round the corner before he does. **Accent:** the keys, one glint.
- **Way out:** a pale mark at every fork. **Avoid:** fog, neon, a second strong lamp.

---

## 6. Before and after checklist

Take the same view, same window size, before and after. Then ask:
1. Squint, or shrink it to 80x45: is there **one** brightest place, and is it the right one?
2. In grey only: near, middle and far have three different tones?
3. Can the monster, a friend and the door be told by outline alone?
4. Does every object have a dark spot or a shadow under it?
5. Does each light have a visible source and a pool?
6. Night: is the ground median 18-30, and the sky not brighter than the lamps?
7. Is the torch spot not burnt at 1 m and still useful at 8 m?
8. Do neighbours differ by no more than 2-3 times in texture density?
9. Is anything flickering or crawling while walking for 5 seconds? (Video, not a still.)
10. Is the frame good with dither, vignette and wobble **off**? If not, repair the light, not the filter.
11. Does it read on Low, at 1366x768, and with the "Clean" preset?
12. Frame time before and after, and draw calls.

---

## 7. Performance

- a06 found 107-387 frames per second on the developer's laptop, so there is room. **No number exists for a weak PC.** This is the main unknown.
- At 640x360 work per pixel is cheap. Shadow maps, fog volumes and draw calls cost the same as at full size. So: spend on SSAO and
  pixels, save on lamps with shadows.
- Shadow budget [mine]: torch always; friends' torches within 20 m on Medium and High; lamps 0 on Low, 1 on Medium, 3 on High.
- The shadow picture for lamps is 4096 by default, the docs name 2048 for weak GPUs [31]. With so few shadow lamps and big pixels 2048 should do.
- Fade lamp shadows sooner than the lamp itself (`distance_fade_shadow`) [29].
- Town: about 1370 draw calls. The engine joins equal meshes with equal opaque or alpha-cut material by itself [24], so fewer materials helps more than fewer triangles.

## 8. Corrections to `02_ps1_visuals.md` (10 December)

| It said | Now |
|---|---|
| Volumetric fog 0.03-0.05 as the main fog | The game uses depth fog, cards and wisps. Better for us: no trails, no cost |
| Filmic or AgX tonemap with a LUT | Linear stays because of the painted sky; repair the lamps instead |
| Skip-snap in the shadow pass "unconfirmed" | It is in the shader (`psx_lit.gdshader:43`) |
| Vignette 0.3, even | Shift it to the top and corners |
| `filter_nearest_mipmap` | Decided there, but the main shader has plain `filter_nearest` (G17) |
| No word on decal and projector filters, shader baker, own angle for hands | Added here |

## 9. Where sources disagree, and what I could not open

**Disagree**
- Real shadows and AO: The Tartarus Key and Hollowbody use dynamic light; the authors of Alisa and OK/NORMAL are against it. Players of a torch
  game need the torch's shadow. My choice: dynamic light yes, contact darkness the old way.
- Darkness: the owner wants dark, Valve's tests show that shapes must stay visible. Both fit: dark ground, readable outlines.

**Could not open or empty**
- NME (Paratopic's author), inkl, itch.io post about VHS, Tokyo Weekender (Chilla's Art), TIGSource (Obra Dinn), L4D fog wiki, Co-optimus: refused (403).
- Vice (Signalis; David Szymanski): connection cut twice. GamesRadar, PC Gamer: only the first lines came.
- Playdead's slides on INSIDE: a pointer file came instead of the slides. I use nothing from that talk.
- Valve's own slides: downloaded, but no tool here could show them. I rely on a journalist's report of the talk.
- `foro3d.com` has articles "how game X was made" for many of these games: no author, no sources, machine translated. **Not used.**

**Not checked in our game:** anything in motion, SSAO with our shader, probe ambient with our shader, beam picture on D3D12, cost on a weak PC,
how builds are exported.

## 10. Order I would work in

1. L03, L08, L10 and G17: small, no owner needed, visible the same day.
2. L13: gallery and fixed views, so that everything after it can be compared.
3. L07, then L01 with G02 to G04: the light pass.
4. L05, then L06 for house, toilet, slaughterhouse.
5. Two frames each to the owner for L02, L04, L16.
6. L11, L12, L09. L15 before the next build.

---

## Sources

Opened unless marked.

1. Digital Trends, Fear the Spotlight review: https://digitaltrends.com/gaming/fear-the-spotlight-review-nintendo-switch
2. Game Developer, The Tartarus Key, 8 June 2023: https://www.gamedeveloper.com/design/making-retro-plus-horror-with-i-the-tartarus-key-i-
3. 80.lv, Hollowbody: https://80.lv/articles/how-hollowbody-blends-silent-hill-inspirations-with-cyberpunk-horror
4. Dread Central, Casper Croes (Alisa), 17 August 2022: https://www.dreadcentral.com/interviews/488403/inside-the-dollhouse-of-horrors-alisa-dev-casper-croes-shares-some-low-poly-tips-and-dishes-on-the-future-of-his-games/
5. Kakuchopurei, Adam Vian (Crow Country), June 2024: https://www.kakuchopurei.com/2024/06/crow-country-exclusive-interview-adam-vian-indie-sfb
6. 80.lv, Easy Delivery Co: https://80.lv/articles/inside-the-making-of-easy-delivery-co
7. 80.lv, Project Shadowglass: https://80.lv/articles/interview-how-project-shadowglass-creates-its-impossible-fully-3d-pixel-art-look
8. Game Developer, Sorry We're Closed, 2 May 2024: https://gamedeveloper.com/design/peering-into-the-demonic-dual-visual-styles-of-sorry-we-re-closed
9. (snippet) Mouthwashing reviews: https://gamesradar.com/games/horror/existential-weird-and-dark-mouthwashings-surreal-philosophical-processing-of-mortality-hits-hard
10. Game Informer, Mouthwashing: https://gameinformer.com/review/mouthwashing/no-one-can-hear-you-scream
11. Godot 4.7 dev 4, 9 April 2026: https://godotengine.org/article/dev-snapshot-godot-4-7-dev-4/
12. PSX-SPX, GPU, dithering: https://psx-spx.consoledev.net/graphicsprocessingunitgpu/
13. Game Developer, Lucas Pope: https://gamedeveloper.com/design/for-lucas-pope-i-return-of-the-obra-dinn-i-was-a-bunch-of-appealing-design-problems
14. PC Gamer, 11 August 2025 (first part only): https://www.pcgamer.com/gaming-industry/a-veteran-final-fantasy-programmer-hates-how-indie-games-deliberately-recreate-ps1-visual-bugs-he-made-many-futile-efforts-to-fix-i-just-dont-get-whats-so-interesting-about-trying-to-replicate-that
15. Polycount, Retro 3D Art FAQ, 2021: https://forums.polycount.com/discussion/226167/retro-3d-art-faq-everything-you-need-to-know-to-create-ps1-n64-dreamcast-etc-3d-art
16. Godot 4.7 docs, Environment and post-processing: https://docs.godotengine.org/en/4.7/tutorials/3d/environment_and_post_processing.html
17. Godot 4.7 docs, Decals: https://docs.godotengine.org/en/4.7/tutorials/3d/using_decals.html
18. Godot 4.7 docs, ProjectSettings: https://docs.godotengine.org/en/4.7/classes/class_projectsettings.html
19. Game Developer, OK/NORMAL, 2018: https://gamedeveloper.com/art/designing-a-demake-in-2018-the-making-of-ps1-love-letter-i-ok-normal-i-
20. Shacknews on Valve's lighting post, 5 January 2009: https://www.shacknews.com/article/56603/left-4-dead-developer-illuminates
21. Game Developer on Jason Mitchell's talk (Valve), 19 November 2008: https://www.gamedeveloper.com/pc/migs-valve-s-mitchell-on-creating-i-left-4-dead-i-s-filmic-visual-style
22. Thumbsticks, The Art of Firewatch, GDC 2015: https://www.thumbsticks.com/gdc-2015-the-art-of-firewatch
23. Game Developer, colour script of Beast Breaker, 29 April 2022: https://gamedeveloper.com/art/how-color-scripting-conveyed-the-emotional-arcs-of-beast-breaker
24. Godot 4.7 docs, Optimizing 3D: https://docs.godotengine.org/en/4.7/tutorials/performance/optimizing_3d_performance.html
25. (snippet, refused) itch.io devlog on the VHS filter: https://studio-ortica.itch.io/dark-reality/devlog/881592/the-vhs-filter-is-making-peoples-heads-explode
26. Godot 4.7 docs, Spatial shaders: https://docs.godotengine.org/en/4.7/tutorials/shaders/shader_reference/spatial_shader.html
27. Godot 4.7 docs, Standard Material 3D: https://docs.godotengine.org/en/4.7/tutorials/3d/standard_material_3d.html
28. Godot 4.7 docs, Pipeline compilations: https://docs.godotengine.org/en/4.7/tutorials/performance/pipeline_compilations.html
29. Godot 4.7 docs, Light3D: https://docs.godotengine.org/en/4.7/classes/class_light3d.html
30. Godot 4.7 docs, RenderingServer: https://docs.godotengine.org/en/4.7/classes/class_renderingserver.html
31. Godot 4.7 docs, Lights and shadows: https://docs.godotengine.org/en/4.7/tutorials/3d/lights_and_shadows.html
32. Godot 4.7 release page: https://godotengine.org/releases/4.7/
33. Godot 4.7 docs, AreaLight3D: https://docs.godotengine.org/en/4.7/classes/class_arealight3d.html
34. Godot 4.7 docs, Lightmaps: https://docs.godotengine.org/en/4.7/tutorials/3d/global_illumination/using_lightmap_gi.html
35. Godot 4.7 docs, Volumetric fog: https://docs.godotengine.org/en/4.7/tutorials/3d/volumetric_fog.html
36. Godot 4.7 docs, DrawableTexture2D: https://docs.godotengine.org/en/4.7/classes/class_drawabletexture2d.html
37. Godot 4.6 release page: https://godotengine.org/releases/4.6/
38. (snippet) Godot 4.7.2: https://godotengine.org/article/maintenance-release-godot-4-7-2/
39. Godot forum, broken projector in 4.8.dev7: https://forum.godotengine.org/t/projector-texture-gets-funky-and-broken-cant-use-it-on-a-spotlight/145226

The pages were read through a tool that sums them up, not word by word. Before quoting anyone in public, open the page again.
