#!/bin/zsh
# Keep the old geometry, weather and renderer. The only injection is the
# additional list of close-up camera positions shared with today's build.
set -euo pipefail
unsetopt BGNICE
cd "${0:A:h}"
mkdir -p Build/Modules
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
base=95c7d2c65ef6594c565a81c498b0e647d32d930a
if [[ "${1:-}" == "--save-reference" ]]; then
    git archive --format=tar "$base" Source Shaders Tools Artwork Info.plist build.sh World
    exit 0
fi
source_dir="${1:-Build}"
result="${2:-Build/Comparisons}"
case "${3:-}" in
    '') groups=(streets studies) ;;
    --four) groups=(highlights) ;;
    *) echo "Usage: ./compare-art.sh [app folder] [output folder] [--four]" >&2; exit 2 ;;
esac
mkdir -p "$result"
root=$(mktemp -d "$PWD/Build/CameraCheck-XXXXXX")
if [[ -f Reference/Original.tar ]]; then
    if [[ "$(git get-tar-commit-id < Reference/Original.tar)" != "$base" ]]; then
        echo "The reference copy belongs to a different revision." >&2
        exit 1
    fi
    tar -xf Reference/Original.tar -C "$root"
else
    ./compare-art.sh --save-reference | tar -x -C "$root"
fi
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
new="$source_dir/Hard Shoulder FM.app/Contents/MacOS/HardShoulderFM"
for group in "${groups[@]}"; do
    select_group=()
    compare_views=()
    if [[ "$group" == studies ]]; then select_group=(--only studies); fi
    if [[ "$group" == highlights ]]; then
        # The streamer retains detailed quayside tiles as the ferry casts off.
        # Keep both approach views from the full gallery before selecting pairs.
        select_group=(--only wet-truro,truro-terraces,night-milton-keynes,a9-bridge,car-ramp,ferry)
        compare_views=(wet-truro ferry night-milton-keynes a9-bridge)
    fi
    "$old" --lookbook --quality 3 --out "$root/$group-original" "${select_group[@]}"
    "$new" --lookbook --quality 3 --out "$root/$group-current" "${select_group[@]}"
    "$root/Compare" "$root/$group-original" "$root/$group-current" "$result/$group" "${compare_views[@]}"
    if [[ "$group" == highlights ]]; then
        for view in "${compare_views[@]}"; do
            grep -Fxq "$view,true,1920,1080" "$result/$group/matched.csv"
        done
    else
        "$root/Compare" "$root/$group-original" "$root/$group-current" "$result/contact" --sheets "$group"
    fi
done
printf "Native comparison pairs in %s, raw camera logs and PNGs in %s\n" "$result" "$root"
