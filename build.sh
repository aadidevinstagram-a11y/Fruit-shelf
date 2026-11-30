#!/usr/bin/env bash
set -euo pipefail

# Fruit Shelf: Capacitor 6 + bundled, on-device Google ML Kit image labels.
[ -f index.html ] || { echo 'ERROR: index.html missing from repository root'; exit 1; }
[ -f package.json ] || { echo 'ERROR: package.json missing'; exit 1; }
[ -f capacitor.config.json ] || { echo 'ERROR: capacitor.config.json missing'; exit 1; }

rm -rf www
mkdir -p www
cp index.html www/index.html

# Remove the old TensorFlow.js dependency: the replacement uses native ML Kit.
npm pkg delete 'dependencies.@tensorflow/tfjs' || true
npm install

[ -d android ] || npx cap add android

# Generate a small Capacitor 6 native bridge for ML Kit image labeling.
python3 <<'PY'
import json, pathlib, re
cfg=json.loads(pathlib.Path('capacitor.config.json').read_text())
app_id=cfg.get('appId','com.foodsaver.fruitshelf')
if not re.fullmatch(r'[A-Za-z_][A-Za-z0-9_]*(\.[A-Za-z_][A-Za-z0-9_]*)+', app_id):
    raise SystemExit('ERROR: capacitor.config.json has an invalid appId')
pkg_path=app_id.replace('.', '/')
base=pathlib.Path('android/app/src/main/java')/pkg_path
base.mkdir(parents=True, exist_ok=True)
(base/'FruitLabelerPlugin.java').write_text(r'''package APP_PACKAGE;

import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.util.Base64;
import com.getcapacitor.JSArray;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;
import com.google.mlkit.vision.common.InputImage;
import com.google.mlkit.vision.label.ImageLabel;
import com.google.mlkit.vision.label.ImageLabeler;
import com.google.mlkit.vision.label.ImageLabeling;
import com.google.mlkit.vision.label.defaults.ImageLabelerOptions;

@CapacitorPlugin(name = "FruitLabeler")
public class FruitLabelerPlugin extends Plugin {
    @PluginMethod
    public void labelImage(PluginCall call) {
        String encoded = call.getString("base64");
        if (encoded == null || encoded.isEmpty()) {
            call.reject("Missing image data");
            return;
        }
        try {
            int comma = encoded.indexOf(',');
            if (comma >= 0) encoded = encoded.substring(comma + 1);
            byte[] bytes = Base64.decode(encoded, Base64.DEFAULT);
            Bitmap bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.length);
            if (bitmap == null) {
                call.reject("Could not decode captured photo");
                return;
            }
            InputImage image = InputImage.fromBitmap(bitmap, 0);
            ImageLabelerOptions options = new ImageLabelerOptions.Builder()
                    .setConfidenceThreshold(0.35f)
                    .build();
            ImageLabeler labeler = ImageLabeling.getClient(options);
            labeler.process(image)
                .addOnSuccessListener(labels -> {
                    JSArray output = new JSArray();
                    for (ImageLabel label : labels) {
                        JSObject item = new JSObject();
                        item.put("text", label.getText());
                        item.put("confidence", (double) label.getConfidence());
                        output.put(item);
                    }
                    JSObject result = new JSObject();
                    result.put("labels", output);
                    call.resolve(result);
                    labeler.close();
                    bitmap.recycle();
                })
                .addOnFailureListener(error -> {
                    labeler.close();
                    bitmap.recycle();
                    call.reject("ML Kit image labeling failed", error);
                });
        } catch (Exception error) {
            call.reject("Image analysis error: " + error.getMessage(), error);
        }
    }
}
'''.replace('APP_PACKAGE', app_id))
(base/'MainActivity.java').write_text('''package %s;\n\nimport android.os.Bundle;\nimport com.getcapacitor.BridgeActivity;\n\npublic class MainActivity extends BridgeActivity {\n    @Override\n    public void onCreate(Bundle savedInstanceState) {\n        registerPlugin(FruitLabelerPlugin.class);\n        super.onCreate(savedInstanceState);\n    }\n}\n''' % app_id)

# Add bundled ML Kit dependency to the Android app module.
gradle=pathlib.Path('android/app/build.gradle')
if not gradle.exists():
    raise SystemExit('ERROR: android/app/build.gradle not found')
g=gradle.read_text()
if 'com.google.mlkit:image-labeling' not in g:
    m=re.search(r'(?m)^dependencies\s*\{', g)
    if not m: raise SystemExit('ERROR: Could not find dependencies block in app/build.gradle')
    pos=m.end()
    g=g[:pos]+"\n    implementation 'com.google.mlkit:image-labeling:17.0.9'"+g[pos:]
gradle.write_text(g)

# ML Kit image labeling requires Android API 23+.
variables=pathlib.Path('android/variables.gradle')
if variables.exists():
    v=variables.read_text()
    v=re.sub(r'minSdkVersion\s*=\s*\d+', 'minSdkVersion = 23', v)
    variables.write_text(v)
PY

MANIFEST='android/app/src/main/AndroidManifest.xml'
python3 <<'PY'
from pathlib import Path
p=Path('android/app/src/main/AndroidManifest.xml')
s=p.read_text()
for perm in ['android.permission.INTERNET','android.permission.CAMERA']:
    if perm not in s:
        s=s.replace('<application', f'<uses-permission android:name="{perm}" />\n    <application', 1)
if 'android:usesCleartextTraffic' not in s:
    s=s.replace('<application', '<application android:usesCleartextTraffic="true"', 1)
if 'android.hardware.camera' not in s:
    s=s.replace('<application', '<uses-feature android:name="android.hardware.camera" android:required="false" />\n    <application', 1)
p.write_text(s)
PY

npx cap sync android
cd android
./gradlew assembleDebug
printf '\nAPK: android/app/build/outputs/apk/debug/app-debug.apk\n'
