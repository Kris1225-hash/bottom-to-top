"""Run packaged activity checks, or audit their short text records offline.

Examples from the project root
    python3 Tools/CheckStops.py --app "Build/Hard Shoulder FM.app" studios studios-touring
    python3 Tools/CheckStops.py --audit Reports/release/missions --original
    python3 Tools/CheckStops.py --audit Reports/hard-shoulder/audit blues double home headland panels kite
    python3 Tools/CheckStops.py --audit Reports/hard-shoulder/audit --media Build/HardShoulder/Norfolk02 double-reel
"""
import argparse
import json
import re
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
# Each entry names its private report, input options and expected game events.
# Use independent expected events, so an early exit cannot count as success.
CASES = {
    'gallery': ('gallery', '--gallery --quality 3',
        ['ray pipeline true', '17-wet-road • shadow rays active in both frames']),
    'ferries': ('crossings', '--crossings --quality 1',
        ['antrim walk-on', 'orkney walk-on', 'scilly walk-on']),
    'album': ('album', '--album --quality 3',
        ['21 plates', '63 route choices', '£3150 once', 'manual save reload']),
    'zebra': ('crossings', '--walking --quality 3',
        ['both lanes stop and restart']),
    'headlamps': ('headlamps', '--headlamps --quality 3 --frames 540',
        ['each lamp casts a distinct shadow']),
    'streetlights': ('streetlights', '--streetlights --quality 3 --frames 540',
        ['shadows at street level and from overhead']),
    'storm': ('shower', '--weather --quality 3',
        ['residual water, dry again']),
    'studios': ('studios', '--studio --quality 3',
        ['Southwave', 'Tide FM', 'station order and wrap checked', 'one £250 payment']),
    'fieldwork': ('fieldwork', '--field --quality 3',
        ['desk reached on foot']),
    'pilot': ('launch', '--pilot --quality 3 --every',
        ['Manual reload, arch twice, no impacts']),
    'flowers': ('flower-flight', '--flowers --telegraph --quality 3 --every',
        ['Two manual save/reloads', 'both straps intact', 'Every tick rendered = true']),
    'soundings': ('soundings', '--soundings --night --quality 3 --every',
        ['2 save/reloads', 'nautical miles']),
    'grid-west': ('grid', '--grid --quality 3 --every',
        ['West first • Midge GT', 'Gold', '0 contacts', '0 off-course ticks']),
    'grid-east': ('grid', '--grid --east --quality 3 --every',
        ['East first • Marten RX', 'Gold', '0 contacts', '0 off-course ticks']),
    'crane-west': ('forge', '--forge --quality 3 --every',
        ['West Street / A629', '2 lifts', '1 escape']),
    'crane-m1': ('forge', '--forge --wide --quality 3 --every',
        ['A61 / M1', '2 lifts', '1 escape']),
    'drumochter': ('highland', '--wildlife --from-pitlochry --quality 3 --every',
        ['A9 through Drumochter', 'Newtonmore', 'Forestry camera']),
    'old-a9': ('highland', '--wildlife --from-pitlochry --old-a9 --quality 3 --every',
        ['Old A9 and Loch Road', 'Newtonmore', 'Forestry camera']),
    'market': ('market', '--market --lanes --night --quality 3 --every',
        ['north arch / B3274', 'Flip Side unlocked', 'disconnect stops the deck']),
    'market-retry': ('market', '--market --retry --quality 3 --every',
        ['east arch / A30', 'Flip Side unlocked', 'three scratches, retry from Finn',
         'restored sleeve, phase, arm, recovery time and first cue']),
    'inn': ('kessock', '--kessock --every --vehicle 1 --drivers-eye --night --rain --quality 3',
        ['inn save and reload', 'net loft turn', 'A9 north']),
    'darts': ('darts', '--darts --bust --quality 3 --every --trace',
        ['13-bust', 'Restored ', '8 throws', '1 wins', '0 pedestrian hazards']),
    'cycle': ('plover', '--plover --night --quality 3 --every',
        ['moving and parked reload']),
    'cinema': ('redway', '--long-cut --quality 3 --every --trace',
        ['projection ticks', 'zero contacts or torn splices']),
    'doors': ('doors', '--doors --quality 3 --approach --follow',
        ['saves during transfers', 'clean reloads']),
    'wicker': ('service', '--bus --quality 3 --rain --evening --wicker --pad-prompts --every',
        ['service 24A via Wicker', 'clean stops', 'third stop save and resume', 'train cleared']),
    'bus-cabin': ('service', '--bus --quality 3 --rain --drivers-eye --night --every',
        ['service 24 via West Street', 'clean stops', 'third stop save and resume', 'train cleared']),
    'studios-touring': ('studios', '--studio --quality 1',
        ['Southwave', 'Tide FM', 'station order and wrap checked', 'one £250 payment']),
}

