#!/bin/bash
# Capture both locales with a disposable copy of a 1280×2856 Pixel AVD (API 33+).
# Set MARKETING_AVD or MARKETING_PORT to select another AVD or free emulator port.
set -euo pipefail
cd "$(dirname "$0")/../.."

sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}}
avd=${MARKETING_AVD:-Marketing_Pixel_10_Pro}
port=${MARKETING_PORT:-5584}
serial=emulator-$port
package=com.lambdadigamma.moersfestival
output=marketing/public/festival-android
fixtures=marketing/fixtures/festival
screens=(events event_detail info map)
if [[ ${1:-} == --map-only ]]; then screens=(map); fi

device() { "$sdk/platform-tools/adb" -s "$serial" "$@"; }
demo() { device shell am broadcast -a com.android.systemui.demo -e command "$@" >/dev/null; }

./gradlew :moers-festival-android:assembleDebug
if device get-state >/dev/null 2>&1; then
    echo "$serial is in use. Choose another MARKETING_PORT." >&2
    exit 1
fi

work=$(mktemp -d)
"$sdk/emulator/emulator" -avd "$avd" -port "$port" -read-only -no-snapshot -no-window -no-audio >"$work/emulator.log" 2>&1 &
pid=$!
cleanup() {
    kill "$pid" 2>/dev/null || true
    wait "$pid" || true
    rm -rf "$work"
}
trap cleanup EXIT
for ((i=0; i<120; i++)); do
    if ! kill -0 "$pid" 2>/dev/null; then
        tail -20 "$work/emulator.log" >&2
        exit 1
    fi
    if [[ $(device shell getprop sys.boot_completed 2>/dev/null) == 1 ]]; then break; fi
    sleep 1
done
[[ $(device shell getprop sys.boot_completed) == 1 ]] || { echo "Boot timeout" >&2; exit 1; }
[[ $(device shell wm size) == 'Physical size: 1280x2856' ]] || { echo "Expected a 1280×2856 display" >&2; exit 1; }

device shell wm dismiss-keyguard
device install -r android/festival/build/outputs/apk/debug/moers-festival-android-debug.apk
device shell settings put global sysui_demo_allowed 1
device shell settings put global sysui_tuner_demo_on 1
sleep 1
demo enter
demo clock -e hhmm 0941
demo battery -e level 100 -e plugged false
demo network -e mobile hide -e slot 0
demo notifications -e visible false

for locale in de-DE en-US; do
    for file in events.json venues.json selection.json hero.jpg; do
        device shell -T "run-as $package sh -c 'mkdir -p files/festival && cat > files/festival/$file'" < "$fixtures/$locale/$file"
    done
    device shell "run-as $package mkdir -p files/festival/map"
    for layer in "$fixtures/$locale/map/"*.geojson; do
        device shell -T "run-as $package sh -c 'cat > files/festival/map/${layer##*/}'" < "$layer"
    done
    device shell cmd locale set-app-locales "$package" --locales "$locale"
    mkdir -p "$output/$locale"
    for screen in "${screens[@]}"; do
        echo "Capturing $locale/$screen"
        if [[ $screen == map ]]; then device shell run-as "$package" rm -f files/map-ready; fi
        device shell am start -S -W -n "$package/.FestivalScreenshotActivity" --es screen "$screen" >/dev/null
        # Allow Compose, the local Coil image and window transitions to settle.
        if [[ $screen == map ]]; then
            for ((i=0; i<45; i++)); do
                if device shell run-as "$package" test -f files/map-ready; then break; fi
                sleep 1
            done
            if ! device shell run-as "$package" test -f files/map-ready; then
                echo "Map did not load. Check the emulator network and Maps configuration." >&2
                exit 1
            fi
        fi
        sleep 2
        device shell dumpsys window | grep 'mCurrentFocus=' | grep -F "$package" | grep -F FestivalScreenshotActivity
        # System UI can reset demo state when the first activity opens after boot.
        demo clock -e hhmm 0941
        demo notifications -e visible false
        sleep 0.5
        device exec-out screencap -p > "$work/$screen.png"
        mv "$work/$screen.png" "$output/$locale/$screen.png"
    done
done
