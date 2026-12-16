#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
agents="$HOME/Library/LaunchAgents"
domain="gui/$(id -u)"
action=${1:-build}
usage() {
 cat <<USAGE
Usage: bash setup.sh <command>
  build                 Build MacGameNoNotch and DotaQuiet into build/
  install               Build; put MacGameNoNotch.app in /Applications, start both at login
  uninstall             Remove both
  wine-retina [PREFIX]  Turn on Retina (HiDPI) mode in a Wine prefix
                        (default: 腾讯应用宝's engine; also CrossOver/Whisky bottles, ~/.wine)
  dota                  Example: wine-retina + Dota 2 borderless window at 16:10
USAGE
}
case "$action" in
 build|install|uninstall|wine-retina|dota) ;;
 *) usage; exit 2 ;;
esac

tencent_prefix="$HOME/Library/Application Support/com.tencent.yybmac.wine.engine/wine"
stamp=$(date +%Y%m%d-%H%M%S)

# Wine's Mac driver treats Windows pixels as macOS points unless RetinaMode is
# on, so games render at half resolution and get stretched (blurry).
wine_retina() {
 local prefix=$1
 [[ -f "$prefix/user.reg" ]] || { echo "Not a Wine prefix (no user.reg): $prefix"; exit 1; }
 if pgrep -x wineserver >/dev/null || pgrep -f '/wineserver' >/dev/null; then
   echo "Quit every Windows app/game, Steam and the Wine launcher (腾讯应用宝, CrossOver, Whisky…) first:"
   echo "wineserver is running and would overwrite the registry on exit."
   exit 1
 fi
 cp "$prefix/user.reg" "$prefix/user.reg.backup-$stamp"
 python3 -I - "$prefix/user.reg" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8", errors="surrogateescape").read()
key = "[Software\\\\Wine\\\\Mac Driver]"
if key not in s:
    s = s.rstrip("\n") + "\n\n" + key + "\n"
i = s.index(key)
j = s.find("\n\n", i)
j = len(s) if j < 0 else j
block = s[i:j]
if '"RetinaMode"="y"' not in block:
    lines = [l for l in block.split("\n") if not l.startswith('"RetinaMode"=')]
    s = s[:i] + "\n".join(lines + ['"RetinaMode"="y"']) + s[j:]
open(p, "w", encoding="utf-8", errors="surrogateescape").write(s)
PY
 echo "RetinaMode on in $prefix (backup: user.reg.backup-$stamp)"
}

if [[ "$action" == wine-retina ]]; then
 wine_retina "${2:-$tencent_prefix}"
 exit 0
fi

# Example for one game: Dota 2 (Steam inside 腾讯应用宝) as a borderless window
# at the point-to-point 16:10 size: panel width x width*10/16, e.g. 3024 x 1890 on a
# 14-inch MacBook Pro (MacGameNoNotch's automatic target, 1512 x 945 HiDPI).
if [[ "$action" == dota ]]; then
 prefix=${WINEPREFIX:-$tencent_prefix}
 wine_retina "$prefix"
 native=$(system_profiler SPDisplaysDataType 2>/dev/null | awk '/Resolution:/ {print $2; exit}')
 w=${DOTA_WIDTH:-${native:-3024}}; h=$(( w * 10 / 16 ))
 found=0
 while IFS= read -r -d '' video; do
   found=1
   cp "$video" "$video.backup-$stamp"
   sed -i '' -E \
     -e 's/("setting\.fullscreen"[[:space:]]+)"[0-9]+"/\1"0"/' \
     -e 's/("setting\.nowindowborder"[[:space:]]+)"[0-9]+"/\1"1"/' \
     -e "s/(\"setting\.defaultres\"[[:space:]]+)\"[0-9]+\"/\1\"$w\"/" \
     -e "s/(\"setting\.defaultresheight\"[[:space:]]+)\"[0-9]+\"/\1\"$h\"/" \
     "$video"
   echo "Dota 2 borderless ${w}x${h}: $video"
 done < <(find "$prefix/drive_c/Program Files (x86)/Steam/userdata" -path '*/570/local/cfg/video.txt' -print0 2>/dev/null)
 [[ $found == 1 ]] || echo "No Dota 2 video.txt yet: launch Dota 2 once, quit, then run this again."
 exit 0
