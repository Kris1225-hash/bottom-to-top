#!/bin/zsh
# Assemble an offline copy from a completed build. Check the extracted copy.
set -euo pipefail
cd "${0:A:h}"
root="$PWD"
source_root="${1:-Build}"
destination="${2:-Build/Hard Shoulder FM - Mac.zip}"
guide="${3:-Play/Road book.pdf}"
app="Hard Shoulder FM.app"
if [[ -e "$destination" ]]; then
    echo "Choose a new output name. $destination already exists." >&2
    exit 1
fi
mkdir -p Build "${destination:h}"
work=$(mktemp -d "$PWD/Build/Bundle-XXXXXX")
edition="$work/Hard Shoulder FM"
out="$work/unpacked/Hard Shoulder FM"
mkdir -p "$edition"
codesign --verify --strict "$source_root/$app"
ditto "$source_root/$app" "$edition/$app"
cp LICENSE.md ATTRIBUTION.md "$edition/"
if [[ -f "$guide" ]]; then
    cp FirstDrive.txt "$edition/Start here.txt"
    cp "$guide" "$edition/Road book.pdf"
else
    echo "No optional road book at $guide. Including the text guide." >&2
    sed '/^The game runs offline\./,/^and ferry crossings\./c\
The game runs offline. The in-game atlas lists jobs and ferries.
' FirstDrive.txt > "$edition/Start here.txt"
fi
cd "$edition"
find . -type f -print0 | xargs -0 shasum -a 256 > "$work/files.sha256"
cd "$work"
ditto -c -k --keepParent "$edition" "$work/Mac.zip"
ditto -x -k "$work/Mac.zip" "$work/unpacked"
cd "$out"
shasum -a 256 -c "$work/files.sha256" > "$work/checks.txt"
codesign --verify --strict "$app"
"./$app/Contents/MacOS/HardShoulderFM" --check-bundle
cd "$root"
mv -n "$work/Mac.zip" "$destination"
[[ ! -e "$work/Mac.zip" ]] || { echo "Output path changed during packaging" >&2; exit 1; }
echo "Checked $(wc -l < "$work/files.sha256" | tr -d ' ') files in $out"
shasum -a 256 "$destination"
