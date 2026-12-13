"""sound-effects (trimmed for Godot): synthesize original game sound effects from a project file, measure them, look at
them and export them.

Commands (python sfx.py COMMAND --help for each):
  recipes      list the recipes and their parameters
  validate     check a project file
  expand       write a project in which recipe sounds become explicit layers you can edit
  render       synthesize every variant, level the set, write the masters, check them
  check        measure a render again and list its flags
  export       write a render's files for Godot (or plain WAV): loops, randomizer resources, manifest
  spectrogram  draw a picture of each sound of a render (or of one WAV) to look at
  readout      read each sound of a render (or one WAV) as numbers: octave bands over time, tonal lines, events
  doctor       check what synthesis needs (Python, NumPy); FFmpeg only when --ffmpeg names one

Nothing here uses the network. Nothing is searched for outside the folders you name: FFmpeg (Ogg export) is used only when
--ffmpeg PATH is given.
"""
import argparse
import errno
import json
import os
import platform
import sys
from pathlib import Path


def _console_safe():
    """A recording's title, an author's name or a path may hold characters this console's code page cannot show (cp950
    on a Traditional Chinese Windows, for one): they print as escapes instead of stopping the command."""
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, 'reconfigure'):
            stream.reconfigure(errors='backslashreplace')


if __name__ == '__main__':
    _console_safe()
if sys.version_info < (3, 10):
    print(f'sound-effects needs Python 3.10 or later; this is {platform.python_version()} ({sys.executable}).')
    sys.exit(1)
try:
    import numpy
except ImportError:
    # not from inside a project: pip is looked for in the working folder first, and a project may hold one of its own
    print(f'sound-effects needs NumPy, which this Python ({platform.python_version()}, {sys.executable}) does not have. '
          'Install it, from a folder that is not a project\'s:')
    print(f'  "{sys.executable}" -m pip install numpy')
    sys.exit(1)

sys.path.insert(0, str(Path(__file__).resolve().parent))

from sfxlib import VERSION, export, record  # noqa: E402
from sfxlib.cli.renders import (cmd_check, cmd_expand, cmd_export, cmd_readout, cmd_recipes, cmd_render,  # noqa: E402
                                cmd_spectrogram, cmd_validate)


def cmd_doctor(args):
    print(f'Python {platform.python_version()}: OK')
    print(f'NumPy {numpy.__version__}: OK')
    print('synthesis: OK')
    if not args.ffmpeg:
        print('FFmpeg: not used (WAV export needs none; pass --ffmpeg PATH to export Ogg)')
        return 0
    ff = Path(args.ffmpeg)
    if not ff.is_file():
        print(f'FFmpeg: {ff} is not a file')
        return 1
    have = export.ffmpeg_encoders(ff.resolve())
    print(f"FFmpeg: {ff}: libvorbis {'present' if 'libvorbis' in have else 'MISSING (no Ogg export)'}")
    return 0


