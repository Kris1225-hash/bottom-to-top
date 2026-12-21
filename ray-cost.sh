#!/bin/zsh
# Headless counterfactuals use the game camera and identical moving input.
# A separate process per run keeps resources and traffic initial state equal.
set -euo pipefail
unsetopt BGNICE
cd "${0:A:h}"
source_dir="${1:-Build}"
root="${2:-Build/RayCost}"
site="${3:-bowes}"
frames="${4:-540}"
app="$source_dir/Hard Shoulder FM.app/Contents/MacOS/HardShoulderFM"
mkdir -p "$root"
for mode in both none sun mirror; do
    "$app" --bench --tour --quality 3 --frames "$frames" --site "$site" --probe-rt "$mode" --out "$root/$mode" >"$root/$mode.log" || {
        tail -12 "$root/$mode.log"
        exit 1
    }
done
python3 Tools/RayCost.py "$root" | tee "$root/summary.txt"
