# A06. Picture: light, materials, models, textures, post effects (audit of chapters 1 and 2)

**Коротко по-русски**
1. Основа хорошая: закат в городе, облачная ночь, корова на фоне неба, фермер, кровь, газеты и телефон уже выглядят как настоящая PS1-игра. Менять стиль не нужно.
2. Главная беда не в моделях, а в свете: фонари рисуют яркий конус в воздухе, но дорогу под собой почти не освещают. В большинстве кадров степи и двора фермы больше 90 % земли темнее 32 из 255.
3. Ни одна лампа на картах не отбрасывает тень. Свет проходит сквозь стены: по расчёту около 80 % света в туалете приходит из торгового зала, поэтому страшная сцена идёт в светлой комнате.
4. Внутри дома стены без единой лампы светлее, чем двор ночью (33 против 6 из 255): уличная подсветка заливает и комнаты, и подвал.
5. Дёшево выглядят: стекло «сеткой», одна ржавчина на всём, доски с волокном поперёк, плоское сено, отсутствие теней под предметами, старые коровы стада, плоский круг фонарика.
6. Первый шаг: общий «проход по свету» (таблица ламп, тени, темнота в помещениях, луч фонарика, настройка яркости). Это несколько дней работы и даёт больше, чем новые модели.

---

## 0. What I looked at and how sure I am

| Source | What |
|---|---|
| Code | `main` at 67033c4: all of `assets/shaders`, `game/rendering`, the three level scripts, `riverside_kit.gd`, `steppe_kit.gd`, `farmstead_kit.gd`, `farm_lights.gd`, `flashlight.gd`, `bike_lamp.gd`, `cow_reveal.gd`, `toilet_scare.gd`, `settings.gd`, `screen_mode.gd`, `main.gd`, `project.godot` |
| Pictures | About 40 frames at full size or in crops, about 130 more in contact sheets: `cap_town` (with playtest run `qa3`), `cap_steppe` (with `bot_whole`, `ride1`, `ride2`), `cap_farm`, `farmshots`, `cap_items`, `film`, `old/cap_dream`, `full/farm_solo3`, `full/net_farm_225738`, `old/qa` |
| Map data | I read the `.glb` files with a small script: lamp positions, texture sizes, texture density in pixels per metre, triangles, material types |
| Measured | Brightness of saved frames (0-255). "Ground" is the lower middle band of the frame |
| Calculated | Light on a surface, from the lamp numbers in the code and the engine's distance formula. The formula is from my memory of the engine source, and I did not run the engine. The frames agree with it |

**Limits.**
- I did not start the game. Everything is judged from still frames of 22-25 December. The rendering code did not change after them in a way that affects the picture (checked in `git log`).
- `farmshots` were taken with a tool lamp that is wider than the player's torch. I used them for textures and rooms only, not for the torch.
- The basement and tunnels exist only as the artist's previews of the older map. I found no current game frame of them.
- `old/qa` shows the older sky. I used it only for the farmer's shape.
- Playtest frames are 960x540, so 640x360 is blown up 1.5 times. The faint grid in them comes from that, not from the game at 1080p.

---

## 1. What already looks good (keep it)

1. **Town sunset.** The painted sky, violet haze and dark poplars make a real picture. Best frame of the game.
2. **Cloudy night sky** over steppe and farm: strong mood, right palette, the moon stays behind the clouds.
3. **The cow above the corn** (`ride1`, `ride2`): a red shape on a blue sky reads at once.
4. **The farmer's shape:** hat, long neck, 3.2 m, lantern. Reads from far.
5. **Arman's yellow jacket** is a perfect guide mark in every dark scene.
6. **Shop shelves:** many separate goods with own labels, coloured neon spill on the ceiling. A living place.
7. **Papers, diary, phone screen, camcorder view and night mode:** consistent, period-correct.
8. **Dreams** have the strongest colour script: brown bridge, yellow corridor, violet field, red nightmare.
9. **Vertex snapping and texture warp are well tuned.** They fade out near the camera and are capped (`psx_lit.gdshader:42-49, 59-75`). Leave the default as it is.
10. **Ground overlays with dithered edges** (`ground_blend.gdshader`) and the river shader are better than the genre usually has.
11. **Gore in the cowshed and barn:** clear shapes, not too much of it.

