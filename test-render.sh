#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
mkdir -p Build
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
swiftc -O -whole-module-optimization -num-threads 10 -swift-version 5 -target arm64-apple-macosx14.0 Source/{Math,MetalSupport,District,Offshore,Roads,Mainland,Land,SeaBed,Harbour,Highland,BlackIsle,OldFerry,Wildlife,Pastures,Canopy,HighStreet,Market,Zebras,Catalog,BlockPlans,Household,GridCourse,Kelham,Navigation,Contracts,FlipSide,FirthSave,Darts,GridLap,Game,Plover,Seamanship,Soundings,Pilotage,Freight,Survey,Crane,Relay,Radio,Fieldwork,Crossings,Street,Patrol,Walking,Weather,Physics,Replay,Geometry,Art,Rigs,CycleRig,DeerRig,Tiles,RoadPaint,Frontages,Backlanes,Arcades,Avenue,MarketArt,ShoreArt,PublicBar,Coast,Headlands,Roadside,Woodlands,FieldScenery,Heritage,Skyline,Architecture,Motors,Ink,Audio,Acoustics,Postcards,Album,Dashboard,Menus,MarketHUD,DartHUD,Chart,Switchboard,Ship,BoatHUD,Sonar,Landings,Camera,Cabin,Door,FlowerArt,Airside,SplitClub,RaceBook,CraneArt,RoadSpray,Streaming,FrameProbe,Renderer}.swift Tests/{Assemblies,CycleClearance,SeatTests,DoorTests,CoastTests,WildlifeTests,Canopies,Silhouettes,SoundTests,IslandArt,Render}.swift -o Build/Render
