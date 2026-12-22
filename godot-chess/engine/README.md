# Stockfish 11

Stockfish runs as a separate process and talks to the game over UCI. The
offline x86-64 executables use the classical evaluation in the official
[sf_11 source](https://github.com/official-stockfish/Stockfish/tree/sf_11).
The authors are listed in AUTHORS and the GNU GPL v3 license is in
Copying.txt. The complete upstream source is bundled in Stockfish-11.tar.gz.
The build instructions below include the single Windows portability change.
This engine requires neither a network connection nor a separate weight file.

To rebuild from this directory using GCC on Linux and Zig 0.13 for Windows,
run `sh build.sh` with both tools on PATH. The Windows build uses the
source's standard C++ thread implementation and sets an 8 MiB stack.
The optional AURUM_STOCKFISH environment variable may point to a different
trusted local UCI executable. The Windows export includes stockfish.exe in
its resource pack. On the first UCI request it copies the bundled engine to
the game's user data folder and checks the bytes before starting it. On Linux
place the engine directory beside the exported game.
Without a supported external engine the game falls back to its built-in
move evaluator.
