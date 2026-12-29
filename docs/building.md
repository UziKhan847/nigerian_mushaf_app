# Building on another machine (Linux, Windows, Android)

The website is a project of its own: `../nigerian_mushaf_web` (see its README).

## Files git does NOT carry (but the app needs)

`docs/required_files.zip` has them all: `fonts/`, `assets/mushaf/`, `assets/verses.json`
and `assets/apk_icons/`. Git ignores it too, so move it by Syncthing or USB, and unzip
it in the project's folder:

```bash
unzip -o docs/required_files.zip                                    # Linux / macOS
```
```powershell
Expand-Archive docs\required_files.zip -DestinationPath . -Force   # Windows
```
Make it again after changing any of them:
```bash
rm -f docs/required_files.zip
zip -r docs/required_files.zip fonts assets/mushaf assets/verses.json assets/apk_icons
```

## A new version of the mushaf

From a package like `docs/nigerian_updated.zip` (with `N16_atlas.zip`, `N16_top_atlas.zip`
and `N16_proofing_desk.zip` in it):

```bash
mkdir -p /tmp/n16 && cd /tmp/n16 && unzip -o <project>/docs/nigerian_updated.zip
for z in N16_atlas N16_top_atlas N16_proofing_desk; do mkdir -p $z && unzip -o $z.zip -d $z; done
cd <project>
dart run tool/build_mushaf_assets.dart /tmp/n16    # both page designs -> assets/mushaf/
dart run tool/build_verses.dart /tmp/n16           # the Warsh text    -> assets/verses.json
flutter test
```
Both tools check what they made and stop if anything is off. If verse counts or juz starts
ever change, `test/search_test.dart` says so: update `lib/data/mushaf_index_data.dart`.
Then update the website: `npm run data` there.

`fonts/N8_5_ink.ttf` is made from `N8_5.ttf` by `python3 tool/ink_font.py`: the same font,
with its fixed-black parts taking the text's colour, so they show in dark mode.

## Windows

Build **on Windows**, with Flutter and **Visual Studio 2022** ("Desktop development with C++"):
```powershell
flutter build windows --release
```
The app is the whole folder `build\windows\x64\runner\Release\`; the `.exe` alone won't run.

## Linux AppImage

Needs `appimagetool` in `PATH`.
```bash
tool/build_appimage.sh        # -> build/NigerianMushaf-<version>-x86_64.AppImage
```
The window's icon is `linux/runner/resources/app_icon.png`, Windows' is
`windows/runner/resources/app_icon.ico`; for Android and iOS, change
`assets/apk_icons/app_launcher_icon.png` and run `dart run flutter_launcher_icons`.

## Android

```bash
flutter build apk --release   # -> build/app/outputs/flutter-apk/app-release.apk
```
