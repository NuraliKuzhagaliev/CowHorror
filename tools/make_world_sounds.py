"""Generate and cut the sounds of the things one touches (drawers, bolts, the truck's parts, the shop) with the ElevenLabs
sound-effects API. A movement has its own files for the start and the stop, so that the knock comes when the thing stands.

Usage (see make_cow_voice.py; needs ELEVENLABS_API_KEY and ffmpeg):
    python tools/make_world_sounds.py cost                 free: seconds and credits of the takes below
    python tools/make_world_sounds.py generate RAW_DIR     spends credits (10 a second); takes already in RAW_DIR are kept
    python tools/make_world_sounds.py cut RAW_DIR          free: trims, levels and writes assets/audio/sfx/world/*.wav

After `cut`: the numbers of takes in WorldSfx.SETS, a row per file in assets/audio/SOURCES.csv, and listen to every file.
"""

from __future__ import annotations

import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import make_cow_voice
import make_hand_sounds
from make_cow_voice import Take, cut, generate

WORLD = Path(__file__).resolve().parent.parent / "assets/audio/sfx/world"
QUIET = "with silence between them, no voice, no music."
AT_ONCE = 3


def take(name: str, seconds: float, prompt: str, keep: int, shortest: float, longest: float, gap: float = 0.12) -> Take:
    return Take(name, seconds, 0.7, prompt, name, 1, keep, -20, shortest, longest, gap)


