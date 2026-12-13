#!/usr/bin/env bash
# Installs Quick Launcher on a Fire TV over ADB and turns on the Home-button service.
# macOS and Linux version of deploy.ps1.
#
#   ./deploy.sh --tv 192.168.1.50                          build from source, install, set up Home button
#   ./deploy.sh --tv 192.168.1.50 --apk QuickLauncher.apk  install a downloaded APK, no build needed
#   ./deploy.sh --uninstall                                give Home back to Amazon and remove the app
#
# The TV address is remembered in .tv-address (not committed), so next time ./deploy.sh is enough.
# You can also set FIRETV_ADDRESS.
set -euo pipefail
cd "$(dirname "$0")"

PACKAGE="com.nick.tvlauncher"
SERVICE="$PACKAGE/$PACKAGE.HomeWatcherService"
ADDRESS_FILE=".tv-address"

tv="${FIRETV_ADDRESS:-}"
apk=""
uninstall=0
no_service=0

usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; }
die() { echo "Error: $*" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --tv) tv="${2:-}"; shift 2 ;;
    --apk) apk="${2:-}"; shift 2 ;;
    --uninstall) uninstall=1; shift ;;
    --no-service) no_service=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown option $1 (see --help)" ;;
  esac
done

# --- TV address: argument, then environment, then the remembered one, then ask. ---
if [[ -z "$tv" && -f "$ADDRESS_FILE" ]]; then tv="$(tr -d '[:space:]' < "$ADDRESS_FILE")"; fi
if [[ -z "$tv" ]]; then
  echo "Find your TV's IP address in Settings > My Fire TV > About > Network."
  read -r -p "Fire TV IP address: " tv
fi
[[ -n "$tv" ]] || die "no TV address given"
[[ "$tv" == *:* ]] || tv="$tv:5555"
printf '%s' "$tv" > "$ADDRESS_FILE"

# --- Find adb: PATH first, then the usual Android SDK locations. ---
adb_bin="$(command -v adb || true)"
if [[ -z "$adb_bin" ]]; then
  for sdk in "${ANDROID_HOME:-}" "${ANDROID_SDK_ROOT:-}" "$HOME/Library/Android/sdk" "$HOME/Android/Sdk"; do
    if [[ -n "$sdk" && -x "$sdk/platform-tools/adb" ]]; then adb_bin="$sdk/platform-tools/adb"; break; fi
  done
fi
[[ -n "$adb_bin" ]] || die "adb not found. Install Android Platform Tools (macOS: brew install android-platform-tools, Debian/Ubuntu: sudo apt install adb, Fedora: sudo dnf install android-tools)."

tvadb() { "$adb_bin" -s "$tv" "$@"; }

echo "Connecting to $tv ..."
connect_out="$("$adb_bin" connect "$tv" 2>&1 || true)"
if grep -qiE 'failed|cannot|refused|unable' <<< "$connect_out"; then
  die "could not reach $tv. Check that the TV is on, on the same network, and has ADB debugging on. ($connect_out)"
fi
state="$(tvadb get-state 2>&1 || true)"
if [[ "$state" != "device" ]]; then
  die "the TV has not allowed this computer yet. On the TV, tick 'Always allow from this computer' and choose OK, then run this again. ($state)"
fi

current="$(tvadb shell settings get secure enabled_accessibility_services | tr -d '\r')"
others=""
IFS=':' read -r -a entries <<< "$current"
for entry in ${entries[@]+"${entries[@]}"}; do
  [[ -z "$entry" || "$entry" == "null" || "$entry" == "$SERVICE" ]] && continue
  others="${others:+$others:}$entry"
done

if [[ $uninstall -eq 1 ]]; then
  # Turn off only our service so any other accessibility services keep working.
  if [[ -n "$others" ]]; then
    tvadb shell settings put secure enabled_accessibility_services "$others"
  else
    tvadb shell settings delete secure enabled_accessibility_services > /dev/null
  fi
  tvadb uninstall "$PACKAGE" || true
  echo "Quick Launcher removed. The Home button opens Amazon's home screen again."
  exit 0
fi

# --- Build (unless an APK was given) and install. ---
if [[ -z "$apk" ]]; then
  echo "Building ..."
  ./gradlew assembleDebug -q --console=plain
  apk="app/build/outputs/apk/debug/app-debug.apk"
fi
[[ -f "$apk" ]] || die "APK not found: $apk"

echo "Installing $apk ..."
install_out="$(tvadb install -r "$apk" 2>&1 || true)"
if ! grep -q 'Success' <<< "$install_out"; then
  if grep -q 'UPDATE_INCOMPATIBLE' <<< "$install_out"; then
    die "this build is signed differently from the copy on the TV. Run ./deploy.sh --uninstall first (favorites and hidden apps reset), then try again."
  fi
  die "install failed: $install_out"
fi

if [[ $no_service -eq 0 ]]; then
  # Reinstalling unbinds the accessibility service; toggling the setting rebinds it.
  # Other enabled services are kept so deploying never turns off the user's own.
  tvadb shell settings put secure enabled_accessibility_services "${others:-null}"
  tvadb shell settings put secure enabled_accessibility_services "${others:+$others:}$SERVICE"
  tvadb shell settings put secure accessibility_enabled 1
fi
tvadb shell am start -n "$PACKAGE/.LauncherActivity" > /dev/null
echo "Done. Quick Launcher is on $tv. Press Home on the remote to try it."
