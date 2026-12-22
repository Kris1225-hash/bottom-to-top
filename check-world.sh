#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p Build
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
if [[ "${1:-}" == "--north-survey" || "${1:-}" == "--stair-clearance" || "${1:-}" == "--clyde-signs" ]]; then
    export SWIFT_DETERMINISTIC_HASHING=1
fi
swiftc -O -whole-module-optimization -swift-version 5 Source/{Math,MultiStorey,District,Offshore,Roads,Mainland,Clydeside,Platers,Doo,Doocot,Land,SeaBed,Harbour,Highland,BlackIsle,OldFerry,PennyBank,Keast,Wildlife,Pastures,Canopy,HighStreet,Market,Zebras,PanelWear,NorthHead,RecoveryRoute,Catalog,CairnSheets,MiltonBoulevards,WickPost,Gently,SaleRoom,FishQuay,HalfBoard,HarbourStop,RagMarket,BiscuitSites,LampFall,MKReturns,PaperRoute,MooringGarden,LongStay,CairnSpec,Meridian,ComfortZone,CodShop,ClydeSigns,Stairs,NorthernFacades,ServiceStops,BlockPlans,Household,Redway,Wayfinding,SteelValley,Terminus,GridCourse,Kelham}.swift Tests/{Atlas,ParkingDeck,PastureTests,ForestTests,NorthSurveyTests,StairClearanceTests,ClydeSignTests,MKReturnsTests}.swift -o Build/Atlas
Build/Atlas "$@"
