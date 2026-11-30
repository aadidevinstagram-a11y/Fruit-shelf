
#!/usr/bin/env bash
set -e

echo "=== Building Fruit Shelf AI ==="

# Check required files
[ -f index.html ] || {
  echo "ERROR: index.html is missing from project root"
  exit 1
}

[ -f capacitor.config.json ] || {
  if [ -f capacitor_config.json ]; then
    cp capacitor_config.json capacitor.config.json
  else
    echo "ERROR: capacitor.config.json is missing"
    exit 1
  fi
}

# Check both trained models
for folder in apple-model banana; do
  for file in model.json metadata.json weights.bin; do
    [ -f "$folder/$file" ] || {
      echo "ERROR: Missing $folder/$file"
      exit 1
    }
  done
done

# Create clean app assets
rm -rf www
mkdir -p www/apple-model www/banana

cp index.html www/

# Install JavaScript dependencies
npm install

# Copy TensorFlow.js
cp node_modules/@tensorflow/tfjs/dist/tf.min.js www/tf.min.js

# Copy Teachable Machine library if installed
if [ -f node_modules/@teachablemachine/image/dist/teachablemachine-image.min.js ]; then
  cp node_modules/@teachablemachine/image/dist/teachablemachine-image.min.js www/teachablemachine-image.min.js
fi

# Copy the actual trained models
cp -r apple-model/. www/apple-model/
cp -r banana/. www/banana/

# Verify model files in app assets
echo "=== Checking packaged models ==="
ls -lh www/apple-model/
ls -lh www/banana/

# Add Android platform if needed
[ -d android ] || npx cap add android

M="android/app/src/main/AndroidManifest.xml"

# Camera and internet permissions
grep -q "android.permission.CAMERA" "$M" ||
  sed -i 's#<application#<uses-permission android:name="android.permission.CAMERA" />\n    <uses-permission android:name="android.permission.INTERNET" />\n    <application#' "$M"

grep -q "android.permission.INTERNET" "$M" ||
  sed -i 's#<application#<uses-permission android:name="android.permission.INTERNET" />\n    <application#' "$M"

# Allow ESP8266 HTTP connection
sed -i 's#<application#<application android:usesCleartextTraffic="true"#' "$M"

# Sync assets into Android project
npx cap sync android

# Build APK
cd android
./gradlew assembleDebug

echo "=== BUILD COMPLETE ==="
echo "APK: android/app/build/outputs/apk/debug/app-debug.apk"
