#!/bin/sh
# Requires a graphical desktop. Opens and closes a native Blood window.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-ui.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
model=${BLOODMAC_MODEL:-plus}
if [ "$model" = se30 ]; then
    ./target/bloodmac se30-ui-test "${1:-$media/Macintosh SE30.rom}" \
        "${2:-$media/Macintosh SE30 video.rom}" "${3:-$media/System 6.0.8 HD 1440K.img}" "$dir/open.pbm"
    selected=$(shasum -a 256 < "$dir/open.pbm.selected")
    if [ "${selected%% *}" != cf3b03f7cb8f2a15286ee5d9e6c2cf99167cb6313eade1458affaa1734f8ed45 ]; then
        echo "Unexpected SE/30 disk selection screen: $selected" >&2
        exit 1
    fi
    screen="$dir/open.pbm"
else
    screen="$dir/typed.pbm"
    ./target/bloodmac --model "$model" ui-test "${1:-$media/plus-v3.rom}" "${2:-$media/System Tools.img}" "$screen"
fi
hash=$(shasum -a 256 < "$screen")
expected=3cb3bc6bade4e66ae0551c102470b115707d60028b1616ec6cdc1429306f65c9
message='Verified boot-disk double-click, TeachText launch and keyboard entry'
if [ "$model" = 128k ]; then
    expected=3334df0fcd178e461fb39f9484372804b452a2b7588c88addc54bab551a447f7
    message='Verified System Disk double-click, folder selection and guest key press/release'
elif [ "$model" = se30 ]; then
    expected=6050101d89792656157601d25b8412215f571737aa2c7112b89e8ebeaeb7da37
    message='Verified SE/30 Finder disk selection by mouse and Command-O by keyboard'
fi
if [ "${hash%% *}" != "$expected" ]; then
    echo "Unexpected guest screen: $hash" >&2
    exit 1
fi
echo "$message"
