#!/bin/zsh
# Vary traffic independently of the simulation clock and pedestrians.
# Each fixed-input Lizard to Dunnet Head journey has a separate save bank.
set -euo pipefail
cd "${0:A:h}"
folder="${TRAFFIC_OUT:-Build/Traffic}"
mkdir -p "$folder"
if [[ "${1:-}" == --reuse ]]; then
    Build/Sim --junctions > "$folder/junctions.txt"
else
    ./sim.sh --junctions > "$folder/junctions.txt"
fi
cat "$folder/junctions.txt"
seeds=(93587 33 9492 4583 130 87315 46 8401 10 18 5555 101)
if [[ " $* " == *' --long '* ]]; then
    for ((n=259; n<=504; n+=7)); do seeds+=($n); done
fi
if [[ " $* " == *' --reserve '* ]]; then
    seeds=()
    for ((n=9701; n<=10500; n+=17)); do seeds+=($n); done
fi
export TRAFFIC_OUT="$folder"
result=0
printf '%s\n' $seeds | xargs -P "${JOBS:-4}" -n1 sh -c 'Build/Sim --seed "$1" > "$TRAFFIC_OUT/$1.log" 2>&1' drive || result=1
echo "seed,frames,car_impacts,contacts,stopped_ticks,condition,escapes,result" > "$folder/runs.csv"
for n in $seeds; do
    if ! grep -Eq "^$n,([0-9]+,){6}PASS$" "$folder/$n.log"; then
        tail -8 "$folder/$n.log"
        result=1
    fi
    head -1 "$folder/$n.log" >> "$folder/runs.csv"
done
awk -F, 'NR>1 {n++; ticks+=$2; cars+=$3; contacts+=$4; passed+=($NF=="PASS")}
    END {printf "%d/%d complete • %d ticks • %d car impacts • %d total contacts\n",passed,n,ticks,cars,contacts}' "$folder/runs.csv"
exit "$result"
