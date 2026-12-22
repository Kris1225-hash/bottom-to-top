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
mkdir -p "$resources/Press"
cp Artwork/Press/*.jpg "$resources/Press/"
cp LICENSE.md ATTRIBUTION.md "$resources/"
cp Artwork/Cast.png Artwork/Times/KitWest.json Artwork/Times/KitEast.json "$resources/"
cp Info.plist "$app/Contents/Info.plist"
cp Shaders/World.metal Shaders/Finish.metal "$resources/"
if [[ -f Artwork/Coast.icns ]]; then cp Artwork/Coast.icns "$resources/"; fi
(
    swiftc -swift-version 5 -target arm64-apple-macosx14.0 Source/Math.swift Source/District.swift Tools/Bake.swift -o "$stage/Bake"
    "$stage/Bake" "$resources/Districts"
) &
bake_pid=$!
# The optional Metal toolchain is a separate Xcode component. Bake all
# three variants while Swift builds. Never fetch components from a build.
(
    if [[ "${HS_SHADERS:-auto}" == source ]]; then
        echo "Using bundled Metal source"
    elif xcrun --no-cache metal -v > /dev/null 2>&1; then
        bake_shader() {
            local unit=$1 name=$2 ray=$3
            xcrun --no-cache metal -std=metal3.1 -mmacosx-version-min=14.0 \
                "-DENABLE_RT=$ray" -c "Shaders/$unit.metal" -o "$stage/$name.air"
            xcrun --no-cache metallib "$stage/$name.air" -o "$resources/$name.metallib"
        }
        bake_shader World WorldRT 1 &
        rt_pid=$!
        bake_shader World World 0 &
        raster_pid=$!
        bake_shader Finish Finish 0
        wait "$rt_pid"
        wait "$raster_pid"
        echo "Compiled WorldRT, World and Finish Metal libraries"
    elif [[ "${HS_SHADERS:-auto}" == required ]]; then
        echo "No offline Metal compiler. Check xcrun --no-cache metal -v." >&2
        exit 1
    else
        echo "No offline Metal compiler. Using bundled Metal source"
    fi
) &
shader_pid=$!
swiftc -swift-version 5 -O -whole-module-optimization -num-threads 10 -target arm64-apple-macosx14.0 -module-name HardShoulderFM Source/*.swift -o "$bin/HardShoulderFM"
wait "$bake_pid"
wait "$shader_pid"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict "$app"
if [[ "${1:-}" == "--metal" ]]; then
    "$bin/HardShoulderFM" --check-bundle --metal
else
    "$bin/HardShoulderFM" --check-bundle
fi
"$stage/Bake" --install
echo "Built $PWD/Build/Hard Shoulder FM.app"
