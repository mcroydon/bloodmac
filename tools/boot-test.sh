#!/bin/sh
# Run from the package directory after blood build. Media stays external.
set -eu
rom=${1:-"$HOME/Library/Caches/bloodmac/plus-v3.rom"}
disk=${2:-"$HOME/Library/Caches/bloodmac/System Tools.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" dd908e2b65772a6b1f0c859c24e9a0d3dcde17b1c6a24f4abd8955846d7895e7
check "$disk" 0ac4787916ee4dbe2193c2cd2cb720742b501c06b73e310806e96e6477a7e9e1
./target/bloodmac capture "$rom" 6000000 "$dir/question"
check "$dir/question.pbm" c99e173ef597216aa7581aaa80178b24ccc1b0dbdcc43770d836c6b9136b57c7
./target/bloodmac disk "$rom" "$disk" 10000000 "$dir/welcome"
check "$dir/welcome.pbm" 0f304adda33d2d0e48a92ca0202e92e3410a84f512a3fbeee087ea79932e55db
./target/bloodmac disk "$rom" "$disk" 40000000 "$dir/finder"
check "$dir/finder.pbm" e7ea4fe46cb8b12cfd2b72058067a8450ba6f818110c70926dbdd6a65c9763b2
echo "Verified no-disk prompt, Welcome to Macintosh, and Finder"
