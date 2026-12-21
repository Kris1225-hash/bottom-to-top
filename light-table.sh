#!/bin/zsh
# Put a native read-only viewer next to the existing comparison sheets.
set -euo pipefail
cd "${0:A:h}"
root="${1:-Build/Comparisons}"
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
mkdir -p "$CLANG_MODULE_CACHE_PATH"
for group in streets studies; do
    if [[ ! -s "$root/$group/matched.csv" ]]; then
        echo "Missing $root/$group/matched.csv. Run ./compare-art.sh first." >&2
        exit 1
    fi
done
stage=$(mktemp -d "$PWD/Build/LightTable-XXXXXX")
bundle="$stage/Light table.app"
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources"
cp Artwork/Coast.icns "$bundle/Contents/Resources/"
cat > "$bundle/Contents/Info.plist" <<'END'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Light table</string>
<key>CFBundleExecutable</key><string>LightTable</string>
<key>CFBundleIdentifier</key><string>local.coastwire.lighttable</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>CFBundleIconFile</key><string>Coast.icns</string>
</dict></plist>
END
swiftc -swift-version 5 -parse-as-library -target arm64-apple-macosx14.0 Tools/LightTable.swift -o "$bundle/Contents/MacOS/LightTable"
codesign --force --sign - --timestamp=none "$bundle"
codesign --verify --strict "$bundle"
if [[ -e "$root/Light table.app" ]]; then
    mv "$root/Light table.app" "$stage/Previous.app"
fi
mv "$bundle" "$root/Light table.app"
echo "Ready in $root/Light table.app"
