#!/bin/bash
# Serves the Web Release export (build/release, made with: godot --headless --export-release "Web Release" build/release/index.html)
# and prints the numbers from perf.js. Run from the project root. Measures only; no code, no unlocked pass.
set -e
PORT="${PORT:-8842}"
export NODE_PATH="${NODE_PATH:-C:/Users/seanm/Nextcloud2/Website/game-sim-server/node_modules}"
rm -rf build/perf && mkdir -p build/perf/game
cp -r build/release/* build/perf/game/
cp addons/simkit/deploy/harness.html build/perf/
python -m http.server "$PORT" --directory build/perf > /dev/null 2>&1 &
SRV=$!
trap 'kill $SRV 2>/dev/null' EXIT
sleep 1
node tests/web/perf.js build/perf/game
