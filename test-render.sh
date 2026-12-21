#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
mkdir -p Build
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
swiftc -O -whole-module-optimization -num-threads 10 -swift-version 5 -target arm64-apple-macosx14.0 Source/{Math,MetalSupport,District,Offshore,Roads,Mainland,Land,Highland,Pastures,HighStreet,Zebras,Catalog,GridCourse,Kelham,Navigation,Contracts,GridLap,Game,Crane,Relay,Radio,Fieldwork,Crossings,Street,Patrol,Walking,Weather,Physics,Replay,Geometry,Art,Rigs,Tiles,RoadPaint,Frontages,Coast,Roadside,Woodlands,FieldScenery,Heritage,Skyline,Architecture,Motors,Ink,Audio,Acoustics,Postcards,Album,Dashboard,Menus,Chart,Switchboard,Ship,Camera,SplitClub,RaceBook,CraneArt,RoadSpray,Streaming,Renderer}.swift Tests/{Assemblies,Canopies,Silhouettes,SoundTests,Render}.swift -o Build/Render