---

## 2. The numbers behind the verdict

### 2.1 Brightness of night frames

| Frame | Sky | Ground | Ground pixels under 32/255 |
|---|---|---|---|
| Town, evening ride | 97 | 48 | 23 % |
| Station road, night | 62 | 25 | 73 % |
| After the bridge | 63 | 21 | 85 % |
| Steppe road, start | 44 | 18 | 96 % |
| Steppe road, middle | 36 | 16 | 99 % |
| By the bikes, fog closed | 8 | 7 | 100 % |
| Herd | 38 | 19 | 97 % |
| Corn | 37 | 12 | 100 % |
| Farm yard, by the washing | 26 | 15 | 91 % |

The picture has 32 steps per colour, one step is about 8. A night ground between 5 and 33 uses **one to four steps**. All the texture work there turns into dither noise.

### 2.2 What the lamps give to the ground (calculated)

| Lamp | Energy, range | Height | Light on the ground | Dark asphalt shows as |
|---|---|---|---|---|
| Street lamp, town and station | 2.5, 16 m | 8.8 m | 0.23 | 22, 10, 2 |
| Street lamp, steppe | 2.5, 16 m | 6.7 m | 0.35 | 29, 14, 2 |
| Canopy lamp, station | 1.6, 9 m | 4.7 m | 0.29 | 17, 20, 12 |
| Bulb in house or barn | 0.7, 4.5 m | 2.6 m | 0.21 | 22, 12, 3 |
| Torch at 1 m | 4.0, 18 m | - | 4.0 | burnt white on plaster |
| Torch at 8 m | 4.0, 18 m | - | 0.46 | dim |

### 2.3 Texture density (pixels per metre)

| Surface | px/m | Surface | px/m |
|---|---|---|---|
| Station canopy | 7 | Farmhouse walls | 43 |
| Cars | 15-18 | Shop floor and outer wall | 32 |
| Farm field, asphalt | 21 | Barn planks | 99 |
| Farm yard mud | 32 | People | 150-170 |
| Town ground, paths | 56-64 | Goods on shelves | 196-227 |
| Herd cow | 60 | Timur | 278 |
| Zorka | 91 | Rusty fence iron | 689 |

Inside the shop alone it goes from 32 to 256. Items held at the face (phone about 2190, lighter about 2050) may be finer: that is a close-up.

### 2.4 Speed in the playtest logs (developer's laptop, 640x360 picture)

| Place | Frames per second, median | Draw calls, median |
|---|---|---|
| Town | 107-118 | 1355-1385 |
| Shop | 120 | 792 |
| Steppe | 120-220 | 186-540 |
| Farm, solo run of 23 December | 387 | 320 |
| Farm, two copies on one PC | 122 | 1381 |

Video memory is 1.3-1.4 GB, of which textures are only 131-158 MB. I could not find out what the rest is. It should be checked before release for weak PCs.

---

## 3. Problems, ranked by how much they hurt the feeling

Cost: S under a day of Claude work, M 1-3 days, L a week or more.

### G01. Night ground is crushed to black under a bright sky
- **Player sees:** a beautiful sky and a black lower half. The eye goes up, not to the road. On an average screen in a lit room the steppe, corn and yard are simply black.
- **Cause:** the cloudy night gives a weak even light (`sky_rig.gd:106`), the ground textures are dark, the picture is cut to 32 even steps (`psx_post.gdshader:25`), and the vignette takes about a third more at the bottom centre and up to half in the corners (`psx_post.gdshader:32-33`, `settings.gd:205`). The settings menu has no brightness row (`settings_menu.gd:13-33`).
- **Fix:** (a) a brightness row with a "make the mark barely visible" picture on first start; (b) finer steps in the dark: quantise on a square-root curve; (c) lower the sky to about 70 % at night and lift ground ambient so the ground median is 18-30; (d) vignette 0.3 to 0.18. The torch must still matter: this shows shapes, not details.
- **Cost:** S. **Owner:** yes, how dark it should be is his taste (he chose on 19 December that the moon does not light the land; this fix does not use the moon).

