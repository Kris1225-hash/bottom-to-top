#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p Build/Modules
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
swiftc -swift-version 5 Source/{Math,Pad}.swift Tests/PadTest.swift -o Build/InputCheck
Build/InputCheck
