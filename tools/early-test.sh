#!/bin/sh
# Original 64 KiB ROMs and 400K disk; keep all inputs and captures outside Git.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom128=${1:-"$media/Macintosh 128K original.rom"}
rom512=${2:-"$media/Macintosh 512K original.rom"}
disk=${3:-"$media/System 1.1 400K.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-early.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom128" 13fe8312cf6167a2bb4351297b48cc1ee29c523b788e58270434742bfeda864c
check "$rom512" fe6a1ceff5b3eefe32f20efea967cdf8cd4cada291ede040600e7f6c9e2dfc0e
check "$disk" b0a35cfb484dd91c70e5a5a16e382f1d1ec41b87b5f8ebeaddd8da643c8ce5ef
./target/bloodmac --model 128k capture "$rom128" 6000000 "$dir/128k"
check "$dir/128k.pbm" c99e173ef597216aa7581aaa80178b24ccc1b0dbdcc43770d836c6b9136b57c7
./target/bloodmac --model 512k capture "$rom512" 6000000 "$dir/512k"
check "$dir/512k.pbm" c99e173ef597216aa7581aaa80178b24ccc1b0dbdcc43770d836c6b9136b57c7
for model in 128k 512k; do
    rom=$rom128
    if [ "$model" = 512k ]; then rom=$rom512; fi
    ./target/bloodmac --model "$model" disk "$rom" "$disk" 40000000 "$dir/finder"
    check "$dir/finder.pbm" 06667b588c3d36bce2e1c264f79be7994cfcbbf44d1f3401e71eba9584699013
done
echo "Verified 128K/512K original ROM startup and System 1.1 Finder"