### G02. Street lamps glow in the air and leave the road black
- **Player sees:** orange cones hanging in the sky, no pool of light under them. Light does not mean safety or a goal.
- **Cause:** `riverside_kit.gd:94-95, 246-252` (energy 2.5 at 7-9 m). The drawn cone (`map_dress.gd:95-113`) is separate from the real light. Real light fades at 70-85 m (`riverside_kit.gd:85-86`), the cone is seen to 110 m and the halo to 250 m (`map_dress.gd:14-15`).
- **Fix:** energy 6-9 with distance falloff 0.6: asphalt under a lamp becomes about 60-75/255 instead of 22 (calculated). Add a cheap dithered pool of light on the ground that is visible as far as the cone. One table of lamp types instead of numbers in code.
- **Cost:** S.

### G03. No map lamp casts a shadow, light goes through walls
- **Player sees:** the toilet is bright during the scare although "the bulb hardly glows"; pink neon lies on a wall in another room; the farmer's lantern shines through walls and floors.
- **Cause:** `riverside_kit.gd:223-266` never turns shadows on; same for `farm_lights.gd:52-62`, `farmstead_farmer.gd:260-265`, `bike_lamp.gd:56-63`. Calculated for the middle of the toilet: bulb 0.24, four hall lamps through the wall 0.90, so **79 % of the light is a leak**. The toilet frame measures 81-93/255.
- **Fix:** (a) shadows on the farmer's lantern always; (b) shadows on the nearest 2-3 lamps, chosen by distance, off on Low; (c) indoor lamps get a room mask so they cannot light the next room. Test with the toilet: only bulb, window and camcorder light.
- **Cost:** M.

### G04. Rooms glow blue with no lamp
- **Player sees:** in the farmhouse the walls outside the torch beam are a flat blue-grey. Going inside is not entering the dark.
- **Cause:** one outdoor ambient for the whole level (`sky_rig.gd:139, 255-257`). Nothing in the chapter 2 code changes it for the house, sheds, basement or tunnels (searched). Measured: house wall 33, ceiling 35, yard ground 6.
- **Fix:** one interior box per building (an interior reflection probe with its own ambient colour, or a zone script): house 8-10/255 cold green, cowshed warm brown, slaughterhouse grey, basement and tunnels almost black. The artist's own previews have exactly this black.
- **Cost:** M (boxes for about 12 places). Test first that the probe affects our shader.

### G05. The first meeting with the monster is tiny
- **Player sees:** in the big reveal the cow is about 35 pixels high in a 640x360 picture. When she has grown, head and body are about 22 pixels wide. The face, the best part, is not seen. A broken guardrail stands in front.
- **Cause:** she stands thirty metres off and the view narrows only to 25 degrees (`cow_reveal.gd:20-24`). The stage lamp gives about 0.8 on the ground (`cow_reveal.gd:26-28`).
- **Fix:** view 11-13 degrees or stand at 14-16 m; one cut to her head under the lamp while the claws come out; lamp energy 12-16 with a shadow; clean foreground; dark figure first, then light. Take part in the cutscene plan.
- **Cost:** M.

### G06. The torch is a flat white disc
- **Player sees:** a hard round spot with equal light inside. Near plaster is burnt white, 8 m away it is weak. No beam, no dust. This is on screen for most of chapter 2.
- **Cause:** plain spot light, energy 4.0, default falloff (`player.tscn:72-79`, `flashlight.gd:32-34`), and a linear picture that clips (`sky_rig.gd:142`). `Vfx.dust` exists (`vfx.gd:78`) but only an old level uses it.
- **Fix:** energy 1.6 with falloff 0.5 keeps the same light at 8 m and removes the burn at 1 m (calculated); a 64 px beam picture with hot centre, ring and dirt, different for the three makes; a faint dithered cone and 20-30 dust specks inside it indoors; the spot lags a little behind the head.
- **Cost:** S-M. Same recipe for bike lamp, camcorder light and truck headlights.

