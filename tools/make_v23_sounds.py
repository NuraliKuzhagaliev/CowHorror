"""Generate and cut the sounds of map set v23 with the ElevenLabs sound-effects API (see make_cow_voice.py).

Usage:
    python tools/make_v23_sounds.py cost                 free: seconds and credits of the takes below
    python tools/make_v23_sounds.py generate RAW_DIR     spends credits (10 a second); takes already in RAW_DIR are kept
    python tools/make_v23_sounds.py cut RAW_DIR          free: trims, levels and writes assets/audio/sfx/ai/*.ogg

After `cut`: add the sets to AiSfx.SETS, a row per file to assets/audio/SOURCES.csv, and listen to every file.
"""

from __future__ import annotations

import sys
from pathlib import Path

from make_cow_voice import Take, cut, generate

CREDITS_A_SECOND = 10

TAKES = [
    Take("gate_ram", 6, 0.7, "An old pickup truck rams a tall wrought-iron gate held by a chain: two separate violent hits with "
         "silence between them, each a deep metal boom, bars bending and rattling, chain jerking tight. Close, outdoors at "
         "night. No engine, no voices.", "gate_ram", 1, 2, -13, 0.8, 2.5, 0.5),
    Take("gate_burst", 4, 0.7, "A heavy iron chain snaps and two tall wrought-iron gate leaves are thrown open by a truck: a sharp "
         "crack, a huge metal crash, a leaf scraping over gravel and falling. Close, outdoors at night.", "gate_burst", 1, 1, -13.5, 1.5, 4, 9),
    Take("wire_spark", 7, 0.7, "A fallen power line lying on wet ground: four separate short electric arcs with silence between them, "
         "each a sharp crackling zap with a buzzing tail. Close, dry recording.", "wire_spark", 1, 2, -16, 0.2, 1.4, 0.3),
    Take("cupboard", 6, 0.7, "The door of an old wooden wardrobe in an abandoned house opens slowly with a dry creak, a pause, then "
         "closes with a hollow wooden knock. Close, small room.", "cupboard", 1, 2, -20, 0.4, 2.5, 0.4),
    Take("drawer", 6, 0.7, "An old wooden kitchen drawer with a few metal things in it is pulled open, a pause, then pushed shut. "
         "Wood rubbing on wood, a small rattle. Close, small room.", "drawer", 1, 2, -20, 0.3, 1.6, 0.4),
    Take("bridge_strip", 9, 0.7, "A narrow edge of a ruined concrete bridge breaks off piece by piece at night: concrete cracking, "
         "reinforcement bars twisting, heavy slabs falling one after another and hitting a deep river far below with big "
         "splashes. Large, close, dramatic.", "bridge_strip", 1, 1, -13, 5, 9, 9),
    # Asked for three passes, one came back: each further pass is a take of its own.
    Take("corn_rush", 9, 0.7, "A huge animal charges through a dry corn field right past the listener at night: three separate fast "
         "passes with silence between them, stalks snapping, leaves thrashing, heavy ground thuds. No voice.",
         "corn_rush", 1, 1, -15, 0.8, 3, 0.5),
    Take("corn_rush_2", 4, 0.7, "One huge animal bursts out of a dry corn field from the left and tears across to the right, very close: "
         "stalks snapping, leaves thrashing, heavy hooves on soil, then silence. Night, no voice.", "corn_rush", 2, 1, -15, 0.8, 3, 0.5),
    Take("corn_rush_3", 4, 0.7, "Something huge runs alongside inside a dry corn field at night, weaving, very fast: leaves whipping, "
         "stalks breaking in bursts, heavy thuds, moving away at the end. No voice.", "corn_rush", 3, 1, -15, 0.8, 3.5, 0.5),
    Take("bike_pile", 5, 0.7, "Several bicycles crash into each other and fall on a dirt track: metal frames clattering, a chain "
         "rattling, a wheel left spinning and ticking to a stop. No voices.", "bike_pile", 1, 1, -15, 1.5, 5, 9),
    Take("toilet_claws", 7, 0.7, "In a small tiled toilet at night something with long wet limbs climbs in through a small window: "
         "hard claws ticking and scraping on tiles, wet slithering along the wall, plaster crumbling, coming closer and closer. "
         "Very close, horror. No voice, no music.", "toilet_claws", 1, 1, -16, 4, 7, 9),
    Take("under_map", 6, 0.6, "Falling into a nightmare: a sudden deep swallowing whoosh, then muffled darkness with a slow heavy "
         "heartbeat, distant distorted radio noise and a low breathing drone. Horror. No music, no words.",
         "under_map", 1, 1, -16, 4, 6, 9),
]


def main(arguments: list[str]) -> None:
    if arguments == ["cost"]:
        seconds = sum(take.seconds for take in TAKES)
        print(f"{len(TAKES)} takes, {seconds} s, about {seconds * CREDITS_A_SECOND} credits")
    elif len(arguments) == 2 and arguments[0] in ("generate", "cut"):
        {"generate": generate, "cut": cut}[arguments[0]](Path(arguments[1]), TAKES)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
