#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
mkdir -p Build
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
swiftc -O -whole-module-optimization -num-threads 10 -swift-version 5 Source/{Math,MetalSupport,Roads,Mainland,Land,Catalog,Navigation,Contracts,Game,Street,Physics,Replay,Geometry,Tiles,Architecture,Motors,Camera,Streaming,Renderer}.swift Tests/Render.swift -o Build/Render