### G07. Things do not stand on the ground
- **Player sees:** bikes, bench, couple, cows, tables and buckets look pasted on.
- **Cause:** no ambient occlusion (nothing turns it on), no lamp shadows, the night sun is 0.07 so its shadow is invisible (`sky_rig.gd:23, 106`), no blob shadows. The maps have almost no baked shading: of 1857 surfaces in three maps one has varying vertex colour.
- **Fix:** (a) turn on SSAO, radius about 0.7 m, cheap at 640x360: one test evening; (b) dithered blob shadow under people, bikes, cows, dropped items; (c) later bake corner darkness into vertex colours in Blender: `psx_lit` already reads them (`psx_lit.gdshader:79-81`) and it is the true PS1 way.
- **Cost:** (a) S, (b) S, (c) M per map.

### G08. The fog at the tree is a black screen
- **Player sees:** while mending bikes and waiting for the scream: text on black. It reads as "too dark", not as "fog".
- **Cause:** fog colours of 7-9/255 on purpose (`road_fog.gd:21`), sight down to 6.5 m (`:18`). Measured: 100 % of the ground under 32.
- **Fix:** keep the distance, lift the thick fog to about 22-28/255 grey-blue and let torch and bike lamps light the drifting rags near the player. Then a shape can appear and vanish in it. Light the bike being mended: the hands and tape are the scene.
- **Cost:** S. **Owner:** yes, he asked for dark fog.

### G09. Hands and held things stretch at the edges
- **Player sees:** the phone on the left or a sleeve becomes huge and skewed.
- **Cause:** 75 degrees is the vertical angle (`settings.gd:33`, `camera_feel.gd:68`), so the horizontal one is **107.5 degrees**. At 80 % of the way to the side things are stretched about 1.5 times sideways. Hands use the same camera, there is no own angle for them (searched).
- **Fix:** draw first-person hands and items with their own angle of about 50 degrees (a vertex step in the hand material), keep held things within the middle 60 % of the width, default view angle 65. Details belong to the hands audit.
- **Cost:** M.

### G10. Glass looks like wire mesh
- **Player sees:** shop windows, fridge doors and the freezer are covered with a crawling chequerboard. Goods behind it cannot be read.
- **Cause:** `mat_azs_glass` is a cut-out texture with 44 % holes in a chequer pattern. At 640x360 it makes moire.
- **Fix:** real see-through film at 12-18 % with the diagonal glare kept, or a screen-aligned dither with few dots. The glass of the farm is not a chequer, leave it.
- **Cost:** S.

### G11. The station is not an island of light
- **Player sees:** the only safe lit place of the night has a dark mud yard. The lit shop throws no light outside.
- **Cause:** canopy lamps give 0.29 on the ground (`riverside_kit.gd:239-244`), measured 25/255 under the roof; the yard is one dark asphalt texture; no light from the windows.
- **Fix:** canopy lamps as downward spots with 4-5 times the light; warm window light on the ground in front of the shop; concrete slabs, oil stains and worn lines under the canopy. Target 80-110/255 under the roof.
- **Cost:** S-M.

### G12. One rust and one spot pattern on everything
- **Player sees:** brown camouflage boards in the shop windows, a camouflage till, spotted fridge, bath and stove, orange noise on barrels, cages and cabinets.
- **Cause:** `mat_fh_iron` and `mat_azs_neon_back` are the same picture, used for the till, fridge frames, vending machines, lamp shade and the backs of ten neon signs. `mat_fh_enamel` is even random spots. Damage does not follow edges.
- **Fix:** six new 128 px textures: black plastic, painted sign back with a frame, clean dark metal, enamel with chips only at edges, rust that runs down from edges, galvanised metal. Swap by material name in `map_dress.gd`, no change to the friend's maps.
- **Cost:** M.

### G13. Wood grain runs across the planks, floors look like brick
- **Player sees:** barn, crates, benches and hayloft look like woven cloth; the house floor reads as brick.
- **Cause:** `mat_wood_planks`: vertical planks, horizontal grain. It covers 3253 m2 of the farm. `mat_fh_floor`: thick black gaps and short red pieces.
- **Fix:** redraw two textures: grain along the plank, 3 plank tones, thin gaps, nails at the ends.
- **Cost:** S.

