#!/bin/bash
# Build "Space Office.app" (macOS 13+). Needs Xcode Command Line Tools (swiftc).
# Pass --run to stop any existing SpaceOffice process and launch the fresh build.
set -e
cd "$(dirname "$0")"
A="build/Space Office.app"
rm -rf "$A"; mkdir -p "$A/Contents/MacOS" "$A/Contents/Resources"
swiftc -O -o "$A/Contents/MacOS/SpaceOffice" SpaceOffice.swift -framework Cocoa -framework WebKit -framework UserNotifications -framework ServiceManagement -framework Carbon
cp office.html three.min.js hook.sh statusline.sh "$A/Contents/Resources/"
chmod +x "$A/Contents/Resources/hook.sh" "$A/Contents/Resources/statusline.sh"
if [ -f AppIcon.png ]; then
  python3 - "$A/Contents/Resources/AppIcon.icns" <<'PY'
import os, struct, subprocess, sys, tempfile
out = sys.argv[1]
types = [(16,b"icp4"),(32,b"icp5"),(32,b"ic11"),(64,b"ic12"),(128,b"ic07"),(256,b"ic13"),(256,b"ic08"),(512,b"ic14"),(512,b"ic09"),(1024,b"ic10")]
chunks, cache = [], {}
with tempfile.TemporaryDirectory() as td:
    for sz, tag in types:
        if sz not in cache:
            p = os.path.join(td, f"{sz}.png")
            subprocess.run(["sips", "-z", str(sz), str(sz), "AppIcon.png", "--out", p], check=True, stdout=subprocess.DEVNULL)
            cache[sz] = open(p, "rb").read()
        d = cache[sz]
        chunks.append(tag + struct.pack(">I", len(d) + 8) + d)
body = b"".join(chunks)
open(out, "wb").write(b"icns" + struct.pack(">I", len(body) + 8) + body)
PY
fi
cat > "$A/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
 <key>CFBundleName</key><string>Space Office</string>
 <key>CFBundleDisplayName</key><string>Space Office</string>
 <key>CFBundleIdentifier</key><string>io.github.spaceoffice</string>
 <key>CFBundleExecutable</key><string>SpaceOffice</string>
 <key>CFBundleIconFile</key><string>AppIcon</string>
 <key>CFBundlePackageType</key><string>APPL</string>
 <key>CFBundleShortVersionString</key><string>0.4.1</string>
 <key>CFBundleVersion</key><string>8</string>
 <key>LSMinimumSystemVersion</key><string>13.0</string>
 <key>LSUIElement</key><true/>
</dict></plist>
EOF
codesign --force --deep -s - "$A" >/dev/null 2>&1 || true
echo "✅ built: app/$A"
if [ "$1" = "--run" ]; then
  pkill -x SpaceOffice 2>/dev/null || true
  sleep 0.3
  open "$A"
  echo "🚀 launched: app/$A (메뉴 막대 상단 궤도 아이콘을 확인하세요)"
elif pgrep -x SpaceOffice >/dev/null 2>&1; then
  echo "ℹ️  이미 실행 중인 SpaceOffice가 있습니다. 새 빌드로 바꾸려면: ./build.sh --run"
fi
