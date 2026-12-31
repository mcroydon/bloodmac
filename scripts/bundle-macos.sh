#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

SKIP_BUILD=0
MAKE_ZIP=0
MAKE_DMG=0
OUT_DIR="target"
SIGN_IDENTITY="${BLOODMAC_SIGN_IDENTITY:--}"
NOTARY_PROFILE="${BLOODMAC_NOTARY_PROFILE:-}"

while [ $# -gt 0 ]; do
    case "$1" in
        --skip-build) SKIP_BUILD=1 ;;
        --zip) MAKE_ZIP=1 ;;
        --dmg) MAKE_DMG=1 ;;
        --out-dir)
            shift
            OUT_DIR="${1:?missing value for --out-dir}"
            ;;
        --sign)
            shift
            SIGN_IDENTITY="${1:?missing value for --sign}"
            ;;
        --notarize)
            shift
            NOTARY_PROFILE="${1:?missing value for --notarize}"
            ;;
        --help|-h)
            echo "usage: sh scripts/bundle-macos.sh [--skip-build] [--zip] [--dmg] [--out-dir DIR] [--sign IDENTITY] [--notarize PROFILE]"
            exit 0
            ;;
        *)
            echo "unknown option: $1" >&2
            exit 2
            ;;
    esac
    shift
done

if [ -n "$NOTARY_PROFILE" ] && [ "$SIGN_IDENTITY" = "-" ]; then
    echo "error: --notarize requires a Developer ID signing identity (--sign or BLOODMAC_SIGN_IDENTITY)" >&2
    exit 2
fi

VERSION=$(sed -n 's/^[[:space:]]*version:[[:space:]]*"\([^"]*\)".*/\1/p' app/package.blood | head -n 1)
if [ -z "$VERSION" ]; then
    echo "error: could not determine version from app/package.blood" >&2
    exit 1
fi

if [ "$SKIP_BUILD" -eq 0 ]; then
    sh scripts/build.sh
fi

if [ ! -x target/bloodmac ]; then
    echo "error: target/bloodmac not found (run sh scripts/build.sh first)" >&2
    exit 1
fi

mkdir -p "$OUT_DIR"
APP="$OUT_DIR/Bloodmac.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp target/bloodmac "$APP/Contents/MacOS/Bloodmac"
chmod 755 "$APP/Contents/MacOS/Bloodmac"

python3 scripts/make-icon.py "$APP/Contents/Resources/Bloodmac.icns"

cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleDevelopmentRegion</key>
	<string>en</string>
	<key>CFBundleDisplayName</key>
	<string>Bloodmac</string>
	<key>CFBundleDocumentTypes</key>
	<array>
		<dict>
			<key>CFBundleTypeName</key>
			<string>Classic Macintosh ROM Image</string>
			<key>CFBundleTypeRole</key>
			<string>Viewer</string>
			<key>LSHandlerRank</key>
			<string>Alternate</string>
			<key>LSItemContentTypes</key>
			<array>
				<string>org.bloodmac.rom</string>
			</array>
		</dict>
		<dict>
			<key>CFBundleTypeName</key>
			<string>Classic Macintosh Disk Image</string>
			<key>CFBundleTypeRole</key>
			<string>Editor</string>
			<key>LSHandlerRank</key>
			<string>Alternate</string>
			<key>LSItemContentTypes</key>
			<array>
				<string>org.bloodmac.disk-image</string>
			</array>
		</dict>
		<dict>
			<key>CFBundleTypeName</key>
			<string>Classic Macintosh CD-ROM Image</string>
			<key>CFBundleTypeRole</key>
			<string>Viewer</string>
			<key>LSHandlerRank</key>
			<string>Alternate</string>
			<key>LSItemContentTypes</key>
			<array>
				<string>org.bloodmac.cdrom-image</string>
			</array>
		</dict>
	</array>
	<key>CFBundleExecutable</key>
	<string>Bloodmac</string>
	<key>CFBundleIconFile</key>
	<string>Bloodmac</string>
	<key>CFBundleIdentifier</key>
	<string>org.bloodmac.Bloodmac</string>
	<key>CFBundleInfoDictionaryVersion</key>
	<string>6.0</string>
	<key>CFBundleName</key>
	<string>Bloodmac</string>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>CFBundleShortVersionString</key>
	<string>${VERSION}</string>
	<key>CFBundleVersion</key>
	<string>${VERSION}</string>
	<key>LSApplicationCategoryType</key>
	<string>public.app-category.utilities</string>
	<key>LSMinimumSystemVersion</key>
	<string>15.0</string>
	<key>NSHighResolutionCapable</key>
	<true/>
	<key>NSHumanReadableCopyright</key>
	<string>MIT License — Bloodmac Contributors</string>
	<key>NSSupportsAutomaticGraphicsSwitching</key>
	<true/>
	<key>UTImportedTypeDeclarations</key>
	<array>
		<dict>
			<key>UTTypeConformsTo</key>
			<array>
				<string>public.data</string>
			</array>
			<key>UTTypeDescription</key>
			<string>Classic Macintosh ROM Image</string>
			<key>UTTypeIdentifier</key>
			<string>org.bloodmac.rom</string>
			<key>UTTypeTagSpecification</key>
			<dict>
				<key>public.filename-extension</key>
				<array>
					<string>rom</string>
				</array>
			</dict>
		</dict>
		<dict>
			<key>UTTypeConformsTo</key>
			<array>
				<string>public.disk-image</string>
			</array>
			<key>UTTypeDescription</key>
			<string>Classic Macintosh Disk Image</string>
			<key>UTTypeIdentifier</key>
			<string>org.bloodmac.disk-image</string>
			<key>UTTypeTagSpecification</key>
			<dict>
				<key>public.filename-extension</key>
				<array>
					<string>dsk</string>
					<string>img</string>
					<string>image</string>
					<string>hfv</string>
					<string>hda</string>
				</array>
			</dict>
		</dict>
		<dict>
			<key>UTTypeConformsTo</key>
			<array>
				<string>public.optical-storage-media</string>
			</array>
			<key>UTTypeDescription</key>
			<string>Classic Macintosh CD-ROM Image</string>
			<key>UTTypeIdentifier</key>
			<string>org.bloodmac.cdrom-image</string>
			<key>UTTypeTagSpecification</key>
			<dict>
				<key>public.filename-extension</key>
				<array>
					<string>iso</string>
					<string>toast</string>
					<string>cdr</string>
				</array>
			</dict>
		</dict>
	</array>
