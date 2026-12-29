#!/usr/bin/env bash
# Builds a Linux AppImage of the Nigerian Mushaf app.
#
#   tool/build_appimage.sh
#
# Needs: flutter, appimagetool (https://github.com/AppImage/appimagetool),
# and the generated assets (assets/mushaf, assets/verses.json,
# fonts/) — see docs/building.md.
# Output: build/NigerianMushaf-<version>-x86_64.AppImage
set -euo pipefail
cd "$(dirname "$0")/.."

APP=nigerian_mushaf_app            # binary name (linux/CMakeLists.txt)
# GTK window class = APPLICATION_ID in linux/CMakeLists.txt.
WM_CLASS=$(grep -m1 'set(APPLICATION_ID' linux/CMakeLists.txt | sed -E 's/.*"(.*)".*/\1/')
NAME="Nigerian Mushaf"
ICON_ID=nigerian-mushaf
VERSION=$(grep -m1 '^version:' pubspec.yaml | awk '{print $2}' | cut -d+ -f1)
APPDIR=build/appimage/NigerianMushaf.AppDir
OUT="build/NigerianMushaf-${VERSION}-x86_64.AppImage"

command -v appimagetool >/dev/null || { echo "appimagetool not found in PATH"; exit 1; }
[ -f assets/mushaf/top/sprites.bin ] || { echo "assets/mushaf missing — see docs/building.md"; exit 1; }

echo "▸ flutter build linux --release"
flutter build linux --release

echo "▸ assembling $APPDIR"
rm -rf "$APPDIR"
mkdir -p "$APPDIR/usr/share/icons/hicolor/256x256/apps" "$APPDIR/usr/share/applications"
# The Flutter bundle (executable + data/ + lib/) lives at the AppDir root.
cp -r build/linux/x64/release/bundle/. "$APPDIR/"

# Icon: AppImage root icon, .DirIcon (file managers) and hicolor theme copy.
cp linux/runner/resources/app_icon.png "$APPDIR/$ICON_ID.png"
cp linux/runner/resources/app_icon.png "$APPDIR/usr/share/icons/hicolor/256x256/apps/$ICON_ID.png"
ln -sf "$ICON_ID.png" "$APPDIR/.DirIcon"

# StartupWMClass matches the GTK window class, so desktops that install
# the .desktop file (AppImageLauncher, Gear Lever…) group the window under
# this icon. The window also sets its own icon, so it shows either way.
cat > "$APPDIR/$ICON_ID.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=$NAME
GenericName=Quran reader
Comment=Read the Nigerian Mushaf
Exec=$APP
Icon=$ICON_ID
Terminal=false
Categories=Education;Literature;
Keywords=Quran;Mushaf;Koran;Warsh;
StartupWMClass=$WM_CLASS
DESKTOP
cp "$APPDIR/$ICON_ID.desktop" "$APPDIR/usr/share/applications/"

cat > "$APPDIR/AppRun" <<'APPRUN'
#!/bin/sh
HERE="$(dirname "$(readlink -f "$0")")"
exec "$HERE/nigerian_mushaf_app" "$@"
APPRUN
chmod +x "$APPDIR/AppRun"

echo "▸ appimagetool"
rm -f "$OUT"
ARCH=x86_64 appimagetool --no-appstream "$APPDIR" "$OUT"
chmod +x "$OUT"
echo "✓ $OUT ($(du -h "$OUT" | cut -f1))"
