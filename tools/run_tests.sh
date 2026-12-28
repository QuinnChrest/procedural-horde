#!/usr/bin/env bash
# Runs the server tests and every game test file at once, each in its own Godot process.
# Usage: tools/run_tests.sh [path to godot console executable]
cd "$(dirname "$0")/.." || exit 2
godot=${1:-${GODOT:-$(find "$LOCALAPPDATA/Microsoft/WinGet/Packages" -maxdepth 2 -iname 'godot*console*.exe' | head -1)}}
logs=.godot/test_logs
mkdir -p "$logs"
pids=(); names=()
(cd server && exec node --test) >"$logs/server" 2>&1 &
server_tests=$!
for file in tests/test_*.gd; do
	name=$(basename "$file" .gd)
	# Fixed steps run faster than real time; real sockets need the real clock.
	speed=(--fixed-fps 60); case "$name" in test_network|test_online|test_sound) speed=() ;; esac
	"$godot" --headless "${speed[@]}" --path . -s res://addons/gut/gut_cmdln.gd -gconfig= -gtest="res://$file" -gexit >"$logs/$name" 2>&1 &
	pids+=($!); names+=("$name")
done
status=0
if wait $server_tests; then echo "PASS server"; else echo "FAIL server"; tail -60 "$logs/server"; status=1; fi
for i in "${!pids[@]}"; do
	if wait "${pids[$i]}" && grep -q 'All tests passed' "$logs/${names[$i]}" && ! grep -q 'SCRIPT ERROR' "$logs/${names[$i]}"; then
		echo "PASS ${names[$i]} $(grep -E '^Time' "$logs/${names[$i]}")"
	else
		echo "FAIL ${names[$i]}"; tail -60 "$logs/${names[$i]}"; status=1
	fi
done
exit $status
