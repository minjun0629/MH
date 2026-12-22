#!/bin/sh
set -eu
cd "$(dirname "$0")"
dest=$PWD
echo '802261cc601b67bed00c0ef7d21e2125959630f0852a06db9fc9bd74f440b199  Stockfish-11.tar.gz' | sha256sum -c -
tmp=$(mktemp -d)
tar xzf Stockfish-11.tar.gz -C "$tmp"
cd "$tmp/Stockfish-sf_11/src"
g++ -std=c++14 -include cstdint -O3 -DIS_64BIT -DNDEBUG -fno-exceptions -pthread -static -s *.cpp syzygy/*.cpp -o "$dest/stockfish"
# Portability change by the Aurum Chess project, 2026-12-21.
sed -i 's/^#if defined(__APPLE__) .*/#if defined(__APPLE__) \/\/ Aurum Chess, 2026-12-21: use native std::thread with Zig on Windows/' thread_win32_osx.h
zig c++ -target x86_64-windows-gnu -std=c++14 -include cstdint -O3 -DIS_64BIT -DNDEBUG -fno-exceptions -s -Wl,--stack,8388608 *.cpp syzygy/*.cpp -o "$dest/stockfish.exe"
