#!/usr/bin/env bash
# Plays co-op between two real copies of the game on this computer, both run by
# bots: one run to game over, then a rematch. Checks that both copies agree on
# what happened, and that a leaderboard server gets each player's run once. Takes about 45 seconds.
# Usage: tools/test_coop.sh [path to godot console executable]
# To test a built copy instead: GAME=build/windows/ProceduralHorde.exe tools/test_coop.sh
cd "$(dirname "$0")/.." || exit 2
godot=${1:-${GODOT:-$(find "$LOCALAPPDATA/Microsoft/WinGet/Packages" -maxdepth 2 -iname 'godot*console*.exe' | head -1)}}
if [ -n "$GAME" ]; then game=("$GAME" --headless); else game=("$godot" --headless --path .); fi
logs=.godot/test_logs
boards=$(cygpath -m "$PWD")/$logs
mkdir -p "$logs"
rm -f "$logs"/coop_board_* "$logs"/coop.db*
HOST=127.0.0.1 PORT=24918 DB=$logs/coop.db "$(node -p process.execPath)" server/server.js >"$logs/coop_server" 2>&1 &
server=$!
trap "kill $server 2>/dev/null" EXIT
"${game[@]}" -- --host --players=2 --bot --server=http://127.0.0.1:24918 --name=HostBot --board=$boards/coop_board_host.json --rematch-after=14 --quit-after=42 >"$logs/coop_host" 2>&1 &
host=$!
sleep 1
"${game[@]}" -- --join=127.0.0.1 --bot --server=http://127.0.0.1:24918 --name=JoinBot --board=$boards/coop_board_join.json --quit-after=40 >"$logs/coop_join" 2>&1 &
join=$!
wait $host $join
status=0
fail() { echo "FAIL: $1"; status=1; }
for side in host join; do
	log=$logs/coop_$side
	grep '^RUN' "$log" || fail "$side never got into a run"
	grep -E 'SCRIPT ERROR|^ERROR' "$log" && fail "$side logged errors"
	grep -q '"runs":2' "$log" || fail "$side did not enter the rematch"
	grep -q '"results":1' "$log" || fail "$side should see the results exactly once"
	grep -q '"saved":2' "$log" || fail "$side should have saved both players"
	grep -q '"zombies_seen":0' "$log" && fail "$side saw no zombies in the rematch"
done
node tools/check_coop_scores.js "$logs" || fail "the leaderboard server has the wrong runs"
map() { grep -o '"map":"[0-9a-f]*"' "$logs/coop_$1"; }
[ "$(map host)" = "$(map join)" ] || fail "maps differ"
[ $status = 0 ] && echo "PASS co-op"
exit $status
