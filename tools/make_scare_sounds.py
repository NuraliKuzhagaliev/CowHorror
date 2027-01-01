"""Generate the raw takes for the jump scares (docs/SCARES.md) with the ElevenLabs sound-effects API.

Usage (needs ELEVENLABS_API_KEY; the key is never printed):
    python tools/make_scare_sounds.py cost                       free: seconds and credits of the takes below
    python tools/make_scare_sounds.py generate RAW_DIR [NAME..]  spends credits; takes already in RAW_DIR are kept

The takes become files in tools/build_scare_sounds.py: cut, layered with synthesis, levelled, measured. That step is free.
"""

from __future__ import annotations

import json
import os
import sys
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

URL = "https://api.elevenlabs.io/v1/sound-generation"
MODEL = "eleven_text_to_sound_v3"
CREDITS_A_SECOND = 10
AT_ONCE = 3
DRY = "Very close, completely dry recording, no music, no words."

# Name -> (seconds, influence, prompt).
TAKES: dict[str, tuple[float, float, str]] = {
    # Hits: a face at arm's length.
    "man_a": (5, 0.7, "A grown man suddenly screams with his mouth wide open right into your face: three separate short full-force screams, each "
              f"starting at once at full volume, hoarse, torn, rough, vocal cords shredding, then silence. {DRY} Horror."),
    "man_b": (4, 0.6, "One explosive, raw, inhuman scream of a middle-aged man at arm's length, no build-up, jaw stretched too far, harsh rattling "
              f"distorted throat, cut off abruptly after one second. {DRY} Terrifying."),
    "asel_a": (5, 0.7, "A terrified young woman shrieks at full force right in front of you, the shriek starts instantly, cracks, falls in pitch and "
               f"turns into the hoarse deep moo of a cow, one unbroken voice. {DRY} Horror."),
    "asel_b": (5, 0.6, "A woman who was kept as an animal screams in panic: a harsh piercing female scream that breaks and slides down into a "
               f"lowing, mooing, guttural cattle bellow, without a pause between them. {DRY} Disturbing horror."),
    "asel_c": (4, 0.7, "Sudden ragged high female scream of panic, extremely rough and shaking, breaking into a short low cow-like moan at the end. "
               f"{DRY} Horror."),
    "cow_a": (5, 0.7, "The open mouth of a monstrous cow bursts out half a metre from your ear: an instant deafening rough bellow with a wet gurgling "
              f"throat, teeth snapping shut at the end, saliva, a huge breath rushing past. {DRY} Horror creature."),
    "cow_b": (4, 0.6, "Two separate short savage barks of a huge cattle-like beast lunging past, each instant and explosive, hoarse, distorted, deep "
              f"chest, then a jaw clack. {DRY} Horror creature."),
    "farmer_a": (5, 0.7, "A big old man lunges and roars only with air, voiceless: three separate violent bursts of hoarse breath forced through an open "
                 f"throat, like a loud whispered roar, wheezing, spit, no voiced tone at all. {DRY} Horror."),
    "farmer_b": (4, 0.6, "An explosive voiceless exhale of a huge man right in your face, a rasping, hissing, tearing roar of breath with a rattle in "
                 f"the lungs, instant start. {DRY} Menacing."),
    "crash_a": (4, 0.7, "A heavy human body slams at full force into a large shop window in a wooden frame: one instant hard blow, glass cracking and "
                f"rattling, wood splintering, over in one second. {DRY}"),
    # The cashier.
    "switch_a": (4, 0.7, "An old main electrical switch with a big lever in a metal box is thrown once: a heavy hard clack with a metallic body and a "
                 "tiny electric spark, then silence. Close, small room, no music."),
    "fridge_a": (9, 0.7, "An old shop refrigerator hums, then its compressor switches off: a click, the motor shudders, knocks two or three times against "
                 "its mounts and stops, then silence. This happens twice. Close, small shop at night, no music."),
    "ear_a": (8, 0.7, "Somebody stands right behind your ear in the dark and breathes through a slightly open mouth: slow, quiet, warm, calm male breaths, "
              f"a tiny wet click of the lips, four breaths. {DRY} Binaural intimacy, dread."),
    "palm_a": (4, 0.7, "A heavy palm is laid firmly on a shoulder in a nylon windbreaker, a dull soft clap and the fingers closing on the cloth, three "
               f"separate times with silence between them. {DRY}"),
    "pane_a": (6, 0.7, "A person leans against a shop window from the inside: first two palms softly thud on the glass, then the forehead knocks once, "
               f"the skin squeaks slowly down the pane. {DRY}"),
    "till_a": (5, 0.7, "An old dot-matrix cash register prints a short receipt by itself in a silent shop, buzzing needles line after line, then the paper "
               f"feeds and stops. {DRY}"),
    # Asel.
    "wardrobe_a": (10, 0.6, "Inside a closed wooden wardrobe full of old coats, a frightened young woman tries to breathe silently through her nose: quick, "
                   f"shallow, trembling, muffled breaths, very quiet, continuous. {DRY}"),
    "shh_a": (4, 0.7, f"A woman very softly breathes out one gentle quiet 'shh' close to your ear, two separate times, almost only air. {DRY}"),
    "crawl_wood": (5, 0.7, "Somebody runs away very fast on bare hands and knees over an old wooden floor, quick slapping palms and knocking knees in an "
                   f"uneven animal rhythm, passing and going away. {DRY} No voice."),
    "crawl_straw": (5, 0.7, "Somebody scurries very fast on bare hands and knees through dry straw on a dirt floor, quick rustling and soft thuds in an "
                    f"animal rhythm, going away. {DRY} No voice."),
    "crawl_stone": (5, 0.7, "Somebody scurries very fast on bare hands and feet over a damp concrete cellar floor, quick wet slaps of palms in an uneven "
                    "animal rhythm, going away. Close, small echo, no voice, no music."),
    "moo_a": (7, 0.6, "A woman imitates a cow because she has forgotten how to speak: two separate low, sad, hoarse human moos through a closed mouth that "
              f"opens at the end, trembling, close to crying. {DRY} Uncanny."),
    "whisper_a": (6, 0.6, "A young woman tries to whisper but only breath and a very quiet low moo come out of her throat, pleading, close to your ear, two "
                  f"separate attempts. {DRY} No words at all, uncanny and sad."),
    "bowl_below": (5, 0.7, "In the room below, heard through a hole in the floor, an enamel metal bowl falls on a stone floor, bounces and spins in ever "
                   "faster circles until it lies still. Muffled, no music."),
    "bowl_near": (5, 0.7, "An enamel metal bowl is pushed over a concrete floor: a short scrape, a knock against iron bars, a small wobble and it lies "
                  f"still. {DRY}"),
    # The farm.
    "coat_a": (9, 0.6, "A long heavy old coat hanging on a hook slowly breathes: thick wool and leather creak and swell with each slow deep hidden breath, "
               f"the hook creaks a little, three breaths. {DRY} Menacing, quiet."),
    "match_a": (7, 0.7, "In total silence a wooden match is struck and flares up, burns for a second, then an old kerosene lantern is lit: the wick "
                f"catches with a soft puff and the glass chimney is lowered with a metal squeak and a clink. {DRY}"),
    "carglass_a": (4, 0.7, "From inside a parked car: an open palm suddenly hits the driver's window at full force once, a hard flat smack, the pane and the "
                   "door rattle. Closed small space, instant start, no voice, no music."),
    "eyes_a": (4, 0.7, "Extremely close and tiny: two dry sticky eyelids slowly come apart, a very small wet sticky click and a faint squelch, three "
               f"separate times. {DRY}"),
    "tarp_a": (5, 0.7, "A thick canvas tarpaulin in the back of a truck moves by itself, something under it slowly turns over: stiff cloth drags, folds and "
               f"settles. {DRY}"),
    "lid_a": (4, 0.7, "The heavy lid of an old wooden chest is pushed up from the inside by a hand and falls back: a creak of the hinge, a dull wooden "
              f"clap, two separate times. {DRY}"),
    "cradle_a": (8, 0.7, "An old empty wooden cradle rocks by itself on a wooden floor, slow, even, a low creak on every swing and a soft knock of the "
                 f"runners. {DRY}"),
    "toy_a": (6, 0.7, "A small wooden toy cow on four wheels rolls slowly by itself over old floor boards, little wooden wheels rattle over the gaps, one "
              f"axle squeaks, it slows down and stops. {DRY}"),
    "mannequin_a": (4, 0.7, "The foot of a heavy tailor's mannequin turns on a dusty wooden floor: one slow short grinding creak of wood on wood, then "
                    f"stillness, two separate times. {DRY}"),
    "payphone_a": (6, 0.7, "An old street payphone with a mechanical bell rings in an empty square at night: two long harsh metallic rings with a pause "
                   "between them, the last one ringing out. Outdoors, near, no voices, no music."),
    # Asked again, or added, after the first takes had been measured.
    "ear_b": (8, 0.6, "Loud close-up recording of a man breathing slowly through his open mouth right at the microphone: deep warm inhale, long rattling "
              f"exhale, four slow breaths filling the whole recording, saliva, no hiss. {DRY} Dread."),
    "whisper_b": (6, 0.6, "Loud close-up recording: a hoarse young woman breathes out a voiceless whisper that turns into a low trembling cow-like moan, "
                  f"mmmmuuuh, pleading, two attempts, strong clear level. {DRY} Uncanny and sad."),
    "toy_b": (6, 0.6, "A tiny wooden pull-along toy on four wooden wheels rolls slowly over gappy floor boards: hollow wooden clicking, tock tock tock "
              f"over every gap, light rattle, slower and slower, then it stops. No motor. {DRY}"),
    "lantern_a": (5, 0.7, "An old kerosene lantern is lit: the metal lever squeaks and lifts the glass chimney, the wick catches with a soft deep puff of "
                  f"flame, the glass drops back with a clink. {DRY}"),
    "fridge_b": (5, 0.7, "An old refrigerator compressor stops: a relay click, the heavy motor shakes on its springs, clanks four times slower and slower "
                 "against the metal case, the last rattle of bottles, silence. Close, no music."),
    # Arman at the tenth fall (ArmanKnock).
    "boy_a": (5, 0.7, "A seventeen year old boy screams in rage right into your face from ten centimetres: two separate long full-force screams, each "
              f"starting at once at full volume, voice breaking, torn, hoarse, hateful, then silence. {DRY} Horror."),
    "boy_b": (4, 0.6, "One explosive scream of a teenage boy at arm's length that does not sound human any more: no build-up, a cracked high voice with a "
              f"deep rattling growl under it, a second and a half long, cut off abruptly. {DRY} Terrifying."),
    "belly_a": (6, 0.6, "Inside the stomach of a huge living animal: slow wet gurgles, thick liquid moving, a deep muffled rumble of breath around the "
                "microphone, continuous, no music."),
    # The ambushes (docs/SCARES.md, section 8).
    "vet_a": (4, 0.7, "A man who hangs head down with blood in his throat screams right into your face: one instant full-force scream, gurgling, choking, "
              f"hoarse, torn vocal cords, cut off after one second. {DRY} Horror."),
    "vet_b": (4, 0.6, "Instant explosive scream of a drowning man, wet, bubbling, rattling deep throat, extremely loud and close, one second. "
              f"{DRY} Terrifying."),
    "chain_a": (4, 0.7, "A heavy iron chain on a meat rail in a slaughterhouse is jerked violently and drags a trolley away at great speed along a rusty "
                "rail, shrieking steel wheel, links rattling over an edge, one second, then silence. Close, no music, no voice."),
    "roof_a": (4, 0.7, "Heard from inside a shed: a heavy body is dragged fast over a corrugated iron roof, five heavy uneven thumps of bare feet on sheet "
               "metal going away, then silence. No voice, no music."),
    "locker_a": (5, 0.7, "The thin steel door of an old factory locker suddenly flies open and bangs against its neighbour, one hard metal slam with a "
                 f"rattling sheet, three separate times with silence between them. {DRY}"),
    "rattle_a": (4, 0.7, "Somebody inside a shut steel locker jerks at its door twice, two short violent rattles of sheet metal and a latch, then "
                 f"silence. {DRY} No voice."),
    "grin_a": (4, 0.6, "Extremely close at your ear: wet lips slowly part over clenched teeth, the teeth grind once and snap shut, then one short "
               f"delighted voiceless inhale through the teeth. {DRY} Menacing."),
    "bride_a": (5, 0.7, "A woman shrieks at full force behind thick glass, instantly, a muffled, hollow, very long-mouthed shriek that vibrates the pane, "
                f"both her palms slap the glass once at the start, one and a half seconds. {DRY} Horror."),
    "crack_a": (4, 0.7, f"An old thick mirror cracks from top to bottom: one sharp loud crack, splinters tick and settle, a few small shards fall. {DRY}"),
    "nails_a": (4, 0.7, f"A fingernail taps three times on the glass of a mirror, slow, polite, tock, tock, tock. {DRY}"),
    "ankle_a": (4, 0.7, "A cold bare hand slaps shut round an ankle with full force and a body falls hard on old wooden floor boards: a fleshy clap, then "
                f"at once a heavy thud. {DRY} No voice."),
    "scrape_a": (5, 0.7, "Long fingernails are slowly drawn over old dry floor boards, away from you, catching in every gap, two and a half seconds, then a "
                 f"soft drag of cloth. {DRY} No voice."),
    "run_a": (6, 0.7, "Somebody very tall sprints barefoot over dry earth straight at you: fast, heavy, perfectly even steps, louder with each one, no breath, no "
              "voice. Open field at night, no wind, no music."),
    "torn_a": (4, 0.6, "A mouth that has never been open tears open: wet skin rips, and at once a huge hollow voiceless scream that is only sucked-in air, "
               f"instant, very loud, one second. {DRY} Inhuman horror."),
    "rack_a": (4, 0.7, "Somebody heavy sits down slowly on the rack of an old bicycle that is being ridden: the steel rack creaks, the springs of the saddle "
               f"give. {DRY} No voice."),
}


