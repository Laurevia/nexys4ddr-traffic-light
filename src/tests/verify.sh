#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work="$(mktemp -d)"
cp *.mem "$work/"
function run_city_simulation() {
    local top=$1 result=$2
    shift 2
    iverilog -Wall -g2005 -I ../traffic_plus -s "$top" -o "$work/$top" "$@"
    (cd "$work" && vvp "$top") | tee "$work/$top.log"
    grep -q "$result" "$work/$top.log"
}
plus=(../traffic_plus/{traffic_controller,panel_inputs,plus_digits}.v)
python3 tests/pins.py
run_city_simulation legacy TRAFFIC_PLUS_SIM_PASS tests/legacy.v "${plus[@]}" ../traffic_plus/traffic_plus_sim.v
run_city_simulation traffic_city_sim TRAFFIC_CITY_CONTROLLER_PASS mode_toggle.v city_{controller,vehicle_sim}.v traffic_city_sim.v
run_city_simulation panel_sim TOP_PANEL_PASS "${plus[@]}" *.v tests/panel.v
run_city_simulation video_sim VGA_SYNC_PASS vga_640x480.v tests/video.v
run_city_simulation stretch STRESS_PASS tests/stretch.v city_controller.v city_vehicle_sim.v
python3 tests/siren_wav.py
run_city_simulation accel_sim ADXL362_SPI_PASS tests/sensors.v city_accel.v
run_city_simulation audio_sim PDM_AUDIO_PASS tests/sensors.v city_audio.v
echo "ALL_TESTS_PASS"
