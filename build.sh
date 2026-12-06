
#!/usr/bin/env bash
set -euo pipefail

echo "Starting Smart Shelf APK build..."

# Check required files
[ -f index.html ] || { echo "ERROR: index.html missing"; exit 1; }
[ -f package.json ] || { echo "ERROR: package.json missing"; exit 1; }
[ -f capacitor.config.json ] || { echo "ERROR: capacitor.config.json missing"; exit 1; }

# Check AI models
[ -f apple-model/model.json ] || { echo "ERROR: Apple model missing"; exit 1; }
[ -f apple-model/metadata.json ] || { echo "ERROR: Apple metadata missing"; exit 1; }
[ -f banana/model.json ] || { echo "ERROR: Banana model missing"; exit 1; }
[ -f banana/metadata.json ] || { echo "ERROR: Banana metadata missing"; exit 1; }

# Prepare web folder
rm -rf www
mkdir -p www

cp index.html www/index.html
cp -r apple-model www/apple-model
cp -r banana www/banana

echo "AI models copied successfully."

# Install dependencies
npm install

# Add Android platform if missing
[ -d android ] || npx cap add android

# Sync Capacitor
npx cap sync android

# Add Android permissions without replacing the existing manifest
python3 <<'PY'
from pathlib import Path
import re

manifest = Path("android/app/src/main/AndroidManifest.xml")

if not manifest.exists():
    raise SystemExit("ERROR: AndroidManifest.xml was not generated.")

content = manifest.read_text()

permissions = [
    'android.permission.INTERNET',
    'android.permission.CAMERA'
]

match = re.search(r'<manifest\b[^>]*>', content)
if not match:
    raise SystemExit("ERROR: Invalid Android manifest.")

missing = [
    p for p in permissions
    if not re.search(r'android:name="' + re.escape(p) + r'"', content)
]

if missing:
    additions = ''.join(
        '\n    <uses-permission android:name="' + p + '" />'
        for p in missing
    )
    content = content[:match.end()] + additions + content[match.end():]

if 'android.hardware.camera' not in content:
    content = content.replace(
        '<application',
        '<uses-feature android:name="android.hardware.camera" android:required="false" />\n    <application',
        1
    )

if re.search(r'<application\b[^>]*android:usesCleartextTraffic=', content) is None:
    content = re.sub(
        r'<application\b',
        '<application android:usesCleartextTraffic="true"',
        content,
        count=1
    )

manifest.write_text(content)
print("Camera and Internet permissions configured.")
PY

# Build APK
cd android
./gradlew assembleDebug

echo "=================================="
echo "SMART SHELF APK BUILD COMPLETED"
echo "=================================="
echo "APK: android/app/build/outputs/apk/debug/app-debug.apk"
