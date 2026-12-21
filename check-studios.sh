#!/bin/zsh
# Rebuild all recipes and reopen the new .blend files in fresh processes.
# No writes to art/Studio, art/Models or any checked-in mesh.
set -euo pipefail
cd "${0:A:h}"
mkdir -p Build
root=$(mktemp -d "$PWD/Build/StudioCheck-XXXXXX")
echo "Rebuilding in $root"
PACKS="$root/bake" STUDIO="$root/scenes" ./models.sh > "$root/build.log" || {
    tail -35 "$root/build.log"
    exit 1
}
PACKS="$root/reopened" ./models.sh "$root"/scenes/*.blend > "$root/readback.log" || {
    tail -35 "$root/readback.log"
    exit 1
}
python3 - "$root" <<'PY'
import csv
import sys
from pathlib import Path

base=Path(sys.argv[1])
recipes={p.stem for p in Path('art/Models').glob('*.py')}
if not recipes or recipes!={p.stem for p in (base/'scenes').glob('*.blend')}:
    raise SystemExit('Studio list differs from recipe inventory')
models={}
issues=[]
total=0
with (base/'match.csv').open('w',newline='') as out:
    writer=csv.writer(out,lineterminator='\n')
    writer.writerow(('pack','models','levels','triangles','recipe_matches','reopen_matches'))
    for folder in (Path('art/Packs'),base/'bake',base/'reopened'):
        for ext in ('csv','btm'):
            if {p.stem for p in folder.glob('*.'+ext)}!=recipes:
                issues.append(str(folder)+' has a different '+ext+' inventory')
    for name in sorted(recipes):
        def pair(folder):
            return [(folder/(name+'.'+ext)).read_bytes() for ext in ('btm','csv')]
        baked=pair(base/'bake')
        matches=(baked==pair(Path('art/Packs')),baked==pair(base/'reopened'))
        if not all(matches):
            issues.append(name+' differs on '+('bake ' if not matches[0] else '')+('reopen' if not matches[1] else ''))
        rows=list(csv.DictReader(baked[1].decode().splitlines()))
        group={row['model'] for row in rows}
        for row in rows:
            key=row['model'],int(row['lod'])
            if key in models or int(row['triangles'])<=0:
                issues.append(name+' contains a repeated or empty level '+str(key))
            models[key]=name
        tris=sum(int(row['triangles']) for row in rows)
        writer.writerow((name,len(group),len(rows),tris,*matches))
        total+=tris
for model in {key[0] for key in models}:
    levels=sorted(key[1] for key in models if key[0]==model)
    if levels!=list(range(len(levels))):
        issues.append(model+' has a gap in its detail levels')
if issues:
    raise SystemExit('\n'.join(issues))
print('PASS •',len(recipes),'studios •',len({k[0] for k in models}),'models •',len(models),'detail levels •',total,'triangles across all levels')
print('All runtime packs and CSV files match both fresh exports byte for byte.')
PY
