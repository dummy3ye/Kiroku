#!/usr/bin/env bash
#
# Shape Waydroid into a portrait phone and fit the Kiroku window to it.
#
# The display size is a Waydroid property (persisted in
# /var/lib/waydroid/waydroid.cfg), so it survives session restarts. The
# window float/resize is compositor state and has to be (re)applied whenever
# the app window is created, i.e. after every launch.
#
# Usage:
#   scripts/waydroid-portrait.sh            # set props + fit the open window
#   WAYDROID_WIDTH=600 WAYDROID_HEIGHT=1000 scripts/waydroid-portrait.sh
#
# Docs: https://docs.waydro.id/usage/waydroid-prop-options

set -euo pipefail

width="${WAYDROID_WIDTH:-500}"
height="${WAYDROID_HEIGHT:-900}"
package="${KIROKU_PACKAGE:-com.kiroku.app}"
window_class="waydroid.${package}"

command -v waydroid >/dev/null 2>&1 || {
  echo "waydroid: not installed or not on PATH" >&2
  exit 1
}

changed=0
for pair in "width:${width}" "height:${height}"; do
  prop="${pair%%:*}"
  want="${pair#*:}"
  key="persist.waydroid.${prop}"
  current="$(waydroid prop get "$key" 2>/dev/null | tr -d '\r\n' || true)"

  if [ "$current" != "$want" ]; then
    waydroid prop set "$key" "$want" >/dev/null
    echo "set ${key}=${want} (was '${current}')"
    changed=1
  fi
done

if [ "$changed" -eq 1 ]; then
  echo
  echo "The display size changes on the next Waydroid start. To apply it now:"
  echo "  waydroid session stop"
  echo "  sudo waydroid container restart"
  echo "  waydroid session start &"
  echo
fi

if ! command -v hyprctl >/dev/null 2>&1; then
  echo "hyprctl not found: skipping window fit (not a Hyprland session)"
  exit 0
fi

address="$(hyprctl clients -j 2>/dev/null | python3 -c '
import json
import sys

want = sys.argv[1]
try:
    clients = json.load(sys.stdin)
except Exception:
    clients = []

for client in clients:
    if client.get("class") == want:
        print(client.get("address", ""))
        break
' "$window_class")"

if [ -z "$address" ]; then
  echo "window ${window_class} is not open; launch Kiroku and rerun this script"
  exit 0
fi

hyprctl eval "hl.dispatch(hl.dsp.focus({ window = \"class:${window_class}\" }))" >/dev/null
hyprctl eval 'hl.dispatch(hl.dsp.window.float({ action = "enable" }))' >/dev/null
hyprctl eval "hl.dispatch(hl.dsp.window.resize({ x = ${width}, y = ${height} }))" >/dev/null

echo "fitted ${window_class} to ${width}x${height}, floating"
