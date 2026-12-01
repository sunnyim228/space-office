#!/bin/bash
# Build "Space Office.app" (macOS 13+). Needs Xcode Command Line Tools (swiftc).
set -e
cd "$(dirname "$0")"
A="build/Space Office.app"
rm -rf "$A"; mkdir -p "$A/Contents/MacOS" "$A/Contents/Resources"
swiftc -O -o "$A/Contents/MacOS/SpaceOffice" SpaceOffice.swift -framework Cocoa -framework WebKit -framework UserNotifications -framework ServiceManagement
cp office.html hook.sh statusline.sh "$A/Contents/Resources/"
cat > "$A/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
 <key>CFBundleName</key><string>Space Office</string>
 <key>CFBundleDisplayName</key><string>Space Office</string>
 <key>CFBundleIdentifier</key><string>io.github.spaceoffice</string>
 <key>CFBundleExecutable</key><string>SpaceOffice</string>
 <key>CFBundlePackageType</key><string>APPL</string>
 <key>CFBundleShortVersionString</key><string>0.1.0</string>
 <key>CFBundleVersion</key><string>1</string>
 <key>LSMinimumSystemVersion</key><string>13.0</string>
 <key>LSUIElement</key><true/>
</dict></plist>
EOF
codesign --force --deep -s - "$A" >/dev/null 2>&1 || true
echo "✅ built: app/$A"
