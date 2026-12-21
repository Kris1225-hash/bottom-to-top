"""Make the release chart from the two verified packaged drive logs."""
import argparse
import csv
from collections import defaultdict
from html import escape
import math
from pathlib import Path
import re
import statistics
import subprocess

ROOT = Path(__file__).resolve().parents[1]
REPORT = ROOT/'Reports'/'release'
MODES = [('touring', 'Touring', '#5be4c7'), ('rt', 'Metal RT', '#ffba59')]
LEGS = ('save', 'resume')
INTERVAL = 15
BINS = 60 * INTERVAL
SAMPLES = ('gpu_ms', 'cpu_ms', 'footprint_B')
INK, PAPER, MIST, RULE = '#0a222b', '#fff6da', '#acc5c8', '#31505a'


def inputs(mode, folder):
    root = folder/mode
    start = 0
    starts = {}
    series = defaultdict(list)
    for leg in LEGS:
        log = (root/f'drive-{leg}.txt').read_text()
        length = int(re.search(r'simulated (\d+) ticks', log)[1])
        starts[leg] = start
        with (root/f'memory-{leg}.csv').open() as f:
            frames = list(csv.DictReader(f))
        if [int(r['tick']) for r in frames] != list(range(1, length+1, 60)):
            raise ValueError(f'Incomplete {mode} samples for {leg}')
        for r in frames:
            tick = int(r['tick'])
            if tick > 90:
                series[(start+tick-1)//BINS].append(r)
        start += length
    result = []
    for i in range(math.ceil(start / BINS)):
        rows = series[i]
        gpu, cpu, memory = ([float(r[stat]) for r in rows] for stat in SAMPLES)
        result.append(dict(mode=mode, start_s=i*INTERVAL, samples=len(rows),
                           gpu_median_ms=round(statistics.median(gpu), 3),
                           cpu_median_ms=round(statistics.median(cpu), 3),
                           peak_MiB=round(max(memory)/1048576, 2), serial_misses=0))
    with (root/'slow.csv').open() as f:
        for row in csv.DictReader(f):
            frame = int(row['frame'])
            if frame > 90:
                result[(starts[row['step']]+frame-1)//BINS]['serial_misses'] += 1
    return start, starts['resume'], result


def chart(folder=REPORT):
    svg = ['<svg xmlns="http://www.w3.org/2000/svg" width="1570" height="972" viewBox="0 0 1570 972">',
           '<style>text{font-family:"Helvetica Neue",Helvetica,sans-serif}</style>']

    def text(x, y, message, size=19, hue=PAPER, weight=400, align='start', spacing=0):
        svg.append(f'<text x="{x:.2f}" y="{y:.2f}" font-size="{size}" fill="{hue}" '
                   f'font-weight="{weight}" text-anchor="{align}" letter-spacing="{spacing}">'
                   f'{escape(str(message))}</text>')

    def rect(x, y, w, h, hue):
        svg.append(f'<rect x="{x:.2f}" y="{y:.2f}" width="{w:.2f}" height="{h:.2f}" fill="{hue}"/>')

    def line(x, y, u, v, hue, width=1):
        svg.append(f'<path d="M{x:.2f},{y:.2f} L{u:.2f},{v:.2f}" stroke="{hue}" stroke-width="{width}"/>')

    full, change, series = inputs(MODES[0][0], folder)
    samples = [series]
    for key, _, _ in MODES[1:]:
        total, restart, rows = inputs(key, folder)
        if (total, restart) != (full, change):
            raise ValueError('different replay durations')
        samples.append(rows)
    with (folder/'intervals.csv').open('w', newline='') as f:
        writer = csv.DictWriter(f, fieldnames=list(series[0]), lineterminator='\n')
        writer.writeheader()
        for group in samples:
            writer.writerows(group)
    left, right = 108, 1510
    dx = (right-left) / len(series)
    def at(t):
        return left + dx * t / INTERVAL

    rect(0, 0, 1570, 972, INK)
    rect(58, 37, 24, 6, MODES[0][2])
    rect(86, 37, 24, 6, MODES[1][2])
    text(127, 47, 'HARD SHOULDER FM     /     MAC ROAD TEST', 16, MIST, 700, spacing=2)
    text(58, 109, 'The Lizard to Dunnet Head', 49, PAPER, 700)
    text(right, 55, 'APPLE M5 PRO     /     1920 × 1080', 17, MIST, 700, 'end', 1.3)
    text(right, 93, f'{full:,} frames per drive     •     low power mode', 20, PAPER, 500, 'end')
    line(58, 137, right, 137, RULE, 2)
    text(58, 184, 'GPU time', 29, PAPER, 700)
    text(229, 183, 'Median of one sample a second in each 15 s interval', 19, MIST)
    for j, (_, title, colour) in enumerate(MODES):
        x = 1150 + 188*j
        rect(x, 170, 27, 5, colour)
        text(x+39, 178, title, 21, colour, 600)
    locations = [(0, 'The Lizard'), (123, 'Truro'), (565, 'Milton Keynes'), (change/60, 'Leeds'),
                 (change/60+355, 'Glasgow'), (change/60+586, 'Highlands'),
                 (change/60+809, 'Inverness'), (full/60, 'Dunnet Head')]
    # Location labels mark events in the two input traces. Scale is simulation time.
    for t, name in locations:
        x = at(t)
        special = name == 'Leeds'
        hue = PAPER if special else MIST
        align = 'start' if name == 'The Lizard' else ('end' if name == 'Dunnet Head' else 'middle')
        if name == 'Truro':
            align = 'start'
            x += 22
        text(x, 239, name, 18, hue, 600, align)
        x = at(t)
        for y1, y2 in [(252, 495), (623, 798)]:
            line(x, y1, x, y2, '#86a7aa' if special else RULE, 2 if special else 1)
        if special:
            text(x, 262, 'RESTART', 13, MIST, 700, 'middle', 1)
    # Keep the same scales for normal runs and allow for slower hardware.
    gpu_peak = max(r['gpu_median_ms'] for rows in samples for r in rows)
    gpu_tick = max(3, math.ceil(gpu_peak / 4))
    gpu_scale = 222 / (gpu_tick*4)
    for ms in range(0, gpu_tick*4+1, gpu_tick):
        y = 495 - ms*gpu_scale
        line(left, y, right, y, RULE)
        text(left-19, y+6, f'{ms} ms', 16, MIST, 500, 'end')
    for rows, (_, title, hue) in zip(samples, MODES):
        points = ' '.join(f"{left+dx*(i+.5):.2f},{495-r['gpu_median_ms']*gpu_scale:.2f}" for i,r in enumerate(rows))
        svg.append(f'<polyline points="{points}" fill="none" stroke="{hue}" stroke-width="3.6" '
                   'stroke-linecap="round" stroke-linejoin="round"/>')
    text(58, 572, 'Frames over 16.67 ms', 29, PAPER, 700)
    text(411, 571, 'Full serial time per frame, counted in each 15 s interval', 19, MIST)
    for j, (rows, (_, title, hue)) in enumerate(zip(samples, MODES)):
        total = sum(r['serial_misses'] for r in rows)
        text(1150+188*j, 570, f'{title}   {total}', 19, hue, 600)
    miss_peak = max(r['serial_misses'] for rows in samples for r in rows)
    miss_tick = 20 if miss_peak <= 70 else 10*math.ceil(miss_peak/30)
    miss_scale = 150 / (3*miss_tick)
    for count in range(0, 3*miss_tick+1, miss_tick):
        y = 798 - count*miss_scale
        line(left, y, right, y, RULE)
        text(left-19, y+6, str(count), 16, MIST, 500, 'end')
    for j, (rows, (_, _, hue)) in enumerate(zip(samples, MODES)):
        for i, row in enumerate(rows):
            h = row['serial_misses']*miss_scale
            rect(left+dx*i+dx*(.07+.44*j), 798-h, dx*.42, h, hue)
    for m in range(0, 36, 5):
        text(at(60*m), 828, f'{m} min', 17, MIST, 500, 'middle')
    line(58, 859, right, 859, RULE, 2)
    text(58, 897, 'Simulation time runs continuously across the Leeds save. Each leg excludes its first 90 frames here.', 19, PAPER, 500)
    text(58, 932, 'Serial time includes the CPU and the wait for Metal. The offscreen run excludes screen presentation and image export.', 18, MIST)
    svg.append('</svg>')
    subprocess.run(['rsvg-convert', '--output', str(folder/'drive.png')],
                   input='\n'.join(svg).encode(), check=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--folder', type=Path, default=REPORT,
                        help='parent of the touring and rt sample folders for the M5 Pro drive')
    chart(parser.parse_args().folder)
