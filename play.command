#!/bin/sh
set -eu
cd "$(dirname "$0")"
if [ ! -x ./target/bloodmac ]; then
    blood pkg fetch
    sh scripts/build.sh
fi
exec ./target/bloodmac launch "$@"
