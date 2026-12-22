# Image prompts for all characters and monsters (Google Flow, then Meshy)

Date: 2026-12-13 · Status: proposed, nothing generated yet. Sources: `GDD.md` §7 and §9, `briefs/face_prompts.md`.

How to use: generate as an **ordinary image, 9:16** (monsters on four legs: 16:9, side view). Paste STYLE first, then the character block, then ENDING (humans only).
If Meshy turns the rough PS1 picture into mush, replace the first sentence of STYLE with: "Semi-realistic 3D render with real volume and believable fabric, not a drawing, not a cartoon."

Meshy: Image to 3D, model Meshy 6 Lite, pose A-pose (humans), texture off (the free plan only downloads untextured Meshy 6 Lite models).

## STYLE (start of every prompt)

Full-length character render for a low-poly PS1-era horror game, rough faceted mesh like a photo scan, low-resolution pixel texture, flat matte shading, slightly uneven surfaces, not smooth, not a cartoon, no outlines. Vertical 9:16 frame, the whole figure from the top of the head to the soles of the shoes, small figure with empty margin around, not cropped, not a portrait.

## ENDING (end of every human prompt)

Relaxed A-pose, arms held away from the body at 45 degrees, open empty hands with five fingers each, legs slightly apart, neutral face, mouth closed. Strict front view, camera at waist height, plain flat light grey background, even soft light, no cast shadows. No text, no logos, no other people.

## Characters

**Timur** (19): A fictional 19-year-old teenage boy from the early 2000s, tall and lean, deliberately asymmetrical, nothing mirrored. Baseball cap worn backwards and slightly crooked, messy shaggy hair sticking out from under the cap, a small silver earring in one ear only, a crude homemade tattoo on one forearm only. Oversized baggy clothes: a faded blue tracksuit jacket with the left sleeve too long over the hand and the right sleeve pushed up, a stretched dirty T-shirt hanging lower than the jacket on one side, very baggy dark olive trousers, the left leg pooling over the shoe and the right leg rolled up, chunky worn skate shoes with mismatched laces, a tool pouch on one hip.

**Alina** (19): A fictional 19-year-old Slavic young woman, slim, about 170 cm. Narrow face with a small pointed chin, grey-green eyes, thin sharp eyebrows, light freckles, dark brown hair in a high ponytail with one loose strand, ears visible. A worn denim jacket covered with small enamel pins of simple abstract shapes, a plain white T-shirt, dark slim jeans, scuffed white sneakers, a small white first-aid pouch with a red cross clipped to her belt. Sharp, dry, slightly sarcastic look.

**Danil** (18): A fictional 18-year-old Central Asian boy, short and wiry, about 160 cm. Round boyish face with full cheeks, ears that stick out a little, dark lively eyes, short wide nose, a few freckles, short messy black hair under a faded olive bucket hat. An oversized black band T-shirt with a crude scribbled abstract logo (no real band), baggy jeans, worn sneakers, a nervous joking expression with one raised eyebrow.

**Kira** (20): A fictional 20-year-old Central Asian young woman, about 165 cm. Soft oval face, calm dark eyes with heavy lids, small nose and mouth, pale skin, short black hair tucked behind both ears, a loose dusty olive hoodie, dark trousers, plain sneakers, a cheap compact digital camera hanging on a strap round her neck. Quiet, observant look.

**Arman** (20, NPC): A fictional 20-year-old Central Asian man, stocky, about 175 cm, loud and cheerful. Full cheeks, a wide grin with teeth, dark lively eyes, short black hair, light stubble. A bright orange windbreaker, dark jeans, clean white trainers, a mobile phone from 2006 in one hand pocket.

**Sgt. Ruslan Bekov** (40s, found dead in Chapter 4): A fictional man in his forties, heavy-set, tired eyes, a thick dark moustache, short greying hair, a faded blue-grey police shirt from 2006 with plain epaulettes and a plain metal badge, dark trousers, worn black boots, a thick belt with a holster flap, a peaked cap in one hand. (For the corpse in the cellar, generate this man lying on a concrete floor, side view, no gore.)

## Monsters

**Grigory Kremen, "the farmer"**: A horrifying 2.5-metre tall hairless hulk, hunched forward, a huge heavy torso, very long thick arms reaching below the knees, a small head on a thick neck, milky white blind eyes, a slack mouth, pale flesh `#B79E8C` with bruise-purple shadows, patches of sores, smooth skin like a mannequin with no anatomical detail and no gender traits. Standing hunched, arms hanging slightly away from the body, whole body visible, plain flat grey background, flat even light, no text.
Fallback if the generator refuses: add "wearing only torn grey rags wrapped around the hips".

**Zorka, the cow (Monster 1)**: A giant monstrous cow, 1.7 m at the shoulder and 2.8 m long, black hide `#1C1714` soaked and caked with dark red dried blood, swollen muscles, one horn broken off, the other long and sharp, bloodshot eyes, a rusty bell on a worn leather strap round the neck, drooling mouth, cracked hooves. Strict side view, standing on four legs, the whole animal from nose to tail with all four hooves visible, horizontal 16:9 frame, plain flat grey background, flat even light, no text.

**A herd cow**: An ordinary dairy cow, black and white patches, healthy and heavy, slightly dirty, calm, a yellow plastic number tag on each ear, standing in a relaxed pose. Strict side view, all four hooves visible, horizontal 16:9 frame, plain flat grey background, flat even light, no text.

## Notes

- Existing models were built in Blender from scripts (`art_source/characters/lowpoly/`), not from Meshy; these prompts are for new concept pictures or a Meshy attempt.
- The current Kira model has a pink bob in the code, the GDD says short dark hair: the prompt follows the GDD.
- Any AI-made art and Meshy models need a row in the `RISKS_BUDGET.md` §4 licence table (Meshy free plan: CC BY 4.0, credit Meshy) before they enter the game.
