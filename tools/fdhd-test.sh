#!/bin/sh
# SE FDHD ROM with both 800K GCR and 1.44MB MFM boot disks.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh SE FDHD.rom"}
disk=${2:-"$media/System Tools.img"}
hd=${3:-"$media/System 6.0.8 HD 1440K.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-fdhd.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" bb0cb4786e2e004b701dda9bec475598bc82a4f27eb7b11e6b78dfcee1434f71
check "$disk" 0ac4787916ee4dbe2193c2cd2cb720742b501c06b73e310806e96e6477a7e9e1
check "$hd" 6861a10e435b378c17fbbfb68502dca6ce563d874bf2a575b13e3f08cd9a6c9e
./target/bloodmac --model se-fdhd capture "$rom" 42000000 "$dir/nodisk"
check "$dir/nodisk.pbm" 5bebea7cb139a0696f26dd23985b7a1acf4e5a2f17d0858f210d45d55d9d72d5
./target/bloodmac --model se-fdhd disk "$rom" "$disk" 43000000 "$dir/finder"
check "$dir/finder.pbm" 74ab03fdc40fa5a8325dabac656c57d6984f2529745bc3ef933e3a3a311911d1
./target/bloodmac --model se-fdhd disk "$rom" "$hd" 65000000 "$dir/finder-hd"
check "$dir/finder-hd.pbm" 023600ae40b595a21144fe15748184ba8db398044d14a00727f8e003371094d9
echo "Verified SE FDHD no-disk prompt, 800K System 6.0.5 Finder and 1.44MB System 6.0.8 Finder"
