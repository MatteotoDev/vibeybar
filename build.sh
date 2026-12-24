#!/bin/bash
# Builds VibeyBar.app and VibeyBar.dmg (on your Desktop, or at $OUT). On its own it changes nothing else.
# With --update it also replaces the VibeyBar app in Applications and restarts your Touch Bar with the new version.
HERE=$(cd "$(dirname "$0")" && pwd); SRC="$HOME/.devbar/vibeybar-src.tgz"; OUT="${OUT:-$HOME/Desktop/VibeyBar.dmg}"
[ "$(basename "$0")" = build.sh ] && SRC="$HERE"   # run from a copy of the source code: build what is here
command -v swiftc >/dev/null || { echo "Xcode's compiler was not found. Run: xcode-select --install"; exit 1; }
[ -e "$SRC" ] || { echo "Missing $SRC"; exit 1; }
W=$(mktemp -d /tmp/vibeybar.XXXXXX); trap 'rm -rf "$W"' EXIT; cd "$W" || exit 1
if [ -d "$SRC" ]; then (cd "$SRC" && cp -R DevBar.swift VibeyBar.swift web payload THIRD-PARTY.txt AppIcon.icns dmg-bg.png "$W/") || exit 1; else tar xzf "$SRC" || exit 1; fi
fail() { echo; echo "BUILD FAILED at: $1. Copy everything below into a bug report:"; echo "-----"; grep -A3 "error" "$W/log" | head -60; [ -s "$W/log" ] && tail -5 "$W/log"; echo "-----"; exit 1; }
cc() { # source, output, what
  echo "Building $3..."
  F="-O -suppress-warnings -swift-version 5"
  if swiftc $F -target arm64-apple-macos13.0 -o "$2.arm" "$1" >"$W/log" 2>&1; then
    if swiftc $F -target x86_64-apple-macos13.0 -o "$2.x86" "$1" >"$W/log.x86" 2>&1 && lipo -create -output "$2" "$2.arm" "$2.x86" 2>/dev/null; then echo "  works on Apple silicon and Intel"; else mv "$2.arm" "$2"; echo "  Apple silicon only"; fi
    rm -f "$2.arm" "$2.x86"
  else swiftc $F -o "$2" "$1" >"$W/log" 2>&1 || fail "$3"; echo "  this Mac's version of macOS only"; fi
}
A="$W/dmg/VibeyBar.app/Contents"; B="$A/Resources/payload/Vibey Touch Bar.app"; mkdir -p "$A/MacOS" "$A/Resources"
cp -R web payload THIRD-PARTY.txt AppIcon.icns "$A/Resources/"; chmod +x "$A/Resources/payload/"{setup.sh,devbar,agent-hook,claude-status.sh}
mkdir -p "$B/Contents/MacOS" "$B/Contents/Resources"; cp AppIcon.icns "$B/Contents/Resources/"
cat > "$B/Contents/Info.plist" <<'PL'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Vibey Touch Bar</string><key>CFBundleDisplayName</key><string>Vibey Touch Bar</string>
<key>CFBundleIdentifier</key><string>com.devbar.pro</string><key>CFBundleExecutable</key><string>devbar-app</string>
<key>CFBundleIconFile</key><string>AppIcon</string><key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.6</string><key>CFBundleVersion</key><string>7</string>
<key>LSMinimumSystemVersion</key><string>13.0</string><key>LSUIElement</key><true/><key>NSHighResolutionCapable</key><true/>
<key>NSAppleEventsUsageDescription</key><string>Vibey uses this to open your project folders in Terminal when you tap those buttons.</string>
</dict></plist>
PL
plutil -lint "$B/Contents/Info.plist" >/dev/null || fail "helper Info.plist"
cc DevBar.swift "$B/Contents/MacOS/devbar-app" "the Touch Bar app (about a minute)"
cc VibeyBar.swift "$A/MacOS/VibeyBar" "the VibeyBar window"
cat > "$A/Info.plist" <<'PL'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>VibeyBar</string><key>CFBundleDisplayName</key><string>VibeyBar</string>
<key>CFBundleIdentifier</key><string>com.vibeybar.app</string><key>CFBundleExecutable</key><string>VibeyBar</string>
<key>CFBundleIconFile</key><string>AppIcon</string><key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.6</string><key>CFBundleVersion</key><string>7</string>
<key>LSMinimumSystemVersion</key><string>13.0</string><key>NSHighResolutionCapable</key><true/>
<key>LSApplicationCategoryType</key><string>public.app-category.developer-tools</string>
<key>NSHumanReadableCopyright</key><string>MIT licensed. Free and open source.</string>
</dict></plist>
PL
plutil -lint "$A/Info.plist" >/dev/null || fail "Info.plist"
xattr -cr "$W/dmg/VibeyBar.app"
codesign --force -s - "$B" >"$W/log" 2>&1 && codesign --force -s - "$W/dmg/VibeyBar.app" >"$W/log" 2>&1 && codesign --verify --strict "$W/dmg/VibeyBar.app" >"$W/log" 2>&1 || fail "signing"
echo "Making the disk image..."
ln -s /Applications "$W/dmg/Applications"; mkdir "$W/dmg/.background"; cp dmg-bg.png "$W/dmg/.background/bg.png"
[ -d /Volumes/VibeyBar ] && hdiutil detach /Volumes/VibeyBar -force >/dev/null 2>&1
hdiutil create -volname VibeyBar -srcfolder "$W/dmg" -fs HFS+ -format UDRW -ov "$W/rw.dmg" >"$W/log" 2>&1 || fail "disk image"
if hdiutil attach "$W/rw.dmg" -noautoopen >/dev/null 2>&1; then
  echo "  macOS may ask to let Terminal control Finder. That only arranges the icons in the window."
  [ -n "$CI" ] || osascript >/dev/null 2>&1 <<'AS' || echo "  (icons left unarranged, everything still works)"
