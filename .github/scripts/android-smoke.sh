#!/bin/sh
# Install the APK the app job built, start it, and take screenshots before and after tapping "Count".
set -eu
app=dev.almide.ceangalhello
apk=$(find apk -name '*.apk' | head -1)
echo "APK: $apk"
adb install -r "$apk"
adb shell monkey -p "$app" -c android.intent.category.LAUNCHER 1
sleep 15
adb shell pidof "$app" || { echo "the app is not running"; adb logcat -d | tail -200; exit 1; }
mkdir -p shots
adb exec-out screencap -p > shots/start.png
# The Count button carries an accessibility label; tap it if the view tree exposes it.
adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
adb pull /sdcard/ui.xml shots/ui.xml >/dev/null 2>&1 || true
b=$(grep -o 'content-desc="Count"[^>]*bounds="[^"]*"' shots/ui.xml 2>/dev/null | grep -o 'bounds="[^"]*"' | head -1 || true)
if [ -n "$b" ]; then
  set -- $(echo "$b" | tr -c '0-9' ' ')
  x=$(( ($1 + $3) / 2 )); y=$(( ($2 + $4) / 2 ))
  for i in 1 2 3; do adb shell input tap "$x" "$y"; sleep 1; done
  echo "tapped Count at $x,$y three times"
else
  echo "Count not found in the view tree; skipped the tap"
fi
sleep 2
adb exec-out screencap -p > shots/after.png
adb shell pidof "$app"
adb logcat -d | grep -i -E 'ceangal|almide|AndroidRuntime' | tail -50 || true
