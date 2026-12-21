#!/bin/zsh
set -euo pipefail
unsetopt BGNICE
cd "${0:A:h}"
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
mkdir -p "$CLANG_MODULE_CACHE_PATH"
stage=$(mktemp -d "$PWD/Build/Assembly-XXXXXX")
app="$stage/Hard Shoulder FM.app"
bin="$app/Contents/MacOS"
resources="$app/Contents/Resources"
mkdir -p "$bin" "$resources" "$CLANG_MODULE_CACHE_PATH"
mkdir -p "$resources/Models"
for pack in art/Packs/*.btm(N); do
    cp "$pack" "$resources/Models/"
done
photos=(Artwork/Postcards/*.jpg(N))
if (( ${#photos} != 21 )); then
    echo "Incomplete postcard album. Restore Artwork/Postcards and rebuild." >&2
    exit 1
fi
mkdir -p "$resources/Postcards"
cp "${photos[@]}" "$resources/Postcards/"
cp Artwork/Times/KitWest.json Artwork/Times/KitEast.json "$resources/"
cp Info.plist "$app/Contents/Info.plist"
cp Shaders/World.metal Shaders/Finish.metal "$resources/"
if [[ -f Artwork/Coast.icns ]]; then cp Artwork/Coast.icns "$resources/"; fi
(
    swiftc -swift-version 5 -target arm64-apple-macosx14.0 Source/Math.swift Source/District.swift Tools/Bake.swift -o "$stage/Bake"
    "$stage/Bake" "$resources/Districts"
) &
bake_pid=$!
swiftc -swift-version 5 -O -whole-module-optimization -num-threads 10 -target arm64-apple-macosx14.0 -module-name HardShoulderFM Source/*.swift -o "$bin/HardShoulderFM"
wait "$bake_pid"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict "$app"
if [[ "${1:-}" == "--metal" ]]; then
    "$bin/HardShoulderFM" --check-bundle --metal
else
    "$bin/HardShoulderFM" --check-bundle
fi
"$stage/Bake" --install
echo "Built $PWD/Build/Hard Shoulder FM.app"
