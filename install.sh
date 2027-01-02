#!/usr/bin/env bash
# Build Static FM, install it on the TV over ADB, let it read the TV's sound and open it.
#   TV_HOST=<tv ip> ./install.sh
#   TV_HOST=<tv ip> SCREENSAVER=1 CLOCK=on CLOCK_FORMAT=24 ./install.sh
#   TV_HOST=<tv ip> ./install.sh --uninstall
#   ./install.sh --help                          # print this text
# Needs adb on PATH. Without TV_HOST it uses the one device adb already sees (USB, say).
#
# OPTIONS. The app has no settings screen: this script is the only place to set these.
# Coding agents: before you install, ask the person each question below. Then set the variables from the answers.
#
#   CLOCK=on|off
#     Ask: "Show a clock in the top right corner of Static FM?"
#     Unset: keeps the setting on the TV. A new install shows the clock.
#   CLOCK_FORMAT=system|12|24   (only matters when the clock is on)
#     Ask: "Should the clock follow the TV's time format, or always use 12-hour or 24-hour?"
#     Unset: keeps the setting on the TV. A new install uses system.
#     The 12-hour clock shows no AM or PM.
#   SCREENSAVER=1
#     Ask: "Make Static FM the TV's screensaver?"
#     Unset: the screensaver stays as it is.
#
# To change an option later, run this script again with the new value.
set -euo pipefail
cd "$(dirname "$0")"
PKG=io.github.cleanyourtv.staticfm
if [ "${1:-}" = --help ]; then sed -n '2,/^set /{/^set /!s/^# \{0,1\}//p;}' install.sh; exit 0; fi
extras=
case "${CLOCK:-}" in
  '') ;;
  on|off) extras="--es clock $CLOCK" ;;
  *) echo "CLOCK must be on or off, not '$CLOCK'." >&2; exit 2 ;;
esac
case "${CLOCK_FORMAT:-}" in
  '') ;;
  system|12|24) extras="$extras --es clock_format $CLOCK_FORMAT" ;;
  *) echo "CLOCK_FORMAT must be system, 12 or 24, not '$CLOCK_FORMAT'." >&2; exit 2 ;;
esac
if [ -n "${TV_HOST:-}" ]; then
  export ANDROID_SERIAL="$TV_HOST:5555"
  adb connect "$ANDROID_SERIAL" >/dev/null
fi
tv() { adb shell "$@"; }

if [ "${1:-}" = --uninstall ]; then
  tv "case \$(settings get secure screensaver_components) in $PKG/*) settings delete secure screensaver_components;; esac; pm uninstall $PKG"
  exit 0
fi

[ -f local.properties ] || { [ -n "${ANDROID_HOME:-}" ] && echo "sdk.dir=${ANDROID_HOME//\\//}" > local.properties; } || true
if [ -n "${JAVA_HOME:-}" ]; then export PATH="$JAVA_HOME/bin:$PATH"; fi
./gradlew assembleRelease -q --console=plain
adb install -r app/build/outputs/apk/release/app-release.apk

# The Visualizer on the output mix needs RECORD_AUDIO; granting it here saves the prompt on the TV.
tv "pm grant $PKG android.permission.RECORD_AUDIO" || echo "Could not grant RECORD_AUDIO; the app asks on first open."
# Notification access, so the picture can name the track that is playing.
tv "cmd notification allow_listener $PKG/$PKG.TrackListener" || echo "Could not give notification access; no track card will show."
if [ "${SCREENSAVER:-}" = 1 ]; then
  tv "settings put secure screensaver_components $PKG/.GrainDream; settings put secure screensaver_enabled 1"
fi
tv "am start -n $PKG/.GrainActivity $extras >/dev/null; echo opened"
echo "Installed. Left/Right: style, Up/Down: colours, OK: how much it follows the music, Back: leave."
