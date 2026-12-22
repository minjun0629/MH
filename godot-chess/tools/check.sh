#!/bin/sh
# Run from any directory. The multiplayer suites need the same local ports.
set -eu
cd "$(dirname "$0")/.."
godot=${GODOT:-godot}
log=$(mktemp)
trap 'rm -f "$log"' EXIT
trap 'exit 1' INT TERM

check() {
    name=$1
    shift
    printf '\n-- %s --\n' "$name"
    if ! "$godot" --headless "$@" >"$log" 2>&1 ||
        grep -Eq '^(SCRIPT ERROR|ERROR|FATAL):' "$log"; then
        cat "$log" >&2
        exit 1
    fi
    # Keep the output of the actual suites, hide the asset import progress.
    if [ "$name" != import ]; then
        sed '/^Godot Engine v/d; /^$/d' "$log"
    fi
}

check import --import
check start --quit-after 8
check rules -s test.gd -- deep
for test in tests/*.gd; do
    check "$test" -s "$test"
done
printf '\nAurum Chess checks passed.\n'