# Keep the old 28-record audit reproducible.
ORIGINAL = tuple(CASES)
CASES.update({
    'calls': ('story', '--story --all-contacts --quality 3',
        ['retry restores the chosen answer', 'declined live line stays private',
         'Mags signs on and After Hours unlocks', 'a pursuit keeps the same plate on reload',
         '50 stills • staged scene positions and cut tests only']),
    'lifts': ('lifts', '--lifts --quality 3',
        ['exterior interlock', 'previous driver remains on foot',
         '60 stills • staged passenger and traffic fixtures']),
    'workshop': ('workshop', '--workshop --quality 3',
        ['bumper, roof and wheel clearance over 36 views', 'no duplicate charge',
         '56 frames • workshop previews and street reloads']),
    'workshop-touring': ('workshop', '--workshop --quality 1',
        ['bumper, roof and wheel clearance over 36 views', 'no duplicate charge',
         '56 frames • workshop previews and street reloads']),
})

FLEET = {
    'hatch': 'Midge GT', 'coupe': 'Vesper S', 'van': 'Parcel 83', 'rally': 'Marten RX',
    'taxi': 'Harbour Cab', 'classic': 'Kestrel ’71', 'patrol': 'Division 6',
    'truck': 'Atlas Freight', 'wren': 'Wren 24',
}
HOME_EVENTS = [
    'first horn is a request', 'left shoulder and stick click ring the same bell',
    'the bulb goes out after four pairs', 'the lamp returns', 'Mags answers on the live cut',
    'sign on foot by the light', 'the walkers’ horn works from the signed book',
    'an extra pip ends the shot', 'no job required to reach the coast',
    'keyboard horn with no lifts', 'action can sign while the light is off', 'free roam after signing',
]
STILL_FRAMES = {
    'blues': set('01-truro 02-dash 03-grille 04-side 05-tail 06-wet 07-oncoming 08-mirror 09-gap 10-box'.split()),
    'double': ({f'Dispatch-{shot}' for shot in '01-brief 02-tail 03-plates 04-cab 05-switch 06-box 07-slip 09-bev'.split()}
               | {f'Dispatch-insert-{page}' for page in range(5)}
               | {f'Midge-{shot}' for shot in ('01-catch 02-lower 03-skids 04-unhook 05-ready 06-chase 07-diversion '
                                              '08-handover 09-bev 10-office 11-counter 12-stock').split()}),
    'home': set(('01-park 02-another 03-pips 04-off 05-on 06-home 07-walk 08-signed 08b-pentland '
                 '09-walkers 10-free 11-empty 12-road').split()),
    'headland': set('01-approach 02-parking 03-keeper 04-book 05-back 06-sunset 07-night 08-south 09-north'.split()),
    'panels': ({f'{car}-{view}' for car in FLEET for view in ('factory', 'impact', 'repaired')}
               | {'hatch-quote', 'coupe-quote', 'hatch-quarter', 'classic-quarter'}),
    'kite': set(('01-dart 02-chin 03-tail 04-belly 05-glass 06-side 07-spires '
                 '08-watch 09-road 10-pool 11-grid 12-lantern 13-a9 14-homeward').split()),
}
DOUBLE_END = 'both outcomes • no edits to player or vehicle positions after the Bicester fixture'
PANELS_END = '9 parked vehicle impacts, repair bills and matched pairs'
REELS = {'double-reel': ('Double parked.mp4', 30), 'home-reel': ('The small light.mp4', 60)}
CASES.update({
    'blues': ('blues', '--blues --quality 3 --match-views', ['ten matched views']),
    'double': ('double', '--double --quality 3', [DOUBLE_END]),
    'home': ('home', '--home --quality 3 --match-views', HOME_EVENTS),
    'headland': ('headland', '--headland --quality 3 --match-views', ['nine matched headland views']),
    'panels': ('panels', '--panels --quality 3', [PANELS_END]),
    'kite': ('kite', '--kite --quality 3 --match-views', ['fourteen locked views']),
    'double-reel': ('double-reel', '--clip --double --quality 3 --fps 30', ['Breakers 105.8 • line two']),
    'home-reel': ('home-reel', '--clip --home --quality 3 --fps 60', ['five clean lifts']),
})


