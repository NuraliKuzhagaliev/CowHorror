# 04 — Steam business research for CowHorror

Research date: **2026-12-10**. Steam rules change often. Every bullet has its source and date. "Unconfirmed" means I could not find an official or solid source.

---

## 1. Steam Direct: fee, onboarding, payouts, waiting periods, review times

**Fee and recoup**
- **$100 per app.** The fee is not refundable. Valve pays it back to you once the game reaches **$1,000 Adjusted Gross Revenue**. Source: [Steamworks: Steam Direct Fee](https://partner.steamgames.com/doc/gettingstarted/appfee) (official, no date shown, read 2026-12-10).
- Valve's standard revenue share is **30%** for games earning under $10M. Source: [PC Gamer, Dec 2018](https://www.pcgamer.com/uk/valves-new-revenue-sharing-favours-big-budget-games-and-indie-devs-arent-happy). This is old, but I found no newer change.

**Onboarding steps** ([Steamworks: Onboarding](https://partner.steamgames.com/doc/gettingstarted/onboarding), read 2026-12-10)
- Steps in order: sign the NDA and the Steam Distribution Agreement, pay the fee, enter company info, enter bank info, do the tax interview, then identity verification.
- You can sign up as a **"Sole Proprietorship"** under your real legal name. The **bank account name must match** that name.
- Tax interview: non-US people fill in a W‑8BEN-style form. Verification "may take **up to 30 days**". The FAQ says the interview itself takes 5–10 minutes ([Steamworks FAQ](https://partner.steamgames.com/doc/gettingstarted/faq)).
- **There is a 21-day wait between paying the fee and releasing the game.** Older guides say 30 days or one month (e.g. Xsolla, 2021). The current official page says 21 days.
- **New (2026-11-30):** Valve says new Steam Direct partners are "waiting longer than normal to complete the onboarding process" ([Aftermath, 2026-11-30](https://aftermath.site/valve-cancel-next-fest-steam/)). Allow extra time.

**Payouts and sanctions**
- Valve pays in **USD only**, by the 30th of the month after the sales. It may hold payouts until you have earned at least $100 ([Payments FAQ](https://partner.steamgames.com/doc/finance/payments_salesreporting/faq)).
- Valve does not do business with "Sanctioned Countries including **Crimea, Cuba, Iran, and North Korea**" or with people on the OFAC SDN list ([Steamworks FAQ](https://partner.steamgames.com/doc/gettingstarted/faq), read 2026-12-10). Older text also listed Syria.
- **Russia:** In 2022 Valve's bank started requiring intermediary-bank SWIFT details, and Valve will not pay sanctioned banks or banks cut off from SWIFT ([GameWorldObserver, 2022-04-21](https://gameworldobserver.com/2022/04/21/valve-resumes-payments-to-russian-and-ukrainian-devs-following-suspension)). A community guide [STEAMиздат](https://steam-izdat.github.io/02-russia/raiffeisenbank/) (marked "current 2026-11"; *not official*) reports the following:
  - **Raiffeisenbank is the only Russian bank still receiving Valve payouts.** Chelyabinvestbank was sanctioned in May 2026.
  - Payouts work for **sole proprietors (ИП) and companies (ООО)**. A personal account is charged a **50% fee**, and there is **no option for self-employed (самозанятые)**.
  - US tax withheld: **Russia 30%**, **Kazakhstan 10%**, **Georgia and Armenia 0%**.
  - Steam's store region must match where you live. Paying with a VPN or someone else's card breaks Steam rules.
- **Belarus:** Valve stopped bank payments to Belarus in 2022 ([Wccftech, 2022](https://wccftech.com/steam-cuts-off-developer-publisher-payments-to-russia-belarus-and-ukraine/)). The community guide reports only one fragile route as of 2026: Neo Bank Asia, routed through Kazakhstan. It also says Valve refused in writing to pay a Priorbank account in 2026-09 ([STEAMиздат Belarus](https://steam-izdat.github.io/03-other-countries/belarus/)).
- **Central Asia** (all from the same community guide; [Kazakhstan](https://steam-izdat.github.io/03-other-countries/kazakhstan/), [changelog](https://steam-izdat.github.io/changelog/)):
  - Kazakhstan: Kaspi and Bank CenterCredit receive Valve SWIFT payments. Banks may question regular payouts going into a personal account, and there have been tax audits.
  - Kyrgyzstan: a warning about an IBAN mistake with Ayyl Bank.
  - Uzbekistan: one reported successful payout to Kapital Bank.
  - I found no official Valve statement on any of these countries.

**Review times and minimum visibility**
- **The Coming Soon page must be public for at least 2 weeks before release** ([Coming Soon](https://partner.steamgames.com/doc/store/coming_soon), [Releasing](https://partner.steamgames.com/doc/store/releasing)).
- **Store page review:** normally 3–5 business days. Valve says to submit **at least 7 business days** before you want the page live ([Review Process](https://partner.steamgames.com/doc/store/review_process)).
- **Build review:** normally 3–5 business days. On **2026-11-03** Valve said it was "taking **up to 12 business days**", mostly because it has to re-review games that failed the first time ([Make Tech Easier, 2026-11-14](https://maketecheasier.com/steam-build-review-backlog-delays/); [Valve post](https://steamcommunity.com/gid/103582791433666425/announcements/detail/696528162820984746)).
- **New build checklist:** before you submit, launch the game through the Steam client and play it for at least 5 minutes. You must also declare the redistributables it needs (DirectX/VC++). For multiplayer games, give reviewers a way to test multiplayer.
- **The game does not go live automatically.** You press "Release App" yourself.

---

## 2. Store page assets (current sizes)

Source: [Store Graphical Assets](https://partner.steamgames.com/doc/store/assets/standard), [Library Assets](https://partner.steamgames.com/doc/store/assets/libraryassets), [Asset Rules](https://partner.steamgames.com/doc/store/assets/rules). All read 2026-12-10.

| Asset | Size (px) | Notes |
|---|---|---|
| Header capsule | **920×430** | Required. Smaller versions are made from it automatically. |
| Small capsule | **462×174** | Required. The logo should nearly fill it. |
| Main capsule | **1232×706** | Required. Used in the front-page carousel. |
| Vertical capsule | **748×896** | Required. Used in seasonal sales. |
| Page background | 1438×810 | Optional. |
| Screenshots | **≥1920×1080, 16:9, at least 5** | Gameplay only. Gory ones must *not* be marked "all ages". |
| Library capsule | 600×900 | Logo required, no other text. |
| Library header | 920×430 | Falls back to the store header if you skip it. |
| Library hero | 3840×1240 | **No text at all.** Keep key art inside the central 860×380 safe area. |
| Library logo | 1280 wide and/or 720 tall, transparent PNG | Logotype only. |

- **Capsule rules (in force since 2022-09-01):** only the artwork, the game name and an official subtitle.
  - Not allowed: review scores, awards, discount text, calls to action ("Wishlist now"), and pictures of other products.
  - All capsules must be **PG‑13**. Keep gore and the naked monster off the capsules.
- **Trailer:** "we require at least one marked as gameplay." Max 1920×1080, 30 or 60 fps, H.264/AAC, 5,000+ Kbps. Shoppers may give it "less than 10 seconds", often with the sound off ([Trailers](https://partner.steamgames.com/doc/store/trailer)).
  - Conflict: Zukowski (2025) wrote that Valve no longer requires a trailer. The official review page says one is required. **Follow the official page.**
- **Short description:** the official page only says "a few hundred characters", plain text. Third-party tools report a hard limit of **300 characters** ([Steam Page Analyzer](https://www.steampageanalyzer.com/blog/steam-short-description-guide)). That figure is not official.

---

## 3. AI content disclosure

- In **January 2026** Valve rewrote the AI disclosure section ([VGC](https://www.videogameschronicle.com/news/valve-has-significantly-rewritten-steams-rules-for-how-developers-much-disclose-ai-use), [TechPowerUp, 2026-01-16](https://www.techpowerup.com/345302/steam-ai-disclosure-gets-clarification-for-ai-in-dev-tools)).
  - **What must be disclosed:** AI-generated content that **ships with the game and is consumed by players**, plus AI used in **store page and marketing materials**.
  - **What need not be disclosed:** dev tools such as code assistants. The form says "Efficiency gains through the use of these tools is not the focus of this section" ([Content Survey](https://partner.steamgames.com/doc/gettingstarted/contentsurvey)).
- **Pre-generated content** (made during development) is reviewed like any other content.
- **Live-generated content** (made while the game runs) also needs a description of your guardrails. Players get an overlay button to report illegal output.
- I found no newer change after January 2026. **Watch out:** **localization** is listed as player-facing content. If AI translates the EN↔RU text or generates voice, that counts and must be disclosed.

---

## 4. Age ratings and mature content

- **The content survey has 3 sections:** General Content, Mature Content and Generative AI ([Content Survey](https://partner.steamgames.com/doc/gettingstarted/contentsurvey)).
  - The General section **produces ratings for several regional rating boards** through Valve's own process. Valve's docs do not mention IARC.
  - The Germany page warns: **do not enter a USK rating you got through IARC on another store** ([Germany](https://partner.steamgames.com/doc/gettingstarted/contentsurvey/germany)).
- You must disclose **all** adult content in the build, even content players cannot reach.
- **How the store filters games:** players choose content preferences. The store categories are "Some Nudity or Sexual Content", "Frequent Violence or Gore", "General Mature Content" and "Adult Only Sexual Content". If a game has something the player chose to avoid, they see a warning page before the store page ([Age gate](https://partner.steamgames.com/doc/store/age_gate)).
  - The category names come from user copies of Steam's preferences page, not from Valve docs. Medium confidence.
- **Germany:** since **2024-11-15**, games without a valid German rating are hidden in Germany. Valve can give the rating from your survey answers. Content not allowed in Germany must be disclosed, and the game may then be hidden there.
  - I found **no source on cannibalism or gore specifically** (open question).
- **UK:** since **2025-08-29**, players must have a credit card on file to see mature content ([GamingOnLinux, 2025-08](https://www.gamingonlinux.com/2025/08/steam-uk-users-will-now-need-a-credit-card-to-access-mature-content-due-to-the-online-safety-act)).
- **Australia:** since **2026-09-09**, players need a credit card check to see **R18+** games ([Game Developer, 2026-09-10](https://www.gamedeveloper.com/pc/report-steam-now-requires-australian-users-to-verify-their-age-with-credit-cards)). Reports disagree on whether MA15+ is also gated. One developer reports the Classification Board's rule that online games must be classified, which Steam does not enforce ([Notebookcheck](https://www.notebookcheck.net/Schedule-I-restricted-on-Steam-in-Australia-due-to-classification-issue.1019089.0.html)).
  - So a gory game reaches **fewer players in the UK and Australia**.
- **Non-sexual nudity (a monster with no genitals):** I found **no Valve rule** that covers this case. The safe approach:
  - Disclose it honestly in the survey.
  - Describe it plainly ("non-sexual nude creature, no genitals").
  - Keep it off capsules and off all-ages screenshots.
  - Valve has asked other developers for builds showing disclosed scenes ([PC Gamer](https://www.pcgamer.com/steams-rules-about-adult-content-continue-to-baffle)).

---

## 5. Reviews, wishlists, Next Fest, Playtest, discounts, pricing, refunds

**Reviews**
- **A score appears after 10 reviews.** Only reviews from **Steam purchases** count. Reviews from key activations are shown but not counted ([Steam reviews doc](https://partner.steamgames.com/doc/store/reviews); [PC Gamer, 2025-08](https://www.pcgamer.com/games/steam-launches-language-specific-review-scores-because-customers-in-different-regions-of-the-world-may-have-vastly-different-experiences-from-each-other-for-the-same-game)).
- Separate scores per language appear only after more than 2,000 reviews, with at least 200 in that language (since 2025-08-18).
- Below 40% ("Mostly Negative") Steam is less likely to feature the game.
- Label thresholds (e.g. "Overwhelmingly Positive" = 95% and 500+ reviews) are community-documented, not official ([Steam Page Analyzer](https://www.steampageanalyzer.com/blog/steam-review-score-thresholds)).

**Wishlists**
- **Why they matter:** Steam emails wishlisters when the game launches. Valve says early wishlists convert as well as late ones ([Coming Soon](https://partner.steamgames.com/doc/store/coming_soon)).
- **Chris Zukowski (HTMAG; first posted 2022, updated 2026-06)** ([How many wishlists](https://howtomarketagame.com/2022/09/26/how-many-wishlists-should-i-have-when-i-launch-my-game/)):
  - **~7,000 wishlists at launch is a floor.**
  - After Steam's June 2026 changes, the Popular Upcoming median on one sampled day was **13,270**.
  - Estimates for the new Personal Calendar: "Bronze" 5k–32k, "Silver" 8k–60k.
- **GameDiscoverCo (2025-11-03):**
  - For games with **over 25k wishlists**, median first-week sales = **0.15× wishlists**. For games priced above $10, it is **0.10×**.
  - Results range from 10× worse to 20× better than the median.
  - Games that underperformed had pre-release periods averaging **411 days**, versus **214 days** for games that did well ([GameDev Reports summary](https://gamedevreports.substack.com/p/gamediscoverco-the-state-of-steam)).
  - There is no published benchmark for small, cheap games. Treat 0.1–0.2× as a rough guess.

**Steam Next Fest** ([Next Fest](https://partner.steamgames.com/doc/marketing/upcoming_events/nextfest))
- **A public demo is required.** Only unreleased games can enter, and each game gets **one Next Fest**.
- **February 2027 is cancelled** (announced 2026-11-30). The next one is **June 14–21, 2027** ([Shacknews](https://shacknews.com/article/151510/steam-next-fest-feb-2027-canceled)).
- **With no demo, CowHorror cannot enter Next Fest at all.**

**Steam Playtest** ([Playtest](https://partner.steamgames.com/doc/features/playtest))
- A free, separate "child" app. Players sign up on your store page. In "limited" mode you let in batches of people; in "open" mode everyone gets in.
- It **does not affect wishlists or reviews** (testers cannot review the game).
- It is **not under NDA**. You can also hand out playtest keys, for example to creators.
- **Charging money is not allowed.**

**Discounts** ([Discounts](https://partner.steamgames.com/doc/marketing/discounts))
- **Launch discount:** 10–40% off, for 7–14 days.
- **No other discount for 30 days after release.**
- At least 30 days between discounts; seasonal sales are exempt from that gap.
- A price increase blocks discounts for 30 days.

**Regional pricing** ([Pricing](https://partner.steamgames.com/doc/store/pricing))
- 37 currencies. Valve suggests regional prices from your USD price.
- Minimum base price ≈ the $0.99 tier. The $4.99 tier can be discounted up to 90%.
- **No price changes in the first 30 days after release.**

**Refunds**
- **Within 14 days of purchase and under 2 hours of playtime** ([Steam Refunds](https://store.steampowered.com/steam_refunds/), page updated 2024-04-23).
- Evidence on short games:
  - *Backrooms: Escape Together*, a co-op horror game that launched at $3.99, had a **16.1%** refund rate (25.4% in the launch window) ([HTMAG, 2024-05-15](https://howtomarketagame.com/2024/05/15/success-by-making-a-game-using-youtube-trending-content/)).
  - *Paddle Paddle Paddle* reported **21%** in mid-2026 ([Notebookcheck](https://www.notebookcheck.net/Paddle-Paddle-Paddle-dev-criticizes-Steam-s-refund-policy-citing-abuse.1337975.0.html)).
  - GameDiscoverCo (2021) found **games under 90 minutes** refund "somewhat above average". Typical refund rates were 5–8% of units ([Game Developer, 2021-09-01](https://www.gamedeveloper.com/business/analysis-what-s-with-steam-refunds-and-short-games-)).
- **For a 2–2.5 h game, a fast player can finish and refund.** Expect roughly 10–20% refunds.

---

## 6. Market: price, length, saturation, streamers

**US base prices** from the Steam API on 2026-12-10 (sale prices excluded):

| Game | Type | Base price | Length (HLTB-type data) |
|---|---|---|---|
| Lethal Company | 4p co-op horror (Early Access) | $9.99 | endless |
| Content Warning | co-op horror | $7.99 | endless |
| R.E.P.O. | co-op horror (Early Access) | $9.99 | endless |
| DEVOUR | 4p co-op horror | $9.99 | short runs |
| Chilla's Art (Parasocial, Hanako, Night Security / Closing Shift, Jisatsu / The Kidnap) | solo J-horror | $7.99 / $5.99 / $9.99 | ~1–2 h (not verified per title) |
| Fears to Fathom episodes | solo horror | $4.99–$9.99 | Ironbark Lookout ~2 h ([DekuDeals/HLTB](https://dekudeals.com/items/fears-to-fathom-ironbark-lookout)) |
| Murder House (Puppet Combo) | PS1-style horror | $11.99 | n/a |
| Iron Lung | solo horror | $7.99 | ~1 h (not verified) |
| The Exit 8 | solo horror | $3.99 | ~1 h (not verified) |
| Pacify | co-op horror | $4.99 | n/a |
| Mouthwashing | solo horror | $12.99 | 2.5 h ([DekuDeals/HLTB](https://dekudeals.com/items/mouthwashing)) |

- **Most small horror games cost $5.99–$9.99.** Games at $3.99–$4.99 are usually about 1 hour long, or older titles.
- **Is co-op saturated?** Zukowski says co-op "friendslop" is **not saturated**: the audience keeps growing (about 350k people playing these games at the same moment in 2026). But each hit's share of players falls from about 50% to about 10% within 3–9 months ([HTMAG, 2026-07-30](https://howtomarketagame.com/2026/07/30/is-friendslop-saturated/)).
  - CowHorror is a *2-player story horror* game, not a 4-player physics party game, so this data only partly applies.
- **What gets streamers interested:**
  - Short enough to finish in one video.
  - A setting or monster people recognize at once.
  - **Co-op made obvious**, and a trailer whose first seconds show it is first-person horror.
  - A plain genre with no mashup ([HTMAG, 2024-05](https://howtomarketagame.com/2024/05/15/success-by-making-a-game-using-youtube-trending-content/); [itch.io discussion](https://itch.io/post/9634408) — opinion only).
  - Gamesight says horror is big on Shorts, with 13B+ views ([2026-03-03](https://blog.gamesight.io/horror-gaming-creator-ecosystem/)).

---

## 7. Realistic timelines

- **Content Warning:** 5 experienced developers, built mostly in a one-month internal game jam, Feb–Apr 2024 ([Landfall press kit](https://landfall.se/content-warning-press-kit)).
- **Lethal Company:** planned as a 6-month project. Its developer had already released 19 games ([Wikipedia](https://en.wikipedia.org/wiki/Lethal_Company); [Medium](https://medium.com/@donlee_68109/lethal-company-his-best-game-had-sold-about-35-000-copies-01c8de284559)).
- **Multiplayer cost:**
  - A solo developer making his first multiplayer game (Garden Wars) took 13–16 months in total, and multiplayer added **3–4 months** ([Game Developer](https://www.gamedeveloper.com/design/valuable-but-not-profitable-garden-wars-postmortem)).
  - Unity: teams spent **1–6 months** adding multiplayer to an existing game. Building it in **from the start** avoids rewriting the single-player code later ([Unity](https://unity.com/resources/behold-studios-deep-dish-dungeon)).
  - These are single anecdotes, not systematic data.
- **Marketing timeline:**
  - Valve's minimum is 2 weeks of Coming Soon. Valve says to post the page once you are ready to talk publicly.
  - Zukowski: post the page once you have the genre locked, the art style decided, **3 distinct environments**, a professional capsule and a ~30 s gameplay trailer. Don't delay it for months ([HTMAG, 2025-03-10](https://howtomarketagame.com/2025/03/10/when-should-i-post-my-steam-coming-soon-page/)).
  - He also cites Valve's finding that games do better after **≥6 months** of collecting wishlists.

---

## Recommendations for CowHorror

1. **Sort out payouts before you pay $100.** Check where you will legally live and which bank account can receive USD SWIFT from Valve.
   - If you live in Russia, the community-reported route is an ИП account at Raiffeisen, with 30% US tax withheld. An individual account loses 50%.
   - If you live in Belarus, the route is fragile.
   - Kazakhstan, Armenia and Georgia have lower withholding but need real residency.
   - Have a local accountant confirm all of this. None of it is official.
2. **Scope and time:** a beginner building 2-player online co-op, 2–2.5 h of content, multiple endings and EN+RU voice will likely take **18–24+ months at 20 h/week**. This is my estimate (low confidence); the case studies above involve experienced developers. Build networking in from week 1, and prove co-op works in a vertical slice before you make content.
3. **Price $3–5 is below the market and adds refund risk.**
   - Similar games cost $5.99–$9.99.
   - A 2-hour game can be finished and refunded.
   - Price increases are restricted: no change in the first 30 days, and each increase blocks discounts for 30 days. The Backrooms game that raised its price saw its review label drop (one example only).
   - Suggestion: **$5.99–$7.99 with a 10–20% launch discount**. Keep $4.99 only if the game ends up under about 1.5 h.
   - Give the game a reason to replay (endings, switching co-op roles) rather than padding it. Rough maths: 7,000 wishlists × 0.1–0.2 = 700–1,400 first-week sales, before Valve's 30%, refunds and taxes.
4. **No public demo:** you give up Next Fest completely (a demo is required) and lose what Zukowski calls the strongest wishlist tool ([HTMAG 2026-06-30](https://howtomarketagame.com/2026/06/30/nobody-plays-demos-and-that-is-ok/)). To make up for it:
   - A **Steam Playtest** in limited mode, plus **keys sent to horror YouTubers** about 2–4 weeks before launch.
   - A strong gameplay trailer.
   - Regular Shorts and TikToks of the monster and co-op reactions.
   - Reconsider a 10–15 min "prologue" demo if wishlists stall below about 3k.
5. **Content:** answer the survey honestly (gore, cannibalism, non-sexual nudity). Keep capsules PG‑13, and don't tag gory screenshots or trailers as all-ages. Expect reduced reach in the UK, Australia and possibly Germany. No AI-made assets **and no AI translation or voice**, otherwise disclosure is required.

### Release checklist outline (relative to launch day L; example L = Oct 2028)

| When | Action |
|---|---|
| Now → ~Jun 2027 | Prototype → networked co-op vertical slice; lock genre and art style; start a short-video habit. |
| L −16 to −14 mo (~Jun–Aug 2027) | Payout route ready → pay $100 → onboarding (allow 30–60 days: tax verification plus the current slowdown). |
| L −14 to −12 mo | Capsules (920×430, 462×174, 1232×706, 748×896, library set), 5+ 1080p screenshots, 30 s gameplay trailer, content and AI survey. Submit store page **≥3 weeks** before the target public date. |
| L −12 mo (~Oct 2027) | **Coming Soon live.** Goal: 7k+ wishlists by L. |
| L −6 to −3 mo | Steam Playtest (limited); fix co-op bugs; build a list of creators to contact. |
| L −8 to −6 weeks | Final build into review (up to 12 business days plus resubmits); declare redistributables; give reviewers a way to test co-op. Set price, regional prices and launch discount (10–40%, 7–14 days). |
| L −4 to −2 weeks | Send creator keys; announce the release date; trailer v2. |
| L | Press "Release App". Reply to reviews; aim for 10+ paid reviews fast. |
| L +30 days | First discount allowed; consider seasonal sales. |

---

## Confidence / open questions

- **High** (official Valve docs, read 2026-12-10): fee and recoup, 21-day wait, 2-week Coming Soon, asset sizes, capsule rules, trailer requirement, AI disclosure scope, Next Fest needs a demo and Feb 2027 is cancelled, Playtest, discounts, refund rule.
- **Medium:**
  - The 12-business-day build review figure (press reports quoting Valve's 2026-11-03 post).
  - Wishlist and conversion benchmarks (analysts; the 0.15× figure is for games with over 25k wishlists, not small games).
  - The UK and Australian age gates (press reports).
- **Low / unconfirmed:**
  - Russian, Belarusian and Central Asian payout routes (community guide only).
  - The 300-character short description limit (unofficial).
  - Review label thresholds.
  - The Germany outcome for cannibalism and gore.
  - The nudity category for a genital-free monster.
  - Exact game lengths.
  - My dev-time estimate.
- **Check next:**
  1. Steamworks onboarding for your actual country and bank, before you pay.
  2. The Steam Direct onboarding update Valve promised for "the coming weeks" after 2026-11-30.
  3. Ask Valve support how to categorize the naked monster.
  4. The current Popular Upcoming and Personal Calendar behaviour closer to launch.
  5. Whether Playtest builds go through the same review queue as games (assume yes).
