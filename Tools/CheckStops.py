"""Run packaged activity checks, or audit their short text records offline.

Examples from the project root
    python3 Tools/CheckStops.py --app "Build/Hard Shoulder FM.app" studios studios-touring
    python3 Tools/CheckStops.py --audit Reports/release/missions --original
"""
import argparse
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

# Keep the old 28-record audit reproducible. The current packaged run
# additionally exercises choices, the passenger rig and live customisation.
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
    captures = re.findall(r'^(.+?)  (\d+x\d+)  (.*?)  \d+ tris / (\d+) RT tris', text, re.M)
    rt = '--quality 3' in options
    require(captures, 'no rendered frames')
    labels = {row[0] for row in captures}
    require(len(labels) == len(captures), 'duplicate frame name')
    if directory is not None:
        images = {p.stem: p for p in directory.glob('*.png') if p.is_file() and not p.is_symlink()}
        for name in sorted(labels):
            require(name in images, f'missing capture {name!r}')
            check_png(images[name])
    for label, size, preset, rays in captures:
        require(size == '1920x1080', f'unexpected size {size}')
        # Headlamp checks include a single matched Touring control.
        expect_rt = rt and (key, label) != ('headlamps', 'touring')
        require(preset == ('Metal RT' if expect_rt else 'Touring') and (int(rays) > 0) == expect_rt,
                'unexpected ray geometry or preset')
    if key in ('calls', 'lifts'):
        require(len(labels) == (50 if key == 'calls' else 60), 'incorrect number of staged images')
        if key == 'lifts':
            for event in ('latched and seated', 'home and one repair', 'reversed door motion'):
                require(text.count(event) == 6, 'missing rider or handoff')
        else:
            for frame in ('02-nel', '11-mags', '15-reverse-charges', '22-saved-pursuit'):
                require(frame in labels, 'missing call or pursuit image')
    if key in ('workshop', 'workshop-touring'):
        fleet = ('hatch', 'coupe', 'van', 'rally', 'taxi', 'classic', 'patrol', 'truck', 'wren')
        views = ('stock', 'paint', 'wheels', 'rear', 'tune', 'street')
        expected = {f'{car}-{view}' for car in fleet for view in views} | {'hatch-rim2', 'hatch-rim3'}
        require(labels == expected, 'missing workshop or reloaded street view')
        for event in ('clearance over 36 views', 'no duplicate charge',
                      'cancel keeps paid work', 'manual save and reload'):
            require(text.count(event) == len(fleet), f'fleet coverage of {event}')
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
    parser.add_argument('keys', nargs='*', help='optional selection from ' + ', '.join(CASES))
    args = parser.parse_args()
    keys = args.keys or list(ORIGINAL if args.original else CASES)
    if len(set(keys)) != len(keys) or any(k not in CASES for k in keys):
        parser.error('supply distinct case names from --help')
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
            count = validate(key, text, out/key if args.app else None)
            print(f'PASS {key} • {count} labelled frames', flush=True)
            passed += 1
        except (OSError, ValueError) as exc:
            print(f'FAIL {exc}', file=sys.stderr, flush=True)
    print(f'{passed} of {len(keys)} packaged checks passed')
    return int(passed != len(keys))


if __name__ == '__main__':
    sys.exit(main())
