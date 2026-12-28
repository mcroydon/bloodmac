#!/bin/sh
# Requires a graphical desktop. Opens and closes a native Blood window.
set -eu
media="$HOME/Library/Caches/bloodmac"
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-ui.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
./target/bloodmac --model "${BLOODMAC_MODEL:-plus}" ui-test "${1:-$media/plus-v3.rom}" "${2:-$media/System Tools.img}" "$dir/typed.pbm"
hash=$(shasum -a 256 < "$dir/typed.pbm")
expected=3cb3bc6bade4e66ae0551c102470b115707d60028b1616ec6cdc1429306f65c9
message='Verified boot-disk double-click, TeachText launch and keyboard entry'
if [ "${BLOODMAC_MODEL:-plus}" = 128k ]; then
    expected=3334df0fcd178e461fb39f9484372804b452a2b7588c88addc54bab551a447f7
    message='Verified System Disk double-click, folder selection and guest key press/release'
fi
if [ "${hash%% *}" != "$expected" ]; then
    echo "Unexpected guest screen: $hash" >&2
    exit 1
fi
echo "$message"
