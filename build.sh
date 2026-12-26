#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="$HOME/.blood/bin:$PATH"

mkdir -p .build dist
stage=$(mktemp -d "$PWD/.build/package.XXXXXX")
trap 'rm -rf "$stage"' EXIT
name="Bloody Paste Detection.app"
app="$stage/$name"
icons="$stage/AppIcon.iconset"
mkdir -p "$icons" "$app/Contents/MacOS" "$app/Contents/Resources"

blood build --release bloodypaste.main -o "$app/Contents/MacOS/bloody-paste"
cp resources/Info.plist "$app/Contents/"
plutil -lint "$app/Contents/Info.plist"
sips -s format png resources/AppIcon.svg --out "$stage/icon.png" >/dev/null
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" "$stage/icon.png" --out "$icons/icon_${size}x${size}.png" >/dev/null
    sips -z "$((size*2))" "$((size*2))" "$stage/icon.png" --out "$icons/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o "$app/Contents/Resources/AppIcon.icns"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict "$app"
if [[ -e "dist/$name" ]]; then
    mv "dist/$name" "$stage/previous.app"
fi
mv "$app" "dist/$name"
echo "Built $PWD/dist/$name"
