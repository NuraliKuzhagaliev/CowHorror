# CowHorror — Art and Audio

Version 1.0 · 2026-12-10 · The research behind this file is in `research/02_ps1_visuals.md` and `research/05_assets_licenses.md`. Every third-party asset gets a row in the license table in `RISKS_BUDGET.md` **before** it goes into the project.

---

## 1. Visual pillars

1. **PS1 bones, modern light.** Low-poly shapes, small pixelated textures, vertex jitter and dithering, combined with real dynamic flashlight shadows, volumetric fog and soft light shafts.
2. **You see little.** Darkness, fog, low resolution and a narrow flashlight beam. Fear lives in what you can't see.
3. **Grounded 2006 steppe.** Dust, rust, whitewash, faded paint, sodium lamps, CRT glow. Real and ordinary until it isn't.
4. **Readable monsters.** Silhouettes first. The cow's horns and bell and the farmer's height and long arms read from 20 m away in fog.
5. **We copy nothing.** References are for mood only. Every model and texture is our own or restyled from licensed sources.

---

## 2. Rendering pipeline (how the "look" is built)

| Part | Decision |
|---|---|
| Renderer | Forward+ (needed for volumetric fog). New Windows projects default to Direct3D 12. We keep it, but test the Steam overlay early and switch to Vulkan if the overlay misbehaves. |
| Low resolution | **The 3D world renders inside a `SubViewport`** shown through a `SubViewportContainer` with `stretch = true` and an integer `stretch_shrink`. The texture filter is Nearest, so pixels stay square and sharp. **The UI is drawn outside it at full resolution**, so text stays crisp. |
| Resolution presets | Crunchy 480×270 · **Classic 640×360 (default)** · Clean 960×540. 360 rows scale by whole numbers to 720p, 1080p, 1440p and 4K. |
| Master material | One shader, `psx_lit.gdshader`, for almost every surface: vertex snapping (jitter), UV-only affine warp, nearest-mipmap texture filter, per-pixel lighting (**not** Godot's vertex lighting, because flashlight shadows don't work with it in Forward+). Snapping is skipped in the shadow pass (to be tested). |
| Global shader settings | `psx_snap_grid` = vec2(320, 180) (0 = off) · `psx_affine_strength` = 0.6 · both controlled by the settings menu |
| Post-processing (2D, after tonemapping) | 4×4 Bayer dither with 31 levels per channel, aligned to the low-res pixels · film grain 0.04 · vignette 0.3 · chromatic aberration at most 1 low-res pixel (off by default) · no lens distortion |
| Anti-aliasing | **All off** (TAA, FSR2, FXAA and SMAA all fight the pixel look) |
| Tonemap and grade | Filmic or AgX plus a 3D LUT for a dusty steppe grade. Glow only on emissive or bright highlights. SSAO at half size (optional). No SSIL. |
| Fog | Volumetric fog: density 0.03–0.05, length 40–64 m, grey-ochre albedo, slight emission so shadows aren't pure black, temporal reprojection 0.7–0.8 (less flashlight ghosting). Fallback without volumetric fog: depth fog (begin 8 m, end 45 m) + height fog. |
| Draw distance | Camera far plane 60 m outdoors and 30 m indoors, plus per-object visibility ranges |
| Shadows | Flashlights = `SpotLight3D` with shadows. Few omni lights, and shadowed ones use Dual Paraboloid. Shadow atlas 2048 (Low) / 4096 (High). Set Normal Bias first. |
| Physics interpolation | On, for smooth motion at any frame rate |

**Settings menu: graphics** (all [MUST])
- Resolution preset, window mode, VSync, FPS cap.
- Fog quality: Off (depth fog only) / Low (48×48) / Medium (64×64) / High (96×96).
- Shadow quality, SSAO on/off, glow on/off.
- **Vertex jitter** 0 / 50 / 100%, **affine warp** on/off, **dither** on/off, grain, vignette, chromatic aberration.
- A **"Clean" preset** that turns off every retro filter, for players sensitive to motion or patterns.

---

## 3. Palette

A shared palette of 16–32 colours per texture, with no pure black and no pure white. Hex values are a starting point, made into a Krita palette file in Stage 6.

