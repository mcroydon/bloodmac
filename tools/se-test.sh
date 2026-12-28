#!/bin/sh
# Unmodified SE ROM and raw 800K disk; keep captures outside the checkout.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh SE.rom"}
disk=${2:-"$media/System Tools.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-se.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" 0dea05180e66fddb5f5577c89418de31b97e2d9dc6affe84871b031df8245487
check "$disk" 0ac4787916ee4dbe2193c2cd2cb720742b501c06b73e310806e96e6477a7e9e1
./target/bloodmac --model se capture "$rom" 40000000 "$dir/nodisk"
check "$dir/nodisk.pbm" 5bebea7cb139a0696f26dd23985b7a1acf4e5a2f17d0858f210d45d55d9d72d5
./target/bloodmac --model se disk "$rom" "$disk" 40000000 "$dir/finder"
check "$dir/finder.pbm" d3d30e6cf5a58697959ad303f398db4a046a7051758e0cbec7b1a85b201a6e5e
echo "Verified SE no-disk prompt and System 6.0.5 Finder"
