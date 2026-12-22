#!/bin/sh
# Build fresh desktop archives from this Godot project on a Linux host.
# Requires Godot and matching official release templates, zip and unzip.
set -eu
cd "$(dirname "$0")/.."
godot=${GODOT:-godot}
mkdir -p build
touch build/.gdignore
work=$(mktemp -d "$PWD/build/desktop.XXXXXXXX")
printf 'Building in %s\n' "$work"
mkdir -p "$work/windows" "$work/linux"

"$godot" --headless --import
"$godot" --headless --export-release 'Windows Desktop' "$work/windows/AurumChess.exe"
"$godot" --headless --export-release Linux "$work/linux/AurumChess.x86_64"
"$godot" --headless -s tools/credits.gd -- "$work/Godot-LICENSE.txt"
test -s "$work/windows/AurumChess.exe"
test -x "$work/linux/AurumChess.x86_64"
test ! -e "$work/windows/AurumChess.pck"
test ! -e "$work/linux/AurumChess.pck"
test -s "$work/Godot-LICENSE.txt"

for os in windows linux; do
    out=$work/$os
    mkdir -p "$out/licenses" "$out/engine"
    cp tools/START.txt SERVER.md "$out/"
    cp "$work/Godot-LICENSE.txt" assets/type/*-OFL.txt "$out/licenses/"
    cp engine/AUTHORS engine/Copying.txt engine/README.md engine/Stockfish-11.tar.gz engine/build.sh "$out/engine/"
done
# The Windows export already embeds its UCI engine. Linux locates the
# executable next to the game, independently of the working directory.
cp engine/stockfish "$work/linux/engine/"
chmod +x "$work/linux/engine/stockfish"
(cd "$work/windows" && zip -q -9 -r ../Aurum-Chess-3-Windows.zip .)
(cd "$work/linux" && zip -q -9 -r ../Aurum-Chess-3-Linux.zip .)
for archive in "$work"/*.zip; do
    unzip -tq "$archive"
done
printf 'Desktop packages and standalone Windows executable in %s\n' "$work"
