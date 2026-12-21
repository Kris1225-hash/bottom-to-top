#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
app="$PWD/Build/Hard Shoulder FM.app"
exe="$app/Contents/MacOS/HardShoulderFM"
if [[ ! -x "$exe" ]]; then ./build.sh; fi
exec "$exe" "$@"
