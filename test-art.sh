#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
mkdir -p Build/Studio Build/Modules
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
cp Tests/Fixtures/Studio.btm Build/Studio/Studio.btm
if [[ "${1:-}" == --round-trip ]]; then
    PACKS=Build/Studio STUDIO=Build/Studio ./models.sh Tests/Studio.py
    PACKS=Build/Studio/Reopened ./models.sh Build/Studio/Studio.blend
    cmp Build/Studio/Studio.btm Build/Studio/Reopened/Studio.btm
fi
swiftc -swift-version 5 Source/{Math,MetalSupport,Suitbag,Geometry,Art}.swift Tests/{CoastalProfiles,Canopies,Rotors,Flock,Boards,Industrial,ArtPack}.swift -o Build/ArtTest
Build/ArtTest
