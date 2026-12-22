#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p Build
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
if [[ "${1:-}" == "--north-survey" || "${1:-}" == "--stair-clearance" ]]; then
    export SWIFT_DETERMINISTIC_HASHING=1
fi
swiftc -O -whole-module-optimization -swift-version 5 Source/{Math,District,Offshore,Roads,Mainland,Clydeside,Doo,Doocot,Land,SeaBed,Harbour,Highland,BlackIsle,OldFerry,PennyBank,Keast,Wildlife,Pastures,Canopy,HighStreet,Market,Zebras,PanelWear,NorthHead,RecoveryRoute,Catalog,Stairs,NorthernFacades,ServiceStops,BlockPlans,Household,Redway,Wayfinding,SteelValley,Terminus,GridCourse,Kelham}.swift Tests/{Atlas,PastureTests,ForestTests,NorthSurveyTests,StairClearanceTests}.swift -o Build/Atlas
Build/Atlas "$@"
