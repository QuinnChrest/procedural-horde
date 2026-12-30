#!/usr/bin/env bash
# Builds the game for Windows and macOS, as zips to share, named after the
# version in project.godot. Needs Godot's export templates.
# Usage: tools/build.sh [path to godot console executable]
cd "$(dirname "$0")/.." || exit 2
godot=${1:-${GODOT:-$(find "$LOCALAPPDATA/Microsoft/WinGet/Packages" -maxdepth 2 -iname 'godot*console*.exe' | head -1)}}
version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
mkdir -p build/windows build/macos
touch build/.gdignore
windows=build/ProceduralHorde-$version-windows.zip
macos=build/ProceduralHorde-$version-macos.zip
rm -f build/windows/ProceduralHorde.exe "$windows" "$macos"
fail() { echo "FAIL: $1"; exit 1; }
# One at a time: both write to the same import folder.
for target in "Windows|build/windows/ProceduralHorde.exe" "macOS|$macos"; do
	name=${target%%|*}; file=${target#*|}; log=build/$name.log
	"$godot" --headless --path . --export-release "$name" "$file" >"$log" 2>&1 || { cat "$log"; fail "$name did not build"; }
	grep -E '^(SCRIPT )?ERROR|^WARNING' "$log"
	[ -s "$file" ] || { cat "$log"; fail "$name made no file"; }
done
# Windows has its own tar, which can write zips.
(cd build/windows && "$SYSTEMROOT/System32/tar.exe" -a -cf "../$(basename "$windows")" ProceduralHorde.exe) || fail "could not zip"
ls -l "$windows" "$macos"
