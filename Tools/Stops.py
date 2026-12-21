"""Cut B-side from local Hard Shoulder FM gameplay recordings, with the game's own music."""
from pathlib import Path
import argparse
import csv
import json
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / 'Build' / 'BSide'
SCORE = BUILD / 'Score.f32'
FPS = 30
HZ = 48_000
BARS = 29


def call(*args):
    subprocess.run([str(a) for a in args], check=True, cwd=ROOT)


def score():
    # Compile the real oscillators and grid without an app, save file or audio device.
    chunks = ['import Foundation\nimport simd\n']
    for filename, first, last in (
        ('Fieldwork', 'struct FieldTake:', 'struct FieldRecorder {'),
        ('Radio', 'struct RadioCut:', 'struct RadioDesk {'),
        ('Acoustics', 'struct LocationInstrument {', 'private struct PlaceVoice {'),
        ('Audio', 'struct Groove {', 'struct CabinSound {'),
    ):
        swift = (ROOT / 'Source' / (filename + '.swift')).read_text()
        start = swift.index(first)
        chunks.append(swift[start:swift.index(last, start)])
    BUILD.mkdir(parents=True, exist_ok=True)
    instruments = BUILD / 'Instruments.swift'
    instruments.write_text('\n'.join(chunks))
    compiler_cache = ROOT / 'Build' / 'Modules'
    compiler_cache.mkdir(exist_ok=True)
    executable = BUILD / 'Score'
    call('swiftc', '-swift-version', 5, '-O', '-whole-module-optimization',
         '-module-cache-path', compiler_cache, 'Source/Math.swift', instruments,
         'Tools/BSide.swift', '-o', executable)
    call(executable, SCORE)
    if SCORE.stat().st_size != HZ * 60 * 2 * 4:
        raise ValueError('unexpected music length')


# Every original-speed source is produced by the package itself. The order of
# these commands does not influence the replay. Each has its own save slots.
SOURCES = {
    'road': ('ClockReel', 'Hard Shoulder FM', '--clip --fps 60'),
    'ferry': ('ClockFerries', 'Ferry trips', '--clip --islands --fps 30'),
    'studio': ('ClockStudioReel', 'On air', '--clip --studio --fps 30'),
    'cinema': ('ClockNightCut', 'The long cut', '--long-cut --starlight --night --rain --movie --fps 30'),
    'bronze': ('NorthBronze', 'Iron and bronze', '--field --movie --fps 30'),
    'doors': ('NorthDoors', 'At the wheel', '--doors --movie --fps 30'),
    'vinyl': ('NorthVinyl', 'Borrowed time', '--market --lanes --rain --midge --movie --fps 30'),
    'bells': ('NorthBells', 'Two bells', '--bus --wicker --rain --sunset --pad-prompts --movie --fps 30'),
    'launch': ('NorthLaunch', 'Soundings', '--soundings --west --movie --sony --fps 30'),
    'flowers': ('NorthFlowersDay', 'Petal to the metal', '--flowers --telegraph --day --sony --movie --fps 30'),
    'kelham': ('NorthKelham', 'Hot metal', '--forge --movie --fps 30'),
    'darts': ('NorthDarts', 'Last orders', '--darts --movie --fps 30'),
    'deer': ('NorthHerd', 'The quiet mile', '--wildlife --movie --fps 30'),
    'cab': ('NorthCab', 'Right hand drive', '--cockpit --movie --fps 30'),
}


def video(key):
    folder, title, _ = SOURCES[key]
    return ROOT / 'Build' / folder / (title + '.mp4')


def capture(app_path, keys):
    bundle = app_path.resolve()
    call('codesign', '--verify', '--strict', bundle)
    exe = bundle / 'Contents' / 'MacOS' / 'HardShoulderFM'
    for key in keys:
        folder, _, args = SOURCES[key]
        out = ROOT / 'Build' / folder
        out.mkdir(exist_ok=True, parents=True)
        print('Recording', key, flush=True)
        with out.with_suffix('.log').open('w') as log:
            subprocess.run([str(exe), *args.split(), '--quality', '3', '--out', str(out)],
                           check=True, cwd=ROOT, stdout=log, stderr=subprocess.STDOUT)
        if not video(key).is_file():
            raise RuntimeError(f'{key} recording not found')
        print(key, 'ready', flush=True)


