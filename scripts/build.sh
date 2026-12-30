#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p target
blood --frozen build bloodmac.main --opt 3 --lto full -o target/bloodmac