TAKES = [
    # Furniture of an old house.
    take("drawer_slide", 5, f"Close dry recording: an old wooden desk drawer is pulled open, four separate times {QUIET} Only the short "
         "dry wooden slide, it does not hit anything.", 3, 0.2, 0.6),
    take("drawer_stop", 5, "Close dry recording: a wooden drawer full of small things reaches its stop with one dull knock and a tiny "
         f"rattle, four separate times {QUIET}", 3, 0.08, 0.5),
    take("cupboard_open", 6, "Close dry recording: the door of an old wooden kitchen cupboard is opened: a small click of the latch and a "
         f"short dry creak, four separate times {QUIET}", 3, 0.2, 0.8),
    take("cupboard_shut", 5, f"Close dry recording: an old wooden cupboard door is shut by hand with one dull knock, four separate times {QUIET}",
         3, 0.08, 0.5),
    take("locker_open", 5, "Close recording in a garage: a thin sheet-steel workshop locker door is pulled open, latch clack and a tinny "
         f"wobble, three separate times {QUIET}", 2, 0.2, 0.9),
    take("locker_shut", 5, f"Close recording in a garage: a thin sheet-steel locker door is pushed shut, one tinny bang, three separate times {QUIET}",
         2, 0.1, 0.8),
    take("fridge_open", 6, "Close dry recording: an old 1980s kitchen fridge is opened: the rubber seal lets go with a soft thup and glass "
         f"bottles in the door clink, three separate times {QUIET}", 2, 0.2, 1.0, 0.3),
    take("fridge_shut", 5, "Close dry recording: an old fridge door is pushed shut: a soft heavy rubber thud and a small clink of bottles, "
         f"three separate times {QUIET}", 2, 0.15, 0.9, 0.3),
    take("chest_open", 6, "Close dry recording: the heavy wooden lid of an old trunk is lifted, a slow creak of the iron hinges, three "
         f"separate times {QUIET}", 2, 0.3, 1.0, 0.2),
    take("chest_shut", 5, f"Close dry recording: the heavy wooden lid of an old trunk falls shut with one deep thud, three separate times {QUIET}",
         2, 0.15, 0.9),
    take("rummage_empty", 6, "Close dry recording: a hand feels about in an empty wooden drawer, a short scrape of fingers over wood and one "
         f"small thing that rolls, four separate times {QUIET}", 3, 0.25, 0.9, 0.2),
    # Doors.
    take("door_shove", 5, "Close recording: somebody shoves a locked old wooden door with the shoulder once, it jolts in the frame and the lock "
         f"rattles, three separate times {QUIET}", 2, 0.15, 0.8, 0.2),
    take("glass_door_open", 6, "Close recording: the aluminium and glass door of a small shop is pushed open, a soft rubber seal and a quiet "
         f"metal hinge, three separate times {QUIET}", 2, 0.25, 1.0, 0.2),
    take("glass_door_shut", 5, f"Close recording: the glass door of a small shop falls shut, a dull rubbery clap with a slight rattle of glass, "
         f"three separate times {QUIET}", 2, 0.12, 0.8, 0.2),
    take("shop_bell", 6, f"A small brass bell over a shop door rings as the door opens, two light tinkles, two separate times {QUIET}", 2, 0.4, 1.8, 0.4),
    take("cage_swing", 6, "In a stone basement: a heavy welded iron cage door swings open on dry rusty hinges, one groaning creak, three "
         f"separate times {QUIET}", 2, 0.4, 1.4, 0.2),
    take("bolt_scrape", 7, "Close: a rusty iron bolt is worked in its hasp by hand, one hard scraping jerk at a time, six separate jerks "
         f"{QUIET}", 4, 0.12, 0.7),
    take("bolt_clank", 5, f"Close: a heavy iron bolt slides out of its hasp and falls against an iron door with a loud clank, three separate times {QUIET}",
         2, 0.15, 1.0, 0.2),
    take("grate_screech", 7, "In a stone basement: a rusty iron grate is pulled by hand and bends in the wall, a long harsh screech of metal "
         f"on stone, three separate pulls {QUIET}", 3, 0.6, 1.8, 0.25),
    # The truck.
    take("tarp_pull", 7, "Close, in a garage: a heavy dusty canvas tarpaulin is dragged off a truck along its metal body, thick rustling "
         f"cloth, two separate long pulls {QUIET}", 2, 0.9, 2.6, 0.4),
    take("tarp_fall", 5, f"Close, in a garage: a heavy canvas tarpaulin falls in a heap on a concrete floor, one soft heavy flop, two separate times {QUIET}",
         1, 0.2, 1.2, 0.2),
    take("jack_stroke", 6, "Close, in a garage: one stroke of the lever of an old hydraulic car jack, a clunk and a squeeze of oil, the springs "
         f"of a truck groan a little, five separate strokes {QUIET}", 3, 0.25, 0.9, 0.15),
    take("jack_hiss", 5, "Close, in a garage: the valve of a hydraulic car jack is opened, oil hisses back slowly and a truck settles on its "
         "springs with a creak, once, no voice, no music.", 1, 0.8, 3.2, 0.5),
    take("wheel_set", 5, "Close, in a garage: a heavy truck wheel is lifted onto the bolts of a hub, rubber scrapes and iron knocks on iron, "
         f"three separate times {QUIET}", 2, 0.2, 1.0, 0.2),
    take("nut_turn", 6, f"Close, in a garage: a wheel nut is tightened with a big iron wrench, one creaking turn that ends in a clank, five separate "
         f"turns {QUIET}", 4, 0.2, 0.9, 0.15),
    take("battery_set", 5, f"Close, under a car bonnet: a heavy car battery is lowered onto a metal tray, a dull plastic thud, two separate times {QUIET}",
         1, 0.15, 0.8, 0.2),
    take("battery_clamp", 5, "Close, under a car bonnet: a battery clamp is pushed onto its lead post and tightened, a metal squeak and one tiny "
         f"electric spark, three separate times {QUIET}", 2, 0.15, 0.9, 0.2),
    take("belt_stretch", 5, f"Close, under a car bonnet: a stiff rubber fan belt is stretched over a pulley and snaps into place, three separate times {QUIET}",
         3, 0.15, 0.8, 0.12),
    take("key_in", 5, f"Close, in the cab of an old truck: a key slides into the ignition lock and clicks a quarter turn, two separate times {QUIET}",
         1, 0.15, 1.0, 0.3),
    take("cap_unscrew", 5, f"Close: the metal cap of a petrol canister is unscrewed, three short scraping turns, once, no voice, no music.", 1, 0.4, 1.5, 0.4),
    # The petrol station.
    take("counter_bell", 5, f"A small brass reception bell on a shop counter is struck once with the palm, two separate times {QUIET}", 2, 0.5, 2.0, 0.3),
    take("goods_down", 5, f"Close dry recording: a small packet is put down on a wooden shop counter, five separate times {QUIET}", 3, 0.06, 0.4),
    take("till_drawer", 5, "Close: the money drawer of an old electric cash register springs open with a ring and coins jump in their trays, once, "
         "no voice, no music.", 1, 0.4, 1.8, 0.5),
    take("till_shut", 5, f"Close: the money drawer of an old cash register is pushed shut, coins rattle, one click, two separate times {QUIET}", 1, 0.15, 1.0, 0.2),
    take("banknote", 5, f"Very close dry recording: one paper banknote is handed over and smoothed with the fingers, three separate times {QUIET}", 2, 0.2, 0.8, 0.2),
    take("machine_coin", 5, "Close: a coin is pushed into an old drinks vending machine and rattles down inside it, once, no voice, no music.", 1, 0.4, 1.8, 0.4),
    take("machine_drop", 5, f"Close: a can falls down inside an old vending machine and lands in the tray with a hollow thump, two separate times {QUIET}",
         2, 0.25, 1.3, 0.3),
    take("machine_kick", 5, f"Close: an open palm slaps the side of an old steel vending machine, a hollow boom, three separate times {QUIET}", 2, 0.15, 0.9, 0.15),
    take("nozzle_lift", 5, f"Close, outdoors at night: the nozzle of an old petrol pump is lifted out of its metal holder, a clunk and a rubber "
         f"hose that creaks, two separate times {QUIET}", 1, 0.2, 1.2, 0.2),
    take("nozzle_hang", 5, f"Close, outdoors at night: the nozzle of an old petrol pump is hung back into its metal holder, one clunk, two separate times {QUIET}",
         1, 0.12, 0.9, 0.2),
    take("nozzle_dry", 5, f"Close: the lever of a petrol pump nozzle is squeezed but nothing flows, a dry click and air, three separate times {QUIET}",
         2, 0.08, 0.6, 0.12),
    take("tap_run", 6, "Close, in a small tiled toilet: a squeaky old tap is turned, water coughs and runs into a metal sink for two seconds and stops, "
         "drops at the end, once, no voice, no music.", 1, 1.5, 4.5, 0.8),
    take("freezer_open", 5, f"Close: the sliding lid of a shop ice cream chest freezer is lifted, rubber peels off frost, two separate times {QUIET}", 1, 0.2, 1.0, 0.2),
    # The dog.
    take("dog_eat", 7, "Very close: a hungry medium dog eats wet food from a metal bowl, quick wet chewing and the bowl scraping on asphalt, "
         "no barking, no music.", 2, 0.8, 2.6, 0.12),
    take("dog_happy", 6, f"Close: a friendly stray dog is petted and answers with a small happy whine and quick panting, two separate times {QUIET}", 2, 0.4, 1.8, 0.3),
    take("tin_shake", 5, f"Close: wet dog food is shaken out of a tin can into a metal bowl, a soft wet flop, four separate times {QUIET}", 3, 0.1, 0.7, 0.12),
    # The own body.
    take("bike_stand", 5, f"Close, outdoors: the spring side stand of a bicycle is kicked up with the foot, one metallic clack, four separate times {QUIET}", 2, 0.08, 0.5),
    take("body_cloth", 5, "Very close: somebody in a nylon jacket squeezes quickly into a narrow place, cloth rubs along wood, four separate "
         f"short movements {QUIET}", 3, 0.25, 1.0, 0.15),
    take("body_hay", 5, f"Very close: somebody burrows quickly into a pile of dry hay, three separate short movements {QUIET}", 2, 0.3, 1.2, 0.2),
    take("belt_snap", 5, f"Very close and quiet: a small key ring is pulled off a leather belt, one tiny snap and a single light clink, two separate times {QUIET}",
         1, 0.08, 0.6, 0.15),
    take("grass_pick", 5, f"Very close, outdoors at night: a hand lifts a cracked plastic video camera out of dry grass, stalks rustle, broken plastic "
         f"clicks, two separate times {QUIET}", 1, 0.3, 1.5, 0.3),
    take("body_thud", 5, f"Close: a wooden door bumps against a person standing behind it, one soft dull thud, three separate times {QUIET}", 2, 0.08, 0.5),
]


def main(arguments: list[str]) -> None:
    if arguments == ["cost"]:
        seconds = sum(one.seconds for one in TAKES)
        print(f"{len(TAKES)} takes, {seconds} s, about {seconds * make_hand_sounds.CREDITS_A_SECOND} credits")
    elif len(arguments) == 2 and arguments[0] == "generate":
        with ThreadPoolExecutor(AT_ONCE) as pool:
            list(pool.map(lambda one: generate(Path(arguments[1]), [one]), TAKES))
    elif len(arguments) == 2 and arguments[0] == "cut":
        folder = Path(arguments[1]) / "pieces"
        folder.mkdir(exist_ok=True)
        WORLD.mkdir(parents=True, exist_ok=True)
        for old in folder.glob("*.ogg"):
            old.unlink()
        make_cow_voice.OUT = folder
        cut(Path(arguments[1]), TAKES)
        make_hand_sounds.ITEMS = WORLD
        make_hand_sounds.to_wav(folder)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
