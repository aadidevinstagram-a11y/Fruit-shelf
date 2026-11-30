#!/usr/bin/env bash
set -euo pipefail

# Fruit Shelf: build a Capacitor 6 debug APK without the broken TensorFlow model dependency.
[ -f index.html ] || { echo "ERROR: index.html is missing from the repository root"; exit 1; }
[ -f package.json ] || { echo "ERROR: package.json is missing"; exit 1; }
[ -f capacitor.config.json ] || { echo "ERROR: capacitor.config.json is missing"; exit 1; }

rm -rf www
mkdir -p www
cp index.html www/index.html
npm install

if [ ! -d android ]; then
  npx cap add android
fi
npx cap sync android

MANIFEST="android/app/src/main/AndroidManifest.xml"
if ! grep -q 'android.permission.INTERNET' "$MANIFEST"; then
  sed -i 's#<application#<uses-permission android:name="android.permission.INTERNET" />\n    <application#' "$MANIFEST"
fi
if ! grep -q 'android.permission.CAMERA' "$MANIFEST"; then
  sed -i 's#<application#<uses-permission android:name="android.permission.CAMERA" />\n    <uses-feature android:name="android.hardware.camera" android:required="false" />\n    <application#' "$MANIFEST"
fi
# ESP8266 uses local HTTP on the home network.
if ! grep -q 'usesCleartextTraffic' "$MANIFEST"; then
  sed -i 's#<application#<application android:usesCleartextTraffic="true"#' "$MANIFEST"
fi
npx cap sync android
cd android
./gradlew assembleDebug

echo "APK: android/app/build/outputs/apk/debug/app-debug.apk"
