#!/bin/zsh
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
APP="$HERE/Moa.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
/usr/bin/swiftc "$HERE/MoaApp.swift" -parse-as-library -o "$APP/Contents/MacOS/Moa" -module-cache-path "$HERE/work/swift-module-cache" -framework Cocoa -framework Carbon
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Moa</string><key>CFBundleIdentifier</key><string>local.moa.quickcapture</string><key>CFBundleName</key><string>모아</string><key>CFBundleDisplayName</key><string>모아</string><key>CFBundleShortVersionString</key><string>1.0</string><key>CFBundleVersion</key><string>26</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleIconFile</key><string>AppIcon.icns</string><key>NSPrincipalClass</key><string>NSApplication</string><key>LSMinimumSystemVersion</key><string>13.0</string><key>NSHighResolutionCapable</key><true/>
<key>NSAppleEventsUsageDescription</key><string>사용자가 선택한 메모를 macOS 메모 앱에 새 메모로 보내기 위해 필요합니다.</string>
</dict></plist>
PLIST
cp "$HERE/MoaXcode/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
printf 'APPL????' > "$APP/Contents/PkgInfo"
/usr/bin/codesign --force --deep --sign - --timestamp=none "$APP"
echo "모아 Mac 앱을 만들었습니다: $APP"