</dict>
</plist>
EOF

/usr/bin/plutil -lint "$APP/Contents/Info.plist" >/dev/null
if [ "$SIGN_IDENTITY" = "-" ]; then
    /usr/bin/codesign --force --deep --sign - "$APP"
else
    /usr/bin/codesign --force --deep --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP"
fi
/usr/bin/codesign --verify --deep --strict --verbose=2 "$APP"
echo "Built $APP (Bloodmac $VERSION, identity: $SIGN_IDENTITY)"

if [ -n "$NOTARY_PROFILE" ]; then
    NOTARY_ZIP=$(mktemp "${TMPDIR:-/tmp}/bloodmac-notary.XXXXXXXX.zip")
    rm -f "$NOTARY_ZIP"
    trap 'rm -f "$NOTARY_ZIP"' EXIT
    /usr/bin/ditto -c -k --sequesterRsrc --keepParent "$APP" "$NOTARY_ZIP"
    echo "Submitting $APP for Apple notarization (profile: $NOTARY_PROFILE)..."
    /usr/bin/xcrun notarytool submit "$NOTARY_ZIP" --keychain-profile "$NOTARY_PROFILE" --wait
    rm -f "$NOTARY_ZIP"
    trap - EXIT
    /usr/bin/xcrun stapler staple "$APP"
    /usr/bin/xcrun stapler validate "$APP"
    /usr/sbin/spctl --assess --type execute --verbose=4 "$APP"
fi

if [ "$MAKE_ZIP" -eq 1 ]; then
    ZIP="$OUT_DIR/Bloodmac-${VERSION}-macos-arm64.zip"
    rm -f "$ZIP" "$ZIP.sha256"
    /usr/bin/ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"
    (cd "$OUT_DIR" && /usr/bin/shasum -a 256 "$(basename "$ZIP")" > "$(basename "$ZIP").sha256")
    echo "Packaged $ZIP"
fi

if [ "$MAKE_DMG" -eq 1 ]; then
    DMG="$OUT_DIR/Bloodmac-${VERSION}-macos-arm64.dmg"
    rm -f "$DMG" "$DMG.sha256"
    STAGE=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-dmg.XXXXXXXX")
    RAW_DMG="${STAGE}.raw.dmg"
    trap 'rm -rf "$STAGE" "$RAW_DMG"' EXIT
    /usr/bin/ditto "$APP" "$STAGE/Bloodmac.app"
    ln -s /Applications "$STAGE/Applications"
    /usr/bin/hdiutil makehybrid \
        -hfs \
        -hfs-volume-name "Bloodmac ${VERSION}" \
        -o "$RAW_DMG" \
        "$STAGE" >/dev/null
    /usr/bin/hdiutil convert \
        "$RAW_DMG" \
        -format UDZO \
        -ov \
        -o "$DMG" >/dev/null
    rm -rf "$STAGE" "$RAW_DMG"
    trap - EXIT
    if [ "$SIGN_IDENTITY" != "-" ]; then
        /usr/bin/codesign --force --timestamp --sign "$SIGN_IDENTITY" "$DMG"
        /usr/bin/codesign --verify --verbose=2 "$DMG"
    fi
    if [ -n "$NOTARY_PROFILE" ]; then
        echo "Submitting $DMG for Apple notarization (profile: $NOTARY_PROFILE)..."
        /usr/bin/xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
        /usr/bin/xcrun stapler staple "$DMG"
        /usr/bin/xcrun stapler validate "$DMG"
        /usr/sbin/spctl --assess --type open --context context:primary-signature --verbose=4 "$DMG"
    fi
    (cd "$OUT_DIR" && /usr/bin/shasum -a 256 "$(basename "$DMG")" > "$(basename "$DMG").sha256")
    echo "Packaged $DMG"
fi