def generate(raw: Path, names: list[str]) -> None:
    """Ask for the takes that are not in the folder yet, a few at once."""
    raw.mkdir(parents=True, exist_ok=True)
    wanted = [name for name in names or TAKES if not (raw / f"{name}.mp3").exists()]
    with ThreadPoolExecutor(AT_ONCE) as pool:
        print("spent, as the service says:", sum(pool.map(lambda name: _ask(raw, name), wanted)))


def _ask(raw: Path, name: str) -> int:
    seconds, influence, prompt = TAKES[name]
    body = json.dumps({"text": prompt, "duration_seconds": seconds, "prompt_influence": influence, "model_id": MODEL}).encode()
    request = urllib.request.Request(URL, data=body, headers={"xi-api-key": os.environ["ELEVENLABS_API_KEY"],
                                                              "Content-Type": "application/json"})
    with urllib.request.urlopen(request, timeout=180) as answer:
        (raw / f"{name}.mp3").write_bytes(answer.read())
        cost = int(answer.headers.get("character-cost") or 0)
    print(f"{name}: {seconds} s, {cost} credits", flush=True)
    return cost


def main(arguments: list[str]) -> None:
    if arguments == ["cost"]:
        seconds = sum(take[0] for take in TAKES.values())
        print(f"{len(TAKES)} takes, {seconds} s, about {seconds * CREDITS_A_SECOND:.0f} credits")
    elif len(arguments) >= 2 and arguments[0] == "generate":
        generate(Path(arguments[1]), arguments[2:])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
