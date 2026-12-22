# The petrol station and the broken bridge on map set v15 (2026-12-22)

Script: `SCRIPT_2026-12-22.md` ("Start", "The petrol station and the broken bridge", "Time skip"). Code: `game/story/road/`
(`RiversideStory`, `CashierScare`, `BridgeCollapse`), `game/shop/`, `game/npc/cashier_npc.gd`, `game/npc/stray_dog.gd`.
Tests: `test_station_shop`, `test_shop`, `test_riverside_story`, `test_riverside_resume`, `test_bridge_collapse`,
`test_bridge_falls`, `test_stray_dog`. Views: `tools/maps/shop_view.tscn` (`hall`, `scare`, `arman`), `tools/maps/bridge_view.tscn`.

| Phase (`RiversideStory.Phase`) | What happens | What ends it |
|---|---|---|
| GATHER, RIDE | The meeting under the bridge, the bike path, the couple on the bench on the right | The team votes at the end of the path; beep, black, "Later..." |
| FAR_RIDE | Night, the road to the station; a word at the first sight of the broken bridge. Checkpoint `cp1_1` | Arman parks |
| SHOPPING | Nobody at the till, the toilet is locked, notes on the counter and in the window. Goods go from the shelves onto the team's bill | Somebody with the tape on them comes to the door from inside |
| CAUGHT | The toilet door bursts, the lamps sag, the cashier stands black in the door, his look comes through | His look is back |
| TALK, TO_TILL | "Why are you stealing?", excuses, he walks round to the till. The glass door is locked | He is at the till |
| PAYING | The menu at the counter: one can be given back, the tape cannot | Paid (after 120 s Arman pays for everybody) |
| PAID | The door is free. Checkpoint `cp1_1_c` as he sets off | 3.5 s |
| TO_DOOR ... LEAVE | Arman in the toilet, the tentacles in the window, he runs out, the players look in | As before |
| TO_BRIDGE, CROSSING | On foot past the blocks, the creak, the end of the near side drops, everybody runs, it slides off. Checkpoint `cp1_1_b` | Everybody is over and Arman is on his bike |
| TO_SKIP, SKIP | Down the old road; beep, black, "Evening" | `level_requested(SteppeStory.LEVEL_INDEX)`: the steppe level goes on with its own checkpoint `cp1_2` |

When something goes wrong
- One death does not bring the team back (owner, 2026-12-22): the dead get up at the next checkpoint, and every "is everybody
  here" counts the living only. Whoever falls with the bridge gets up at `cp1_2`, after the second time skip.
- The tape is never lost: before `cp1_1_b` and before the second time skip a paid tape nobody living carries goes to one of them
  (`AzsShop.hand_over_tape`, "You dropped the tape").
- With nobody left inside while the bill is open, Arman pays after 6 s and brings the tape out; the door is free again.
- Whoever had unpaid things when the cashier came out is brought back in, however far they got.

Rules of the shop
- One purse of 1200 for the team (`ShopLedger.purse`). The bill can never be more than the purse, and the price of the tape is
  kept back until one is taken, so the bill can always be paid.
- The host looks twice a second: anything unpaid outside the walls goes back to its shelf, out of hands, backpacks or the air.
- What was eaten stays on the bill. After the first payment the shop stays open; what is eaten then is charged at once.
- The dog: hold E with dog food in hand at it or at its bowl. It eats and goes with the team from
  then on (playtest of 2026-12-23): beside the bikes at their speed, over the broken bridge, and after the cut on the river
  road (`SteppeDog`). In the hunt it runs ahead to the edge of the corn, sits beside the way in, whines and stays there.
  Nothing hurts it. The chapter flag `dog_fed` is set for the ending.

Cars by the station: the artist's seg02 of v15 has no traffic points, the two lanes are `RiversideKit.FAR_LANES`.
Two lines in a row go through `RiversideStory._say_next()`: the screen shows one at a time.

Arman's camera: `ArmanReel` clips `under_the_bridge` (at the start), `gas_station` (from the parking), `after_the_bridge` (from the
end of the bridge to the time skip), 16 s each; `RiversideStory.beep()` ends the recording at both time skips.
