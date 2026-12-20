#!/bin/zsh
set -euo pipefail
unsetopt BGNICE
cd "${0:A:h}"
blender="${BLENDER:-/Applications/Blender.app/Contents/MacOS/Blender}"
if [[ ! -x "$blender" ]]; then
    echo "Set BLENDER to the Blender 5.1 executable." >&2
    exit 1
fi
mkdir -p Build/Studio Build/BlenderTmp art/Packs
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
swift Tools/BlenderCheck.swift
export TMPDIR="$PWD/Build/BlenderTmp"
export PYTHONDONTWRITEBYTECODE=1
if (( $# == 0 )); then
    set -- art/Models/*.py
fi
typeset -a workers
typeset -a logs
failed=0
function collect_models {
    local j
    for ((j=1; j<=$#workers; j++)); do
        if ! wait "$workers[$j]"; then failed=1; fi
        cat "$logs[$j]"
    done
    workers=()
    logs=()
}
for recipe in "$@"; do
    log="Build/Studio/${recipe:t:r}.log"
    "$blender" --background --factory-startup --disable-autoexec -t 3 --python-exit-code 2 \
      --python Tools/atelier.py -- "$recipe" --out "${PACKS:-art/Packs}" --studio "${STUDIO:-art/Studio}" >"$log" 2>&1 &
    workers+=($!)
    logs+=("$log")
    if (( $#workers == 3 )); then collect_models; fi
done
collect_models
exit "$failed"
