#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
app="$PWD/Build/Bottom to Top.app"
exe="$app/Contents/MacOS/BottomToTop"
if [[ ! -x "$exe" ]]; then ./build.sh; fi
exec "$exe" "$@"
