# CowHorror — Research Summary (Step 2)

Researched 2026-12-10. Full notes with every source link are in `docs/research/`:

| File | Topic |
|---|---|
| `01_networking.md` | Godot 4.7 multiplayer, GodotSteam, voice, vehicles |
| `02_ps1_visuals.md` | PS1 look in Godot 4.7 |
| `03_horror_design.md` | Pursuer AI, co-op horror design |
| `04_steam_business.md` | Steam rules, market, timelines |
| `05_assets_licenses.md` | Free assets, licenses, tools |

## 1. Multiplayer, GodotSteam, voice, vehicles

- **Godot 4.7.2** is real and the latest 4.7 release (18 Aug 2026). **4.8 is in release candidate** (RC3, 8 Dec 2026), so we stay on 4.7.2. [godotengine.org/download/archive](https://godotengine.org/download/archive/)
- **Jolt is the default 3D physics engine** since 4.6, and new Windows projects use Direct3D 12. 4.7 has no multiplayer breaking changes, but the audio players' `area_mask` default changed to 0 (it matters for reverb zones). [Upgrading to 4.7](https://docs.godotengine.org/en/4.7/tutorials/migrating/upgrading_to_godot_4.7.html)
- **Architecture:**
  - Host = peer 1 owns the world. Each player owns its own body, with authority set in `_enter_tree`.
  - Clients send `any_peer` requests that the host validates.
  - Levels change through a level spawner, not `change_scene_to_file`. [Scene replication article](https://godotengine.org/article/multiplayer-in-godot-4-0-scene-replication/)
- **GodotSteam** moved to Codeberg. v4.24 (Nov 2026) supports 4.7.2, and its GDExtension includes `SteamMultiplayerPeer` (with a security fix in 4.24). MIT license. Test with app 480 + friends-only lobbies + overlay invites. [codeberg.org/godotsteam](https://codeberg.org/godotsteam/godotsteam/releases)
- **Voice:** Steam Voice through GodotSteam, sent with normal Godot RPCs, so it works on ENet too. Playback through `AudioStreamGenerator` in 3D. Fallback: TwoVoip (MIT). [Voice tutorial](https://godotsteam.pages.dev/tutorials/voice/)
- **Vehicles:** `VehicleBody3D` has "known issues". There is no tested networked car example for 4.7, and a passenger-stutter report exists. **The highest-risk feature:** build arcade first. [VehicleBody3D docs](https://docs.godotengine.org/en/4.7/classes/class_vehiclebody3d.html)
- **Internet tests:** Steam app 480 (no port forwarding). Before that, Radmin VPN (free; Tailscale's and ZeroTier's free tiers say "non-commercial").
- **Note:** research file 01 was written when the plan was for 2 players (`max_clients = 1`, a lobby of 2). The plan is now 1–4 players: `max_clients = 3` and a lobby of 4.

## 2. PS1 look

- **What 4.7 lacks:**
  - Godot 4.7 has **no `noperspective`**, so the affine warp is done with a UV × depth trick.
  - Built-in vertex lighting **can't receive spot/omni shadows in Forward+**, so we use per-pixel lighting.

  [Shading language](https://docs.godotengine.org/en/4.7/tutorials/shaders/shader_reference/shading_language.html), [issue #97995](https://github.com/godotengine/godot/issues/97995)
- **Low resolution:** a SubViewport with integer shrink (crisp square pixels, UI at full resolution) is preferred. 4.7 also added a Nearest 3D scaling mode.
- **Dither** goes in a 2D shader after tonemapping. CompositorEffect runs before tonemapping, so it doesn't fit.
- **Volumetric fog and shadow maps don't get cheaper at low resolution,** so they need quality settings. Turn all anti-aliasing off. [Volumetric fog](https://docs.godotengine.org/en/4.7/tutorials/3d/volumetric_fog.html)
- **Open-source references:** MenacingMecha psx demo (MIT), psx_visuals_gd4 (MIT). "PSX Look Free" is CC BY. Shadertoy ports on godotshaders.com are often **non-commercial**.
- **Accessibility:** offer toggles for jitter, dither and head bob, plus a "Clean" preset.

## 3. Horror AI and co-op design

- **Alien: Isolation:**
  - The director knows where the player is but sends the alien only to an area.
  - The alien's senses never cheat.
  - A menace gauge forces retreats.
  - Escalation comes after the player escapes, never after deaths.

  [Game Developer](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation)
- **Left 4 Dead:** build-up → peak → relax phases; "constant, unchanging combat is fatiguing". [GDC 2009](https://www.slideshare.net/slideshow/ai-left-4-dead/19893053)
- **Monster rules must be readable:** players need a "mental model" of the monster (SOMA). Uncapped "learning" AI frustrates players (Hello Neighbor).
- **Mic detection:**
  - Use loudness only, scaled by distance.
  - Make it optional (Phasmophobia; Alien: Isolation 2, Oct 2026).
- **Target selection:** a weighted score with sticky targeting and hysteresis, to avoid ping-pong between players.
- **Hiding:** safe unless there is a cue (seen entering, noise, repeated use). Holding breath costs stamina.
- **Co-op dilutes fear.** Counter it with fewer, deadlier threats, separation and proximity voice. Death = "relief and repetition" (Frictional), so short, readable doom and frequent checkpoints.
- **Gaps:** no designer source exists on preventing two monsters from teaming up, or on rubber-banding in vehicle chases. Both must be solved by prototyping.

## 4. Steam business

- **Fees and waits:**
  - $100 per app, paid back after $1,000 adjusted gross revenue.
  - **21 days** between paying and release.
  - Coming Soon page ≥ 2 weeks before launch.
  - Builds currently take **up to 12 business days** to review (Nov 2026).

  [Onboarding](https://partner.steamgames.com/doc/gettingstarted/onboarding)
- **Assets:** header 920×430, small 462×174, main 1232×706, vertical 748×896, plus library images; ≥ 5 screenshots at 1080p; a gameplay trailer is required. Capsules are PG-13 with the title only. [Store assets](https://partner.steamgames.com/doc/store/assets/standard)
- **AI disclosure:** code assistants are exempt (Jan 2026 rewrite). **AI art, sound, voice or translation that players experience must be disclosed.** [Content survey](https://partner.steamgames.com/doc/gettingstarted/contentsurvey)
- **Next Fest requires a demo,** so CowHorror can't enter. Feb 2027 Next Fest is cancelled; the next is June 2027. Use **Steam Playtest** instead (doesn't affect reviews or wishlists).
- **Refunds:** within 14 days and under 2 hours of play, so short cheap games see 15–20%+.
- **Benchmarks:**
  - about 7k wishlists at launch is a floor (HTMAG);
  - first-week sales ≈ 0.15× wishlists (GameDiscoverCo, games with 25k+ wishlists).
- **Market:** similar games sell at $5.99–$9.99. The developer chose **$2.99** (a recorded decision; see `RISKS_BUDGET.md` R8).
- **Payouts:** officially blocked only for sanctioned countries (Crimea, Cuba, Iran, North Korea). Community reports describe hard routes for Russia and Belarus and workable ones for Kazakhstan. **Check before paying.**
- **Time estimate:** 18–24+ months at 20 h/week (low confidence). Building multiplayer in from the start saves 1–6 months compared with adding it later.

## 5. Assets and licenses

- **CC0 (safe, no credit needed):** Kenney, Poly Haven, ambientCG, most Quaternius packs (some use QAL: no reselling; **check each pack's .txt**), MPFB2 core assets.
- **Mixamo:** royalty-free in games; don't share the raw files; humanoids only.
- **Sonniss GDC bundles:** royalty-free and commercial; no reselling the sounds as sounds; no AI training.
- **freesound:** CC0 / CC BY only; **never NC or Sampling+**.
- **Avoid:** BBC Sound Effects (non-commercial); CC BY-SA and GPL art on OpenGameArt; AI-labelled uploads.
- **Best finds:**

| Need | Asset | License |
|---|---|---|
| Cow | Quaternius Ultimate Animated Animal Pack (cow and bull) | CC0 |
| Cars, incl. a police car | GGBot PSX Style Cars | CC0 |
| First-person arms | drillimpact PSX First Person Arms | CC0 |
| Small props | 3Dexter Retro Horror Item Kit | CC0 |
| Tractor | Poly Pizza | CC BY |
| Bikes | Poly Pizza | CC BY |

- **Engine notices:** Godot's MIT text + `COPYRIGHT.txt` (FreeType line) must ship in the game. The GodotSteam MIT text too. Steam's `steam_api64.dll` may be redistributed.
- **GitHub Free:** unlimited private repos; LFS 10 GiB storage + 10 GiB bandwidth per month.
- **Cakewalk is retired;** use LMMS or Waveform Free with Vital (free) and Spitfire LABS.

## 6. What this research changed in the plan

1. Stay on Godot 4.7.2; GodotSteam GDExtension ≥ 4.24.
2. Steam (app 480) and voice moved **early** (Stage 3), so friends can test over the internet without port forwarding.
3. Vehicles: arcade first, physics only if it passes a test (Stage 8).
4. Per-pixel lighting plus a custom PSX shader (vertex lighting can't do flashlight shadows).
5. The Director rules "one hunter at a time" and "no pincers"; the cow and the farmer use opposite senses.
6. Death: a short, visible doom; checkpoints before every chase.
7. The no-demo decision means no Next Fest, so Steam Playtest + creators + clips take its place.
8. Payout route check before paying the fee.
9. License table + saved proof for every asset.
