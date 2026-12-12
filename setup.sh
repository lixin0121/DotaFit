#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
root="$HOME/Library/Application Support/DotaFit"
agents="$HOME/Library/LaunchAgents"
domain="gui/$(id -u)"
action=${1:-build}
case "$action" in
 build|install|uninstall) ;;
 *) echo "Usage: bash setup.sh build|install|uninstall"; exit 2 ;;
esac
if [[ "$action" != build ]]; then
 if pgrep -f 'com.tencent.macexe.com.steampowered.steam.570.app/Contents/MacOS/' >/dev/null; then
   echo "Quit Dota 2 first."; exit 1
 fi
fi
for name in DotaFit DotaQuiet; do
 label=local.xin.dota-fit
 source=src/DotaFit.m
 if [[ "$name" == DotaQuiet ]]; then label=local.xin.dota-quiet; source=src/quiet.m; fi
 plist="$agents/$label.plist"
 if [[ "$action" == uninstall ]]; then
   launchctl bootout "$domain/$label" 2>/dev/null || true
   rm -f "$plist"
   rm -rf "$root/$name.app"
   continue
 fi
 app="build/$name.app"
 mkdir -p "$app/Contents/MacOS"
 cat > "$app/Contents/Info.plist" <<PLIST
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.xin.$name</string>
<key>CFBundleExecutable</key><string>$name</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
 xcrun clang -fobjc-arc -O2 "$source" -framework Cocoa -framework CoreGraphics -o "$app/Contents/MacOS/$name"
 codesign -fs - "$app"
 codesign --verify "$app"
 if [[ "$action" == install ]]; then
   mkdir -p "$root" "$agents"
   launchctl bootout "$domain/$label" 2>/dev/null || true
   ditto "$app" "$root/$name.app"
   plutil -create xml1 "$plist"
   plutil -insert Label -string "$label" "$plist"
   plutil -insert ProgramArguments -array "$plist"
   plutil -insert ProgramArguments.0 -string "$root/$name.app/Contents/MacOS/$name" "$plist"
   plutil -insert RunAtLoad -bool YES "$plist"
   plutil -lint "$plist"
   launchctl bootstrap "$domain" "$plist"
 fi
done
