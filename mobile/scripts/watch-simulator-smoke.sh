#!/bin/bash
# Isolated simulator only. No real workout records, account tokens or backend.
set -euo pipefail
OUT=/tmp/aeryn-watch-evidence
APP="$OUT/AERYN.app"
mkdir -p "$APP"
xcodebuild -version | tee "$OUT/xcode.txt"
SDK=$(xcrun --sdk watchsimulator --show-sdk-path)
ARCH=$(uname -m)
xcrun --sdk watchsimulator swiftc -swift-version 5 -parse-as-library \
  -target "$ARCH-apple-watchos10.0-simulator" -sdk "$SDK" \
  mobile/targets/watch/*.swift -o "$APP/AERYN" 2>&1 | tee "$OUT/compiler.log"
cp mobile/targets/watch/Info.plist "$APP/Info.plist"
/usr/libexec/PlistBuddy -c 'Add :CFBundleIdentifier string app.vyro.xamse10.watchkitapp' "$APP/Info.plist"
/usr/libexec/PlistBuddy -c 'Add :CFBundleExecutable string AERYN' "$APP/Info.plist"
/usr/libexec/PlistBuddy -c 'Add :CFBundleName string AERYN' "$APP/Info.plist"
/usr/libexec/PlistBuddy -c 'Add :CFBundlePackageType string APPL' "$APP/Info.plist"
/usr/libexec/PlistBuddy -c 'Add :CFBundleVersion string 33' "$APP/Info.plist"
/usr/libexec/PlistBuddy -c 'Add :CFBundleShortVersionString string 0.1.0' "$APP/Info.plist"
/usr/libexec/PlistBuddy -c 'Add :MinimumOSVersion string 10.0' "$APP/Info.plist"
/usr/libexec/PlistBuddy -c 'Add :UIDeviceFamily array' "$APP/Info.plist"
/usr/libexec/PlistBuddy -c 'Add :UIDeviceFamily:0 integer 4' "$APP/Info.plist"
/usr/libexec/PlistBuddy -c 'Add :WKCompanionAppBundleIdentifier string app.vyro.xamse10' "$APP/Info.plist"
codesign --force --sign - "$APP"
xcrun simctl list devices available -j > "$OUT/devices.json"
DEVICE=$(python3 -c 'import json; d=json.load(open("/tmp/aeryn-watch-evidence/devices.json")); a=[x for k,v in d["devices"].items() if "watchOS" in k for x in v if x.get("isAvailable")]; print(next((x["udid"] for x in a if "Ultra" in x["name"]),a[0]["udid"]))')
xcrun simctl boot "$DEVICE"
xcrun simctl bootstatus "$DEVICE" -b
xcrun simctl install "$DEVICE" "$APP"
xcrun simctl launch "$DEVICE" app.vyro.xamse10.watchkitapp | tee "$OUT/launch.txt"
sleep 8
xcrun simctl io "$DEVICE" screenshot "$OUT/01-unpaired.png"
# Configure a local simulator account identifier solely to display the start UI.
# Never start a workout or connect this isolated simulator to production.
xcrun simctl terminate "$DEVICE" app.vyro.xamse10.watchkitapp
DATA=$(xcrun simctl get_app_container "$DEVICE" app.vyro.xamse10.watchkitapp data)
PREF="$DATA/Library/Preferences/app.vyro.xamse10.watchkitapp.plist"
/usr/libexec/PlistBuddy -c 'Add :vyro.owner string simulator-only-no-backend' "$PREF"
/usr/libexec/PlistBuddy -c 'Add :vyro.language string nb' "$PREF"
xcrun simctl launch "$DEVICE" app.vyro.xamse10.watchkitapp | tee -a "$OUT/launch.txt"
sleep 5
xcrun simctl io "$DEVICE" screenshot "$OUT/02-start.png"
echo 'COMPILED_AND_LAUNCHED; physical sensors and paired transport NOT tested' | tee "$OUT/result.txt"
