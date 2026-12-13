"""Exports: a render's masters as the files Godot takes (or plain 16/24-bit WAVs for any other tool), with a manifest of
what each file is and how the engine should treat it.

Every file is 48 kHz with the render's channels. WAV files are 16-bit with triangular-pdf dither (wav.encode); the
generic target also keeps the 24-bit masters. Ogg Vorbis is encoded from the 24-bit masters only when --ffmpeg names an
FFmpeg (it is never searched for), and the encoded file is decoded back and measured again: its length, how far its sound
moved in time, its true peak and loudness, and for a loop how its end meets its start. A new folder holds
`manifest.json`, `files.json` and `sfx/` with the files (names as in the render, `<sound>_<nn>.<ext>`).

godot: WAV by default ("WAV for short and repetitive sound effects, Ogg Vorbis for music, speech and long sound
effects"). A loop's WAV carries a `smpl` loop, which Godot follows by default ("Detect from WAV"). Godot 4.7's
player plays frames loop_begin + 1 to loop_end and then returns (scene/resources/audio_stream_wav.cpp, as read by the
upstream author), so a loop of n frames is written with its first frame repeated after its end and loop_end = n:
every pass then plays the period exactly once. Ogg carries no loop points; its loop is switched on in Godot's Import
dock. Each one-shot with variants gets an AudioStreamRandomizer resource (`<sound>.tres`): random without repeats, no
pitch or volume randomization of the engine's own.
generic: 16-bit and 24-bit WAV, nothing engine-specific.

Exports hold audio files, data and an engine's own resource types only; nothing chooses or makes sounds at run time."""
import hashlib
import json
import math
import shutil
import subprocess
from pathlib import Path

import numpy as np

from . import RATE, VERSION, check, dsp, loudness, render, wav
from . import record as render_record

TARGETS = ('godot', 'generic')
FORMATS = ('wav', 'ogg')
ALLOWED = {'godot': ('wav', 'ogg'), 'generic': ('wav', 'ogg')}
LOSSY = ('ogg',)
ENCODERS = {'ogg': ('libvorbis', 'Ogg')}
VORBIS_QUALITY = 5          # libvorbis -q:a 5 (this skill's choice)
SHIFT_SEARCH_S = 0.1        # how far a decoded file's sound is searched for against the master, each way
PEAK_TOLERANCE_DB = check.PEAK_TOLERANCE_DB
GODOT_TYPES = {'wav': 'AudioStreamWAV', 'ogg': 'AudioStreamOggVorbis'}

SOURCES = {
    'godot_import': 'Godot Engine documentation (stable): Importing audio samples',
    'godot_randomizer': 'Godot Engine class reference (stable): AudioStreamRandomizer',
    'godot_loop_code': 'Godot 4.7.2 source, scene/resources/audio_stream_wav.cpp (loop playback and smpl import)',
}


class ExportError(Exception):
    """The export cannot start or finish."""


def _write_json(path, data):
    path.write_text(json.dumps(data, indent=1, ensure_ascii=False) + '\n', encoding='utf-8', newline='\n')