### G14. Hay is a flat yellow carpet
- **Player sees:** yellow rectangles with sharp edges on floors, boxes in the hayloft, a smooth cone in the silo.
- **Cause:** `mat_hay` is noise on flat planes (3485 m2), no straw at the edges.
- **Fix:** ragged cut-out edge (the shader `ground_blend` can do it), straw cards along edges and on bales, a readable bale texture (`mat_hangar_bale` is a good start).
- **Cost:** M.

### G15. The herd looks like hippos
- **Player sees:** blue-grey lumps with short legs. The herd is where she lands and tears them, so it is a key scene.
- **Cause:** old prototype models, 504 triangles, one 9.5 m2 body at 60 px/m (`herd_cow.gd:120-125`), no shadow.
- **Fix:** make the herd from the good Zorka quadruped (2340 triangles, same rig): 3 coats, no wounds, simple idle.
- **Cost:** M.

### G16. Fairy-tale moon and stars at the station
- **Player sees:** a crescent about thirty degrees wide and star shapes as big as a house over a grounded 2006 petrol station. The sky measures 62 and the ground 25.
- **Cause:** pictures `sky_2_night_stars` and `sky_stars` (`sky_rig.gd:94-96`). It is the map friend's art.
- **Fix:** keep the painting, reduce the moon to a third, keep small stars and at most three big ones, dim to 70 %. Use the full fairy sky in the dream of the field, where it is right and frightening.
- **Cost:** S. **Owner:** yes.

### G17. Textures sparkle in the distance
- **Player sees:** paving, bricks, wallpaper, corn and wire crawl while moving. (Judged from still frames and code: in motion not seen.)
- **Cause:** `psx_lit.gdshader:25` and `psx_foliage.gdshader:14` use `filter_nearest` without mipmaps, although 705 of 834 textures are imported with them and `ART_AUDIO.md` asks for nearest-mipmap.
- **Fix:** `filter_nearest_mipmap` with a small negative bias in both shaders. Compare a 5 s ride before and after.
- **Cost:** S.

### G18. The town is empty behind the windows
- **Player sees:** large grey blocks at sunset with only a few lit windows.
- **Cause:** facades are one tiled texture at 5-22 px/m; `mat_window_lit_emissive` is used in few places.
- **Fix:** 15-25 % lit windows in 3 warm tones on the near and middle rows, some switching on during the ride; two balconies with washing; smoke.
- **Cost:** S-M.

### G19. Timur is from another game
- **Player sees:** next to the others he is sharper, more faceted and more detailed.
- **Cause:** two 941x1672 textures and 6852 triangles against one 256x256 and about 2600 for the rest (`player.gd:60`). He also has the old simple skeleton (`CHARACTER_AUDIT.md:40`).
- **Fix:** rebuild him on the common body like p2-p4 with a 256 px atlas.
- **Cost:** M-L.

### G20. Ground is one noise from edge to edge
- **Player sees:** sand, grass and mud of one middle tone. No clear path, no resting place for the eye.
- **Cause:** strong small contrast in tiles (`mat_ground_grass_dry`, `mat_field_stubble`, `mat_hay`), 21-32 px/m on the farm.
- **Fix:** lower the contrast inside ground tiles by about 40 %, add big soft light and dark patches (vertex colours), lighten trodden paths. Farm yard and asphalt to 64 px/m.
- **Cost:** M.

### G21. Order of the last effects
- **Player sees:** slightly dirty gradients; during the reveal the sky turns into a coarse chequerboard.
- **Cause:** the picture is cut to 32 steps first, then graded and darkened (`psx_post.gdshader:22-33`), so the result is no longer 32 steps. The sky has its own dither fixed to its own pixels (`sky_psx.gdshaderinc:119`), which grows about three times when the view narrows.
- **Fix:** grade, vignette, then steps and dither last; sky without its own dither when the view is narrow.
- **Cost:** S.

