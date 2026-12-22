#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
mkdir -p Build
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
swiftc -O -whole-module-optimization -num-threads 10 -swift-version 5 Source/{Math,MetalSupport,District,Offshore,Roads,Mainland,Land,SeaBed,Harbour,Highland,BlackIsle,OldFerry,PennyBank,Keast,KeastCrossing,Wildlife,Gulls,SafeHarbour,SmallChange,SmallChangeLines,Pastures,Canopy,HighStreet,Market,Zebras,PanelWear,NorthHead,RecoveryRoute,Recovery,TowLane,Catalog,BlockPlans,Household,Redway,Wayfinding,SteelValley,Terminus,BusShift,GridCourse,Kelham,Navigation,Contracts,Getaway,Kite,WeedBank,PoliceBand,Blackbird,Displaced,Script,Airwaves,SmallLight,Callboxes,ServiceStops,Lifts,Workshop,FlipSide,FirthSave,Darts,GridLap,Game,Plover,Film,Seamanship,Soundings,Pilotage,SeaTest,Freight,Survey,Crane,Relay,Radio,Fieldwork,Crossings,Street,PavementContact,CornerLines,CornerLife,Patrol,Driveline,Walking,Weather,Physics,Replay,DispatchRide}.swift Tests/{Jobs,ChangeTests,CoastBookTests,TowEdgeTests,ConvoyTests,RecoveryTests,AirTests,GetawayTests,QuayFlowTests,ChaseEdgeTests,HandlingTests,BandTests,KiteTests,KiteClearance,DisplacedTests,LiftTests,WorkshopTests,BlackbirdTests,BusTests,CinemaTests,BicycleTests,FerryRoad,DartTests,MarketTests,CraneTests,HighlandTests,FieldTests,HarbourTests,SoundingTests,WeatherTests,GridTests,FlowerTests,FlightTests}.swift -o Build/Jobs
Build/Jobs "$@"
