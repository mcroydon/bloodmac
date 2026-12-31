#!/bin/sh
# Build, Developer ID sign, notarize, staple, and upload Bloodmac macOS release assets.
# One-time notarization keychain setup:
#   xcrun notarytool store-credentials "bloodmac-notary" \
#     --apple-id "you@example.com" --team-id "TEAMID" --password "app-specific-password"
set -eu
cd "$(dirname "$0")/.."

SIGN_IDENTITY="${BLOODMAC_SIGN_IDENTITY:-}"
NOTARY_PROFILE="${BLOODMAC_NOTARY_PROFILE:-bloodmac-notary}"
SKIP_TESTS=0
SKIP_UPLOAD=0
NO_NOTARIZE=0

while [ $# -gt 0 ]; do
    case "$1" in
        --sign)
            shift
            SIGN_IDENTITY="${1:?missing value for --sign}"
            ;;
        --notary-profile)
            shift
            NOTARY_PROFILE="${1:?missing value for --notary-profile}"
            ;;
        --no-notarize) NO_NOTARIZE=1 ;;
        --skip-tests) SKIP_TESTS=1 ;;
        --no-upload) SKIP_UPLOAD=1 ;;
        --help|-h)
            echo "usage: sh scripts/release-macos.sh [--sign IDENTITY] [--notary-profile PROFILE] [--no-notarize] [--skip-tests] [--no-upload]"
            exit 0
            ;;
        *)
            echo "unknown option: $1" >&2
            exit 2
            ;;
    esac
    shift
done

VERSION=$(sed -n 's/^[[:space:]]*version:[[:space:]]*"\([^"]*\)".*/\1/p' app/package.blood | head -n 1)
if [ -z "$VERSION" ]; then
    echo "error: could not determine version from app/package.blood" >&2
    exit 1
fi
TAG="v${VERSION}"

if [ -z "$SIGN_IDENTITY" ]; then
    SIGN_IDENTITY=$(/usr/bin/security find-identity -v -p codesigning | sed -n 's/.*"Developer ID Application: \([^"]*\)".*/Developer ID Application: \1/p' | head -n 1)
    if [ -z "$SIGN_IDENTITY" ]; then
        echo "error: no 'Developer ID Application' certificate found in keychain (pass --sign or set BLOODMAC_SIGN_IDENTITY)" >&2
        exit 1
    fi
fi

echo "Preparing signed macOS release for Bloodmac ${VERSION} (${TAG})"
echo "  Signing identity: ${SIGN_IDENTITY}"
if [ "$NO_NOTARIZE" -eq 0 ]; then
    echo "  Notary profile:   ${NOTARY_PROFILE}"
else
    echo "  Notary profile:   DISABLED (--no-notarize)"
fi

python3 scripts/source.py --archive

if [ "$SKIP_TESTS" -eq 0 ]; then
    blood --frozen check
    blood --frozen lint --dead
    blood --frozen test --release
fi

sh scripts/build.sh
ACTUAL_VER=$(./target/bloodmac --version)
if [ "$ACTUAL_VER" != "bloodmac ${VERSION}" ]; then
    echo "error: version mismatch: binary reports '${ACTUAL_VER}', expected 'bloodmac ${VERSION}'" >&2
    exit 1
fi

if [ "$NO_NOTARIZE" -eq 0 ]; then
    sh scripts/bundle-macos.sh --skip-build --zip --dmg --sign "$SIGN_IDENTITY" --notarize "$NOTARY_PROFILE"
else
    sh scripts/bundle-macos.sh --skip-build --zip --dmg --sign "$SIGN_IDENTITY"
fi

if [ "$SKIP_UPLOAD" -eq 1 ]; then
    echo "Skipping GitHub Release upload (--no-upload). Artifacts are in target/."
    exit 0
fi

DMG="target/Bloodmac-${VERSION}-macos-arm64.dmg"
ZIP="target/Bloodmac-${VERSION}-macos-arm64.zip"
SRC="target/bloodmac-${VERSION}-source.tar.gz"

if gh release view "$TAG" >/dev/null 2>&1; then
    gh release upload "$TAG" \
        "$DMG" "${DMG}.sha256" \
        "$ZIP" "${ZIP}.sha256" \
        "$SRC" "${SRC}.sha256" \
        --clobber
else
    gh release create "$TAG" \
        "$DMG" "${DMG}.sha256" \
        "$ZIP" "${ZIP}.sha256" \
        "$SRC" "${SRC}.sha256" \
        --title "Bloodmac ${VERSION}" \
        --generate-notes
fi

echo "Published signed Bloodmac ${VERSION} release assets to ${TAG}!"