### G22. Quality presets do little
- **Player sees:** Medium and High are the same. Low has uneven pixels.
- **Cause:** only "Low or not" is checked (`settings.gd:224-235`, `flashlight.gd:102`). Low divides 1280 by 3. `SkyRig` always turns fog on (`sky_rig.gd:143`). Windows of 1366x768 and 1600x900 also give uneven pixels (`screen_mode.gd:12-15`).
- **Fix:** Low: even pixels, no lamp shadows, no SSAO, shorter view. Medium: 1 lamp shadow. High: 3 lamp shadows and beam dust. Needed before G03 and G07 ship.
- **Cost:** S.

### G23. Monster light has no source
- **Player sees:** the cow glows red, the ground under her stays black.
- **Cause:** lights that touch only the figure (`figure_light.gd`, `cow_reveal.gd:79-88`, `steppe_chase.gd:80`, `field_ride.gd:39`).
- **Fix:** keep the trick at half strength, add a real source: lamp, headlight, a pale rim from the bright cloud; let a little red fall on the corn round her.
- **Cost:** S.

### G24. The main menu is a black page
- **Player sees:** the first picture of the game is a grey list on black.
- **Fix:** a live scene behind the menu: the station at night, a lamp blinking, the dog asleep. `ART_AUDIO.md` section 6 already planned one.
- **Cost:** S-M.

---

## 4. Per location: the 2-3 changes that lift it most

| Place | How it looks now | Do this |
|---|---|---|
| **Town** | Best place of the game. Empty windows, floating bench and bikes, noisy ground | 1. Lit windows that switch on. 2. Contact shadows under bikes, bench, people. 3. Calm sand and grass, lighter path |
| **Station outside** | Dark mud around a shop that gives no light | 1. Strong canopy light with shadows. 2. Window light on the ground, concrete with stains. 3. Smaller moon and stars |
| **Shop** | Rich shelves; spoiled by mesh glass and camouflage boards | 1. New glass. 2. New black plastic and sign backs. 3. Shadows from two ceiling lamps, one lamp dead over the back shelf |
| **Toilet** | Bright and clean, no fear | 1. No light from the hall. 2. Weak swinging bulb with a shadow, so the limbs throw shadows on the tiles. 3. Darker lower wall, finer tile lines, dirt round the bowl |
| **Bridge** | Good graffiti, but the deck is black on black and the edge is not readable | 1. Working lamp at the entrance and cold light from the water. 2. Pale broken edge and rods so one sees where to step. 3. Dust and falling crumbs lit by Arman's light |
| **Steppe road** | Great sky, black road, cones without pools | 1. Real pools under the lamps, darkness between them: a rhythm. 2. Lamps die one by one towards the tree. 3. Lighter road edge and marking |
| **Tree** | Black fog, evidence lies in the dark | 1. Fog visible as fog. 2. One clear composition: tree, lamp of the fallen camera, blood, bushes. 3. The camera beam with dust, the strongest light there |
| **Corn** | Cow reads well, corn is a black wall | 1. Bike beam with dust and lit leaves near the path. 2. Pale tips of the corn from the clouds. 3. Paths a tone lighter than the corn |
| **Farm yard** | Moody, but the ground is a black hole | 1. Two working yard lamps with pools and shadows. 2. Pale paths between buildings. 3. One landmark light per building, each its own colour |
| **House** | Best rooms of the farm: wallpaper, stove, table. Blue glow, brick floor | 1. Dark interior. 2. New floor and enamel. 3. One warm lamp per floor with a shadow, moonlight squares under windows |
| **Cowshed** | Strong long view, Arman's place works | 1. Swinging bulb over the pen as the only light. 2. Straw with ragged edges. 3. Fewer equal rails in the far half |
| **Hayloft** | The weakest place: yellow boxes | 1. Real bales and loose straw. 2. Light through gaps in boards. 3. Dust in the air |
| **Garage** | Good truck, flat brick box | 1. One lamp over the bonnet with a shadow. 2. Tools and oil on the wall and floor. 3. Its going out must change the whole room |
| **Slaughterhouse** | Good carcass and hooks, empty grey walls | 1. Cold tube light with flicker, hook shadows on the wall. 2. Wet floor: a pale streak under the light. 3. Tiles to shoulder height |
| **Basement** | Not seen in the current build | 1. Near-black ambient. 2. One bulb by the cages, bar shadows on the floor. 3. The farmer seen first as a shadow |
| **Tunnels** | Not seen in the current build. In the preview the wooden frames make a good rhythm | 1. Near-black ambient. 2. The farmer's light bending round corners as a warning. 3. A pale mark at every fork |
| **Dreams** | Strong colour; corridor wallpaper flickers, field dream uses the same moon as the station | 1. Mipmaps (G17). 2. Keep the fairy sky only here. 3. Blob shadow under the figures |

