#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
mkdir -p Build/Modules
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
swiftc -swift-version 5 -O -whole-module-optimization Source/SafeHarbour.swift Tests/PennyChecks.swift -o Build/PennyChecks
Build/PennyChecks --verify
if [[ $# -gt 0 ]];then Build/PennyChecks "$@";fi
swiftc -swift-version 5 -O -whole-module-optimization Source/SafeHarbour.swift Tests/HarbourSaveChecks.swift -o Build/HarbourSaveChecks
Build/HarbourSaveChecks
