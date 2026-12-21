#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p Build
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
swiftc -O -whole-module-optimization -swift-version 5 Source/{Math,District,Offshore,Roads,Mainland,Land,SeaBed,Harbour,Highland,BlackIsle,OldFerry,PennyBank,Keast,Wildlife,Pastures,Canopy,HighStreet,Market,Zebras,PanelWear,NorthHead,RecoveryRoute,Catalog,ServiceStops,BlockPlans,Household,Redway,Wayfinding,SteelValley,Terminus,GridCourse,Kelham}.swift Tests/{Atlas,PastureTests,ForestTests}.swift -o Build/Atlas
Build/Atlas "$@"
