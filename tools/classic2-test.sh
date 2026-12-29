#!/bin/sh
# Macintosh Classic II boot regressions with unmodified 512 KiB ROM and Egret ADB.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh Classic II.rom"}
disk=${2:-"$media/System 6.0.8 HD 1440K.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-classic2.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" 5e27acb45173a87e9dfd2c2a411f7cf521ff3cc8bfab083963cf4757d6ca289c
check "$disk" 6861a10e435b378c17fbbfb68502dca6ce563d874bf2a575b13e3f08cd9a6c9e
./target/bloodmac classic2-probe "$rom" 65000000 "$dir/nodisk.pbm"
check "$dir/nodisk.pbm" 2465d15742d6fc86c00270b8645912037d5799322ed916aa3fd1216bc931bfac
./target/bloodmac classic2-probe "$rom" 160000000 "$dir/sys608.pbm" "$disk"
check "$dir/sys608.pbm" b13ed6c8166fcdfee574356f6a4ebfc672bb973f0249b081ba500570002cdd9e
echo 'Verified Classic II no-disk prompt and 1.44MB System 6.0.8 startup-disk model check'
