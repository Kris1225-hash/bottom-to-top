#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p Build
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
swiftc -O -whole-module-optimization -swift-version 5 Source/{Math,District,Offshore,Roads,Mainland,Land,SeaBed,Harbour,Highland,BlackIsle,OldFerry,Wildlife,Pastures,HighStreet,Market,Zebras,Catalog,GridCourse,Kelham}.swift Tests/{Atlas,PastureTests}.swift -o Build/Atlas
Build/Atlas "$@"
