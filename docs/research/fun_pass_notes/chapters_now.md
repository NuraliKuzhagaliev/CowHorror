# What players do now, chapter by chapter (code scan 2026-12-21, main = b3124b0)
Bike top speed in code is 6.5 m/s (RIDE_SPEED 6.0 * 1.08), Arman rides 6 m/s and waits for laggards.

## Ch1 A, seg01 dusk park ride (~60-90 s total)
- GATHER under city bridge piers (LED, graffiti eye + bloody cow). Arman: FR_GATHER, FR_START; TeamPatience seats AFK players; FR_HURRY every 11 s.
- RIDE ~360 m ~60 s. Lines by Arman distance: FR_RIDE_1 "Nice evening...", FR_RIDE_2 "Seen the cow painted on the pier? City legend. Moooo.", FR_RIDE_3 "Last one to the village buys the sunflower seeds."
- ~180 m: BenchCouple Batarkhan+Karina (BC_AGAIN/BC_LATER), player BC_WONDER.
- Ambient: city traffic, town backdrop, river shader, amb_dusk_river. No dread.
- Props: benches+bins every 35-45 m, park lamps, decorative fence, private houses, unfinished building with crane, kiosks, bus stops, beach stairs, upturned boats, piers.
- Cut at z 60: TeamVote "Go on?" Y/N, fade "Evening...".
- Nothing to do except ride. No camcorder in ch1 kit. Players cannot talk to Arman.

## Ch1 B, seg02 night
- FAR_RIDE ~218 m ~35 s, cp1_1, one line FR_FAR_1. DreadDirector: first sound after 20 s, then every 35-80 s.
- Petrol station: FR_PARK; cashier NPC 3 lines (CS_1..3) + FR_THANKS. Shop with money on unmerged stress-shop branch (tenge: Timur 450, Alina 700, Danil 250, Kira 1000; soda 120, chocolate 90, energy drink 250, batteries 150; eating lowers stress meter). Map pickups for batteries/flashlight/water/chocolate not wired. Props: neon signs (COLD BEER flicker), vending machines, fridges, shelves, sleeping stray dog, flickering toilet lamp.
- Arman in toilet 25 s; tentacles in toilet window 6 s before he exits; scream, FR_OUT_1/2; CHECK 40 s, FR_NOTHING; FR_GO.
- TO_BRIDGE 88 m. CROSSING on foot 115 m ~75-90 s pushing bikes (cp1_1_b), edge crumbles under first walker, FR_BRIDGE, jump down, edge collapses behind. Fall kills.
- TO_SKIP 190 m ~30 s, FR_ON, FR_DUSK, card "Later...".

## Ch1 C steppe road
- Embankment 5.2 m, guardrails, cobra lamps every 34 m, river left, fields right.
- RIDE 150 m 25 s, NO lines. STOP: FR_STOP; LEAVES: FR_TREE, Arman walks 84 m ~40 s to elm, nothing happens.
- WAIT: FR_TAKE_CALL "Guys! Come here! There is something in the bushes!" every 14 s; attack when a player near/looking or 42 s.
- SCREAM: tentacle drags Arman (lines). Cow runs to bikes, breaks them all. SEARCH clues, camcorder, 19 s tape cutscene. AFTER: cow on hill, look away gone. WALK on foot; silhouette behind kills if approached; camlocks; herd of 18 cows blocks road, entering = one becomes her and kills. FIELD: trampled strip, corn, "A light! There is a farm ahead!".
- Script differs: bike chase, cow blocks road ahead, whistle before scream; code breaks bikes and walks.

## Toys in ch1: bike bell (25 m noise), flashlight, throw/pickup/climb. No radio, no ramps, no throwables in the park.

## Ch2 farm: ARRIVE bell behind, MEETING farmer carries sack whistling (~45 s), SEARCH four parts any order (tarp reveal), START 3 tries, ESCAPE gate. Arman's body in barn. ~12 group lines, subtitles only. Dreams not built. Long free search; hint card on unmerged tasks-car.
## Ch3 village graybox: ARRIVE, VILLAGE (bell at 45 s), SEARCH 6 L fuel (canister in 1 of 3 sheds or siphon a Moskvich), REFUEL, DRIVE UAZ, POST officers + video (score >=220 believe), VERDICT, WALK_OUT, ATTACK 27 s, RUN. Hints 180/360/600 s. 40 lines.
## Ch4 forest graybox: TRAIL 260 m (bell at 30 s), tower, CCTV silhouette, Stepanych, coffee, RADIO_TRY, POWER_CUT, three fuse panels in the forest, Stepanych's body, upload video, permadeath. 51 lines.

## Characters (GDD): Timur 19 practical fixer hides fear in tasks; Alina 19 med student sarcastic clinical; Danil 18 nervous joker, Arman's cousin; Kira 20 quiet observer with a digital camera; Arman 20 funny loud organiser.
## Banter systems: StoryNarrator.say/player_line; DialogueDirector + BarkLimiter with per-character suffixes _TIM/_ALI/_DAN/_KIR (not used in the ride). Bark table docs/SCRIPT.md §10 not wired.
## Biggest dull stretches: seg01 ride; seg02 ride to station; station wait if shop unmerged; bridge walk low dialogue; silent steppe ride + Arman's 40 s walk; on-foot walk to corn.
