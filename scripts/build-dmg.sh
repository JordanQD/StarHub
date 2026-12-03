#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."

VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist)
OUT_DIR="$PWD/bundles"
WORK_DIR="$(mktemp -d /tmp/StarHubDMGBuild.XXXXXX)"
trap 'rm -rf "$WORK_DIR"' EXIT

mkdir -p "$OUT_DIR"

build_and_package() {
    local arch="$1"
    local label="$2"
    local derived="$WORK_DIR/derived-$arch"
    local stage="$WORK_DIR/stage-$arch"
    local dmg_path="$OUT_DIR/StarHub_v${VERSION}_${label}.dmg"

    echo "==> Building StarHub v${VERSION} (${arch})..."
    xcodebuild \
        -project StarHub.xcodeproj \
        -scheme StarHub \
        -configuration Release \
        -destination "generic/platform=macOS" \
        -derivedDataPath "$derived" \
        ARCHS="$arch" \
        ONLY_ACTIVE_ARCH=NO \
        CODE_SIGN_IDENTITY="-" \
        build -quiet

    local app="$derived/Build/Products/Release/StarHub.app"
    test -d "$app"

    echo "==> Verifying architecture and signature (${arch})..."
    lipo -info "$app/Contents/MacOS/StarHub"
    codesign --verify --deep --strict "$app"

    echo "==> Creating drag-and-drop DMG (${label})..."
    mkdir -p "$stage"
    cp -R "$app" "$stage/StarHub.app"
    ln -s /Applications "$stage/Applications"

    rm -f "$dmg_path"
    hdiutil create \
        -volname "StarHub ${VERSION}" \
        -srcfolder "$stage" \
        -ov \
        -format UDZO \
        -imagekey zlib-level=9 \
        "$dmg_path" >/dev/null

    echo "==> Ready: $dmg_path"
}

build_and_package "arm64" "arm64"
build_and_package "x86_64" "x64"

(
    cd "$OUT_DIR"
    shasum -a 256 "StarHub_v${VERSION}_arm64.dmg" "StarHub_v${VERSION}_x64.dmg" > SHA256SUMS
)

echo ""
echo "Done! Artifacts in $OUT_DIR:"
ls -lh "$OUT_DIR/StarHub_v${VERSION}_arm64.dmg" "$OUT_DIR/StarHub_v${VERSION}_x64.dmg" "$OUT_DIR/SHA256SUMS"
cat "$OUT_DIR/SHA256SUMS"
