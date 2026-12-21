"""Read either raw --verify results or a pair archived in Reports/release.

Checks gameplay and continuity independently of frame budget. Requires a
default mainland replay, --trace, --phases and every input tick rendered.
"""
import argparse
import csv
import math
import re
from pathlib import Path

TARGET = 1000 / 60
STOPS = {
    'save': ['00-lizard', 'started Dead air', 'entered Midge GT', 'exited Midge GT',
             'delivered Dead air', 'started Borrowed time', '03-wanted', '04-chase',
             'evaded after', 'delivered Borrowed time', '07-mk', '08-grid',
             '09-sheffield', '10-leeds', 'manual save', 'loaded true • coast false'],
    'resume': ['resumed', 'Leeds', '11-pennines', '12-border', '13-central',
               '14-highlands', '15-bridge', 'started One last signal', 'activated fuse',
               'activated dial', '18-lighthouse', 'reached north coast',
               'exited Midge GT', 'delivered One last signal',
               'signed the Dunnet Head coast book', '99-dunnet-head', 'loaded true • coast true']
}


def expect(ok, reason):
    if not ok:
        raise ValueError(reason)


def find(log, pattern):
    match = re.search(pattern, log)
    expect(match, f'expected {pattern!r}')
    return match.groups()


def read_table(path):
    with path.open(newline='') as file:
        return list(csv.DictReader(file))


def check_samples(root, leg, preset, trajectory, log):
    """Independently match the one-second resource readings to the recorded route."""
    tag = f'{root}/{leg}'
    memory = read_table(root / f'memory-{leg}.csv')
    expect(len(memory) == len(trajectory), f'{tag} incomplete resource samples')
    last_build = 0
    for state, frame in zip(trajectory, memory):
        expect(frame['tick'] == state['tick'] and
               abs(float(frame['northing']) - float(state['z'])) < .01,
               f'{tag} resource sample off route at tick {state["tick"]}')
        expect(all(math.isfinite(float(v)) for v in frame.values()), f'{tag} nonfinite reading')
        expect(all(float(frame[k]) > 0 for k in
                   ('footprint_B', 'metal_B', 'cpu_ms', 'gpu_ms', 'triangles', 'mesh_count')),
               f'{tag} missing resource measurement')
        rays = int(frame['rt_triangles'])
        expect(rays > 0 if preset == 'Metal RT' else rays == 0,
               f'{tag} unexpected ray geometry at tick {frame["tick"]}')
        builds = int(frame['builds'])
        expect(builds >= last_build, f'{tag} tile count went backwards')
        last_build = builds
    recorded = tuple(map(int, find(log, r'peak phys_footprint (\d+) bytes • peak Metal allocation (\d+) bytes')))
    peaks = tuple(max(int(row[k]) for row in memory) for k in ('footprint_B', 'metal_B'))
    expect(peaks == recorded, f'{tag} memory peaks disagree')
    return peaks


