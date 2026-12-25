# The petrol station and the broken bridge on map set v15 (2026-12-22)

Script: `SCRIPT_2026-12-22.md` ("Start", "The petrol station and the broken bridge", "Time skip"). Code: `game/story/road/`
(`RiversideStory`, `CashierScare`, `BridgeCollapse`), `game/shop/`, `game/npc/cashier_npc.gd`, `game/npc/stray_dog.gd`.
Tests: `test_station_shop`, `test_shop`, `test_riverside_story`, `test_riverside_resume`, `test_bridge_collapse`,
`test_bridge_falls`, `test_stray_dog`, `test_ride_lead`, `test_station_leads`. Views: `tools/maps/shop_view.tscn` (`hall`, `scare`, `arman`), `tools/maps/bridge_view.tscn`.

| Phase (`RiversideStory.Phase`) | What happens | What ends it |
|---|---|---|
| GATHER | Arman stands beside his parked bike with the camera up and talks for 11.5 s (placeholder lines), then gets on and waits for everybody to be in a saddle | Everybody rides (the rest are seated when their time is up, see "Waiting") |
| RIDE | The bike path, the couple on the bench on the right. He leads (see "Riding with him") | All the living are over the line `CUT_Z` (see "Waiting" for somebody who does not come); beep, black, "Later..." |
| FAR_RIDE | Night, the road to the station; a word at the first sight of the broken bridge. Checkpoint `cp1_1` | Arman parks |
| SHOPPING | Nobody at the till, the toilet is locked, the notice about the missing cow is in the newspaper on the counter. Goods go from the shelves onto the team's bill | Somebody with the tape on them comes to the door from inside |
| CAUGHT | The toilet door bursts, the lamps sag, the cashier stands black in the door, his look comes through | His look is back |
| TALK, TO_TILL | "Why are you stealing?", excuses, he walks through the gate STAFF ONLY to the till on the right wall. The glass door is locked | He is at the till |
| PAYING | The menu at the counter: one can be given back, the tape cannot | Paid (after 120 s Arman pays for everybody) |
| PAID | The door is free. Checkpoint `cp1_1_c` as he sets off | 3.5 s |
| TO_DOOR ... INSIDE | Arman in the toilet, the door drawn to but ajar and held: the bulb sags and the cow's limbs climb in at the window, along the wall and the ceiling to him (`ToiletScare`). Whoever looks in sees it | `INSIDE_SECONDS` (4.6 s): he screams, the door flies open, the limbs are gone in 0.8 s |
| COMING_OUT, CHECK | He runs out to whoever is nearest, stops before them and tells them for 8 s; the players may look in | Somebody has looked, or 40 s |
| LEAVE | He walks to his bike and gets on | He sits |
| TO_BRIDGE | Back to the bridge. The builders' fence (`BridgeGate`) shuts it from railing to railing; with everybody there he gets off and drags a panel aside | The panel is open. Checkpoint `cp1_1_b` |
| CROSSING | On foot past the blocks, the creak, the end of the near side drops, everybody runs. With the last living one and Arman over, all that hung there goes down into the river (`BridgeCollapse.State.GONE`) | Everybody is over and Arman is on his bike |
| TO_SKIP, SKIP | Down the old road; after 22 m the first call of the cow, far off (nothing of her is heard before it); beep, black, "Evening" | `level_requested(SteppeStory.LEVEL_INDEX)`: the steppe level goes on with its own checkpoint `cp1_2` |

Riding with him (`RideLead`, all rides of this chapter)
- He goes up to 8.5 m/s (the bikes 6.5), leads the foremost by about 6 m, and is never more than 20 m before the last one while
  they ride. He waits when the last one is 12 m behind and does not come (26 m at any pace), and goes on when they are 8 m behind.
- Whoever is over 12 m ahead of the last of the company (he counts) is eased down and stands at 30 m: only forward along the way and
  only in the saddle (`Vehicle.hold_back`). On foot, sideways and back everybody goes where they like.
- He stands on the ground that is there now (`RoadFriend.floor_height`), not on the path as it was laid, and never rises from a
  place that has sunk.

Waiting (`TeamPatience`, every stop and every ride): somebody without a step or a look for 45 s is brought to the others.
Somebody who moves about is exploring: a hint "The team is waiting for you" at most once a minute, and only after the others
have waited 4 minutes they are brought too.

When something goes wrong
- One death does not bring the team back (owner, 2026-12-22): the dead get up at the next checkpoint, and every "is everybody
  here" counts the living only. Whoever falls with the bridge gets up at `cp1_2`, after the second time skip.
- The tape is never lost: before `cp1_1_b` and before the second time skip a paid tape nobody living carries goes to one of them
  (`AzsShop.hand_over_tape`, "You dropped the tape").
- With nobody left inside while the bill is open, Arman pays after 6 s and brings the tape out; the door is free again.
- Whoever had unpaid things when the cashier came out is brought back in, however far they got.

Rules of the shop
- One purse for the team, 500 and 200 more for each further player (`ShopGoods.purse_for`, `ShopLedger.fit_purse`). The bill can never be more than the purse, and the price of the tape is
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
