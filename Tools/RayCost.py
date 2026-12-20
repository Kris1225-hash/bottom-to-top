"""Summarise four diagnostic passes without mistaking a delta for GPU counters."""
from pathlib import Path
from statistics import mean
import csv
import sys


def main(root):
    names = {"none": "No rays", "sun": "Sun shadows", "mirror": "Reflections", "both": "Both"}
    samples = {}
    scenes = set()
    for key in names:
        path = root / key / "tour.csv"
        with path.open() as handle:
            rows = list(csv.DictReader(handle))
        if not rows:
            raise ValueError(f"No samples in {path}")
        samples[key] = [float(row["gpu_ms"]) for row in rows]
        scenes.add(tuple((row["place"], row["tick"]) for row in rows))
    if len(scenes) != 1:
        raise ValueError("Diagnostic runs used different fixtures or lengths")
    frames = next(iter(scenes))
    print(f"{frames[0][0]}, 1920×1080 Metal RT, {len(frames)} measured frames each")
    print("GPU ms from command buffers. All runs build the same classes of acceleration structures.")
    print("Pass             Mean     p50     p95     p99   Worst   Change vs no rays")
    for key, title in names.items():
        data = sorted(samples[key])
        def pctl(fraction):
            return data[int((len(data)-1)*fraction)]
        average = mean(data)
        print(f"{title:15} {average:6.3f}  {pctl(.5):6.3f}  {pctl(.95):6.3f}  {pctl(.99):6.3f}  {data[-1]:6.3f}  {average-mean(samples['none']):+7.3f}")
    print("Run deltas include frequency changes, shader divergence and cache effects. They are not additive.")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
