#!/bin/bash
# Exports the game, serves it next to SimKit's harness, and runs web_smoke.js. Run from the project root.
set -e
G="${GODOT:-C:/Users/seanm/Nextcloud2/Gamedev/Godot_v4.7.2-stable_win64_console.exe}"
PORT="${PORT:-8841}"
export NODE_PATH="${NODE_PATH:-C:/Users/seanm/Nextcloud2/Website/game-sim-server/node_modules}"
rm -rf build/site && mkdir -p build/site/game build/web shots
"$G" --headless --path . --import > /dev/null 2>&1 || true
"$G" --headless --path . --export-release Web build/web/index.html 2>&1 | grep -E "ERROR" || true
cp -r build/web/* build/site/game/
cp addons/simkit/deploy/harness.html build/site/
if netstat -ano | grep -q ":$PORT .*LISTENING"; then echo "port $PORT busy"; exit 2; fi
python -m http.server "$PORT" --directory build/site > /dev/null 2>&1 &
SRV=$!
trap 'kill $SRV 2>/dev/null' EXIT
sleep 1
node tests/web/web_smoke.js shots
node tests/web/touch_check.js shots
node tests/web/a11y_check.js
