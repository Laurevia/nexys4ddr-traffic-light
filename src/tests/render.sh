#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
work="$(mktemp -d)"
echo "RTL frame directory $work"
verilator --binary --timing -j 4 -Wno-fatal -Wno-WIDTH --top-module shots --Mdir "$work/obj" -I../traffic_plus ../traffic_plus/traffic_controller.v tests/shots.v atmosphere.v traffic_art.v hud_text.v city_{controller,vehicle_sim,scene}.v
cp *.mem "$work/"
(cd "$work" && obj/Vshots "$@")
python3 tests/encode.py "$work" "$root/preview"
