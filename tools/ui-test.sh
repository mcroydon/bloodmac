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
    if [ "${selected%% *}" != 1741bd780ce6ee291f4030f8790e8d410bc5ec6f43005d9992290915d3a57d1a ]; then
        echo "Unexpected SE/30 disk selection screen: $selected" >&2
        exit 1
    fi
    screen="$dir/open.pbm"
elif [ "$model" = mac2 ]; then
    ./target/bloodmac mac2-ui-test "${1:-$media/Macintosh II.rom}" \
        "${2:-$media/Toby-Video.rom}" "${3:-$media/System Tools.img}" "$dir/open.ppm"
    selected=$(shasum -a 256 < "$dir/open.ppm.selected")
    if [ "${selected%% *}" != 76008e31a473d27a0d92b5ce02b66300be77df475e9bc6a1f0c85413388eb28a ]; then
        echo "Unexpected Mac II disk selection screen: $selected" >&2
        exit 1
    fi
    screen="$dir/open.ppm"
elif [ "$model" = iicx ]; then
    ./target/bloodmac iicx-ui-test "${1:-$media/Macintosh SE30.rom}" \
        "${2:-$media/Toby-Video.rom}" "${3:-$media/System 6.0.8 HD 1440K.img}" "$dir/open.ppm"
    selected=$(shasum -a 256 < "$dir/open.ppm.selected")
    if [ "${selected%% *}" != 6baa328acc710008102b89e4ac016a798c7336f887c1e05aae2ea2485e11b30d ]; then
        echo "Unexpected IIcx disk selection screen: $selected" >&2
        exit 1
    fi
    screen="$dir/open.ppm"
elif [ "$model" = iix ]; then
    ./target/bloodmac iix-ui-test "${1:-$media/Macintosh SE30.rom}" \
        "${2:-$media/Toby-Video.rom}" "${3:-$media/System 6.0.8 HD 1440K.img}" "$dir/open.ppm"
    selected=$(shasum -a 256 < "$dir/open.ppm.selected")
    if [ "${selected%% *}" != 6baa328acc710008102b89e4ac016a798c7336f887c1e05aae2ea2485e11b30d ]; then
        echo "Unexpected IIx disk selection screen: $selected" >&2
        exit 1
    fi
    screen="$dir/open.ppm"
elif [ "$model" = iici ]; then
    ./target/bloodmac iici-ui-test "${1:-$media/Macintosh IIci.rom}" \
        "${2:-$media/System 6.0.8 HD 1440K.img}" "$dir/open.ppm"
    selected=$(shasum -a 256 < "$dir/open.ppm.selected")
    if [ "${selected%% *}" != 338d2382a09acec62205218ced65b14a4cf7f868612608a2bcc5932f30dd591a ]; then
        echo "Unexpected IIci disk selection screen: $selected" >&2
        exit 1
    fi
    screen="$dir/open.ppm"
elif [ "$model" = iisi ]; then
    ./target/bloodmac iisi-ui-test "${1:-$media/Macintosh IIsi.rom}" \
        "${2:-$media/System 6.0.8 HD 1440K.img}" "$dir/open.ppm"
    selected=$(shasum -a 256 < "$dir/open.ppm.selected")
    if [ "${selected%% *}" != 7e526087d8248e054c37ef158d7fc0ca28ae61c3a93c5d9f671fa63358a24fcd ]; then
        echo "Unexpected IIsi disk selection screen: $selected" >&2
        exit 1
    fi
    screen="$dir/open.ppm"
elif [ "$model" = lc2 ]; then
    ./target/bloodmac lc2-ui-test "${1:-$media/Macintosh LC II.rom}" \
        "${2:-$media/System 6.0.8 HD 1440K.img}" "$dir/open.ppm"
    selected=$(shasum -a 256 < "$dir/open.ppm.selected")
    if [ "${selected%% *}" != e8c62429e9ac94f46dddaacb36aea427b312fca5680645a88823aba413e0cdde ]; then
        echo "Unexpected LC II disk selection screen: $selected" >&2
        exit 1
    fi
    screen="$dir/open.ppm"
