#!/usr/bin/env bash
# Install the proved release APK and screenshot the launcher app drawer
# (plus a drawer search for the app) so the new icon is seen installed.
set -x
PKG="com.roidnet.medicationreminder"
SEARCH="Medication"
mkdir -p proof
APK=$(find apk -name '*.apk' | head -1)
echo "installing $APK"
adb install -r "$APK" | tee proof/install.txt
adb shell pm list packages | grep -F "$PKG" | tee proof/package.txt
adb shell cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER "$PKG" | tee proof/resolve.txt
SIZE=$(adb shell wm size | tr -d '\r' | sed -E 's/.*: ([0-9]+)x([0-9]+)/\1 \2/')
W=$(echo $SIZE | cut -d' ' -f1); H=$(echo $SIZE | cut -d' ' -f2)
echo "screen $W x $H" | tee proof/screen.txt
CX=$((W/2)); Y1=$((H*85/100)); Y2=$((H*35/100))
adb shell am start -a android.intent.action.MAIN -c android.intent.category.HOME
sleep 4
adb exec-out screencap -p > proof/home.png
adb shell input swipe $CX $Y1 $CX $Y2 300
sleep 3
adb exec-out screencap -p > proof/drawer1.png
adb shell input swipe $CX $Y1 $CX $Y2 300
sleep 2
adb exec-out screencap -p > proof/drawer2.png
adb shell input swipe $CX $Y1 $CX $Y2 300
sleep 2
adb exec-out screencap -p > proof/drawer3.png
if [ -n "$SEARCH" ]; then
  adb shell input keyevent 4
  sleep 2
  adb shell input swipe $CX $Y1 $CX $Y2 300
  sleep 3
  adb shell input tap $CX $((H*10/100))
  sleep 2
  adb shell input text "$SEARCH"
  sleep 4
  adb exec-out screencap -p > proof/drawer-search.png
fi
ls -l proof
grep -q "$PKG" proof/package.txt