| Name | Hex | Used for |
|---|---|---|
| Dust ochre | `#A8874F` | Dirt roads, dry ground |
| Dry grass | `#8C8248` | Steppe grass, hay |
| Dust olive | `#6E6B45` | Shrubs, tarps, uniforms |
| Rust | `#7A3E22` | Machinery, roofs, gates |
| Whitewash | `#C9C1AE` | Walls, police post, cowshed |
| Faded police blue | `#3E5A78` | Police stripe, car, signs |
| Sodium lamp orange | `#D9893A` | Yard lamps, village lights |
| Sick fluorescent | `#A6B88C` | Police post and cellar tubes |
| Night navy | `#141A24` | The darkest sky and shadows |
| Cow hide black | `#1C1714` | Zorka, the herd |
| Bruise purple | `#4A3A4F` | The farmer's skin shadows, the night horizon |
| Pale flesh | `#B79E8C` | The farmer's skin |
| Old blood | `#4E0E10` | Dried blood, stains |
| Fresh blood | `#8E1A16` | Wet blood (sparingly) |
| Sunset amber | `#E0A15A` | The Ch1 sky only |

---

## 4. Asset specifications

### 4.1 Texture sizes

| Asset type | Size | Notes |
|---|---|---|
| Small props | 64×64 | |
| Tiling environment (walls, ground, wood) | 128×128 | About 64 pixels per metre |
| Unique large surfaces (barn wall set, police desk set, car) | 256×256 | |
| Player characters (each) | 256×256 atlas | About 96–128 pixels per metre |
| Zorka | 256×256 atlas | |
| The farmer | 256×256, maximum 512×512 | |
| UI and notebook | Full resolution | UI is outside the low-res view |

- **Import settings in Godot:** Lossless, mipmaps on, filter Nearest Mipmap. VRAM compression **off**.
- In Krita, scale with Nearest Neighbour and reduce colours with Filter > Map > Palettize.

### 4.2 Triangle budgets (style targets, not hardware limits)

| Asset | Triangles |
|---|---|
| First-person arms | 300–800 |
| Player character (seen by teammates) | 800–1,500 |
| Arman | 800–1,500 |
| Zorka | 800–2,000 |
| The farmer | 1,500–3,000 |
| A herd cow | 400–800 |
| Small prop | 20–200 |
| Furniture, machinery, vehicles | 200–1,500 |
| Room shell | 500–2,000 |
| Barn exterior | 1,000–3,000 |

### 4.3 Blender → Godot workflow (step by step comes in `ROADMAP.md` Stage 0)

1. Blender scale: 1 unit = 1 metre; apply all transforms; −Y forward is fine (Godot converts glTF).
2. Name objects clearly (English snake_case; prefixes `barn_` for building modules and `prop_` for props). A separate simple collision mesh gets the suffix `-colonly`, and Godot turns it into invisible collision (`-col` instead adds collision to a visible mesh).
2a. **Modular kits use a 2 m grid.** Wall and floor pivots sit at the bottom-left corner; props have their pivot at the bottom centre. Moving parts (doors, lids, dials) are separate objects with the pivot on the hinge or axis. The full external-artist brief is in `docs/briefs/barn_kit_brief_ru.md`.
3. Export `.glb` into `res://assets/models/<category>/` (or save the `.blend` there and let Godot import it).
4. In Godot's import dock: Extract Textures, set them to Lossless + mipmaps, and use a post-import script that swaps materials for our `psx_lit` material.

### 4.4 Restyling free assets to the PS1 look

- **Poly Haven / ambientCG textures:** take the 1k albedo, multiply the AO into it, scale down to 64–128 px, palettize to 16–32 colours. Drop the normal and roughness maps.
- **Quaternius / Kenney models** are already low-poly but too clean:
  - give them 64–128 px grime textures painted in Krita, or vertex colours;
  - break up straight edges by moving a few vertices.
- **Dense models:** reduce with Blender's Decimate modifier, then check the UVs.

---

## 5. Lighting by chapter

| Chapter | Light setup |
|---|---|
| 1 | Low amber sunset sun → blue dusk → night with a moonless starfield, meteors and a campfire (warm, flickering) |
| 2 | Night outside. Inside: fluorescent tubes (sick green-white), one buzzing tube that flickers, desk lamp pools. A power cut = flashlights only. |
| 3 | Night: bike dynamo lamps, a distant sodium glow from the farm, moon behind clouds, dense fog in the canal |
| 4 | Barn: almost dark, light only through gaps in the boards and from flashlights. House: a TV glow and one bare bulb. **After power on:** harsh floodlights in the yard (hard shadows, but deep dark between them), and a red alarm lamp. Cellar: flickering bare bulbs. |
| 5 | Yard floodlights, car headlights, the burning barn (if chosen), then a pre-dawn blue that warms to sunrise in the endings |

