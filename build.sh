#!/usr/bin/env bash
# Builds a debug APK. Needs Node 18+, JDK 17 and the Android SDK (GitHub's runner already has them).
set -e
[ -f index.html ] || { echo "ERROR: index.html is missing from the project root"; exit 1; }
# tolerate a renamed config file
[ -f capacitor.config.json ] || { [ -f capacitor_config.json ] && cp capacitor_config.json capacitor.config.json; }
[ -f capacitor.config.json ] || { echo "ERROR: capacitor.config.json is missing"; exit 1; }

# the app files go into www/ (created here, nothing to upload)
rm -rf www && mkdir www
cp index.html www/
npm install
cp node_modules/@tensorflow/tfjs/dist/tf.min.js www/tf.min.js

# optional trained models: folders "freshness" (public-data model) and "model" (your-own-data model)
[ -d freshness ] && cp -r freshness www/freshness
[ -d model ] && cp -r model www/model
# or, if you uploaded the model files flat in the project root:
if [ ! -d freshness ] && [ -f model.json ]; then mkdir www/freshness && cp model.json *.bin www/freshness/; fi

[ -d android ] || npx cap add android
M=android/app/src/main/AndroidManifest.xml
grep -q "android.permission.CAMERA" $M || sed -i 's#<application#<uses-permission android:name="android.permission.CAMERA" />\n    <uses-feature android:name="android.hardware.camera" android:required="false" />\n    <application#' $M
npx cap sync android
cd android && ./gradlew assembleDebug
echo "APK: android/app/build/outputs/apk/debug/app-debug.apk"
