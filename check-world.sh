#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p Build
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
swiftc -O -whole-module-optimization -swift-version 5 Source/{Math,District,Offshore,Roads,Mainland,Land,HighStreet,Catalog}.swift Tests/Atlas.swift -o Build/Atlas
Build/Atlas