def validate_double(text, passes, require):
    require(len(passes) == 3 and passes[-1] == DOUBLE_END, 'expected both branch completions')
    parts = re.split(r'^PASS • (?:Dispatch|Midge) • .*$', text, flags=re.M)
    require(len(parts) == 3, 'expected distinct Dispatch and Midge results')
    for branch, reloads, pursuit, cash, section, result in zip(
            ('Dispatch', 'Midge'), (1, 2), (0, 1), (1750, 2650), parts, passes):
        match = re.fullmatch(rf'{branch} • (\d+) ticks • {reloads} saves reloaded • pursuit level {pursuit}'
                             rf' • 0 contacts • longest step (\d+\.\d+) m • \+£{cash}', result)
        require(match and 0 < int(match[1]) <= 19000 and 0 < float(match[2]) < 6.7,
                f'invalid {branch} result')
        trace = re.findall(r'^  \d+   (.+)$', section, re.M)
        for event, count in [('started Double parked', 1), ('followed Vane to the yard', 1),
                             ('manual save', reloads), ('resumed', reloads),
                             (f'delivered Double parked +£{cash}', 1)]:
            require(trace.count(event) == count, f'{branch} missing or duplicate {event!r}')
        require(sum(event.startswith('evaded after ') for event in trace) == pursuit,
                f'{branch} pursuit outcome missing or duplicated')
        require(sum(event == 'duplicate on the ground' for event in trace) == pursuit,
                f'{branch} vehicle handover missing or duplicated')


def validate_panels(passes, require):
    for car, model in FLEET.items():
        before = [model + ' enters for inspection', 'one frontal parked vehicle collision',
                  'stop without second charge', 'reload restores impact direction and wheels', 'return to Tin Can']
        after = ['paid work clears damage and retains wheel choice', 'repaired frame equals original']
        if car in ('hatch', 'classic'):
            after.append('rear corner and right door isolated')
        length = len(before) + 1 + len(after)
        require(len(passes) >= length and passes[:len(before)] == before and
                passes[len(before)+1:length] == after, f'missing or out of order panel tests for {model}')
        changed = re.fullmatch(r'(\d+) changed green pixels over eight after impact', passes[len(before)])
        require(changed and int(changed[1]) > 100, f'no visible impact for {model}')
        passes = passes[length:]
    require(passes == [PANELS_END], 'expected one fleet completion')


def check_clip(path, fps, frames, samples, require):
    require(path.is_file() and not path.is_symlink(), f'missing clip {path.name!r}')
    result = subprocess.run([
        'ffprobe', '-v', 'error', '-count_packets', '-show_entries',
        'stream=codec_type,width,height,avg_frame_rate,nb_read_packets,sample_rate,channels,time_base,duration_ts',
        '-of', 'json', str(path.resolve()),
    ], capture_output=True, text=True)
    require(result.returncode == 0 and not result.stderr.strip(), f'unreadable clip {path.name!r}')
    streams = json.loads(result.stdout).get('streams', [])
    video = [s for s in streams if s.get('codec_type') == 'video']
    audio = [s for s in streams if s.get('codec_type') == 'audio']
    require(len(video) == len(audio) == 1, 'clip requires one video and one audio stream')
    v, a = video[0], audio[0]
    require((v.get('width'), v.get('height'), v.get('avg_frame_rate')) == (1920, 1080, f'{fps}/1'),
            f'expected 1920 × 1080 at {fps} fps')
    require(v.get('nb_read_packets') == str(frames), 'clip frame count differs from receipt')
    require((a.get('sample_rate'), a.get('channels'), a.get('time_base'), a.get('duration_ts')) ==
            ('48000', 2, '1/48000', samples) and str(a.get('nb_read_packets', '')).isdigit(),
            'clip requires the reported stereo audio at 48 kHz')


