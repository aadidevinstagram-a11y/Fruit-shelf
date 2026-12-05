
#!/usr/bin/env bash
set -euo pipefail

echo "Starting Smart Shelf APK build..."

# Check required files
[ -f index.html ] || { echo "ERROR: index.html missing"; exit 1; }
[ -f package.json ] || { echo "ERROR: package.json missing"; exit 1; }
[ -f capacitor.config.json ] || { echo "ERROR: capacitor.config.json missing"; exit 1; }

# Check AI model files
[ -f apple-model/model.json ] || { echo "ERROR: Apple model.json missing"; exit 1; }
[ -f apple-model/metadata.json ] || { echo "ERROR: Apple metadata.json missing"; exit 1; }
[ -f banana/model.json ] || { echo "ERROR: Banana model.json missing"; exit 1; }
[ -f banana/metadata.json ] || { echo "ERROR: Banana metadata.json missing"; exit 1; }

# Create web folder
rm -rf www
mkdir -p www

# Copy app HTML
cp index.html www/index.html

# Copy AI models into APK web folder
cp -r apple-model www/apple-model
cp -r banana www/banana

echo "Apple and Banana AI models copied."

# Install dependencies
npm install

# Add Android platform if missing
[ -d android ] || npx cap add android

# Sync Capacitor
npx cap sync android

# Build APK
cd android
./gradlew assembleDebug

echo "=================================="
echo "SMART SHELF APK BUILD COMPLETED"
echo "=================================="
echo "APK location:"
echo "android/app/build/outputs/apk/debug/app-debug.apk"
