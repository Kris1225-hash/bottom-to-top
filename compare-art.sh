#!/bin/zsh
# Keep the old geometry, weather and renderer. The only injection is the
# additional list of close-up camera positions shared with today's build.
set -euo pipefail
unsetopt BGNICE
cd "${0:A:h}"
mkdir -p Build/Modules
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
base=95c7d2c65ef6594c565a81c498b0e647d32d930a
source_dir="${1:-Build}"
result="${2:-Build/Comparisons}"
mkdir -p "$result"
root=$(mktemp -d "$PWD/Build/CameraCheck-XXXXXX")
git archive "$base" Source Shaders Tools Artwork Info.plist build.sh World | tar -x -C "$root"
python3 - "$root" <<'PY'
from pathlib import Path
import sys
look=Path("Source/Lookbook.swift")
target=Path(sys.argv[1])/look
live=look.read_text()
frozen=target.read_text()
marker="        setup(16.8)"
assert frozen.count(marker)==1 and live.count(marker)==1
hook=live[live.index("        // Fixed street-level studies"):live.index(marker)]
frozen=frozen.replace(marker,hook+marker)
# Both versions have advanced their sailing when the bow cameras run.
at_sea='        guard captures>0'
assert frozen.count(at_sea)==1
hull=live[live.index("        // Hull studies use"):live.index("        try postcardViews")]
target.write_text(frozen.replace(at_sea,hull+at_sea))
PY
"$root/build.sh" &
old_build=$!
swiftc -swift-version 5 Tools/Compare.swift -o "$root/Compare"
wait "$old_build"
old="$root/Build/Bottom to Top.app/Contents/MacOS/BottomToTop"
new="$source_dir/Bottom to Top.app/Contents/MacOS/BottomToTop"
for group in streets studies; do
    select_group=()
    if [[ "$group" == studies ]]; then select_group=(--only studies); fi
    "$old" --lookbook --quality 3 --out "$root/$group-original" "${select_group[@]}"
    "$new" --lookbook --quality 3 --out "$root/$group-current" "${select_group[@]}"
    "$root/Compare" "$root/$group-original" "$root/$group-current" "$result/$group"
    "$root/Compare" "$root/$group-original" "$root/$group-current" "$result/contact" --sheets "$group"
done
printf "Native comparison pairs in %s, raw camera logs and PNGs in %s\n" "$result" "$root"
