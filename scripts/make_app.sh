#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
APP_NAME="Image Sync"
BUNDLE="$PROJECT_DIR/$APP_NAME.app"
INSTALL=false
for arg in "$@"; do
    [[ "$arg" == "--install" ]] && INSTALL=true
done

echo "Building release binary..."
cd "$PROJECT_DIR"
swift build -c release

BINARY="$PROJECT_DIR/.build/arm64-apple-macosx/release/image-sync"

echo "Assembling $APP_NAME.app..."
rm -rf "$BUNDLE"
mkdir -p "$BUNDLE/Contents/MacOS"
mkdir -p "$BUNDLE/Contents/Resources"

# Binary
cp "$BINARY" "$BUNDLE/Contents/MacOS/image-sync"

# App icon
cp "$SCRIPT_DIR/AppIcon.icns" "$BUNDLE/Contents/Resources/AppIcon.icns"

# Info.plist
cat > "$BUNDLE/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>image-sync</string>
    <key>CFBundleIdentifier</key>
    <string>com.kkoon.image-sync</string>
    <key>CFBundleName</key>
    <string>Image Sync</string>
    <key>CFBundleDisplayName</key>
    <string>Image Sync</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIconName</key>
    <string>AppIcon</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
EOF

# Ad-hoc code sign so macOS will run it
codesign --force --deep --sign - "$BUNDLE"

echo "Done: $BUNDLE"

if $INSTALL; then
    INSTALL_DEST="/Applications/$APP_NAME.app"
    echo "Installing to $INSTALL_DEST..."
    rm -rf "$INSTALL_DEST"
    cp -R "$BUNDLE" "$INSTALL_DEST"
    echo "Installed: $INSTALL_DEST"
fi