def probe(path):
    info = subprocess.check_output(['ffprobe', '-v', 'error', '-show_entries',
                                    'stream=codec_type,r_frame_rate,width,height,nb_frames,sample_rate,channels',
                                    '-of', 'json', str(path)])
    streams = json.loads(info)['streams']
    v, = [s for s in streams if s['codec_type'] == 'video']
    a, = [s for s in streams if s['codec_type'] == 'audio']
    if (v['width'], v['height']) != (1920, 1080) or v['r_frame_rate'] not in ('30/1', '60/1'):
        raise ValueError(f'expected 1920 x 1080 at 30 or 60 fps in {path}')
    if int(a['sample_rate']) != HZ or a['channels'] != 2:
        raise ValueError(f'expected stereo at {HZ} Hz in {path}')
    return int(v['nb_frames']) * FPS // int(v['r_frame_rate'].split('/')[0])


def mmss(seconds):
    return '%02d:%05.2f' % (seconds // 60, seconds % 60)


def edit(cuts, target):
    """Use one uncompressed video pipe, one H.264 encode, frame-rounded beat locations."""
    BUILD.mkdir(parents=True, exist_ok=True)
    target.parent.mkdir(parents=True, exist_ok=True)
    masters = {key: probe(video(key)) for key in sorted({r[1] for r in cuts})}
    plan = []
    first = 0
    for last_bar, key, start, gain, title in cuts:
        last = round(last_bar * FPS * 60 / BARS)
        offset = round(start * FPS)
        amount = last - first
        if amount < 1 or offset < 0 or offset + amount > masters[key]:
            raise ValueError(f'{key} source too short at {start} or invalid edit at {last_bar}')
        plan.append((first, last, key, offset, gain, title))
        first = last
    if first != 60 * FPS:
        raise ValueError('edit must be exactly 60 seconds')
    with (BUILD / 'cuts.csv').open('w', newline='') as file:
        table = csv.writer(file, lineterminator='\n')
        table.writerow(['from', 'to', 'title', 'source', 'source_offset_30Hz', 'frames', 'gain'])
        for first, last, key, offset, gain, title in plan:
            table.writerow([mmss(first/FPS), mmss(last/FPS), title, video(key).name,
                            offset, last-first, gain])
    silent = BUILD / 'Pictures.mp4'
    atmos = BUILD / 'Location.f32'
    chapter_file = BUILD / 'Chapters.txt'
    chapters = [';FFMETADATA1', 'title=Hard Shoulder FM • B-side', 'artist=Tide FM']
    chunk = BUILD / 'Shot.f32'
    ff = ['ffmpeg', '-nostdin', '-y', '-hide_banner', '-loglevel', 'error']
    # Each decoder writes to the same pipe in turn. This keeps the memory
    # cost independent of the number of sources, even at full resolution.
    encoder = subprocess.Popen([*ff, '-f', 'rawvideo', '-pix_fmt', 'yuv420p',
                                '-video_size', '1920x1080', '-framerate', str(FPS),
                                '-i', 'pipe:0', '-c:v', 'libx264', '-crf', '16',
                                '-preset', 'fast', '-threads', '6', '-g', str(2*FPS),
                                '-color_primaries', 'bt709', '-color_trc', 'bt709',
                                '-colorspace', 'bt709', str(silent)], stdin=subprocess.PIPE)
    try:
        with atmos.open('wb') as bus:
            for first, last, key, offset, gain, title in plan:
                count = last - first
                n = count * HZ // FPS
                print(mmss(first / FPS), title, flush=True)
                chapters.extend(['[CHAPTER]', f'TIMEBASE=1/{FPS}', f'START={first}',
                                 f'END={last}', f'title={title}'])
                filters = [f'atrim=end_sample={n}', f'apad=whole_len={n}',
                           'afade=t=in:ss=0:ns=960', f'afade=t=out:ss={n-1920}:ns=1920',
                           f'volume={gain}']
                vf = [f'fps={FPS}:start_time=0:round=near', f'trim=end_frame={count}']
                if first == 0:
                    vf.append('fade=in:s=0:n=11')
                if last == 60*FPS:
                    vf.append(f'fade=out:s={count-22}:n=21')
                subprocess.run([*ff, '-threads', '2', '-ss', f'{offset/FPS:.8f}',
                                '-i', str(video(key)), '-map', '0:v:0',
                                '-vf', ','.join(vf), '-pix_fmt', 'yuv420p',
                                '-threads', '1', '-c:v', 'rawvideo', '-f', 'rawvideo', 'pipe:1',
                                '-map', '0:a:0', '-af', ','.join(filters),
                                '-f', 'f32le', str(chunk)], stdout=encoder.stdin, check=True)
                if chunk.stat().st_size != n * 8:
                    raise ValueError(f'{key} audio length mismatch')
                bus.write(chunk.read_bytes())
    finally:
        encoder.stdin.close()
        result = encoder.wait()
    if result:
        raise RuntimeError('video encoding failed')
    chapter_file.write_text('\n'.join(chapters) + '\n')
    pcm = ['-f', 'f32le', '-ar', str(HZ), '-ac', '2', '-i']
    final = BUILD / 'B-side.mp4'
    call(*ff, '-i', silent, *pcm, SCORE, *pcm, atmos, '-f', 'ffmetadata', '-i', chapter_file,
         '-filter_complex', '[1:a][2:a]amix=inputs=2:normalize=0:duration=first,'
         'alimiter=level=false:limit=0.89:attack=5:release=90:latency=true[out]',
         '-map', '0:v', '-map', '[out]', '-map_metadata', 3, '-map_chapters', 3,
         '-c:v', 'copy', '-c:a', 'aac', '-b:a', '224k', '-movflags', '+faststart', final)
    if probe(final) != 60 * FPS:
        raise ValueError('wrong number of output frames')
    if final.resolve() != target.resolve():
        if target.exists():
            raise FileExistsError(target)
        shutil.copyfile(final, target)
    print('PASS • 1,800 frames •', target)


# End bar, recording, in point in seconds, location sound gain, chapter.
# These are cuts inside actual inputs. There is no speed-up or interpolated play.
CUTS = [
    (1, 'bronze', 12.03, 0.28, 'The bells'),
    (2, 'studio', 2.90, 0.46, 'On air'),
    (3, 'studio', 9.20, 0.16, 'Four tracks'),
    (4, 'doors', 0.00, 0.56, 'The Midge'),
    (6, 'cab', 2.30, 0.55, 'Wet Truro'),
    (7, 'vinyl', 5.65, 0.54, 'Coinage Market'),
    (8, 'vinyl', 15.77, 0.23, 'The marked record'),
    (9.5, 'road', 19.27, 0.37, 'Rear view'),
    (11, 'road', 23.70, 0.30, 'Open road'),
    (12, 'ferry', 3.80, 0.28, 'Northline'),
    (13, 'launch', 20.27, 0.51, 'Pilot boat'),
    (14, 'launch', 22.37, 0.48, 'The Western Channel'),
    (15, 'flowers', 60.25, 0.40, 'Air mail'),
    (16, 'road', 33.30, 0.33, 'V6 north'),
    (17, 'cab', 11.40, 0.44, 'Night shift'),
    (18, 'cinema', 20.00, 0.55, 'Redways'),
    (19, 'cinema', 80.40, 0.47, 'Starlight'),
    (20, 'kelham', 11.15, 0.62, 'Kelham Works'),
    (21, 'bells', 27.60, 0.55, 'The 24A'),
    (22, 'bells', 31.90, 0.55, 'All aboard'),
    (23, 'darts', 23.63, 0.40, 'Last orders'),
    (24, 'deer', 2.85, 0.51, 'A quiet mile'),
    (25, 'road', 46.20, 0.39, 'The pass'),
    (26, 'cab', 35.40, 0.58, 'The firth'),
    (27, 'road', 52.40, 0.37, 'Kessock Bridge'),
    (28, 'road', 65.40, 0.30, 'Dunnet Head'),
    (29, 'road', 0.24, 0.04, 'Hard Shoulder FM'),
]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--app', type=Path, default=ROOT/'Build'/'Hard Shoulder FM.app')
    parser.add_argument('--record', nargs='*', choices=list(SOURCES), help='capture all or named sources')
    parser.add_argument('--score', action='store_true', help='render just the stereo music')
    parser.add_argument('--output', type=Path, default=BUILD/'B-side.mp4')
    args = parser.parse_args()
    if args.record is not None:
        capture(args.app, args.record or list(SOURCES))
        return
    score()
    if not args.score:
        edit(CUTS, args.output)


if __name__ == '__main__':
    main()
