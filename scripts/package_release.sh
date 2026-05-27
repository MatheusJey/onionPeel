#!/usr/bin/env zsh
set -euo pipefail

APP_NAME="OnionPeel"
BUNDLE_ID="com.onionpeel.app"
MIN_OS="13.0"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
VERSION_FILE="$ROOT_DIR/VERSION"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE_DIR="$DIST_DIR/${APP_NAME}.app"
DMG_STAGING_DIR="$DIST_DIR/dmg-staging"
CONTENTS_DIR="$APP_BUNDLE_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
INFO_PLIST="$CONTENTS_DIR/Info.plist"
LOGO_SVG="$ROOT_DIR/assets/onionpeel-logo.svg"
ICONSET_DIR="$DIST_DIR/${APP_NAME}.iconset"
ICON_PNG="$DIST_DIR/${APP_NAME}-icon-1024.png"
ICON_FILE="$RESOURCES_DIR/${APP_NAME}.icns"

SIGN_IDENTITY="${ONIONPEEL_SIGN_IDENTITY:--}"
SKIP_SIGN="false"
SKIP_TESTS="false"
CLEAN_DIST="true"

usage() {
  cat <<EOF
Package OnionPeel into versioned macOS artifacts (.zip and .dmg).

Usage:
  $(basename "$0") [options]

Options:
  --sign-identity <identity>   Codesign identity (default: ONIONPEEL_SIGN_IDENTITY or -)
  --skip-sign                  Skip codesigning
  --skip-tests                 Skip running swift test before packaging
  --no-clean                   Do not clean dist directory first
  --zip-only                   Generate only zip artifact
  --dmg-only                   Generate only dmg artifact
  -h, --help                   Show this help

Outputs:
  dist/${APP_NAME}-v<version>-macos.zip
  dist/${APP_NAME}-v<version>-macos.dmg

Note:
  Ad-hoc signing (-) often causes macOS Accessibility permission to be re-granted
  after reinstall/update. Use a stable signing identity to keep trust persistent.
EOF
}

CREATE_ZIP="true"
CREATE_DMG="true"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --sign-identity)
      SIGN_IDENTITY="$2"
      shift 2
      ;;
    --skip-sign)
      SKIP_SIGN="true"
      shift
      ;;
    --skip-tests)
      SKIP_TESTS="true"
      shift
      ;;
    --no-clean)
      CLEAN_DIST="false"
      shift
      ;;
    --zip-only)
      CREATE_ZIP="true"
      CREATE_DMG="false"
      shift
      ;;
    --dmg-only)
      CREATE_ZIP="false"
      CREATE_DMG="true"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage
      exit 1
      ;;
  esac
done

if [[ ! -f "$VERSION_FILE" ]]; then
  echo "Missing VERSION file at $VERSION_FILE" >&2
  exit 1
fi

VERSION="$(tr -d '[:space:]' < "$VERSION_FILE")"
if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "VERSION must use semver format (x.y.z). Current: $VERSION" >&2
  exit 1
fi

BUILD_NUMBER="1"
if git -C "$ROOT_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  COMMIT_COUNT="$(git -C "$ROOT_DIR" rev-list --count HEAD 2>/dev/null || echo "1")"
  BUILD_NUMBER="$COMMIT_COUNT"
fi

ZIP_NAME="${APP_NAME}-v${VERSION}-macos.zip"
ZIP_PATH="$DIST_DIR/$ZIP_NAME"
DMG_NAME="${APP_NAME}-v${VERSION}-macos.dmg"
DMG_PATH="$DIST_DIR/$DMG_NAME"

if [[ "$CLEAN_DIST" == "true" ]]; then
  rm -rf "$DIST_DIR"
fi
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

pushd "$ROOT_DIR" >/dev/null

if [[ "$SKIP_TESTS" == "false" ]]; then
  echo "Running tests..."
  swift test
fi

echo "Building release binary..."
swift build -c release

cp "$ROOT_DIR/.build/release/$APP_NAME" "$MACOS_DIR/$APP_NAME"
chmod +x "$MACOS_DIR/$APP_NAME"