fi

# Migrate from the old DotaFit layout: stop its agents and move its folder
# (~/Library/Application Support/DotaFit) to the Trash.
if [[ "$action" != build ]]; then
 launchctl bootout "$domain/local.xin.dota-fit" 2>/dev/null || true
 rm -f "$agents/local.xin.dota-fit.plist"
 old="$HOME/Library/Application Support/DotaFit"
 if [[ -d "$old" ]]; then
   launchctl bootout "$domain/local.xin.dota-quiet" 2>/dev/null || true
   mv "$old" "$HOME/.Trash/DotaFit-$stamp"
 fi
fi

version=1.1
# MacGameNoNotch is a normal app in /Applications (Launchpad, Spotlight, Finder);
# DotaQuiet is a hidden helper next to its data.
for name in MacGameNoNotch DotaQuiet; do
 if [[ "$name" == MacGameNoNotch ]]; then
   label=local.xin.macgamenonotch; source=src/MacGameNoNotch.m; dest="/Applications/$name.app"
 else
   label=local.xin.dota-quiet; source=src/quiet.m; dest="$HOME/Library/Application Support/MacGameNoNotch/$name.app"
 fi
 old_copy="$HOME/Library/Application Support/MacGameNoNotch/MacGameNoNotch.app"   # before 1.1
 plist="$agents/$label.plist"
 if [[ "$action" == uninstall ]]; then
   launchctl bootout "$domain/$label" 2>/dev/null || true
   rm -f "$plist"
   rm -rf "$dest" "$old_copy"
   continue
 fi
 app="build/$name.app"
 rm -rf "$app"
 mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
 cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.xin.$name</string>
<key>CFBundleName</key><string>$name</string>
<key>CFBundleDisplayName</key><string>$name</string>
<key>CFBundleExecutable</key><string>$name</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>CFBundleVersion</key><string>$version</string>
<key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
<key>LSMinimumSystemVersion</key><string>12.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
 xcrun clang -fobjc-arc -O2 "$source" -framework Cocoa -framework Carbon -framework CoreGraphics \
   -framework UniformTypeIdentifiers -o "$app/Contents/MacOS/$name"
 if [[ "$name" == MacGameNoNotch ]]; then
   rm -rf build/icon build/AppIcon.iconset
   xcrun clang -fobjc-arc -O2 src/icon.m -framework Cocoa -o build/icon
   build/icon build/AppIcon.iconset
   iconutil -c icns build/AppIcon.iconset -o "$app/Contents/Resources/AppIcon.icns"
 fi
 codesign -fs - "$app"
 codesign --verify "$app"
 if [[ "$action" == install ]]; then
   mkdir -p "$(dirname "$dest")" "$agents"
   launchctl bootout "$domain/$label" 2>/dev/null || true
   for _ in 1 2 3 4 5 6 7 8 9 10; do launchctl print "$domain/$label" >/dev/null 2>&1 || break; sleep 0.5; done
   pkill -x "$name" 2>/dev/null || true   # a copy opened from Finder
   [[ "$name" == MacGameNoNotch ]] && rm -rf "$old_copy"
   rm -rf "$dest"
   ditto "$app" "$dest"
   [[ "$name" == MacGameNoNotch ]] && /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$dest"
   rm -f "$plist"
   plutil -create xml1 "$plist"
   plutil -insert Label -string "$label" "$plist"
   plutil -insert ProgramArguments -array "$plist"
   plutil -insert ProgramArguments.0 -string "$dest/Contents/MacOS/$name" "$plist"
   plutil -insert RunAtLoad -bool YES "$plist"
   if [[ "$name" == MacGameNoNotch ]]; then
     # Relaunch after a crash, but not after "退出" from the menu.
     plutil -insert KeepAlive -json '{"SuccessfulExit":false}' "$plist"
     plutil -insert LimitLoadToSessionType -string Aqua "$plist"
     plutil -insert ThrottleInterval -integer 30 "$plist"
   fi
   plutil -lint "$plist"
   launchctl bootstrap "$domain" "$plist"
   echo "Installed $dest"
 fi
done
