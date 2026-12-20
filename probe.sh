#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
mkdir -p Build Evidence
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
swiftc -O -swift-version 5 -target arm64-apple-macosx14.0 Source/MetalSupport.swift Tools/Proof.swift -o Build/Proof
Build/Proof | tee Evidence/metal-proof.txt