---

## 5. Colour script (proposal, one line per place)

| Part | Main colours | One accent | Darkest / lightest ground |
|---|---|---|---|
| Town | rose, violet, ochre | yellow jacket, lamp amber | 40 / 110 |
| Station | deep blue | shop neon red and pink | 20 / 110 under the roof |
| Bridge | blue and grey | graffiti | 18 / 70 |
| Steppe | blue-black | sodium orange pools | 14 / 75 |
| Tree | grey-blue fog | camera light, blood | 16 / 60 |
| Corn | blue-green | her red, lantern orange | 14 / 55 |
| Farm yard | cold grey-green | kerosene orange | 12 / 70 |
| House | dirty cream, teal | bulb yellow | 8 / 120 in the beam |
| Under the ground | brown-black | his lantern | 3 / 90 in the beam |

It can live in `SkyRig.Look` plus three numbers for `psx_post` (shadow tint, light tint, strength). Today one grade is used everywhere (`psx_post.gdshader:10-11`).

---

## 6. Order of work

| Step | What | Problems | Cost |
|---|---|---|---|
| 1 | Test tool: 20 fixed camera points, frames before and after, brightness table | all | S |
| 2 | Lamp table, pools, torch beam, brightness setting, post order, mipmaps | G01, G02, G06, G17, G21 | M |
| 3 | Presets, lamp shadows, room darkness, SSAO, blob shadows | G22, G03, G04, G07 | M |
| 4 | Texture swap by name: glass, iron, enamel, planks, floor | G10, G12, G13 | M |
| 5 | Reveal and tree scene light, together with the cutscene plan | G05, G08, G23 | M |
| 6 | Station ground and light, town windows, menu scene | G11, G18, G24 | M |
| 7 | Hay, herd, ground tiles, Timur | G14, G15, G19, G20 | L |

**Goals for step 1** (my proposal, to be tuned by eye):
- open night ground: median 18-30;
- under a lamp: 60-90;
- unlit room: 6-12;
- torch at 1 m: less than 5 % of the spot above 250;
- the monster's head in the reveal: at least 60 pixels high.

---

## 7. Where the older documents are out of date

- `ART_AUDIO.md` section 2: volumetric fog, SSAO, film grain, LUT, AgX tonemap and three resolutions are not in the game. The code has depth fog, linear tonemap and one fixed grade.
- `ART_AUDIO.md`: nearest-mipmap was decided, the main shader does not do it (G17).
- `GENRE_ANALYSIS.md:102` says the look is already on target. The filters are; the light is not.
- `GENRE_ANALYSIS.md:168` says fog colour is not tied to the time of day. Since map set v23 it is (`sky_rig.gd:89-107`).
- `STORY_BIBLE.md` section 2 dresses the farmer in a quilted jacket. The model has a bare chest and shorts. The model is stronger: change the text.

---

## 8. Optional questions for the owner

1. **How dark?** Shapes just visible without a torch (my advice), or black as now?
2. **Fog at the tree:** may it become dark grey instead of black?
3. **Moon and stars at the station:** may I make them smaller and keep the big ones for the dream?

## 9. Not checked

- The picture in motion: sparkle, snapping, lamp flicker, sky seams.
- Basement, tunnels, the gaunt farmer, the truck finale, the cow and farmer fight in the current build.
- Whether SSAO and interior probes work well with our shader, and what lamp shadows cost on a weak PC.
- Why video memory is 1.3-1.4 GB.
- The picture on a real monitor in a lit room, and on the Low preset.
