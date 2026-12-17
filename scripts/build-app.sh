#!/bin/sh
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
output_dir=${1:-"$root/build"}
bundle="$output_dir/i<3.app"

swift build --package-path "$root" --configuration release --arch arm64
bin_dir=$(swift build --package-path "$root" --configuration release --arch arm64 --show-bin-path)

mkdir -p "$bundle/Contents/MacOS"
install -m 644 "$root/packaging/Info.plist" "$bundle/Contents/Info.plist"
install -m 755 "$bin_dir/ilt3" "$bundle/Contents/MacOS/ilt3"
codesign --force --sign - --timestamp=none "$bundle"
codesign --verify --strict "$bundle"
printf '%s\n' "$bundle"