elif [ "$model" = cc ]; then
    ./target/bloodmac cc-ui-test "${1:-$media/Macintosh Color Classic.rom}" "$dir/open.ppm"
    selected=$(shasum -a 256 < "$dir/open.ppm.selected")
    if [ "${selected%% *}" != 38ced128d51c26d87972608764e522895f18ef900601d41271ab5c0d3a54a7b0 ]; then
        echo "Unexpected Color Classic screen: $selected" >&2
        exit 1
    fi
    screen="$dir/open.ppm"
elif [ "$model" = classic2 ]; then
    ./target/bloodmac classic2-ui-test "${1:-$media/Macintosh Classic II.rom}" "$dir/open.pbm"
    selected=$(shasum -a 256 < "$dir/open.pbm.selected")
    if [ "${selected%% *}" != 88f9ba59bd10bb856bdff3c2cc89c40d841b5d8dd1a0b06e85a9dd24bdd2c6a5 ]; then
        echo "Unexpected Classic II cursor screen: $selected" >&2
        exit 1
    fi
    screen="$dir/open.pbm"
elif [ "$model" = classic2-s7 ]; then
    ./target/bloodmac --scsi "${2:-$media/MacOS 7.0.1 Compilation HD1.img}" classic2-ui-test "${1:-$media/Macintosh Classic II.rom}" "$dir/open.pbm"
    selected=$(shasum -a 256 < "$dir/open.pbm.selected")
    if [ "${selected%% *}" != 43ca81bb8b520f43287f868e965ce1fce090196a123593e1c30e2aec3a1b453a ]; then
        echo "Unexpected Classic II System 7 Finder screen: $selected" >&2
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
elif [ "$model" = mac2 ]; then
    expected=33781447c2ce14412170c3be8878de2eb757414ac8b9030c1e1c7df08f68a5a8
    message='Verified Mac II 640x480 Finder disk selection by mouse and Command-O by keyboard'
elif [ "$model" = iicx ]; then
    expected=661b879dcd4abfdc54a3a22ad78a946e100e177aecfdf0a56e8b1e9db2dc3f20
    message='Verified IIcx 640x480 Finder disk selection by mouse and Command-O by keyboard'
elif [ "$model" = iix ]; then
    expected=661b879dcd4abfdc54a3a22ad78a946e100e177aecfdf0a56e8b1e9db2dc3f20
    message='Verified IIx 640x480 Finder disk selection by mouse and Command-O by keyboard'
elif [ "$model" = iici ]; then
    expected=649ab36f7e4a6792f1e66e063da31c26a7c376628544cc58934e8b69b5c28d49
    message='Verified IIci 640x480 Finder disk selection by mouse and Command-O by keyboard'
elif [ "$model" = iisi ]; then
    expected=161349c06a795193bbf107dc9ab92e1dac8da314e0b0d225e35c0202d0b57da5
    message='Verified IIsi 640x480 Finder Egret mouse and Command-O by keyboard'
elif [ "$model" = lc2 ]; then
    expected=3ff3bbbacb05dda6d58421c40da58f2071cbef53feb96d8ebaa5376e6f6e6813
    message='Verified LC II 512x384 Finder Egret mouse and Command-O by keyboard'
elif [ "$model" = cc ]; then
    expected=d4aac402acabba135a05cd8d3396d2a2867749f3b57412e3f56c30452e042b4f
    message='Verified Color Classic 512x384 CUDA mouse cursor and Command-O key press/release'
elif [ "$model" = classic2 ]; then
    expected=88f9ba59bd10bb856bdff3c2cc89c40d841b5d8dd1a0b06e85a9dd24bdd2c6a5
    message='Verified Classic II Egret mouse cursor positioning and Command-O key press/release'
elif [ "$model" = classic2-s7 ]; then
    expected=43ca81bb8b520f43287f868e965ce1fce090196a123593e1c30e2aec3a1b453a
    message='Verified Classic II System 7.0.1 Finder boot with Egret mouse selection and Command-O key press/release'
fi
if [ "${hash%% *}" != "$expected" ]; then
    echo "Unexpected guest screen: $hash" >&2
    exit 1
fi
echo "$message"
