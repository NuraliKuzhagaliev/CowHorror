# CowHorror — Risks, Budget, Licenses, Release Checklist

Version 1.0 · 2026-12-10 · Research: `research/04_steam_business.md` and `research/05_assets_licenses.md`. This is not legal or tax advice; have a local accountant confirm anything about money.

---

## 1. Risk register

**Likelihood (L) and impact (I):** H = high, M = medium, L = low. We review this table at the end of every stage.

| ID | Risk | L | I | Early warning sign | What we do about it |
|---|---|---|---|---|---|
| R1 | **Networking bugs** (sync, level changes, checkpoints with 1–4 players) | M | H | "Node not found" errors; players see different worlds | Networking is built first (Stages 2–4). We follow the strict rules in `TECH_ARCHITECTURE.md` §5. Every stage gets a multi-window test plus an internet test. |
| R2 | **Physics vehicles don't work well over the network** | H | M | Passenger stutter; tipping; cars stuck | The arcade version is built first and always works. Physics only ships if it passes the Stage 8 test. |
| R3 | **Two monsters feel unfair or not scary** | M | H | Testers say "cheap", "random", "annoying" | Director rules (one hunter, no pincers, backstage pauses); readable rules; data-driven tuning; many short playtests (Stages 5, 7, 9). |
| R4 | **Steam payouts don't work in your country** | ? | **Critical** | Unknown until you check | **Resolve before paying the fee** (§2). If needed, find another legal route (for example a sole-proprietor account, or residency elsewhere) with an accountant. |
| R5 | **Art takes too long for a beginner** (rigging 0, modeling 1) | H | M | Stage 6 or 10 runs over its estimate by more than 50% | CC0 assets first; Mixamo auto-rig; Zorka keeps the Quaternius skeleton; the PS1 style hides lack of detail; strict poly and texture budgets. Art estimates are low-confidence (up to 1.5–2×); there is a written cut list (`GDD.md` §17.5). |
| R6 | **Voice acting:** about 200 lines per language (more than "a few"), quality, accents, availability of 5+ voices in 2 languages | M | M | Actors not found by Stage 15 | Short lines; radio filters; a volunteer native English speaker if needed; a consent note per actor (§6). Lean option: player characters get only about 20 barks each (`GDD.md` §17.5). |
| R7 | **Few wishlists** (no demo, an unknown developer) | H | H | Under 1,000 wishlists 3 months after the page opens; under 3,000 by L −4 months | Coming Soon page about 8–10 months early; a short clip every 1–2 weeks; Steam Playtest; creator keys. **Option for you to decide later:** a short prologue demo if wishlists stall below 3k. |
| R8 | **Low price ($2.99) + refunds** (a 2-hour game can be finished and refunded) | M | M | Refunds above 15% in the first week | First playthrough aimed at 2–2.5 h; replay value (3 endings, 7 evidence items, randomized codes). Price changes are restricted after launch, so we decide carefully before release. |
| R9 | **Scope creep** (new features mid-project) | H | H | "Small" additions not in `GDD.md` §17 | Every new idea goes into a "Later" list. Changes only at stage gates, written in `GDD.md` §19. |
| R10 | **Burnout, or life gets in the way** | M | H | Two weeks under 50% of planned sessions | 30% buffer in the timeline; stages end with something playable; no "crunch" plan. |
| R11 | **Engine and plugin versions** (Godot 4.8 arriving, GodotSteam updates) | L | M | A new version tempts mid-stage | Locked to Godot 4.7.2 + GodotSteam ≥ 4.24. Upgrades only at stage gates, on a branch, with a test. |
| R12 | **Steam overlay fails with Direct3D 12** | M | L | Shift+Tab doesn't open in Stage 3 | Switch the renderer driver to Vulkan. |
| R13 | **Voice chat is choppy or laggy** | M | M | The Stage 3 voice test is bad | Turn off Steam's echo cancellation; fall back to TwoVoip (MIT). |
| R14 | **Valve review backlog** (builds up to 12 business days, onboarding slow) | M | M | Valve announcements | Pay the fee early (Stage 9); submit the store page 3+ weeks early and the build 6–8 weeks early. |
| R15 | **Mature content limits reach** (Germany rating, UK/Australia credit-card age gate) | M | L–M | The rating result | Honest content survey; PG-13 capsules; ask Valve support about the naked monster. Accept a smaller reach in those regions. |
| R16 | **A license mistake** (a non-commercial or share-alike asset slips in) | L | H | An asset without a row in §4 | Rule: **no asset enters the project without a row in §4 and a saved license proof.** Avoid BBC, NC, SA and GPL art. |
| R17 | **Losing work** (disk failure) | L | Critical | — | Git + a private GitHub repo (pushed every session). `art_source` and `audio_source`: no separate backup (developer's decision, 2026-12-10). If the disk fails, the editable originals are lost, but the game-ready exports survive on GitHub. Revisit when art work starts (Stage 6). |
| R18 | **Not enough testers for 3–4 player tests** | M | M | You can't gather 3 friends | Use 4 game windows on one PC for basic checks; Discord communities; Steam Playtest in the beta. |
| R19 | **Poor performance on weak PCs** | M | M | Low fps in the Stage 19 min-spec test | Graphics presets; volumetric fog Low/Off; shadow limits; profiling at every content stage. |
| R20 | **Mixamo access or terms change** | L | M | Adobe changes the service | Download all needed animations early (Stage 10). Alternative: the Quaternius Universal Animation Library (CC0). |
| R21 | **AI-made content ships without being declared** to Steam | M | M | AI-made assets are allowed for now (2026-12-10) | Keep a list of AI-made files; declare what ships in the content survey, or replace it with human work first. |

## 2. Before paying the Steam fee: payout checklist (you)

1. **Country:** which country will the Steamworks account be registered in (your legal residence)?
2. **Legal form:**
   - Valve allows a "Sole Proprietorship" under your real name. The bank account name must match.
   - A community guide (unofficial, 2026-11) reports that in Russia only an ИП (sole proprietor) or company account at a bank that still receives Valve's USD SWIFT payments works, and that personal accounts lose about 50%.
   - Kazakhstan, Armenia and Georgia have known routes.
   - **Check your own case.**
3. **Bank:** an account that can receive USD SWIFT transfers from Valve's bank.
4. **Tax:** the US tax interview (form W-8BEN). Withholding depends on the treaty (reported: Russia 30%, Kazakhstan 10%, Georgia and Armenia 0%). Verification can take up to 30 days.
5. **Documents:** an ID for identity verification.
6. **An accountant** confirms steps 2–4 for your country.
7. **Only then:** pay $100. After that there is a **21-day** minimum before release is possible, and onboarding is currently slower than usual.

## 3. Budget

### 3.1 Costs

| Item | Cost | When | Notes |
|---|---|---|---|
| Steam Direct fee | **$100** | Stage 9 (around summer 2027) | Not refundable; paid back once the game earns about $1,000 adjusted gross revenue |
| Godot, GodotSteam, GUT | $0 | — | MIT licenses |
| Blender, Krita, Audacity, LMMS / Waveform Free, Vital (free tier), Spitfire LABS, OBS | $0 | — | Free; their output is ours |
| GitHub (private repo, 10 GiB LFS) | $0 | — | Watch the LFS quota; source art stays out of Git |
| Radmin VPN (development tests) | $0 | Stage 2 | |
| Assets (CC0 / CC BY / own) | $0 | — | |
| Voice actors | $0 | Stage 16 | Friends and volunteers, credited |
| **Total planned** | **$100** | | |
| Optional, only if you decide | — | — | A better USB microphone for voice recording, if test recordings are poor |

### 3.2 Rough income math at $2.99 (to set expectations, not a promise)

| Step | Value per copy |
|---|---|
| Price paid | $2.99 |
| After sales tax / VAT and cheaper regional prices (rough average) | ≈ $2.30–2.60 |
| After Valve's 30% share | ≈ $1.60–1.80 |
| After refunds (about 10–20%) and US withholding (0–30%, depends on your country) | **≈ $0.90–1.60** |

- **To earn back the fee:** about 400–450 copies to reach about $1,000 adjusted gross revenue.
- **Benchmark (research 04):**
  - about 7,000 wishlists at launch is a common minimum;
  - first-week sales are often 0.1–0.2× wishlists, so 7,000 wishlists ≈ 700–1,400 copies in week one;
  - that gives a net of roughly $800–2,200 for the first week.

  These are rough analyst figures, and they don't cover small cheap games well.

## 4. Asset license table (one row per asset)

**Rules**
1. **Add the row before the asset enters `res://assets/`.**
2. Save proof: the pack's `LICENSE.txt` next to the files in `res://assets/third_party/<source>/<pack>/`, plus a PDF or web-archive snapshot of the license page in `docs/licenses/`.
3. One row per pack, or per single file for individual downloads (freesound sounds, Poly Pizza models).
4. The credits screen and `THIRD_PARTY_NOTICES.txt` are generated from this table (Stage 17). If it grows past about 60 rows, we move it to `docs/licenses/assets.csv` with the same columns.

**Status:**
- **planned:** chosen, not downloaded.
- **in use:** downloaded, license verified, proof saved.
- **removed.**

### 4.1 Engine, middleware and fonts

| ID | Component | Source | Author | License | Commercial | Attribution needed | Ships in game? | Status |
|---|---|---|---|---|---|---|---|---|
| L01 | Godot Engine 4.7.2 | godotengine.org | Godot contributors | MIT | Yes | **Yes: include license text** (`Engine.get_license_text()`) + `GODOT_COPYRIGHT.txt` | Yes | planned |
| L02 | FreeType (inside Godot) | freetype.org | The FreeType Project | FTL | Yes | **Yes: "Portions of this software are copyright © <year> The FreeType Project (www.freetype.org). All rights reserved."** | Yes | planned |
| L03 | ENet, Jolt, mbedTLS, Basis Universal (inside Godot) | see Godot `COPYRIGHT.txt` | various | MIT / Apache-2.0 | Yes | Covered by `GODOT_COPYRIGHT.txt` | Yes | planned |
| L04 | GodotSteam GDExtension ≥ 4.24 | codeberg.org/godotsteam | GodotSteam team | MIT | Yes | Include its license text | Yes | planned |
| L05 | Steamworks SDK redistributable (`steam_api64.dll`) | partner.steamgames.com | Valve | Steamworks SDK Access Agreement §1.1(b) | Yes (with a Steam game) | Not seen as required | Yes | planned |
| L06 | GUT 9.7.1 | github.com/bitwes/Gut | bitwes | MIT | — | — | **No** (excluded from exports) | in use (license: `addons/gut/LICENSE.md`) |
| L07 | PT Sans | Google Fonts | ParaType | OFL 1.1 | Yes | Ship `OFL.txt` | Yes | in use (downloaded 2026-12-10, `assets/fonts/`, proof in `docs/licenses/`) |
| L08 | PT Mono | Google Fonts | ParaType | OFL 1.1 | Yes | Ship `OFL.txt` | Yes | in use (downloaded 2026-12-10, `assets/fonts/`, proof in `docs/licenses/`) |
| L09 | Caveat | Google Fonts | Impallari Type | OFL 1.1 | Yes | Ship `OFL.txt` | Yes | in use (downloaded 2026-12-10, `assets/fonts/`, proof in `docs/licenses/`) |
| L10 | TwoVoip (only if Steam Voice fails in Stage 3) | github.com/goatchurchprime/two-voip-godot-4 | goatchurchprime | MIT (bundles Opus, RNNoise, SpeexDSP: check their licenses too) | Yes | Include the license texts | Only if used | planned (fallback) |

### 4.2 Third-party assets

| ID | Asset | Files (res://) | Source URL | Author | License | Commercial | Attribution text | Modified? | Downloaded | Proof | Status |
|---|---|---|---|---|---|---|---|---|---|---|---|
| A01 | Ultimate Animated Animal Pack (Cow, Bull) | assets/third_party/quaternius/animals/ | quaternius.com/packs/ultimateanimatedanimals.html | Quaternius | CC0 **or QAL v1.0, check the .txt in the zip** | Yes | Optional ("Quaternius") | Yes (reshaped Zorka, herd colours) | — | — | planned |
| A02 | Farm Buildings | assets/third_party/quaternius/farm_buildings/ | quaternius.com/packs/farmbuildings.html | Quaternius | CC0 or QAL (check) | Yes | Optional | Yes | — | — | planned |
| A03 | Universal Base Characters (fallback for characters) | — | quaternius.com/packs/universalbasecharacters.html | Quaternius | CC0 (check) | Yes | Optional | — | — | — | planned (only if MPFB2 fails) |
| A04 | MPFB2 core assets (character bodies) | assets/models/characters/ | extensions.blender.org (MPFB) | MakeHuman community | CC0 (core assets); exports are "your data" | Yes | Optional | Yes | — | — | planned (don't use community CC BY clothes without a row) |
| A05 | Mixamo auto-rig + animations | assets/models/characters/animations/ | mixamo.com | Adobe | Adobe terms: royalty-free in games; **don't redistribute raw files** | Yes | Not required | Yes (retargeted) | — | Screenshot of the FAQ / terms page | planned |
| A06 | PSX First Person Arms (free) | assets/third_party/drillimpact/fp_arms/ | drillimpact.itch.io/psx-first-person-arms-free | drillimpact | CC0 | Yes | Optional | Yes (sleeves) | — | — | planned |
| A07 | PSX Style Cars | assets/third_party/ggbot/psx_cars/ | ggbot.itch.io/psx-style-cars | GGBot | CC0 | Yes | Optional | Maybe | — | — | planned |
| A08 | Furniture Kit | assets/third_party/kenney/furniture_kit/ | kenney.nl/assets/furniture-kit | Kenney | CC0 | Yes | Optional | Yes (retextured) | — | — | planned |
| A09 | Television Vintage | assets/third_party/kenney/tv_vintage/ | poly.pizza/m/aSmz6H8aeu | Kenney | CC0 | Yes | Optional | Yes | — | — | planned |
| A10 | Car Kit (cattle truck base) | assets/third_party/kenney/car_kit/ | kenney.nl/assets/car-kit | Kenney | CC0 | Yes | Optional | Yes | — | — | planned |
| A11 | Retro Horror Item Kit | assets/third_party/3dexter/retro_horror/ | 3dexter.itch.io/retrohorrorkit | 3Dexter | CC0 | Yes | Optional | Maybe | — | — | planned |
| A12 | Tractor | assets/third_party/polypizza/tractor/ | poly.pizza/m/5TGoA5N14c5 | Poly by Google | **CC BY 3.0** | Yes | **"Tractor" by Poly by Google, via Poly Pizza, CC BY 3.0** | Yes | — | — | planned |
| A13 | Bicycle (one of two candidates) | assets/third_party/polypizza/bike/ | poly.pizza/m/NHjJnFYYCc (Zsky) or poly.pizza/m/bgT_0ItQRxd (Aeron Quick) | Zsky / Aeron Quick | **CC BY** (record the exact version on download) | Yes | **Required, exact text on download** | Yes (split wheels and pedals) | — | — | planned (or we model our own) |
| A14 | Poly Haven textures: dry_ground_01, dry_mud_field_001, mud_cracked_dry_03, brown_mud_dry, gravel_road, grass_path_2 | assets/third_party/polyhaven/ | polyhaven.com | Poly Haven artists | CC0 | Yes | Optional | Yes (downscaled, palettized) | — | — | planned (split into one row per texture when downloaded) |
| A15 | ambientCG textures (as needed) | assets/third_party/ambientcg/ | ambientcg.com | ambientCG | CC0 | Yes | Optional | Yes | — | — | planned |
| A16 | Sonniss GDC Game Audio Bundle (2026 and earlier years as used) | assets/third_party/sonniss/ | gdc.sonniss.com | Various, via Sonniss | Sonniss royalty-free EULA | Yes | Not required | Yes | — | Copy of the EULA | planned |
| A17 | freesound sounds | assets/third_party/freesound/<id>/ | freesound.org/s/<id> | per sound | **CC0 preferred; CC BY 4.0 only if special; NEVER NC or Sampling+** | Yes | For CC BY: "<title> by <user>, freesound.org, CC BY 4.0" | Yes | — | — | planned (one row per sound) |
| A18 | UI Audio | assets/third_party/kenney/ui_audio/ | kenney.nl | Kenney | CC0 | Yes | Optional | No | — | — | planned |
| A19 | Ultimate House Interior + Ultimate Furniture packs | assets/third_party/quaternius/interior/ | quaternius.com | Quaternius | CC0 or QAL (check the .txt) | Yes | Optional | Yes | — | — | planned |
| A20 | Quaternius nature packs (trees, grass, rocks) | assets/third_party/quaternius/nature/ | quaternius.com | Quaternius | CC0 or QAL (check the .txt) | Yes | Optional | Yes | — | — | planned |
| A21 | GGBot car sounds (.ogg in the PSX Style Cars pack) | assets/third_party/ggbot/psx_cars/ | ggbot.itch.io/psx-style-cars | GGBot | CC0 (check the pack text) | Yes | Optional | Maybe | — | — | planned |
| A22 | Timur character (AI-generated) | assets/models/characters/timur.glb, timur_Image_0.png; source in art_source/characters/timur/ (not in Git) | meshy.ai | developer, with Meshy | Paid plan: own. Free plan: CC BY 4.0. **Plan used: to confirm** | Yes (with credit if free plan) | "Made with Meshy" if free plan | Yes (4,000 triangles, 512 px) | 2026-12-11 | to do: save terms screenshot | **prototype only**, to be replaced by our own low-poly model before release |

**Own work** (models, textures, music, foley, voices) needs no row. Each voice actor signs the consent note (§6) and is credited.

## 5. Steam release checklist (L = launch day)

| When | Task | Done |
|---|---|---|
| Stage 9 (≈ L −13 mo) | Payout route confirmed (§2) → pay $100 → onboarding (identity, bank, tax) | ☐ |
| Stage 13 (≈ L −10 to −8 mo) | Final title; App ID created; project switched from app 480 | ☐ |
| Stage 13 | Capsules: header 920×430, small 462×174, main 1232×706, vertical 748×896; library: capsule 600×900, hero 3840×1240 (no text), logo (transparent PNG), library header 920×430. All PG-13, title text only. | ☐ |
| Stage 13 | 5+ screenshots at 1920×1080 (gameplay; gore not marked "all ages") + a 30 s gameplay trailer | ☐ |
| Stage 13 | Short and long descriptions in EN + RU, tags, system requirements | ☐ |
| Stage 13 | Content survey (gore, cannibalism, non-sexual nudity), Germany rating answers; AI disclosure: declare every AI-made item that ships (rule changed 2026-12-10); ask Valve support about the naked monster | ☐ |
| Stage 13 | Submit the store page ≥ 3 weeks before the wanted public date → **Coming Soon live** | ☐ |
| Stage 13 | Request test keys in Steamworks for friend testers (needed once we leave app 480) | ☐ |
| From Stage 13 | A clip every 1–2 weeks; devlog posts; Steam page update events | ☐ |
| L −6 to −3 mo | Steam Playtest (limited) running; feedback loop | ☐ |
| L −8 to −6 weeks | Final build uploaded with SteamPipe; redistributables declared; **build review submitted** (allow 12 business days + resubmits); reviewer notes explain how to test co-op (solo works) | ☐ |
| L −6 weeks | Price $2.99 set; regional prices reviewed; launch discount (10–40%, 7–14 days) scheduled | ☐ |
| L −4 to −2 weeks | Release date announced; creator keys sent; trailer v2 | ☐ |
| L −1 week | Final checks: no `steam_appid.txt` in the depot; `THIRD_PARTY_NOTICES.txt` and `GODOT_COPYRIGHT.txt` present; credits complete; save/settings paths work on a clean PC | ☐ |
| L | Press **Release App**; play the store build once from Steam; watch the forums and reviews | ☐ |
| L +2 days | Hotfix if needed | ☐ |
| L +30 days | First discount allowed; plan the seasonal sales | ☐ |

### 5.1 Launch-day checklist (short)

- [ ] The store build launches from the Steam library on a clean Windows PC.
- [ ] Solo, a 2-player and a 4-player game through invites all work.
- [ ] The language switch works (EN and RU).
- [ ] Achievements unlock (if shipped).
- [ ] Discord / social posts are scheduled.
- [ ] You know how to roll back to the previous build in Steamworks.

## 6. Voice actor consent note (template)

> I, **[name]**, agree that my voice recordings for the game **[title]** (character **[role]**, language **[EN/RU]**) may be used in the game, its trailers and its marketing, worldwide and without time limit, without payment. I will be credited as **[credit name]**. Signed: ______ Date: ______

Keep the signed notes (a photo is fine) in `docs/licenses/voice_consent/`.

## 7. Credits process

1. During development: keep §4 up to date.
2. Stage 17: generate `credits.json` from §4 + the team list.
3. In the game: the Credits screen shows team → voice actors → assets (grouped) → engine and middleware notices.
4. Next to the exe in the Steam depot: `THIRD_PARTY_NOTICES.txt` (§4 + all license texts) and `GODOT_COPYRIGHT.txt`.
