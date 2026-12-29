#!/bin/sh
# Macintosh Classic 512 KiB ROM with 800K GCR and 1.44MB MFM boot disks.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh Classic.rom"}
disk=${2:-"$media/System Tools.img"}
hd=${3:-"$media/System 6.0.8 HD 1440K.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-classic.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" c1c47260bacac2473e21849925fbfdf48e5ab584aaef7c6d54569d0cb6b41cce
check "$disk" 0ac4787916ee4dbe2193c2cd2cb720742b501c06b73e310806e96e6477a7e9e1
check "$hd" 6861a10e435b378c17fbbfb68502dca6ce563d874bf2a575b13e3f08cd9a6c9e
./target/bloodmac --model classic capture "$rom" 42000000 "$dir/nodisk"
check "$dir/nodisk.pbm" 5bebea7cb139a0696f26dd23985b7a1acf4e5a2f17d0858f210d45d55d9d72d5
./target/bloodmac --model classic disk "$rom" "$disk" 43000000 "$dir/finder"
check "$dir/finder.pbm" e7ea4fe46cb8b12cfd2b72058067a8450ba6f818110c70926dbdd6a65c9763b2
./target/bloodmac --model classic disk "$rom" "$hd" 65000000 "$dir/finder-hd"
check "$dir/finder-hd.pbm" 023600ae40b595a21144fe15748184ba8db398044d14a00727f8e003371094d9
echo "Verified Classic no-disk prompt, 800K System 6.0.5 Finder and 1.44MB System 6.0.8 Finder"
