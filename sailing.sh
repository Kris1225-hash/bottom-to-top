#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
mkdir -p Build
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
swiftc -O -whole-module-optimization -num-threads 10 -swift-version 5 Source/{Math,MultiStorey,MetalSupport,District,Offshore,Roads,Mainland,Clydeside,Platers,Doo,Doocot,DooGame,BoxOffice,BoxLines,Tickets,CabPatrol,Concert,BeatSync,Land,SeaBed,Harbour,Highland,BlackIsle,OldFerry,PennyBank,Keast,KeastCrossing,Wildlife,Gulls,SafeHarbour,SmallChange,SmallChangeLines,Pastures,Canopy,HighStreet,Sentries,Market,Zebras,PanelWear,NorthHead,RecoveryRoute,Recovery,TowLane,Catalog,CairnSheets,CairnSheetHost,MiltonBoulevards,MooringGarden,LongStay,LongStaySave,CairnSpec,Cairn,Meridian,ComfortZone,VisitorPass,VisitorDrive,CodShop,MugGame,CairnLines,Demonstrator,Dealer,DealerRun,CabJump,CabJumpDrive,DeckDrive,ClydeSigns,Stairs,NorthernFacades,BlockPlans,Household,Redway,Wayfinding,SteelValley,Terminus,BusShift,GridCourse,Kelham,Navigation,Contracts,Getaway,Kite,WeedBank,PoliceBand,Blackbird,Displaced,Script,Airwaves,ClydeLinks,SlipwayStories,SmallLight,Callboxes,ServiceStops,Lifts,Workshop,FlipSide,FirthSave,Darts,GridLap,Game,Plover,Film,Seamanship,Soundings,Pilotage,Freight,Survey,Crane,Relay,Radio,Fieldwork,Crossings,Street,PavementContact,CornerLines,CornerLife,Patrol,Driveline,Walking,Weather,Physics,Replay}.swift Tests/Sailing.swift -o Build/Sailing
Build/Sailing "$@"