---

## 6. UI direction

- **Diegetic first.** There is no health bar, minimap or markers. Objectives live in a handwritten **notebook** (Tab). Notes open in a **reader** (paper texture with clean text in the player's language). The **phone** shows the time and "No network".
- **Always on screen:** a centre dot (can be turned off), interaction prompts, the item in hand (small icon bottom-right, fades out), subtitles, voice-talk icons, and teammate name tags within 10 m when you look at them (can be turned off).
- **Menus:**
  - The main menu is a live 3D scene: the windbreak at night with meteors and a campfire. Its menu text looks typed on a cassette label or form, which is "2000s paper".
  - Lobby: 4 character cards with portraits.
- **Fonts** (all must support Cyrillic; checked in Stage 0):

| Use | Candidate | License |
|---|---|---|
| Typed documents | PT Mono | OFL |
| UI | PT Sans | OFL |
| Notebook handwriting | Caveat | OFL |

  Each font's `OFL.txt` ships with the game.
- **Accessibility:**
  - Subtitles on by default, with 3 sizes and a background box.
  - Text contrast at least 4.5:1.
  - Hints on/off.
  - The "Clean" visual preset.
  - Head-bob and shake options.

---

## 7. Model list (what to build or get)

Source key: **CC0** = no credit needed · **CC BY** = credit in the game's credits · **Own** = we make it.

| # | Model | Plan / source | License | Notes |
|---|---|---|---|---|
| M1 | Player characters ×4 | MPFB2 (MakeHuman for Blender) bodies → clothes in Blender → **Mixamo** auto-rig | MPFB core CC0; Mixamo royalty-free | Alternative: Quaternius Universal Base Characters (CC0) |
| M2 | Arman | Same pipeline as M1 | as M1 | |
| M3 | First-person arms | drillimpact "PSX First Person Arms" | CC0 | Retexture the sleeves for each character |
| M4 | Zorka | Quaternius Ultimate Animated Animal Pack: cow or bull → reshaped in Edit Mode (bigger, bony, broken horn, bell). Keep the skeleton. | CC0 (check the pack's .txt: some Quaternius packs use QAL) | Repaint at 256 px: blood-matted hide |
| M5 | Herd cows | The same Quaternius cow, 2–3 colour variants | CC0 | |
| M6 | The farmer | MPFB2 body scaled to 2.5 m, sculpted bulk, removed features → Mixamo auto-rig | CC0 base; Own | The hardest model; Stage 10 |
| M7 | Bicycles ×5 | Poly Pizza "Bike" (Zsky) or "old bike" (Aeron Quick) → split wheels and pedals | CC BY | Or model our own (a simple low-poly bike) |
| M8 | Police car (old boxy sedan) | GGBot "PSX Style Cars" (police variant) | CC0 | Already PS1-style, 128 px |
| M9 | Cattle truck (ending A) | GGBot step van or Kenney Car Kit, modified | CC0 | |
| M10 | Tractor | Poly Pizza "Tractor" (Poly by Google) | CC BY 3.0 | |
| M11 | Combine harvester | Own (boxes and cylinders) | Own | No free one exists |
| M12 | Farm buildings (barn, silo, sheds, water tower) | Quaternius Farm Buildings as a base + own modular barn kit | CC0 + Own | The barn interior is our own (Ch4 is the main level) |
| M13 | Police post | Own modular walls + Kenney Furniture Kit + Quaternius interior packs | CC0 + Own | |
| M14 | Farmhouse | Own shell + Quaternius / Kenney furniture | CC0 + Own | |
| M15 | 2000s props (button phone, flip phone, CRT TV, cassette logger, radio, walkie-talkies) | Kenney "Television Vintage"; Retro Horror Item Kit (radio, flashlight); the rest own | CC0 + Own | Phones are simple own models |
| M16 | Flare pistol, flares, firecrackers, fuses, fuel canister, car battery, spark plug, wrench, wire cutters, keys | Own (small and simple) + Retro Horror Item Kit | CC0 + Own | |
| M17 | Gore props (bagged meat, remains, blood decals, hooks) | Own | Own | No CC0 3D gore exists |
| M18 | Steppe nature (grass cards, sunflowers, poplars, reeds) | Own (low-poly cards) + Quaternius nature packs | CC0 + Own | |
| M19 | Terrain and road meshes | Own in Godot / Blender | Own | |
| M20 | Evidence items E1–E7 | Own | Own | |

**Textures:** Poly Haven (`dry_ground_01`, `dry_mud_field_001`, `mud_cracked_dry_03`, `brown_mud_dry`, `gravel_road`, `grass_path_2`) and ambientCG, all CC0, restyled per §4.4. Signs and labels are our own (Krita), with EN and RU versions for the few signs that carry text.

---

## 8. Animation list

| Who | Animations | Source |
|---|---|---|
| Player characters (third person, seen by teammates) | idle, walk, run, walk backwards, strafe, crouch idle, crouch walk, jump, fall, land, carry heavy (idle, walk), throw, interact (reach), hold flashlight (upper-body layer), hide enter/exit (simple), climb ledge, bike riding, car sitting (driver, passenger), death ×2, spectator not needed | **Mixamo**, retargeted in Godot |
| First-person arms | idle, flashlight hold, item hold, throw, fire flare pistol, push/interact, grab, carry heavy (arms out), hide (arms in) | drillimpact pack + simple own poses |
| Arman | bike riding, walk, idle, lay blanket, wave | Mixamo |
| Zorka | idle, walk, gallop (= chase and charge), attack (gore), bellow, listen (head up), stamp, ram, locker headbutt, hit by the car (thrown over the bonnet in the finale; can be a scripted tumble) | Quaternius clips + procedural head turn and bell swing; missing clips are posed by hand in Blender (simple) |
| Herd | idle, eat, head turn (procedural), moo (head lift), panic in the fire (a shaking loop, Ending B only) | Quaternius + procedural |
| The farmer | heavy walk, stalk, hurry run, duck through door, look around (search), grab attack, open door, climb out of the cellar, breathing idle, cover eyes (flare stun), take from the fridge (Ch2), walk into the fire (Ending B) | Mixamo (mutant and zombie sets) + own tweaks |

**Mixamo rule:** we may use Mixamo animations in the game, but we must never share the raw downloaded Mixamo files outside the team. The repository is private, so this is fine.

---

## 9. Sound direction

### 9.1 Pillars

1. **Sound is the main sense.** The cow is a sound (the bell), the farmer is a sound (steps, humming), the herd is an alarm. Players should be able to play with their eyes half closed.
2. **Silence is a weapon.** When the bell stops, the world goes quiet: crickets stop and the wind drops. Silence means danger.
3. **Grounded, close and dry.** Close-miked foley (breathing, cloth, steps). Rooms sound like their size.
4. **Nothing loud without meaning.** Every loud sound is a noise event to the monsters, and players learn that.

### 9.2 Mix and technical setup

- **Audio buses:** Master → Music, SFX, Ambience, Voice Chat, Character Voices, UI. Every bus has a volume slider in settings.
- **3D audio:** `AudioStreamPlayer3D` with inverse-square attenuation, a maximum distance per sound type, and a low-pass filter over distance.
- **Reverb zones:** `Area3D` reverb buses: barn (large, wooden), cellar (small, concrete), police post (tiled). **In Godot 4.7 the default `area_mask` of audio players became 0. Set it to 1 on players that should use reverb zones.**
- **Format:** sources are 48 kHz / 24-bit WAV (kept outside the game repository); in game, OGG Vorbis for long sounds and music, WAV for short one-shots.
- **Loudness:** dialogue around −16 LUFS, a consistent level between characters. Normalise in Audacity.
- **Footsteps:** 4–6 variations per surface (dirt, grass, concrete, wood, metal, hay, water, gravel), with random pitch ±5%.

### 9.3 Monster sound identity

| Monster | Sounds |
|---|---|
| Zorka | **The bell** (own recording if possible, else freesound CC0): rings with each step, faster when she runs, and stops when she listens. Breathing: slowed, pitched-down cow breathing layered with a pig snort. Bellow: a cow moo pitched down 5–7 semitones + distortion + a low growl layer. Hoofbeats: coconut-shell and wood foley + a low thump. |
| The farmer | Footsteps: own foley (stomps on wood and concrete) + a sub-bass thump, audible up to 25 m. Breathing: own voice recording, wet and slow, pitched down. **Humming** the "Rassvet" melody: own voice, pitched down and slowed. Grab: cloth, wet impact, bone crack (vegetable foley). |
| The herd | Normal cow sounds (freesound CC0 / Sonniss). The alarm moo is a louder, distorted take. |

### 9.4 Ambience by chapter

| Chapter | Ambience |
|---|---|
| 1 | Steppe wind, crickets (**stop when Zorka is near**), distant birds at sunset, the campfire crackle |
| 2 | Fluorescent buzz, fridge hum, radio static, clock ticking, wind against the windows |
| 3 | Night wind in the sunflowers, rustling, water trickling in the canal, a distant generator hum from the farm |
| 4 | Barn: dozens of animals breathing, shuffling, chains. House: CRT whine, clock. Cellar: dripping, flies, a fridge compressor. After power on: generator, conveyor, buzzing floodlights. |
| 5 | Charger hum, fire (if chosen), car engine, wind at speed |

### 9.5 Music

- **Mostly no music.** Ambience and sound design carry the game.
- **Who and how:** the developer composes the music in LMMS (GPL; it places no limits on your songs) or Waveform Free, with the Vital (free) and Spitfire LABS (free) instruments. Vital's and LABS' licenses allow commercial music. Waveform Free's terms for commercial songs were **not confirmed** in research: check them before relying on it, or use LMMS.
- **The tracks:** the cues in `SCRIPT.md` §11 (the Rassvet song, the Ch1 ride theme, the chase sting, doom, the ending variations).
- **Dynamic music (simple):** 3 tension layers per chapter (calm drone / alert pulse / chase drums), cross-faded by the Director's tension state. [MVP] uses one drone and the chase layer.

### 9.6 Voice recording (characters, Arman, Bekov)

- **Who:** the developer and friends, in English and Russian (`GDD.md` §18).
- **Setup:** a quiet room (closet with clothes = good), a USB mic or headset, the mic 15–20 cm from the mouth, a pop filter (a sock over a coat hanger works).
- **Takes:** 3 takes per line; keep the best. Export a WAV named exactly after the final line ID (`SCRIPT.md` §2), e.g. `en/CH1_ARM_001_G.wav`.
- **Radio effect** (Bekov, walkie-talkies), done in Audacity: band-pass filter 300–3,000 Hz, light distortion, a little noise, plus a click at the start and end.
- **AI content:** AI-made content (art, sound, text, translation, voice) is allowed for now. The developer will say when a human takes over the work (2026-12-10). Declare in Steam's content survey whatever ships.

---

## 10. Sound list (sources)

| # | Sound group | Source | License |
|---|---|---|---|
| S1 | Footsteps (8 surfaces) | Own foley + Sonniss GDC bundles | Own / Sonniss royalty-free |
| S2 | Cowbell | Own recording (best) or freesound **CC0** | Own / CC0 |
| S3 | Cow moos, breathing, hooves | freesound **CC0** (filter by license!) + Sonniss | CC0 / Sonniss |
| S4 | Farmer breathing, humming, grunts | Own voice | Own |
| S5 | Gore and impacts | Own vegetable foley (cabbage, celery, wet towel) | Own |
| S6 | Ambience (wind, crickets, canal, fire) | Sonniss + freesound CC0 + own field recordings | Sonniss / CC0 / Own |
| S7 | Machines (generator, charger, siren, conveyor, grinder) | Sonniss + freesound CC0 | Sonniss / CC0 |
| S8 | Car engine, horn, doors | GGBot pack .ogg + Sonniss | CC0 / Sonniss |
| S9 | Bike (chain, bell, tyres) | Own recording + freesound CC0 | Own / CC0 |
| S10 | Electronics (phone beeps, CRT, radio static, cassette) | Own recording + freesound CC0 | Own / CC0 |
| S11 | Flare pistol, firecrackers, bottles | Sonniss + freesound CC0 | Sonniss / CC0 |
| S12 | UI clicks | Kenney UI audio | CC0 |
| S13 | Music | Own compositions | Own |
| S14 | Dialogue | Own recordings (developer and friends) | Own; each actor signs a short consent note (template in `RISKS_BUDGET.md`) |

**Never use:** BBC Sound Effects (non-commercial only), freesound CC BY-NC or Sampling+, music with Content ID.

---

## 11. Tools

- **3D:** Blender (Steam version) + the MPFB2 add-on (from Blender Extensions).
- **Textures and UI art:** Krita.
- **Audio:** Audacity.
- **Music:** LMMS or Waveform Free 14, with Vital (free tier) and Spitfire LABS. Cakewalk by BandLab is retired, so don't use it.
- **Trailer and clips:** OBS Studio (free) for capture, plus any free editor (DaVinci Resolve's free version or Shotcut).
- **Level blockout:** Godot CSG nodes (built in). Optional: Cyclops Level Builder (MIT; supports Godot 4.7+).