def build_parser():
    parser = argparse.ArgumentParser(prog='sfx.py', description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--version', action='version', version=f'sound-effects {VERSION}')
    sub = parser.add_subparsers(dest='command', required=True, metavar='COMMAND')

    rec = sub.add_parser('recipes', help='list recipes', description='List the recipes with their parameters, '
                         'ranges and how each varies between variants.')
    rec.add_argument('--category', help='only this category (impact, ambience)')
    rec.add_argument('--name', help='one recipe in full, with the rules it encodes and their sources')
    rec.add_argument('--layers', action='store_true', help="with --name: the recipe's layers and chain at its defaults, as JSON")
    rec.add_argument('--json', action='store_true', help='print JSON')
    rec.set_defaults(func=cmd_recipes)

    val = sub.add_parser('validate', help='check a project file', description='Check a project file against '
                         'schema sound-effects/1; every problem is listed with its place and the nearest known name.')
    val.add_argument('project', help='the project file (JSON)')
    val.set_defaults(func=cmd_validate)

    exp = sub.add_parser('expand', help='turn recipe sounds into layers', description='Write a new project in '
                         'which recipe sounds (all, or those named) are explicit layers and chain, at their written '
                         'values, so every value can be edited by hand.')
    exp.add_argument('project', help='the project file')
    exp.add_argument('--output', required=True, help='a new project file')
    exp.add_argument('--sound', action='append', help='only this sound id (repeatable)')
    exp.set_defaults(func=cmd_expand)

    ren = sub.add_parser('render', help='render a project', description='Synthesize every variant of every '
                         'sound, level the set, write 48 kHz 24-bit masters and check them, into a new folder.')
    ren.add_argument('project', help='the project file')
    ren.add_argument('--output', required=True, help='a new folder for the render')
    ren.add_argument('--sound', action='append', metavar='ID', help='render only this sound (repeatable), for quick '
                     'changes: it is levelled among the sounds rendered')
    ren.set_defaults(func=cmd_render)

    chk = sub.add_parser('check', help='measure a render again', description="Measure a render's master files "
                         'again, write check.json and list the flags.')
    chk.add_argument('render', help='a render folder')
    chk.add_argument('--traits', action='store_true', help="a line per sound with its level and traits")
    chk.set_defaults(func=cmd_check)

    xp = sub.add_parser('export', help="write a render's files for Godot", description='Write the masters of '
                        'a render as the files Godot takes (48 kHz, 16-bit WAV by default), with manifest.json '
                        '(each file, its measurements after encoding and the engine settings suggested with their '
                        'sources), into a new folder.')
    xp.add_argument('render', help='a render folder')
    xp.add_argument('--target', required=True, choices=export.TARGETS, help='godot, or generic (16- and 24-bit WAV)')
    xp.add_argument('--output', required=True, help='a new folder for the export')
    xp.add_argument('--formats', help='comma-separated: wav (default), ogg (needs --ffmpeg)')
    xp.add_argument('--ffmpeg', help='an FFmpeg executable you name; used only to encode Ogg. Never searched for')
    xp.add_argument('--res-path', default='res://sfx', help='godot: the project folder the files will sit in '
                    '(default res://sfx)')
    xp.set_defaults(func=cmd_export)

    sg = sub.add_parser('spectrogram', help='draw a picture of each sound of a render (or one WAV) to look at',
                        description='Draw a PNG for each sound of a render folder (its first variant) or for one WAV: '
                        'the level envelope with the loudest millisecond marked, and the spectrogram on a log '
                        'frequency axis. You cannot hear; look at these to see clicks, strikes, rings, noise and weight.')
    sg.add_argument('target', help='a render folder, or a WAV file')
    sg.add_argument('--output', help='the folder for the pictures (default: RENDER/spectrograms, or beside the WAV)')
    sg.add_argument('--sound', action='append', help='only this sound id (repeatable)')
    sg.add_argument('--all-variants', action='store_true', help='every variant, not only the first')
    sg.set_defaults(func=cmd_spectrogram)

    ro = sub.add_parser('readout', help='read each sound of a render (or one WAV) as numbers',
                        description='Print, for each sound of a render folder (its first variant) or for one WAV file, what '
                        'the spectrogram shows, as numbers to read: ten octave bands over time from the onset, its tonal '
                        'lines (frequency, note, start, end, level) and its events (time, rise, bands). Read this first; '
                        'look at the spectrogram for what it leaves open.')
    ro.add_argument('target', help='a render folder, or a WAV file')
    ro.add_argument('--sound', action='append', help='only this sound id (repeatable)')
    ro.add_argument('--all-variants', action='store_true', help='every variant, not only the first')
    ro.add_argument('--variant', type=int, help='this variant (1, 2, ...) instead of the first')
    ro.add_argument('--loop', action='store_true', help='with a WAV file: read it as a loop (twelve equal slices); a WAV whose '
                    'smpl chunk loops the whole file is read as one anyway')
    ro.add_argument('--from', dest='from_s', type=float, metavar='S',
                    help='zoom in: the window from this second of the file (with --to); every line and event in it is listed')
    ro.add_argument('--to', dest='to_s', type=float, metavar='S', help='zoom in: ... to this second')
    ro.add_argument('--slice-ms', type=int, help='zoom: slices of this many ms, at most the window (default: the finest of 1, '
                    '2, 5, 10, 20, 50 and 100 that gives at most 40 rows; 100 for a window over 4 s)')
    ro.add_argument('--bands', choices=('octave', 'third'), default='octave', help='zoom: octave or third-octave bands')
    ro.add_argument('--hz', metavar='LOW-HIGH', help='zoom: only the bands whose centre lies in this range, such as 500-4000')
    ro.add_argument('--channel', choices=('left', 'right'), help='zoom: one channel of a stereo sound')
    ro.add_argument('--page', type=int, help='zoom or a view: the page to print when it fills more than one')
    ro.add_argument('--view', choices=('compare', 'decay'), help='a view of each sound: compare, against --against OTHER '
                    '(by sound id and variant; two WAV files directly), on the overview\'s measures; decay, how each '
                    'octave band rises and fades')
    ro.add_argument('--against', metavar='OTHER', help='with --view compare: the render folder or WAV file to read this one '
                    'against (this minus that)')
    ro.add_argument('--json', action='store_true', help='print JSON')
    ro.set_defaults(func=cmd_readout)

    doc = sub.add_parser('doctor', help='check the setup', description='Check what synthesis needs (Python, NumPy); '
                         'FFmpeg only when --ffmpeg names one.')
    doc.add_argument('--ffmpeg', help='the FFmpeg executable to check')
    doc.set_defaults(func=cmd_doctor)
    return parser


def main(argv=None):
    args = build_parser().parse_args(argv)
    try:
        code = args.func(args)
        sys.stdout.flush()
        return code
    except OSError as error:           # a folder that cannot be made, a full disk, a path too long for this system
        if error.filename is None and error.errno in (errno.EPIPE, errno.EINVAL):    # whatever read the output has closed it
            os.dup2(os.open(os.devnull, os.O_WRONLY), sys.stdout.fileno())           # (`| head`): the rest is dropped
            return 0
        print(f'{args.command}: {error}')
        return 1
    except record.RecordError as error:
        print(f'{args.command}: {error}')
        return 1


if __name__ == '__main__':
    sys.exit(main())