with timeout of 40 seconds
tell application "Finder"
  tell disk "VibeyBar"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set the bounds of container window to {300, 200, 960, 648}
    set o to the icon view options of container window
    set arrangement of o to not arranged
    set icon size of o to 128
    set text size of o to 13
    set background picture of o to file ".background:bg.png"
    set position of item "VibeyBar.app" of container window to {165, 200}
    set position of item "Applications" of container window to {495, 200}
    update without registering applications
    delay 1
    close
  end tell
end tell
end timeout
AS
  sync; sleep 1; hdiutil detach /Volumes/VibeyBar >/dev/null 2>&1 || { sleep 2; hdiutil detach /Volumes/VibeyBar -force >/dev/null 2>&1; }
fi
hdiutil convert "$W/rw.dmg" -format UDZO -imagekey zlib-level=9 -ov -o "$W/VibeyBar.dmg" >"$W/log" 2>&1 || fail "compressing"
cp -f "$W/VibeyBar.dmg" "$OUT" 2>/dev/null || { OUT="$HOME/.devbar/VibeyBar.dmg"; cp -f "$W/VibeyBar.dmg" "$OUT" || fail "saving"; }
[ -n "$ZIP" ] && ditto -c -k --keepParent "$W/dmg/VibeyBar.app" "${OUT%.dmg}.zip"
echo; echo "Disk image: $OUT ($(du -h "$OUT" | cut -f1 | tr -d ' '))"
if [ "$1" = "--update" ]; then
  echo "Updating the app and your Touch Bar..."
  osascript -e 'quit app id "com.vibeybar.app"' >/dev/null 2>&1; sleep 1
  T=/Applications/VibeyBar.app
  rm -rf "$T.new"; ditto "$W/dmg/VibeyBar.app" "$T.new" && rm -rf "$T" && mv "$T.new" "$T" || { echo "Could not replace the app in Applications. Drag it in from the disk image instead."; open "$OUT"; exit 1; }
  L=0; [ -f "$HOME/Library/LaunchAgents/com.devbar.pro.plist" ] && L=1
  r=$(LOGIN=$L STATUS=0 HOOKS=0 bash "$T/Contents/Resources/payload/setup.sh" 2>&1); echo "$r" | grep '^[!?]' | cut -c2-
  if echo "$r" | grep -q '^@100'; then echo "Done. Your Touch Bar is running the new version."; echo "VibeyBar will now ask for one permission. Press Allow, then turn on Vibey Touch Bar."; else echo "The bar did not start. See ~/.devbar/devbar.log"; fi
  open "$T"
elif [ -z "$NOOPEN" ]; then open "$OUT"; fi
