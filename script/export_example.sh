#!/bin/bash
set -euo pipefail
if [[ $# -lt 1 || $# -gt 2 || ( $# -eq 2 && "$2" != "--preview" ) ]]; then
  echo "Usage: $0 NEW_FOLDER [--preview]" >&2
  exit 2
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
tool="$(mktemp -d "${TMPDIR:-/tmp}/RemMini-export.XXXXXXXX")"
trap 'rm -f "$tool/Export"; rmdir "$tool"' EXIT
xcrun swiftc -swift-version 5 "$root/Sources/RemMini/"{Motion,Sprout}.swift "$root/script/Example.swift" -o "$tool/Export"
mkdir "$1"
"$tool/Export" "$@"
printf 'Example exported to %s\n' "$1"
