#!/bin/zsh
# Gameplay and asset tests use isolated save directories. The GPU smoke test
# is optional so a CPU-only build worker can still check every road and job.
set -euo pipefail
unsetopt BGNICE
cd "${0:A:h}"
folder="${TEST_OUT:-Build/Checks}"
mkdir -p "$folder"
function check_step {
    local name="$1"; shift
    if "$@" > "$folder/$name.txt" 2>&1; then
        echo "PASS $name"
    else
        echo "FAIL $name"
        tail -20 "$folder/$name.txt"
        return 1
    fi
}
function check_pair {
    local a=0 b=0
    check_step "$1" "$2" &
    local left=$!
    check_step "$3" "$4" &
    local right=$!
    wait "$left" || a=1
    wait "$right" || b=1
    (( a+b == 0 ))
}
check_pair atlas ./check-world.sh import ./test-art.sh
check_step north Build/Atlas --north-survey
check_step parking Build/Atlas --parking-deck
check_step courtyards Build/Atlas --mk-returns
check_step stairs Build/Atlas --stair-clearance
check_step arcade ./test-penny.sh
check_step lift-truck ./gently.sh
check_pair jobs ./jobs.sh sailing ./sailing.sh
check_pair trip ./sim.sh controls ./test-pad.sh
check_step day-tickets Build/Sim --day-tickets
check_step february Build/Sim --wick
check_step live Build/Sim live
check_step parking-drive Build/Sim --meridian
check_step sentries Build/Sim --sentries
check_step cab-jump Build/Sim --cab-jump
check_step marina Build/Sim --marina
check_step barrier Build/Sim --visitor-pass
check_step demonstrator-wheel Build/Sim --demo-wheel
check_step demonstration Build/Sim --demo-drive
check_step fast-six Build/Sim --demo-drive --straight
check_step silent-six Build/Sim --demo-drive --roll
check_step covers Build/Sim --cairn-sheets
check_step volunteer Build/Sim lift
check_step keepers Build/Sim keepers
check_step knockdown Build/Jobs --knockdown
check_step ferry-road Build/Jobs --ferry-traffic
check_step junctions Build/Sim --junctions
check_step street-contact Build/Sim --street-contact
check_step corners Build/Sim --corner-life
check_step penryn Build/Sim --keast-crossing
check_step fish-quay Build/Sim --fish-quay
check_step lot-rivals Build/Sim --lot-rivals
check_step lot-playthroughs Build/Sim --lot
check_step half-board Build/Sim --half-board
check_step harbour-stop Build/Jobs --harbour-stop
check_step bank-parking Build/Sim --bank-parking
check_step loft Build/Sim --doo
check_step basin-signs Build/Atlas --clyde-signs
check_step small-change Build/Sim --ope-ride
check_step sellers Build/Sim --paper-sellers
check_step box-office Build/Sim --box-ride
check_step slipway Build/Jobs --slipway
check_step fifteen Build/Sim --grid
check_step wheel Build/Sim --wheel
check_step bells Build/Sim --bells
if [[ "${1:-}" == --metal ]]; then
    check_step renderer-build ./test-render.sh
    check_step breakaway ./Build/Render --knockdown
    check_step boulevards ./Build/Render --boulevards
    check_step narrowboat ./Build/Render --marina
    check_step chair ./Build/Render --visitor-pass
    check_step sheets ./Build/Render --cairn-sheets
    check_step mooring ./Build/Render --mooring-garden
    check_step returns ./Build/Render --mk-returns
    check_step way-in ./Build/Render --meridian-way-in
    check_step transporter ./Build/Render --cab-jump
    check_step alarms ./Build/Render --alarms
    check_step skipper ./Build/Render --skipper
    check_step parade-coach ./Build/Render --parade-coach
    check_step tide-price ./Build/Render --price
    check_step morning ./Build/Render --two-pips
    check_step opening-sound ./Build/Render --pilot-sound
    check_step fish-art ./Build/Render --fish-quay
    check_step holiday-art ./Build/Render --half-board
    check_step coach-art ./Build/Render --harbour-stop
    check_step clothes-stalls ./Build/Render --rag-market
    check_step biscuits ./Build/Render --biscuits
    check_step street-press ./Build/Render --paper-sellers
    check_step folds ./Build/Render --folds
    check_step renderer ./Build/Render
    check_step performance ./Build/Render --audio
fi
echo "All requested checks passed. Logs in $folder"
