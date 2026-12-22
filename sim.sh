#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
mkdir -p Build
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
core=(Source/{Math,MetalSupport,District,Offshore,Roads,Mainland,Clydeside,Platers,Doo,Doocot,DooGame,BoxOffice,BoxLines,Tickets,CabPatrol,Concert,BeatSync,Land,SeaBed,Harbour,Highland,BlackIsle,OldFerry,PennyBank,Keast,KeastCrossing,Wildlife,Gulls,SafeHarbour,SmallChange,SmallChangeLines,Pastures,Canopy,HighStreet,Market,Zebras,PanelWear,NorthHead,RecoveryRoute,Recovery,TowLane,Catalog,ClydeSigns,Stairs,NorthernFacades,BlockPlans,Household,Redway,Wayfinding,SteelValley,Terminus,BusShift,GridCourse,Kelham,Navigation,Contracts,Getaway,Kite,WeedBank,PoliceBand,Blackbird,Displaced,Script,Airwaves,ClydeLinks,SlipwayStories,SmallLight,Callboxes,ServiceStops,Lifts,Workshop,FlipSide,FirthSave,Darts,GridLap,Game,Plover,Film,Seamanship,Soundings,Pilotage,Freight,Survey,Crane,Relay,Radio,Fieldwork,Crossings,Street,PavementContact,CornerLines,CornerLife,Patrol,Driveline,Walking,Weather,Physics,Replay,OpeRide}.swift)
if [[ "${1:-}" == "--guide-data" ]]; then
    mkdir -p Build/tmp/pdfs
    swiftc -j 3 -swift-version 5 "${core[@]}" Tools/RouteGuide.swift -o Build/RouteGuide
    exec Build/RouteGuide Build/tmp/pdfs/roads.json
fi
swiftc -O -whole-module-optimization -num-threads 10 -swift-version 5 "${core[@]}" Source/{DooPilot,GantryPilot,BoxRide}.swift Tests/{Sim,DooTests,DooFlightQA,Traffic,ZebraTraffic,PavementContactTests,StreetLifeTests,CornerLifeTests,KeastCrossingTests,BankParking}.swift -o Build/Sim
Build/Sim "$@"
