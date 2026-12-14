#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source_dir=Sources/RemMini
out="$(mktemp -d "$(/usr/bin/getconf DARWIN_USER_TEMP_DIR)RemCheck.XXXXXXXX")"
trap 'rm -f "$out/Verify"; rmdir "$out"' EXIT
xcrun swiftc -swift-version 5 "$source_dir"/{Artwork,Sprout,CommandActivity,TaskReader,Motion,PetLibrary}.swift Checks/Verify.swift -o "$out/Verify"
"$out/Verify" "$@"
