# Timur — character look and generation prompts

Date: 2026-12-11 · Status: **proposed look, not yet approved by the developer**.

## 1. Look (v2)

Timur, 19, the "fixer": practical, calm, hides fear behind tasks (GDD). Steppe, August 2006. He repairs bikes and everything else, and his clothes show it.

| Part | Design |
|---|---|
| Build | About 185 cm, lean and wiry, broad shoulders, long arms |
| Face | Long oval face, high cheekbones, firm jaw, dark brown hooded eyes, thick straight brows, scar splitting the left brow, a slight bump on the nose, sunburnt nose and cheeks, chapped lips, faint stubble |
| Hair | Buzz cut, slightly uneven (cut at home) |
| Jacket | Faded blue `#3E5A78` tracksuit jacket, two off-white sleeve stripes, patched left elbow, collar half up, sleeves pushed up |
| Zipper pull | A short **red cord** tied on |
| Shirt | Off-white, stretched neckline, a small oil stain; an old brass key on a black cord |
| Trousers | Dark olive-grey, sewn knee patches, **right leg tucked into the sock** (cyclist's habit) |
| Shoes | Worn high-top canvas sneakers, one white lace and one black |
| Belt | Canvas army belt, dull brass buckle, small tool pouch on the left hip, screwdriver handle sticking out, empty pump loop on the right |
| Hands | Old steel watch on the left wrist, blue electrical tape around the right index finger, grease under the nails |

**Readable from far away:** the blue jacket, the buzz cut, the red cord, the one tucked trouser leg. Small details (key, tape, nails) show on the portrait and in close-ups, not on the in-game model with its 256×256 texture. The bike pump is a **separate prop**.

## 2. Google Flow

Generate prompt A as an **ordinary image in 9:16 (vertical)**. When it is right, click **Character**, upload that image and name it `Timur`. Later prompts use `@Timur`. (The first try through Character with the old wording came out cut off at the waist and drawn like a cartoon.)

**A. Main image (this one goes to Meshy)**

```
Full-length character render for a high-quality story-driven video game, vertical 9:16 frame, the whole person from the top of the head to the soles of the shoes with empty margin above and below, not cropped, not a portrait. Semi-realistic 3D render with real volume and believable fabric, not a drawing, not a cartoon, no outlines. A fictional 19-year-old Central Asian young man, about 185 cm, lean and wiry, broad shoulders, long arms. Long oval face, high cheekbones, firm jaw, dark brown hooded eyes, thick straight eyebrows, a small scar splitting the left eyebrow, a slight bump on the nose bridge, sunburnt nose and cheeks, chapped lips, faint stubble, slightly uneven home-made buzz cut. Faded blue tracksuit jacket from the early 2000s, zipped halfway, a short red cord tied to the zipper pull, two thin off-white stripes on the sleeves, a sewn patch on the left elbow, collar half raised, sleeves pushed up to the forearms. Off-white T-shirt with a stretched neckline and a small oil stain, an old brass key on a black cord around his neck. Dark olive-grey work-worn track pants with sewn knee patches, the right trouser leg tucked into the sock, the left one loose. Worn high-top canvas sneakers with one white lace and one black lace. Canvas army belt with a dull brass buckle, a small leather tool pouch on the left hip, a screwdriver handle sticking out of it, an empty loop on the right hip. Old steel wristwatch on the left wrist, blue electrical tape around the right index finger, grease under the fingernails. Relaxed A-pose, arms held away from the body at 45 degrees, open empty hands, five fingers each, legs slightly apart, calm serious face, mouth closed. Strict front view, camera at waist height, plain flat light grey background, soft even studio light, no cast shadows. No text, no logos, no other people, no scenery.
```

**B. Back view**

```
@Timur, the exact same person and the same clothes, same A-pose, strict back view, whole body from head to feet, plain flat light grey background, even soft light, no text.
```

**C. Side view**

```
@Timur, the exact same person and the same clothes, strict left side view, standing straight, whole body from head to feet, plain flat light grey background, even soft light, no text.
```

**D. Face close-up (face texture reference, lobby card)**

```
@Timur, head and shoulders portrait, strict front view, neutral face, mouth closed, plain flat light grey background, even soft light, no hard shadows, no text.
```

**E. Bike pump (separate prop, not a Character)**

```
A single old Soviet-style hand bicycle pump, black metal tube, worn wooden T-handle, short rubber hose, scratched and slightly rusty. Centred, full object visible, three-quarter view, plain flat light grey background, even soft light, no shadows, no text, no hands.
```

Check image A before using it: whole body, both hands clear of the body, five fingers, no logo, no shadow on the background. If one fails, generate again.

## 3. Meshy (Image to 3D)

Image to 3D builds the shape **from the picture**; there is no shape prompt. Upload image A.

| Setting | Value |
|---|---|
| Model | **Meshy 6 Lite** (the only downloadable one on the Free plan) |
| Pose | A-pose |
| Texture | off: textured models can't be downloaded on Free |

Texture prompt (only for a preview, or on a paid plan):

```
PS1-era hand-painted low-resolution texture, flat matte colours, faded blue tracksuit jacket with two thin off-white sleeve stripes, off-white T-shirt, dark olive-grey pants, dirty white sneakers, tanned skin, buzz cut, subtle dust and wear, no logos, no text, no baked shadows, no glossy highlights
```

Fallback, **Text to 3D**, only if the image result is bad:

```
Low-poly game character, tall lean 19-year-old man, buzz cut, half-zipped tracksuit jacket with pushed-up sleeves, T-shirt, loose track pants, canvas sneakers, A-pose, empty open hands, no props
```

## 4. After Meshy

1. Download the untextured model (GLB, or FBX if GLB isn't offered) to `D:\CowHorror\art_source\characters\timur\`.
2. Claude, in Blender: reduce to 800–1,500 triangles, UV unwrap, paint the 256×256 atlas, rig, export to Godot.
3. **License:** Free-plan models are CC BY 4.0, so the game must credit Meshy. Add the Meshy and Google Flow rows to `RISKS_BUDGET.md` §4 **before** the model enters the project.

Sources: [Meshy Free plan](https://help.meshy.ai/en/articles/15696428-what-is-included-on-the-free-plan), [Meshy pricing](https://www.meshy.ai/pricing), [Google Flow characters](https://x.com/FlowbyGoogle/status/2115828293291388990). Checked 2026-12-11. Button names may differ in your version.
