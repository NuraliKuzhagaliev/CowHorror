# 05 - Free assets, licenses and tools for CowHorror

Checked on **2026-12-10**. This is not legal advice. **Unconfirmed** means I could not open the main page (blocked or 403) or the page did not say. Licenses change, so re-check a page on the day you download from it.

## Short answer

- **Safest (CC0: commercial use OK, no credit needed):** Kenney, Quaternius, Poly Haven, ambientCG, and the MakeHuman/MPFB core assets. Build most of the game from these.
- **OK with credit:** CC BY models on Poly Pizza, Incompetech music, Zapsplat (free tier) and CC BY sounds on freesound.
- **Avoid:** BBC Sound Effects (non-commercial only), freesound CC BY-NC and Sampling+, CC BY-SA or GPL art (often found on OpenGameArt), and items labelled AI-generated.
- **Mixamo:** free and royalty-free for commercial games. Needs a free Adobe account. You may not share the raw files, and it only rigs bipeds, so it cannot rig the cow.
- **Godot:** ship the MIT license text plus the third-party notices. The engine can give you the text through code.

---

## 1. License summary per source

| Source | License | Commercial OK | Attribution | Traps |
|---|---|---|---|---|
| [Kenney](https://kenney.nl/support) | CC0 | Yes ("even in commercial projects") | No (welcome) | Do not use the Kenney logo on its own |
| [Quaternius](https://quaternius.com/faq.html) | CC0 or QAL, stated per kit (page + .txt in the zip) | Yes | No | QAL "does not allow direct reselling". Read the .txt in each kit |
| [Poly Pizza](https://poly.pizza/docs/tos) | Per model: CC0 or CC BY. "Poly by Google" models are CC BY 3.0 | Yes for CC0 and CC BY | Yes for CC BY | The license "at the time of download" applies, so write it down per model. The ToS bans AI training |
| [ambientCG](https://docs.ambientcg.com/license/) | CC0 1.0 | Yes | No | None found |
| [Poly Haven](https://polyhaven.com/license) | CC0 | Yes, "even in a product you sell" | No | Site logos, renders and text are **not** CC0 |
| Mixamo ([Adobe FAQ](https://helpx.adobe.com/en/creative-cloud/faq/mixamo-faq.html), [2022 Adobe community FAQ](https://community.adobe.com/t5/mixamo-discussions/mixamo-faq-licensing-royalties-ownership-eula-and-tos/td-p/13234775)) | Adobe terms, royalty-free | Yes, and video games are listed | No ("not required to give credit") | Free Adobe account needed. Raw character/animation files may not be shared outside your team or sold as asset packs. No machine-learning training. Humanoid bipeds only |
| MakeHuman / [MPFB2](https://github.com/makehumancommunity/mpfb2) ([license](https://static.makehumancommunity.org/about/license.html)) | Code: GPLv3 (MPFB) / AGPL (MakeHuman). Core assets: CC0. Exports: "your data" | Yes | No for core assets | Community-made clothes and skins can be **CC BY**, and then you must credit the author ([FAQ](https://static.makehumancommunity.org/oldsite/faq/what_do_i_need_to_do_when_i_use_a_ccby_asset.html)) |
| [freesound](https://freesound.org/help/faq/) | Per sound: CC0, CC BY (the FAQ links 4.0), CC BY-NC, or the retired Sampling+ | CC0 and BY: yes. NC: **no** ("can't earn any money"). Sampling+: avoid | Yes for BY | Use the license filter when searching. Older CC BY uploads may be version 3.0. Downloading needs a free account |
| [Sonniss GDC bundle](https://sonniss.com/gdc-bundle-license/) | Sonniss royalty-free EULA, unlimited users | Yes, on unlimited projects | No | You may not hand out or sell the sounds "as sound effects". Edited sounds stay under the license. AI training is banned |
| OpenGameArt | Mixed: CC0, CC BY, CC BY-SA, GPL, OGA-BY | Depends on the file | Most need credit | BY-SA and GPL are copyleft and could force license terms onto your game. CC 3.0 has an anti-DRM clause. Licenses differ per file |
| [Pixabay](https://pixabay.com/service/terms/) (terms updated 20 Oct 2026) | Pixabay Content License | Yes | No | No "standalone" resale. Trademarks are restricted. Some music is registered with Content ID ([secondary source](https://app.cinevva.com/guides/free-sound-effects-music)). There are AI uploads, labelled only by the uploader |
| Zapsplat (free tier) | Zapsplat Standard License | Yes, games included per secondary sources | **Yes** for free accounts | **Unconfirmed**: the license page returned 403. MP3 only, with download limits. Zapsplat keeps the copyright |
| BBC Sound Effects (RemArc) | RemArc licence | **No**: personal, educational and research use only | Yes | Commercial use needs a paid licence through Pro Sound Effects ([CDM](https://cdm.link/bbc-gives-away-16k-wav-sound-effects-disallows-using/), [MusicRadar](https://www.musicradar.com/news/free-bbc-sound-effect-samples)). I could not open the BBC page itself |
| [Incompetech](https://incompetech.com/music/royalty-free/faq.html) | CC BY 4.0, or a paid "Standard License" | Yes | Yes (a credits screen is fine) | For streamed games, the author asks you to email him so he can whitelist the title. The music is very widely used |
| Google Fonts ([FAQ](https://developers.google.com/fonts/faq), [OFL FAQ](https://openfontlicense.org/ofl-faq/)) | Mostly SIL OFL 1.1. Some use Apache 2.0 or the Ubuntu Font Licence | Yes, bundling in games is allowed | Ship the license text | Fonts cannot be sold on their own. A modified font must drop its Reserved Font Names |
| itch.io packs | Per pack: the "Asset license" field or the creator's own text ([forum](https://itch.io/t/2626922/how-do-i-license-my-game-assets)) | Depends | Depends | Some packs use custom wording, ask for credit, ban AI use, or have no license at all. Save the page when you download |

**DRM note.** Creative Commons licenses forbid adding DRM that stops others from using the licensed material. For 4.0, the licensor agrees not to enforce anti-circumvention rules. For 3.0, the same is only implied ([CC FAQ](https://creativecommons.org/faq/)). Whether Steam counts as DRM here is **unsettled** (OpenGameArt [forum drafts](https://opengameart.org/comment/100017)). Practical rule: prefer CC0. If you use CC BY assets, do not add Steam's optional DRM wrapper. That second point is my inference.

## 2. Concrete finds

**Cow (rigged and animated)**
- **Quaternius Ultimate Animated Animal Pack** ([page](https://quaternius.com/packs/ultimateanimatedanimals.html)). CC0, in FBX, OBJ, Blend and glTF. It has 12 animals "each with more than 12 unique animations"; the page names Attack, Death, Kicks, Gallops, Walk and Jump. A [GDevelop listing](https://gdevelop.io/fr-fr/asset-store/free/3d-animated-animals-3d-animated-animals) credited to Quaternius lists **Cow** and **Bull** among the land animals. **Unconfirmed:** whether there are exact "Eating" or "Idle" clips, so open the .blend to check. Best fit for both the herd and the monster: Gallop can serve as run/charge and Attack as a headbutt.
- Single Quaternius models on Poly Pizza, all CC0: [Cow (tagged Animated)](https://poly.pizza/m/26zM1outCr), [Cow](https://poly.pizza/m/5XSc2Fka3F), [Bull (tagged Animated)](https://poly.pizza/m/a8PIIYwF7r).
- Older pack: [LowPoly Animated Animals](https://quaternius.itch.io/lowpoly-animated-animals). CC0, with Death, Idle, Jump, Run and Walk.
- PS1 restyle: these models are already low-poly. Swap the flat colours for a 64–128 px texture painted in Krita.

**Farm and buildings**
- [Quaternius Farm Buildings](https://quaternius.com/packs/farmbuildings.html): CC0, 13 models. The page does not list what they are.
- Quaternius [Farm Animal Pack](https://quaternius.com/packs/farmanimal.html) (7 animals) and Ultimate Crops: both CC0.
- No free combine harvester was found. Build one from boxes in Blender.

**Vehicles**
- [GGBot PSX Style Cars](https://ggbot.itch.io/psx-style-cars): **CC0**, name your own price. Eight cars of 304–476 tris each, including a 4-door saloon, station wagon, sedan (with police and taxi versions), a burned-out car and a step van. 128 px textures, plus .ogg sounds. A perfect PS1 fit for the "old boxy car".
- [Kenney Car Kit](https://kenney.nl/assets/car-kit): CC0, 45 assets. The page does not list the contents.
- Tractor: ["Tractor" by Poly by Google](https://poly.pizza/m/5TGoA5N14c5). **CC BY 3.0**, OBJ and glTF, credit required.
- Bicycle: ["Bike" by Zsky](https://poly.pizza/m/NHjJnFYYCc) and ["old bike" by Aeron Quick](https://poly.pizza/m/bgT_0ItQRxd). Both **CC BY**, and neither is rigged. For riding you only need to split the wheels and pedals and spin them in code.

**Police station, interior and 2000s props**
- [Kenney Furniture Kit](https://kenney.nl/assets/furniture-kit): CC0, 140 assets. Its CC0 ["Television Vintage"](https://poly.pizza/m/aSmz6H8aeu) works as a CRT TV.
- Quaternius Ultimate House Interior and Ultimate Furniture packs: CC0.
- [Retro Horror Item Kit (3Dexter)](https://3dexter.itch.io/retrohorrorkit): CC0. Handheld radio, folding knife, flashlight, lock and key; 3,122 tris in total.
- Button mobile phone: no confirmed free model was found. It is a simple model to make yourself.
- Gore: no confirmed **CC0 3D** gore pack exists. [Meat Torso PSX](https://cursedlake.itch.io/meat-torso-psx-style) requires credit, and [Meats Retro PSX](https://bentcaninteractive.itch.io/psxmeats) is paid. Make your own: simple Blender shapes plus Krita textures.
- Paid, for reference only: [PSX Mega Pack](https://pizzadoggy.itch.io/psx-mega-pack) has 590+ assets for €11.97–19.95, and its license PDF bans feeding the assets into AI.

**Terrain textures (Poly Haven, CC0)** ([API list](https://api.polyhaven.com/assets?type=textures&categories=terrain))
- `dry_ground_01`, `dry_mud_field_001`, `mud_cracked_dry_03`, `brown_mud_dry`, `gravel_road`, `grass_path_2`. ambientCG has more, also CC0.
- For the PS1 look, scale them down to 128–256 px and use nearest-neighbour filtering.

**Humans and Mixamo**
- [Quaternius Universal Base Characters](https://quaternius.com/packs/universalbasecharacters.html): CC0. Humanoid rig "compatible with retargeting in any engine", in FBX and glTF.
- It pairs with the [Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html): CC0, with 120+ animations in the full version and a free "Standard" portion.
- [Quaternius Ultimate Modular Men](https://quaternius.com/packs/ultimatemodularcharacters.html) (and Women): CC0, 11 characters and 24 animations.
- MPFB2 inside Blender 4.2+ (version 2.0.17 on [Blender Extensions](https://extensions.blender.org/add-ons/mpfb/versions/), July 2026). Make young adults, export, then auto-rig in Mixamo. The farmer: an MPFB body scaled to 2.5 m.

**First-person arms**
- [drillimpact PSX First Person Arms](https://drillimpact.itch.io/psx-first-person-arms-free): **CC0**, in FBX, GLB and Blend. Rigged and animated (relax, push, jab, grab, guard, knife clips). 512 px textures, with bare-hand and black-glove versions. The author says no credit is needed. An excellent fit.

## 3. Engine and middleware

- **Godot (MIT).** Source: the [docs page for 4.7](https://docs.godotengine.org/en/stable/about/complying_with_licenses.html).
  - You must include the license text somewhere in the game. A credits screen, a "Third-party Licenses" menu, or a file next to the .exe all work.
  - Suggested wording: "This game uses Godot Engine, available under the following license:", then the two copyright lines and the MIT text.
  - Third-party parts are listed in [`COPYRIGHT.txt`](https://raw.githubusercontent.com/godotengine/godot/master/COPYRIGHT.txt). The docs suggest shipping it as `GODOT_COPYRIGHT.txt`.
  - Code can fetch the text: `Engine.get_license_text()`, `Engine.get_copyright_info()` and `Engine.get_license_info()`.
- **Godot's third-party parts** (from COPYRIGHT.txt):
  - FreeType: FTL. The [Godot 3.5 docs](https://docs.godotengine.org/en/3.5/tutorials/legal/complying_with_licenses.html) required this line: "Portions of this software are copyright © <year> The FreeType Project (www.freetype.org). All rights reserved." Keep it.
  - ENet: MIT. mbedTLS: Apache-2.0. Basis Universal: Apache-2.0. Jolt: MIT. Bundled fonts: OFL.
- **Jolt Physics:** [MIT](https://github.com/jrouwe/JoltPhysics). Since [Godot 4.6](https://godotengine.org/releases/4.6/) it is the default for new 3D projects, and in 4.7 it is built in. It is already covered by Godot's notices.
- **GodotSteam:** MIT. It moved to [Codeberg](https://codeberg.org/godotsteam/godotsteam); the GitHub copy was archived on 10 Nov 2026. Codeberg lists version 4.24 with Steamworks SDK 1.65. GodotSteam's version numbers are **not** Godot version numbers.
- **Steamworks SDK** ([access agreement](https://partner.steamgames.com/documentation/sdk_access_agreement)):
  - §1.1(b) lets you distribute the files from `redistributable_bin` (that is where `steam_api64.dll` lives) with your game, in object code form.
  - Reverse engineering is banned, and Valve reserves all other rights. My inference: do not publish the SDK headers in a public repo.
  - No credit requirement was seen. **Unconfirmed.**
- **GUT:** [MIT](https://github.com/bitwes/Gut). Version 9.7.1 targets Godot 4.7.x only.
- **gdUnit4:** [MIT](https://github.com/godot-gdunit-labs/gdUnit4). v6.2.x supports 4.5 through 4.7.1, and master (v7.0.0) supports 4.7 and up. 4.7.2 is not listed, but [4.7.2](https://godotengine.org/article/maintenance-release-godot-4-7-2/) reports no known incompatibilities with 4.7.1.
- **gdtoolkit (gdformat/gdlint):** MIT. Latest is [4.5.0 (9 Oct 2025)](https://pypi.org/project/gdtoolkit/), installed with `pip install "gdtoolkit==4.*"`. It may not understand syntax added in 4.6 or 4.7, so test it on your code.
- Test addons are for development only. Exclude them in the export filters so they are not shipped.

## 4. Free tools

- **DAWs**
  - [LMMS](https://lmms.io/): GPL-2.0, with VST support on 64-bit Windows.
  - [Waveform Free 14](https://www.tracktion.com/products/waveform-free): "completely unlimited", with no track limit or trial expiry, and VST/VST3 support. The page says nothing about commercial use.
  - **Cakewalk by BandLab is retired.** Per [cakewalk.com](https://www.cakewalk.com/sonar), activation renewals ended on 31 Dec 2025 (an FAQ on the same page says 1 Aug 2025). Its successor, Sonar, has a free tier that needs a BandLab account and is limited (for example, one arranger track).
- **Instruments**
  - Vital: the [EULA](https://vital.audio/eula) allows commercial music without asking permission, but you may not redistribute unaltered presets or wavetables. The Basic tier is free per [press](https://www.musicradar.com/news/vital-is-an-eye-catching-spectral-warping-wavetable-synth-plugin-that-you-can-have-for-free). To be strict about your no-AI rule, skip its text-to-wavetable feature (my suggestion).
  - [Spitfire LABS](https://support.spitfireaudio.com/en/articles/11815239-are-spitfire-audio-sample-libraries-royalty-free-and-can-i-use-them-on-commercial-recordings) (article dated 21 Jul 2025): recordings are royalty-free, including commercial releases. You cannot use the sounds to build another sample library.
- **Audacity:** GPL. The [FAQ](https://www.audacityteam.org/FAQ) puts no restrictions on the audio you make.
- **Blender**
  - MPFB2: see task 2.
  - Rigify is bundled with Blender and has Basic Quadruped and Horse metarigs ([manual](https://docs.blender.org/manual/en/dev/addons/rigify/basics.html)). You would only need it if the Quaternius clips are not enough. Export deform bones only.
- **Level design**
  - [func_godot](https://github.com/func-godot/func_godot_plugin): MIT. Works with TrenchBroom, J.A.C.K., NetRadiant Custom and Hammer.
  - [TrenchBroom](https://github.com/TrenchBroom/TrenchBroom): GPL-3.0. The GPL covers the program, not your maps (my inference).
  - [Cyclops Level Builder](https://github.com/blackears/cyclopsLevelBuilder): MIT. Version 1.5.0 works with Godot 4.7+.
  - CSG nodes are built into Godot.

## 5. GitHub free plan and Git LFS

- **Free plan** ([pricing](https://github.com/pricing)): unlimited public and private repos, unlimited collaborators, 2,000 Actions minutes per month and 500 MB of Packages storage.
- **LFS quota** ([docs](https://docs.github.com/en/billing/concepts/product-billing/git-lfs)): **10 GiB of storage and 10 GiB of bandwidth per month**. The largest LFS file allowed on Free is 2 GB.
- **Normal Git files** ([limits](https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github)): a warning at 50 MiB and a block at 100 MiB. Keep repos ideally under 1 GB, and under 5 GB is strongly recommended.
- **Bandwidth**: every LFS download counts against the owner, including your own downloads, a friend's clones, forks and Actions. Uploads do not count.
- **If you go over with no payment method:**
  - Storage: clones get only pointer files, and you cannot push new files.
  - Bandwidth: LFS is switched off until next month.
  - With a $0 budget, LFS is blocked for the rest of the month.
- **Alternatives**
  - [GitLab Free](https://docs.gitlab.com/user/storage_usage_quotas/): 10 GiB per project (repo plus LFS). Over that, the project becomes read-only.
  - [Azure Repos](https://learn.microsoft.com/en-us/azure/devops/repos/git/manage-large-files?view=azure-devops): LFS "for free". Repos up to 250 GB, pushes up to 5 GB.
  - [Bitbucket Free](https://support.atlassian.com/bitbucket-cloud/docs/storage-policy-for-git-lfs-with-bitbucket/): 1 GB of LFS.
  - Always keep a local or external-disk backup as well.

## 6. Tracking licenses and the credits screen

1. **One file is the source of truth:** `docs/licenses/assets.csv`. Columns: `id, files (res:// paths), title, author, source_url, license (SPDX, e.g. CC0-1.0, CC-BY-4.0, OFL-1.1), license_url, downloaded_on, attribution_text, modified (what changed), proof`.
2. **Keep proof.** Put the pack's `LICENSE.txt` next to the asset, for example `res://assets/third_party/<source>/<pack>/LICENSE.txt`. Save a PDF of the license page, or a [Wayback Machine](https://web.archive.org/save) snapshot, into `proof`.
3. **Rule:** no file goes into `res://assets/third_party/` without a row in the CSV. Before each release, a small script checks that every third-party file has a row.
4. **Credit text format:** Title, Author, Source, License. Example: *"Tractor" by Poly by Google, via Poly Pizza, CC BY 3.0*. Credit CC0 authors too; it is optional but polite.
5. **In the game**
   - Export the CSV to `credits.json`. A Credits scene shows your team, then the assets grouped by type.
   - A "Third-party licenses" screen shows `Engine.get_license_text()`, the entries from `Engine.get_copyright_info()`, the FreeType line, the GodotSteam MIT text and the OFL text for each font.
6. **Ship a file as well:** `THIRD_PARTY_NOTICES.txt` and `GODOT_COPYRIGHT.txt` next to the .exe in the Steam depot.

---

## Recommendations for CowHorror

1. **Use CC0 by default.** Quaternius (cow herd and monster base, humans, buildings, furniture), Kenney, Poly Haven and ambientCG textures, GGBot PSX cars, the drillimpact arms and the 3Dexter props.
2. **Characters.** Use MPFB2, then the Mixamo auto-rig, then Mixamo animations retargeted in Godot. The other route is Quaternius Universal Base Characters with the Universal Animation Library. Build the farmer from a scaled MPFB body.
3. **Cow monster.** Reshape the Quaternius Bull or Cow in Edit Mode without deleting vertices, so the existing rig and clips still work.
4. **Sound.** Use the Sonniss GDC bundles: the [2026 bundle](https://gdc.sonniss.com/) is 7.47 GB, and the archive of the previous years is over 200 GB. Add freesound **filtered to CC0**, plus your own recordings. Only use CC BY when a sound is special.
5. **Music.** Compose it yourself (LMMS or Waveform Free, plus Vital Basic and Spitfire LABS). Do not use Incompetech for the main theme, because it is recognisable.
6. **Fonts.** Use Google Fonts under OFL, and ship each font's OFL.txt.
7. **Never use:** BBC SFX, NC or Sampling+ sounds, BY-SA or GPL art, or AI-labelled items.
8. **Repo.** Use a GitHub private repo with LFS only for game-ready binaries. Keep raw source art (.blend, .kra, WAV masters) backed up outside GitHub, or watch the 10 GiB limit.

## Confidence / open questions

- **High** (primary page read today): Kenney, Quaternius, Poly Haven, ambientCG, Sonniss, Pixabay, Incompetech, OFL, MPFB2, Godot docs, GUT/gdUnit4/GodotSteam/Jolt licenses, GitHub/GitLab/Azure limits.
- **Medium:**
  - Mixamo: the helpx page returned 403. I relied on its search snippet and the 2022 Adobe community FAQ, written during a "technology preview".
  - Zapsplat (403, secondary sources only), BBC (press only) and OpenGameArt (403, forum drafts only).
  - Cakewalk's end date: the same page gives two dates.
- **Unconfirmed:**
  - Exact animation clips in the Quaternius animal pack.
  - Contents of Farm Buildings and the Car Kit.
  - Whether Steam counts as "DRM" for CC BY 3.0.
  - Commercial-output terms for Waveform Free and Sonar.
  - The Vital Basic price (the vital.audio page shows no price).
  - gdtoolkit support for 4.6/4.7 syntax.
  - Any Steamworks credit requirement.
- **Next:** read each pack's bundled license .txt after downloading. Confirm the GodotSteam build for Godot 4.7.2 on Codeberg. Check the Mixamo FAQ in a browser.
