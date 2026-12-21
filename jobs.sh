#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
mkdir -p Build
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
swiftc -O -whole-module-optimization -num-threads 10 -swift-version 5 Source/{Math,MetalSupport,District,Offshore,Roads,Mainland,Land,Pastures,HighStreet,Zebras,Catalog,Navigation,Contracts,Game,Relay,Radio,Fieldwork,Crossings,Street,Walking,Weather,Physics,Replay}.swift Tests/{Jobs,FieldTests,WeatherTests}.swift -o Build/Jobs
Build/Jobs "$@"