def _run(ffmpeg, args, data=None, timeout=None):
    try:
        proc = subprocess.run([str(ffmpeg), '-hide_banner', '-loglevel', 'error', *args], input=data,
                              capture_output=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        raise ExportError(f"FFmpeg did not finish in {timeout} s ({' '.join(args[:6])} ...)") from None
    if proc.returncode != 0:
        raise ExportError(f"FFmpeg failed ({' '.join(args[:6])} ...): {proc.stderr.decode('utf-8', 'replace')[:400]}")
    return proc.stdout


def _reads(container, protocol, source):
    """FFmpeg's input arguments: the container it is to expect and the only protocol it may open, so that a file that is
    not what its name says opens nothing else."""
    return ['-f', container, '-protocol_whitelist', protocol, '-i', source]


def ffmpeg_encoders(ffmpeg):
    """The encoder names of the FFmpeg at `ffmpeg` (its `-encoders` list)."""
    try:
        proc = subprocess.run([str(ffmpeg), '-hide_banner', '-encoders'], capture_output=True, text=True, timeout=20)
    except (OSError, subprocess.TimeoutExpired) as error:
        raise ExportError(f'FFmpeg ({ffmpeg}) did not answer: {error}') from None
    names = set()
    for line in proc.stdout.splitlines():
        parts = line.split()
        if len(parts) >= 2 and len(parts[0]) == 6 and parts[0][0] in 'AVS':
            names.add(parts[1])
    return names


def encode(ffmpeg, fmt, source, target):
    """Encode `source` (a WAV path, or WAV bytes) into `target` with FFmpeg (never overwriting a file)."""
    codec = {'ogg': ['-c:a', 'libvorbis', '-q:a', str(VORBIS_QUALITY)]}[fmt]
    if isinstance(source, (bytes, bytearray)):
        _run(ffmpeg, [*_reads('wav', 'pipe', 'pipe:0'), *codec, '-n', str(target)], data=bytes(source))
    else:
        _run(ffmpeg, [*_reads('wav', 'file', str(source)), *codec, '-n', str(target)])


def decode(ffmpeg, path, channels):
    """A file decoded by FFmpeg to float frames (n x channels) at 48 kHz."""
    raw = _run(ffmpeg, [*_reads(Path(path).suffix.lstrip('.'), 'file', str(path)), '-f', 'f32le', '-c:a', 'pcm_f32le', '-ac', str(channels),
                        '-ar', str(RATE), 'pipe:1'])
    return np.frombuffer(raw, dtype='<f4').astype(np.float64).reshape(-1, channels)


def time_shift_ms(master, decoded):
    """How far the decoded sound sits after the master's (ms; negative: earlier), by the peak of their
    cross-correlation within SHIFT_SEARCH_S each way, over two seconds from just before the master's first sound (a sound that
    starts after a silence is measured where it is, not over the silence)."""
    a = np.asarray(master, dtype=np.float64).mean(axis=1)
    b = np.asarray(decoded, dtype=np.float64).mean(axis=1)
    search = int(SHIFT_SEARCH_S * RATE)
    heard = np.flatnonzero(np.abs(a) > 1e-3 * float(np.max(np.abs(a)))) if len(a) and np.any(a) else np.zeros(0, dtype=int)
    first = max(0, int(heard[0]) - search) if len(heard) else 0
    n = min(len(a), len(b), first + 2 * RATE) - first
    if n < 2:
        return 0.0
    a, b = a[first:first + n], b[first:first + n]
    size = 1 << int(math.ceil(math.log2(2 * n + 2 * search)))
    corr = np.fft.irfft(np.conj(np.fft.rfft(a, size)) * np.fft.rfft(b, size), size)
    lags = np.concatenate([np.arange(0, search + 1), np.arange(-search, 0)])
    values = np.concatenate([corr[:search + 1], corr[size - search:]])
    return 1000.0 * int(lags[int(np.argmax(values))]) / RATE


def godot_loop_frames(x):
    """A loop's period for Godot: its first frame repeated after its end, and the smpl loop (0, n + 1) that stores
    loop_end = n (Godot plays loop_begin + 1 .. loop_end, then returns)."""
    x = np.asarray(x, dtype=np.float64)
    return np.concatenate([x, x[:1]]), (0, len(x) + 1)


def godot_loop_wav(x, seed):
    """The bytes of a loop's 16-bit WAV for Godot: the period dithered and quantized first, then its first frame as
    written repeated after the end (godot_loop_frames), so the two copies are the same bit for bit."""
    q = wav.quantize(x, 16, dither=True, seed=seed)
    frames, smpl = godot_loop_frames(q)
    return wav.encode(frames, rate=RATE, bits=16, dither=False, loop=smpl)


def godot_playback(n_frames, loop_begin, loop_end, count):
    """The frame indices Godot 4.7's WAV player reads for `count` frames of a forward loop: a transcription of the
    position logic of AudioStreamPlaybackWAV::_mix_internal (audio_stream_wav.cpp) at the stream's own rate."""
    offset, out = 0, []
    while len(out) < count:
        if offset >= loop_end:
            offset = loop_begin + (offset - loop_end)
        target = min(loop_end - offset + 1, count - len(out))
        out.extend(range(offset, offset + target))
        offset += target
    return out


def godot_randomizer(stem, names, res_path, fmt):
    """The text of an AudioStreamRandomizer resource (Godot 4 text format) over the files `names` in res_path."""
    kind = GODOT_TYPES[fmt]
    lines = ['[gd_resource type="AudioStreamRandomizer" format=3]', '']
    ids = []
    for i, name in enumerate(names, 1):
        rid = f'{i}_{Path(name).stem}'
        ids.append(rid)
        lines.append(f'[ext_resource type="{kind}" path="{res_path}/{name}" id="{rid}"]')
    lines += ['', '[resource]', 'playback_mode = 0', 'random_pitch = 1.0', 'random_volume_offset_db = 0.0',
              f'streams_count = {len(names)}']
    for i, rid in enumerate(ids):
        lines += [f'stream_{i}/stream = ExtResource("{rid}")', f'stream_{i}/weight = 1.0']
    return '\n'.join(lines) + '\n'


def _engine(target, sound, seconds, files, extra):
    loop = sound.get('use') == 'loop'
    if target == 'godot':
        out = {'sources': ['godot_import', 'godot_randomizer']}
        if extra.get('tres'):
            out['randomizer'] = extra['tres']
        if loop:
            out['loop'] = ('WAV: the file carries its loop and Godot follows it by default (Loop Mode: Detect from '
                           'WAV); Ogg: switch Loop on in the Import dock')
            out['sources'].append('godot_loop_code')
        return out
    return {}


def _measure(entry, y, x, loop, godot_extra_frame=False):
    """Fill `entry` with the measurements of the exported audio y against its master x."""
    period = y[:len(x)] if godot_extra_frame else y
    entry['frames'] = int(len(y))
    entry['frames_added'] = int(len(y) - len(x) - (1 if godot_extra_frame else 0))
    if loop:
        entry['true_peak_dbtp'] = loudness.loop_true_peak_db(period)
        entry['loudness_lufs'] = loudness.loop_integrated(period)
        entry['loudness_measure'] = 'integrated'
        seam = check.loop_seam(period)
        entry['seam_step'] = seam['step']
        entry['seam_largest_inner_step'] = seam['largest_inner_step']
    else:
        entry['true_peak_dbtp'] = loudness.true_peak_db(period)
        entry['loudness_lufs'] = loudness.brief(period)
        entry['loudness_measure'] = 'brief'


def _sha256(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def export(render_dir, out_dir, target, formats=None, ffmpeg=None, res_path='res://sfx'):
    """Export the render in render_dir for `target` into the new folder out_dir; returns the manifest."""
    folder, out = Path(render_dir), Path(out_dir)
    if target not in TARGETS:
        raise ExportError(f"unknown target {target!r}; use one of {', '.join(TARGETS)}")
    formats = tuple(dict.fromkeys(formats or ('wav',)))
    wrong = [f for f in formats if f not in ALLOWED[target]]
    if wrong:
        raise ExportError(f"{target} takes {', '.join(ALLOWED[target])}, not {', '.join(wrong)}")
    if any(f != 'wav' for f in formats) and ffmpeg is None:
        raise ExportError('formats other than WAV are encoded by an FFmpeg you name with --ffmpeg PATH (WAV needs none)')
    wanted = [f for f in formats if f in ENCODERS]
    if wanted:
        have = ffmpeg_encoders(ffmpeg)
        for f in wanted:
            encoder, name = ENCODERS[f]
            if encoder not in have:
                raise ExportError(f"this FFmpeg ({ffmpeg}) has no {encoder} encoder, so it cannot write {name}: leave {f} "
                                  "out of --formats, or give an FFmpeg that has it (on macOS, Homebrew's ffmpeg-full)")
    res_path = res_path.rstrip('/')
    if target == 'godot' and (not res_path.startswith('res://') or '"' in res_path):
        raise ExportError(f'--res-path must be a Godot path starting with res://, not {res_path!r}')
    if not (folder / 'resolved.json').is_file():
        raise ExportError(f'{folder} is not a render folder (no resolved.json)')
    if out.exists() and any(out.iterdir()):
        raise ExportError(f'{out} already holds files; an export goes into a new folder')
    resolved = render_record.load(folder)
    ceiling = resolved['level']['ceiling_dbtp']
    sfx = out / 'sfx'
    sfx.mkdir(parents=True, exist_ok=True)
    sounds, flags = [], []

    def flag(kind, sound, file, message):
        flags.append({'kind': kind, 'sound': sound, 'file': file, 'message': message})

    for s in resolved['sounds']:
        loop = s.get('use') == 'loop'
        files, lengths = [], []
        for v in s['variants']:
            data = render_record.master(folder, v['file'])
            x = data.astype(np.float64)
            x = x[:, None] if x.ndim == 1 else x
            lengths.append(len(x))
            stem = Path(v['file']).stem
            seed = dsp.seed_for(resolved['seed'], stem, 'export', target)
            for fmt in formats:
                depths = (16, 24) if (target == 'generic' and fmt == 'wav') else ((16,) if fmt == 'wav' else (None,))
                for bits in depths:
                    sub = sfx / f'{bits}bit' if (target == 'generic' and fmt == 'wav') else sfx
                    sub.mkdir(parents=True, exist_ok=True)
                    path = sub / f'{stem}.{fmt}'
                    godot_loop = target == 'godot' and fmt == 'wav' and loop
                    entry = {'path': path.relative_to(out).as_posix(), 'variant': v['n'], 'format': fmt,
                             'bits': bits, 'channels': x.shape[1]}
                    if fmt == 'wav' and bits == 24:
                        shutil.copyfile(folder / v['file'], path)
                        y = x
                        entry['loop'] = {'start': 0, 'end': len(x), 'smpl_end': len(x) - 1} if loop else None
                    elif fmt == 'wav':
                        if godot_loop:
                            path.write_bytes(godot_loop_wav(x, seed))
                        else:
                            wav.write(path, x, rate=RATE, bits=16, dither=True, seed=seed,
                                      loop=(0, len(x)) if loop else None)
                        y = wav.read(path)[0].astype(np.float64).reshape(-1, x.shape[1])
                        if godot_loop:
                            entry['loop'] = {'start': 0, 'end': len(x), 'smpl_end': len(x),
                                             'note': 'the first frame is repeated after the end for Godot'}
                        else:
                            entry['loop'] = {'start': 0, 'end': len(x), 'smpl_end': len(x) - 1} if loop else None
                    else:
                        encode(ffmpeg, fmt, folder / v['file'], path)
                        y = decode(ffmpeg, path, x.shape[1])
                        entry['time_shift_ms'] = time_shift_ms(x, y) if fmt in LOSSY else 0.0
                        entry['loop'] = {'start': 0, 'end': len(x), 'note': 'set the loop in the engine'} if loop \
                            else None
                    _measure(entry, y, x, loop, godot_extra_frame=godot_loop)
                    entry['bytes'] = path.stat().st_size
                    files.append(entry)
                    name = entry['path']
                    if entry['true_peak_dbtp'] > ceiling + PEAK_TOLERANCE_DB:
                        flag('true_peak', s['id'], name, f"true peak {entry['true_peak_dbtp']:.2f} dBTP after "
                             f"encoding, over the ceiling {ceiling:.1f}")
                    if loop and entry['frames_added']:
                        flag('loop_length', s['id'], name, f"decoded {entry['frames_added']:+d} frames longer than "
                             'the master: the loop will not join; use WAV (or Ogg) for loops')
                    elif loop and entry['seam_step'] > check.SEAM_FLAG_RATIO * entry['seam_largest_inner_step']:
                        flag('seam', s['id'], name, 'after encoding the loop jumps where its end meets its start')
                    if fmt in LOSSY and abs(entry.get('time_shift_ms', 0.0)) >= 1.0:
                        flag('time_shift', s['id'], name, f"the decoded sound starts {entry['time_shift_ms']:.1f} ms "
                             'later than the master (codec delay): it lags its trigger by that much')
        extra = {'timed': False}
        one_shot_variants = [f for f in files if f['format'] == formats[0] and f['bits'] in (16, None)]
        if target == 'godot' and not loop and len(s['variants']) > 1:
            tres = sfx / f"{s['id']}.tres"
            tres.write_text(godot_randomizer(s['id'], [Path(f['path']).name for f in one_shot_variants], res_path,
                                             formats[0]), encoding='utf-8', newline='\n')
            extra['tres'] = tres.relative_to(out).as_posix()
        seconds = max(lengths) / RATE
        record = {'id': s['id'], 'category': s['category'], 'use': s.get('use', 'one_shot'), 'channels': s['channels'],
                  'trim_db': s['trim_db'], 'notes': s.get('notes', ''), 'files': files,
                  'engine': _engine(target, s, seconds, files, extra)}
        if s.get('loop'):
            record['loop_seconds'] = s['loop']['seconds']
        sounds.append(record)
    total = sum(len(s['files']) for s in sounds)
    cited = sorted({src for s in sounds for src in s['engine'].get('sources', [])})
    manifest = {'schema': 'sound-effects-export/1', 'made_by': f'sound-effects {VERSION}', 'target': target,
                'render': folder.name, 'title': resolved['title'], 'rate': RATE, 'formats': list(formats),
                'level': resolved['level'], 'files': total, 'sounds': sounds, 'flags': flags,
                'sources': {k: SOURCES[k] for k in cited}}
    if target == 'godot':
        manifest['res_path'] = res_path
    _write_json(out / 'manifest.json', manifest)
    _write_json(out / 'files.json', render.files_record(out))
    return manifest
