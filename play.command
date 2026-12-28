#!/bin/sh
set -eu
cd "$(dirname "$0")"
media="$HOME/Library/Caches/bloodmac"
if [ ! -x ./target/bloodmac ]; then
    blood pkg fetch
    sh scripts/build.sh
fi
exec ./target/bloodmac play "$media/plus-v3.rom" "$media/System Tools.img"