def check_leg(root, leg):
    tag = f'{root}/{leg}'
    log = (root / f'drive-{leg}.txt').read_text()
    expect(log.rstrip().endswith('PASS'), f'{tag} incomplete')
    expect(f'packaged input verification • {leg}' in log and
           re.search(r'^executable .+\.app/Contents/MacOS/(HardShoulderFM|BottomToTop)$', log, re.M) and
           'render every 1 simulation frames' in log, f'{tag} needs a full packaged replay')
    i = 0
    for event in STOPS[leg]:
        i = log.find(event, i)
        expect(i >= 0, f'{tag} missing or out of order {event!r}')
        i += len(event)
    preset, = find(log, r'Metal .*? • (.*?) • 60 Hz fixed input')
    expect(preset in ('Touring', 'Metal RT'), f'{tag} expected a 1080p preset')
    ticks, renders = map(int, find(log, r'simulated (\d+) ticks .*? • (\d+) rendered'))
    expect(ticks == renders > 0, f'{tag} skipped frames')
    shots = re.findall(r'^\d\d-\S+  (\d+x\d+)  (.*?)  \d+ tris / (\d+) RT tris', log, re.M)
    expect(len(shots) == (11 if leg == 'save' else 9), f'{tag} missing scenes')
    for res, quality, rt in shots:
        expect(res == '1920x1080' and quality == preset, f'{tag} wrong fixture')
        expect((int(rt) > 0) == (preset == 'Metal RT'), f'{tag} unexpected ray geometry')
    step, contacts = find(log, r'max movement per tick ([\d.]+) m .*?contacts (\d+)')
    expect(float(step) < 4 and int(contacts) == 0, f'{tag} jump or collision')
    holes, = find(log, r'missing-centre frames (\d+)')
    expect(int(holes) == 0, f'{tag} missing tiles')
    trajectory = read_table(root / f'trace-{leg}.csv')
    expect([int(r['tick']) for r in trajectory] == list(range(1, ticks+1, 60)),
           f'{tag} missing or repeated samples')
    for row in trajectory:
        expect(all(math.isfinite(float(v)) for v in row.values()), f'{tag} nonfinite input')
    footprint, metal = check_samples(root, leg, preset, trajectory, log)
    jobs = {int(r['job']) for r in trajectory}
    expect(jobs == ({-1, 0, 1} if leg == 'save' else {-1, 7}), f'{tag} unexpected jobs')
    if leg == 'save':
        expect(trajectory[0]['car_id'] == '-1' and trajectory[-1]['car_id'] == '0'
               and max(int(r['police_level']) for r in trajectory) > 0, f'{tag} missing pursuit')
    else:
        expect(trajectory[0]['car_id'] == '0' and trajectory[-1]['car_id'] == '-1',
               f'{tag} should resume driving and finish on foot')
    expect(trajectory[-1]['escapes'] == '1', f'{tag} missing escape')
    total, hot = map(int, find(log, r'Serial over 16.67 ms • (\d+) total • (\d+) after 90'))
    archived = root / 'slow.csv'
    data = ([r for r in read_table(archived) if r['step'] == leg] if archived.exists()
            else read_table(root / f'phases-{leg}.csv'))
    slow = [r for r in data if float(r['serial_ms']) > TARGET]
    warm = [r for r in slow if int(r['frame']) > 90]
    expect((total, hot) == (len(slow), len(warm)), f'{tag} timing mismatch')
    expect(len({int(r['frame']) for r in slow}) == total and
           all(1 <= int(r['frame']) <= ticks and r['tick'] == r['frame'] for r in slow),
           f'{tag} invalid timing keys')
    over = lambda column: sum(float(r[column]) > TARGET for r in warm)
    clear = sum(r['pending'] == '0' and r['uploads'] == '0' for r in warm)
    print(f'{preset} {leg} • {ticks:,} renders • {len(trajectory)} samples • '
          f'peak process / Metal {footprint/1048576:.1f} / {metal/1048576:.1f} MiB • {hot:,} warm misses '
          f'({clear:,} with no pending tiles or uploads, {over("thread_ms")} over on thread, '
          f'{over("gpu_ms")} over on GPU among these frames)')
    return preset, trajectory, ticks


def check(root):
    a, south, first = check_leg(root, 'save')
    b, north, second = check_leg(root, 'resume')
    expect(a == b, f'{root} preset changed')
    xz = lambda r: (float(r['x']), float(r['z']))
    seam = math.dist(xz(south[-1]), xz(north[0]))
    expect(seam < 2 and south[-1]['hp'] == north[0]['hp'] and
           south[-1]['escapes'] == north[0]['escapes'], f'{root} discontinuity at Leeds')
    print(f'PASS • {a} • {first + second:,} frames • {seam:.2f} m between samples across relaunch')
    return a, (south, north)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directories', nargs='+', type=Path)
    results = [check(d) for d in parser.parse_args().directories]
    if len(results) > 1:
        expect(all(traces == results[0][1] for _, traces in results[1:]),
               'trajectory or gameplay diverged between runs')
        print(f'PASS • {len(results)} complete journeys with identical one-second samples')