if [[ -f "$LOGO_SVG" ]]; then
  echo "Creating app icon from $LOGO_SVG..."
  rm -rf "$ICONSET_DIR" "$ICON_PNG"
  mkdir -p "$ICONSET_DIR"

  qlmanage -t -s 1024 -o "$DIST_DIR" "$LOGO_SVG" >/dev/null 2>&1
  mv "$DIST_DIR/$(basename "$LOGO_SVG").png" "$ICON_PNG"

  sips -z 16 16 "$ICON_PNG" --out "$ICONSET_DIR/icon_16x16.png" >/dev/null
  sips -z 32 32 "$ICON_PNG" --out "$ICONSET_DIR/icon_16x16@2x.png" >/dev/null
  sips -z 32 32 "$ICON_PNG" --out "$ICONSET_DIR/icon_32x32.png" >/dev/null
  sips -z 64 64 "$ICON_PNG" --out "$ICONSET_DIR/icon_32x32@2x.png" >/dev/null
  sips -z 128 128 "$ICON_PNG" --out "$ICONSET_DIR/icon_128x128.png" >/dev/null
  sips -z 256 256 "$ICON_PNG" --out "$ICONSET_DIR/icon_128x128@2x.png" >/dev/null
  sips -z 256 256 "$ICON_PNG" --out "$ICONSET_DIR/icon_256x256.png" >/dev/null
  sips -z 512 512 "$ICON_PNG" --out "$ICONSET_DIR/icon_256x256@2x.png" >/dev/null
  sips -z 512 512 "$ICON_PNG" --out "$ICONSET_DIR/icon_512x512.png" >/dev/null
  sips -z 1024 1024 "$ICON_PNG" --out "$ICONSET_DIR/icon_512x512@2x.png" >/dev/null

  iconutil -c icns "$ICONSET_DIR" -o "$ICON_FILE"
  rm -rf "$ICONSET_DIR" "$ICON_PNG"
else
  echo "Warning: logo SVG not found at $LOGO_SVG; app icon will be omitted."
fi

cat > "$INFO_PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>${APP_NAME}</string>
  <key>CFBundleDisplayName</key><string>${APP_NAME}</string>
  <key>CFBundleIdentifier</key><string>${BUNDLE_ID}</string>
  <key>CFBundleVersion</key><string>${BUILD_NUMBER}</string>
  <key>CFBundleShortVersionString</key><string>${VERSION}</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleExecutable</key><string>${APP_NAME}</string>
  <key>CFBundleIconFile</key><string>${APP_NAME}</string>
  <key>LSMinimumSystemVersion</key><string>${MIN_OS}</string>
  <key>LSUIElement</key><true/>
</dict>
</plist>
EOF

if [[ "$SKIP_SIGN" == "false" ]]; then
  echo "Codesigning app with identity: $SIGN_IDENTITY"
  codesign --force --deep --sign "$SIGN_IDENTITY" "$APP_BUNDLE_DIR"
  if [[ "$SIGN_IDENTITY" == "-" ]]; then
    echo "Warning: ad-hoc signing may reset Accessibility permission after reinstall."
    echo "Hint: use --sign-identity \"Your Identity\" or set ONIONPEEL_SIGN_IDENTITY."
  fi
else
  echo "Skipping codesign"
fi

if [[ "$CREATE_ZIP" == "true" ]]; then
  echo "Creating zip: $ZIP_PATH"
  rm -f "$ZIP_PATH"
  ditto -c -k --sequesterRsrc --keepParent "$APP_BUNDLE_DIR" "$ZIP_PATH"
fi

if [[ "$CREATE_DMG" == "true" ]]; then
  echo "Creating dmg: $DMG_PATH"
  rm -f "$DMG_PATH"

  # Build a staging folder so the DMG opens with app + Applications shortcut.
  rm -rf "$DMG_STAGING_DIR"
  mkdir -p "$DMG_STAGING_DIR"
  cp -R "$APP_BUNDLE_DIR" "$DMG_STAGING_DIR/$APP_NAME.app"
  ln -s /Applications "$DMG_STAGING_DIR/Applications"

  hdiutil create -volname "$APP_NAME" -srcfolder "$DMG_STAGING_DIR" -ov -format UDZO "$DMG_PATH"

  rm -rf "$DMG_STAGING_DIR"
fi

popd >/dev/null

echo "Done"
echo "Version: $VERSION"
echo "Build: $BUILD_NUMBER"
if [[ "$CREATE_ZIP" == "true" ]]; then
  echo "Artifact: $ZIP_PATH"
fi
if [[ "$CREATE_DMG" == "true" ]]; then
  echo "Artifact: $DMG_PATH"
fi