def validate_reel(key, text, passes, directory, require):
    name, fps = REELS[key]
    require(len(passes) == 1 and text.splitlines()[-1] == 'PASS • ' + passes[0], 'missing final reel result')
    if key == 'double-reel':
        match = re.fullmatch(r'(\d+) input ticks • 2 saves reloaded • 0 contacts • £2650'
                             r' • (\d+) video frames • (\d+) stereo samples per channel', passes[0])
        require(match, 'invalid Double parked reel result')
        ticks, frames, samples = map(int, match.groups())
        require(re.search(r' • Metal RT\n60 Hz gameplay • 30 fps • cuts at original speed', text),
                'expected Metal RT at 30 fps')
        cuts = re.findall(r'^\s*(\d+\.\d+)s +(.+?)  \|  tick (\d+)$', text, re.M)
        expected = ['Bev • the pitch', 'Bicester • on foot', 'At a distance', 'BT 06 TOP', 'Vane Recovery',
                    'Yard entrance', 'On foot • port side', *(f'The carbon copy • {i}' for i in range(1, 6)),
                    'Take the car', 'Two catches', 'The skids', 'Clear', 'Take the wheel', 'Duplicate vehicle',
                    'Behind the wheel', 'Via Saxon', 'The handover', 'Bev • the keys', 'Breakers 105.8 • line two']
        require(samples % 800 == 0 and frames == (samples // 800 + 1) // 2,
                'video frame count differs from rendered audio ticks')
    else:
        match = re.fullmatch(r'(\d+) source ticks, 2 saves and 2 reloads, five clean lifts, zero contacts, '
                             r'signed on foot • (\d+) frames', passes[0])
        require(match, 'invalid The small light reel result')
        ticks, frames = map(int, match.groups())
        samples = frames * 800
        require(re.search(r' • Metal RT • 60 Hz drive • 60 fps, real time cuts$', text, re.M),
                'expected Metal RT at 60 fps')
        cuts = re.findall(r'^\s*(\d+\.\d+)s +(.+?) • tick (\d+) • .+$', text, re.M)
        expected = ['The Lizard', 'Maz • Tin Can', 'Maz • the passenger seat', 'City of roundabouts',
                    'Kit • Milton Keynes', 'Sal • the first bus', 'Northbound', 'North of the border',
                    'Ray • Glasgow', 'Joss • Aviemore', 'A9 • across the water', 'The last traveller']
    require(list(dict.fromkeys(shot for _, shot, _ in cuts)) == expected, 'missing or out of order reel cuts')
    times = [float(time) for time, _, _ in cuts]
    sources = [int(tick) for _, _, tick in cuts]
    require(times[0] == 0 and sources[0] == 1 and sources[-1] <= ticks and
            all(a < b for a, b in zip(times, times[1:])) and all(a < b for a, b in zip(sources, sources[1:])),
            'reel cuts do not follow elapsed time and source ticks')
    last_cut = round(times[-1] * 60)
    if key == 'double-reel':
        require(sources[-1] == ticks and 0 < samples // 800 - last_cut <= 1260,
                'missing Breakers closing footage or invalid frame count')
    else:
        # The last continuous shot includes its cue tick and the 320-tick hold.
        require(frames == last_cut + ticks - sources[-1] + 321,
                'missing closing footage or invalid frame count')
    if directory is not None:
        check_clip(directory/name, fps, frames, samples, require)
    return frames


def check_png(path):
    """Check framing and actual size independently of the app's text record."""
    with path.open('rb') as f:
        header = f.read(24)
        if (header[:16] != b'\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR' or
                len(header) != 24 or struct.unpack('>II', header[16:]) != (1920, 1080)):
            raise ValueError(f'{path.name} • expected a 1920 × 1080 PNG')
        f.seek(-12, 2)
        if f.read() != b'\0\0\0\0IEND\xaeB\x60\x82':
            raise ValueError(f'{path.name} • incomplete PNG')


def validate(key, text, directory=None):
    _, options, events = CASES[key]
    def require(ok, message):
        if not ok:
            raise ValueError(f'{key} • {message}')

    require(re.search(r'^PASS\b', text, re.M) and not re.search(r'^FAIL\b', text, re.M),
            'no clean completion')
    for event in events:
        require(event in text, f'missing {event!r}')
    if key in STILL_FRAMES or key in REELS:
        passes = re.findall(r'^PASS • (.+)$', text, re.M)
        require(len(passes) == len(re.findall(r'^PASS\b', text, re.M)), 'malformed pass label')
        if key in REELS:
            return validate_reel(key, text, passes, directory, require)
        if key == 'double':
            validate_double(text, passes, require)
        elif key == 'panels':
            validate_panels(passes, require)
        else:
            require(passes == events, 'missing or out of order pass labels')
        if key != 'home':
            require(passes and text.splitlines()[-1] == 'PASS • ' + passes[-1], 'missing final completion')
    if key == 'kite':
        require(re.fullmatch(r'Hard Shoulder FM • Kite • [^•]+ • Metal RT • controlled camera study',
                             text.splitlines()[0]), 'expected a Metal RT Kite study')
    captures = re.findall(r'^(.+?)  (\d+x\d+)  (.*?)  (\d+) tris / (\d+) RT tris(?: / (\d+) BLAS)?',
                          text, re.M)
    rt = '--quality 3' in options
    require(captures, 'no rendered frames')
    labels = {row[0] for row in captures}
    require(len(labels) == len(captures), 'duplicate frame name')
    if key in STILL_FRAMES:
        require(labels == STILL_FRAMES[key], 'missing or unexpected named captures')
    if directory is not None:
        images = {p.stem: p for p in directory.glob('*.png') if p.is_file() and not p.is_symlink()}
        for name in sorted(labels):
            require(name in images, f'missing capture {name!r}')
            check_png(images[name])
    for label, size, preset, triangles, rays, blas in captures:
        require(size == '1920x1080', f'unexpected size {size}')
        # Headlamp checks include a single matched Touring control.
        expect_rt = rt and (key, label) != ('headlamps', 'touring')
        require(preset == ('Metal RT' if expect_rt else 'Touring') and (int(rays) > 0) == expect_rt,
                'unexpected ray geometry or preset')
        if key == 'kite':
            require(int(triangles) > 0 and bool(blas) and int(blas) > 0, f'missing draw or BLAS metrics for {label}')
    if key in ('calls', 'lifts'):
        require(len(labels) == (50 if key == 'calls' else 60), 'incorrect number of staged images')
        if key == 'lifts':
            for event in ('latched and seated', 'home and one repair', 'reversed door motion'):
                require(text.count(event) == 6, 'missing rider or handoff')
        else:
            for frame in ('02-nel', '11-mags', '15-reverse-charges', '22-saved-pursuit'):
                require(frame in labels, 'missing call or pursuit image')
    if key in ('workshop', 'workshop-touring'):
        views = ('stock', 'paint', 'wheels', 'rear', 'tune', 'street')
        expected = {f'{car}-{view}' for car in FLEET for view in views} | {'hatch-rim2', 'hatch-rim3'}
        require(labels == expected, 'missing workshop or reloaded street view')
        for event in ('clearance over 36 views', 'no duplicate charge',
                      'cancel keeps paid work', 'manual save and reload'):
            require(text.count(event) == len(FLEET), f'fleet coverage of {event}')
    if key == 'headlamps':
        require(sum(row[0] == 'touring' for row in captures) == 1, 'missing Touring control')
    if key in ('drumochter', 'old-a9'):
        pairs = re.findall(r'Road sections • (\d+) simulation ticks • (\d+) draws', text)
        require(len(pairs) == 1 and pairs[0][0] == pairs[0][1], 'incomplete drive')
    if key == 'ferries':
        for region in ('antrim', 'orkney', 'scilly'):
            for path in ('-a', '-b', ' walk-on'):
                line = f'PASS  {region}{path} • '
                require(text.count(line) == 1, f'missing or duplicate {region}{path}')
        require(text.count('manual reload true') == 6 and text.count('island manual save, reload') == 3,
                'crossing resumes')
    if key in ('grid-east', 'grid-west'):
        require('failed: You left the timing car' in text and 'resumed' in text and
                text.count('Grid split ') == 16, 'incomplete lap or missing retry')
    if key == 'gallery':
        changes = re.findall(r'only closest-hit reflection rays toggled • (\d+) pixels changed', text)
        require(len(changes) == 2 and all(int(n) > 0 for n in changes), 'expected two ray comparisons')
        require('Metal triangle visibility enabled vs skipped' in text, 'missing shadow comparison')
    if key in ('wicker', 'bus-cabin', 'market', 'market-retry', 'inn', 'darts'):
        live = re.findall(r'^PASS • (\d+) (?:live steps|ticks) •', text, re.M)
        timed = re.findall(r'^Rendered (\d+) timed steps', text, re.M)
        require(live and live == timed, 'number of steps drawn differs from simulated steps')
    if key in ('pilot', 'soundings', 'crane-west', 'crane-m1'):
        pairs = re.findall(r'^PASS • (\d+) (?:steps|live ticks|input ticks)[, •]+(\d+) (?:render steps|rendered steps|drawn ticks)', text, re.M)
        require(len(pairs) == 1 and pairs[0][0] == pairs[0][1], 'expected every tick to be drawn')
    return len(captures)


def run_case(key, app, root):
    name, options, _ = CASES[key]
    out = root/key
    out.mkdir()
    log = out/'process.log'
    with log.open('wb') as stream:
        proc = subprocess.run([app/'Contents/MacOS/HardShoulderFM', *options.split(), '--out', out],
                              cwd=ROOT, stdout=stream, stderr=subprocess.STDOUT)
    if proc.returncode:
        raise ValueError(f'{key} • app exit {proc.returncode} • {log}')
    text = (out/(name + '.txt')).read_text()
    (root/(key + '.txt')).write_text(text.replace(str(ROOT) + '/', ''))
    return text


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument('--app', type=Path, help='run the signed app with separate save folders')
    source.add_argument('--audit', type=Path, help='check an existing folder of reports')
    parser.add_argument('--original', action='store_true', help='check the 28 activities in older releases')
    parser.add_argument('--media', type=Path,
                        help='with --audit, also check files here or in per-case subfolders; reels use ffprobe')
    parser.add_argument('keys', nargs='*', help='optional selection from ' + ', '.join(CASES))
    args = parser.parse_args()
    keys = args.keys or list(ORIGINAL if args.original else (key for key in CASES if key not in REELS))
    if len(set(keys)) != len(keys) or any(k not in CASES for k in keys):
        parser.error('supply distinct case names from --help')
    if args.media and not args.audit:
        parser.error('--media requires --audit')
    if args.app:
        app = args.app.resolve()
        subprocess.run(['codesign', '--verify', '--strict', app], check=True)
        (ROOT/'Build').mkdir(exist_ok=True)
        out = Path(tempfile.mkdtemp(prefix='Stops-', dir=str(ROOT/'Build')))
        print(f'Reports and separate test profiles in {out}', flush=True)
    passed = 0
    for key in keys:
        try:
            text = (args.audit/(key + '.txt')).read_text() if args.audit else run_case(key, app, out)
            directory = out/key if args.app else None
            if args.media:
                directory = args.media/key
                if len(keys) == 1 and not directory.is_dir():
                    directory = args.media
            count = validate(key, text, directory)
            frames = 'video frames' if key in REELS else 'labelled frames'
            print(f'PASS {key} • {count} {frames}', flush=True)
            passed += 1
        except (OSError, ValueError) as exc:
            print(f'FAIL {exc}', file=sys.stderr, flush=True)
    print(f'{passed} of {len(keys)} packaged checks passed')
    return int(passed != len(keys))


if __name__ == '__main__':
    sys.exit(main())
