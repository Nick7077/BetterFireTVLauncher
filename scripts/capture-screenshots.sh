#!/usr/bin/env bash
# Takes a tour of Quick Launcher on your Fire TV and saves screenshots for the README.
#
#   ./scripts/capture-screenshots.sh                  uses the TV address saved by deploy.sh
#   ./scripts/capture-screenshots.sh --tv 192.168.1.50
#
# Saves PNGs (and a short screen recording, if the TV supports it) in docs/screenshots/.
# The pictures show the apps installed on your TV, so check them before you share them.
set -euo pipefail
cd "$(dirname "$0")/.."

tv="${FIRETV_ADDRESS:-}"
if [[ "${1:-}" == "--tv" ]]; then tv="${2:-}"; fi
if [[ -z "$tv" && -f .tv-address ]]; then tv="$(tr -d '[:space:]' < .tv-address)"; fi
if [[ -z "$tv" ]]; then read -r -p "Fire TV IP address: " tv; fi
[[ "$tv" == *:* ]] || tv="$tv:5555"

adb_bin="$(command -v adb || true)"
for sdk in "${ANDROID_HOME:-}" "${ANDROID_SDK_ROOT:-}" "$HOME/Library/Android/sdk" "$HOME/Android/Sdk"; do
  [[ -z "$adb_bin" && -n "$sdk" && -x "$sdk/platform-tools/adb" ]] && adb_bin="$sdk/platform-tools/adb"
done
[[ -n "$adb_bin" ]] || { echo "adb not found. See the README for how to install it." >&2; exit 1; }

out="docs/screenshots"
mkdir -p "$out"
"$adb_bin" connect "$tv" > /dev/null
tvadb() { "$adb_bin" -s "$tv" "$@"; }
key() { for k in "$@"; do tvadb shell input keyevent "$k"; sleep 0.6; done; sleep 0.8; }
shot() { tvadb exec-out screencap -p > "$out/$1.png"; echo "  saved $out/$1.png"; }

echo "Opening Quick Launcher on $tv. Leave the remote alone until this finishes."
tvadb shell am start -n com.nick.tvlauncher/.LauncherActivity > /dev/null
sleep 2.5
shot home                                  # first card in Favorites focused

key KEYCODE_DPAD_RIGHT KEYCODE_DPAD_RIGHT
shot focus                                 # another card focused, background glow follows it

key KEYCODE_DPAD_DOWN
shot inputs                                # Inputs row (smart TVs) or the All apps grid

key KEYCODE_DPAD_DOWN KEYCODE_DPAD_DOWN
shot all-apps                              # the All apps grid

key KEYCODE_MENU
shot options                               # options panel for the focused app
key KEYCODE_BACK

# A short screen recording of moving around, for an animated preview.
if tvadb shell 'command -v screenrecord' > /dev/null 2>&1; then
  echo "Recording a short clip of moving around ..."
  tvadb shell am start -n com.nick.tvlauncher/.LauncherActivity > /dev/null
  sleep 1.5
  tvadb shell screenrecord --time-limit 12 --size 1280x720 /sdcard/ql-tour.mp4 &
  rec=$!
  sleep 1.5
  key KEYCODE_DPAD_RIGHT KEYCODE_DPAD_RIGHT KEYCODE_DPAD_RIGHT KEYCODE_DPAD_DOWN \
      KEYCODE_DPAD_DOWN KEYCODE_DPAD_RIGHT KEYCODE_DPAD_RIGHT KEYCODE_MENU
  sleep 1.5
  key KEYCODE_BACK KEYCODE_DPAD_UP KEYCODE_DPAD_UP
  wait "$rec" || true
  tvadb pull /sdcard/ql-tour.mp4 "$out/tour.mp4" > /dev/null && echo "  saved $out/tour.mp4"
  tvadb shell rm -f /sdcard/ql-tour.mp4
fi

tvadb shell am start -n com.nick.tvlauncher/.LauncherActivity > /dev/null
echo "Done. The pictures are in $out/."
