#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
mkdir -p Build/Modules Build/tmp
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
export TMPDIR="$PWD/Build/tmp"
swiftc -O -whole-module-optimization -num-threads 3 -module-cache-path "$PWD/Build/Modules" -swift-version 5 Source/{Math,Gently,GentlyPilot}.swift Tests/GentlyTests.swift -o Build/Gently
Build/Gently "$@"
