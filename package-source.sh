#!/bin/zsh
# A portable working tree with the editable studios and the older art reference.
# Only the Git snapshot and matching project scenes go into the archive.
set -euo pipefail
cd "${0:A:h}"
if [[ ! -d .git && ! -f .git ]]; then
    echo "Make source copies from the Git checkout. This folder can already build and run the game." >&2
    exit 1
fi
revision=$(git rev-parse --verify HEAD)
if ! git diff --quiet "$revision" --; then
    echo "There are tracked edits. Commit the intended changes before packing a revision." >&2
    exit 1
fi
destination="${1:-Build/Hard Shoulder FM - Source.zip}"
if [[ -e "$destination" || -L "$destination" ]]; then
    echo "Choose a fresh destination. $destination already exists." >&2
    exit 1
fi
mkdir -p Build "${destination:h}"
work=$(mktemp -d "$PWD/Build/Sources-XXXXXX")
name="Hard Shoulder FM - Source"
copy="$work/$name"
mkdir -p "$copy"
git archive --format=tar "$revision" | tar -xf - -C "$copy"
mkdir -p "$copy/Reference" "$copy/art/Studio"
./compare-art.sh --save-reference > "$copy/Reference/Original.tar"
printf '%s\n' "$revision" > "$copy/Reference/Revision.txt"
recipes=("$copy"/art/Models/*.py)
for recipe in "${recipes[@]}"; do
    scene="art/Studio/${recipe:t:r}.blend"
    if [[ ! -f "$scene" || -L "$scene" ]]; then
        echo "Missing regular file $scene. Open art/WORKSHOP.md for the regeneration steps." >&2
        exit 1
    fi
    cp -X "$scene" "$copy/$scene"
done
(
    cd "$copy"
    find . -type f -print0 | xargs -0 shasum -a 256 > "$work/list"
    cp "$work/list" SHA256SUMS
)
ditto -c -k --norsrc --noextattr --noacl --keepParent "$copy" "$work/Source.zip"
ditto -x -k "$work/Source.zip" "$work/unpacked"
(
    cd "$work/unpacked/$name"
    cmp SHA256SUMS "$work/list"
    shasum -a 256 -c SHA256SUMS > "$work/checks.txt"
    for tool in ./*.sh; do
        [[ -x "$tool" ]] || { echo "Lost execute permission on $tool" >&2; exit 1; }
    done
)
mv -n "$work/Source.zip" "$destination"
[[ ! -e "$work/Source.zip" ]] || { echo "Output already exists" >&2; exit 1; }
echo "Checked $(wc -l < "$work/checks.txt" | tr -d ' ') files, including ${#recipes} editable scenes."
echo "Unpacked in $work/unpacked/$name"
shasum -a 256 "$destination"
