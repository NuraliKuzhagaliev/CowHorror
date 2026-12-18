"""Local ship gate for game audio: reads a sources CSV and prints BLOCKED, CHECK or CLEAR.

Usage: python -I ship_gate.py SOURCES_CSV [--audio-dir DIR]
Columns: file, licence, author, source_url, retrieved, notes   (file is a path relative to --audio-dir)
Licence values: own, cc0, cc-by, cc-by-sa, ai-elevenlabs, cc-by-nc, sampling+, unknown, other (free text goes in notes).
ai-elevenlabs: generated with ElevenLabs on a paid plan (commercial use included); listed under 'disclosure owed'
because Steam wants pre-generated AI content disclosed. source_url is the API endpoint, notes hold the prompt id.
No network, no keys; it only reads the CSV and lists the audio folder. Exit code: 0 CLEAR, 1 CHECK, 2 BLOCKED.
This is a record check, not legal advice.
"""
import argparse
import csv
import sys
from pathlib import Path

AUDIO = {'.wav', '.ogg', '.mp3', '.flac'}
BLOCK = {'cc-by-nc': 'non-commercial licence, not allowed in a paid Steam game',
         'sampling+': 'Sampling+ (old Freesound licence), not allowed in a commercial game',
         'unknown': 'licence unknown; find the source or replace the file',
         'other': 'licence not one of the known ones; read it and change the value or replace the file'}
OK = {'own', 'cc0', 'cc-by', 'cc-by-sa', 'ai-elevenlabs'}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('sources')
    parser.add_argument('--audio-dir', default=None, help='folder to scan for audio files missing from the CSV')
    args = parser.parse_args()
    block, check, owed, disclose, seen = [], [], [], [], set()
    with open(args.sources, newline='', encoding='utf-8') as handle:
        for row in csv.DictReader(handle):
            name = (row.get('file') or '').strip()
            lic = (row.get('licence') or 'unknown').strip().lower()
            seen.add(Path(name).as_posix())
            if lic in BLOCK:
                block.append(f'{name}: {BLOCK[lic]}')
            elif lic not in OK:
                block.append(f'{name}: {BLOCK["other"]}')
            if lic in ('cc-by', 'cc-by-sa'):
                owed.append(f'{name}: credit {row.get("author") or "?"}')
                if lic == 'cc-by-sa':
                    check.append(f'{name}: share-alike; ask before it goes into a derivative of other assets')
            if lic == 'ai-elevenlabs':
                disclose.append(f'{name}: AI-generated (Steam content survey)')
            if lic not in ('own',) and not (row.get('source_url') or '').strip():
                check.append(f'{name}: no source_url')
            if lic != 'own' and not (row.get('retrieved') or '').strip():
                check.append(f'{name}: no retrieval date (the page licence can change)')
    if args.audio_dir:
        root = Path(args.audio_dir)
        for path in sorted(root.rglob('*')):
            if path.suffix.lower() in AUDIO and path.relative_to(root).as_posix() not in seen:
                block.append(f'{path.relative_to(root).as_posix()}: audio file with no row in the sources CSV')
    verdict = 'BLOCKED' if block else ('CHECK' if check else 'CLEAR')
    print(verdict)
    for title, items in (('blockers', block), ('check', check), ('credit owed', owed), ('disclosure owed', disclose)):
        for item in items:
            print(f'  [{title}] {item}')
    return {'CLEAR': 0, 'CHECK': 1, 'BLOCKED': 2}[verdict]


if __name__ == '__main__':
    sys.exit(main())
