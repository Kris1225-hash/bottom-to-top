"""Compare the same moving GPU fixtures before and after a mesh change."""
import collections
import csv
import statistics
from pathlib import Path
import sys

def read(path):
    groups = collections.defaultdict(list)
    with open(path, newline="") as src:
        for row in csv.DictReader(src):
            if row["preset"] == "Metal RT":
                values = {k:float(x) for k,x in row.items() if k not in {"place","preset"}}
                groups[row["place"]].append(values)
                groups["Total"].append(values)
    if len(groups) < 2: raise ValueError("Missing Metal RT samples")
    return groups

def metrics(rows):
    def avg(col): return statistics.fmean(row[col] for row in rows)
    def p99(col): return sorted(row[col] for row in rows)[int(.99*(len(rows)-1))]
    def peak(col):return max(row[col] for row in rows)
    return (avg('gpu_ms'),p99('gpu_ms'),avg('cpu_ms'),p99('cpu_ms'),p99('wall_ms'),
            peak('footprint_B')/1048576,peak('metal_B')/1048576,peak('rt_triangles'))

def main(base,new):
    before,after = read(base),read(new)
    if before.keys()!=after.keys(): raise ValueError("Location mismatch")
    print("1920×1080 Metal RT · equal test lengths · 90 warm-up frames per location excluded")
    print("GPU time comes from Metal command buffers. Wall time includes the serial GPU wait.")
    print(f"{'Location':19} {'Old GPU':>8} {'New GPU':>8} {'Change':>8} {'Old p99':>9} {'New p99':>9} {'CPU':>8} {'CPU p99':>8} {'Wall p99':>9} {'RT tris':>9}")
    for name in [x for x in before if x!="Total"]+["Total"]:
        pair = before[name], after[name]
        assert [r["tick"] for r in pair[0]]==[r["tick"] for r in pair[1]]
        a,b=map(metrics,pair)
        print(f"{name:19} {a[0]:8.3f} {b[0]:8.3f} {b[0]/a[0]-1:+8.1%} {a[1]:9.3f} {b[1]:9.3f} {b[2]:8.3f} {b[3]:8.3f} {b[4]:9.3f} {b[7]:9.0f}")
    print(f"{len(pair[1])} samples each. Times in ms. Last column is peak geometry in acceleration structures.")
    print(f"Peak process memory {a[5]:.1f} → {b[5]:.1f} MiB. Peak Metal allocation {a[6]:.1f} → {b[6]:.1f} MiB.")
    print(f"GPU mean change {b[0]/a[0]-1:+.2%}. GPU p99 change {b[1]/a[1]-1:+.2%}.")
    print(f"New serial wall time above 16.67 ms in {sum(r['wall_ms']>1000/60 for r in pair[1])} frames.")

if __name__ == '__main__':
    if len(sys.argv)!=3: raise SystemExit("usage: python3 Tools/performance.py before/tour.csv after/tour.csv")
    main(*map(Path,sys.argv[1:]))
