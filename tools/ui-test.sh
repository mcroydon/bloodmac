#!/bin/sh
# Requires a graphical desktop. Opens and closes a native Blood window.
set -eu
media="$HOME/Library/Caches/bloodmac"
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-ui.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
./target/bloodmac ui-test "${1:-$media/plus-v3.rom}" "${2:-$media/System Tools.img}" "$dir/typed.pbm"
hash=$(shasum -a 256 < "$dir/typed.pbm")
if [ "${hash%% *}" != 3cb3bc6bade4e66ae0551c102470b115707d60028b1616ec6cdc1429306f65c9 ]; then
    echo "Unexpected TeachText screen: $hash" >&2
    exit 1
fi
echo 'Verified System Tools double-click, TeachText launch and keyboard entry'
