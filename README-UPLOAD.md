# Fruit Shelf APK project (flat layout)

There is NO www folder to upload. The build creates it from index.html.

## Upload to GitHub
1. Create a free GitHub account and a new empty repository.
2. Unzip this zip. Select ALL the files inside (index.html, package.json, capacitor.config.json, build.sh, ...)
   and drag them into the repository's "Upload files" page. Commit.
3. The hidden `.github` folder is often skipped. Check the repository: if you do not see `.github/workflows/build-apk.yml`:
   Add file > Create new file, type  .github/workflows/build-apk.yml  as the name, paste the text from
   workflow-copy-paste.txt, commit.
4. Open the Actions tab > "Build APK" > Run workflow. After about 10 minutes open the finished run and download
   "fruit-shelf-apk". Unzip it and install app-debug.apk on the phone.

## Adding a trained AI model later
After training (see the training zip) you get a folder called `freshness` (and later `model`).
Upload that whole folder to the repository root (drag the folder), or upload the files inside it
(model.json and the .bin files) to the root. Then run "Build APK" again.

## Files that must be in the repository root
index.html, package.json, capacitor.config.json, build.sh, .github/workflows/build-apk.yml
