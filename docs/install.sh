#!/bin/bash
# One signed executable. Only data under pets/<id> changes between installations.
set -euo pipefail
fail() { printf '%s\n' "$*" >&2; exit 1; }
version=3.1.0
sha=eadf5d3fbc78f2c83c54aec9f39cb5c7f9effb7f8075d1c2529047258859034d
binary_sha=6489d2dd24a34669c0cc24fd17813c47ac331eee569c7ba9fb151094a949a4cd
pet="${1:-}"
export LC_ALL=C
[[ "$pet" =~ ^[a-z][a-z0-9]*(-[a-z0-9]+)*$ && ${#pet} -le 48 ]] || fail 'Usage: install.sh <pet-id> [--no-launch]'
[[ $# == 1 || ( $# == 2 && "$2" == --no-launch ) ]] || fail 'Unexpected argument.'
[[ "$(uname -s)" == Darwin ]] || fail 'RemMini V3 needs macOS 14+. No pet was installed.'
os="$(/usr/bin/sw_vers -productVersion)"
[[ "${os%%.*}" -ge 14 ]] || fail 'RemMini V3 needs macOS 14 or later.'
[[ "$HOME" == /* && "$HOME" != "/" ]] || fail 'A home directory is required.'
apps="$HOME/Applications"
dest="$apps/RemMini.app"
mkdir -p "$apps"
stage="$(mktemp -d "$apps/.remmini.XXXXXXXX")"
trap 'find "$stage" -depth -delete' EXIT
fetch() {
  /usr/bin/curl -fLsS --proto '=https' --proto-redir '=https' --retry 2 --connect-timeout 20 \
    --max-time 120 --max-filesize 44040192 "$1" -o "$2"
}
digest() { /usr/bin/shasum -a 256 "$1" | /usr/bin/cut -d ' ' -f 1; }
verify() {
  [[ ! -L "$1" && -x "$1/Contents/MacOS/RemMini" &&
     "$(digest "$1/Contents/MacOS/RemMini")" == "$binary_sha" ]] ||
     fail "Unexpected version or existing file. Preserved $1"
  /usr/bin/codesign --verify --strict --all-architectures "$1"
  [[ "$(/usr/bin/plutil -extract CFBundleIdentifier raw -o - "$1/Contents/Info.plist")" == io.github.hjingsuper.remmini ]] ||
    fail "Unexpected app. Preserved $1"
}
if [[ -e "$dest" || -L "$dest" ]]; then
  verify "$dest"
  app="$dest"
else
  archive="${REMMINI_ARCHIVE:-}"
  if [[ -z "$archive" ]]; then
    archive="$stage/RemMini.zip"
    fetch "https://github.com/hjingsuper/remmini/releases/download/v$version/RemMini.zip" "$archive"
  fi
  [[ "$(digest "$archive")" == "$sha" ]] || fail 'SHA-256 mismatch. Installation stopped.'
  /usr/bin/ditto -x -k "$archive" "$stage"
  app="$stage/RemMini.app"
  verify "$app"
fi
file="$pet-v3.zip"
if [[ -n "${REMMINI_PACK_DIR:-}" ]]; then
  pack="$REMMINI_PACK_DIR/$pet/$file"
else
  pack="$stage/$file"
  url="https://hjingsuper.github.io/remmini/pets/$pet/$file"
  fetch "$url.sha256" "$pack.sha256"
  fetch "$url" "$pack"
fi
expected="$(cat "$pack.sha256")"
[[ "$expected" =~ ^[a-f0-9]{64}$ && "$(digest "$pack")" == "$expected" ]] || fail 'Pet SHA-256 mismatch. Nothing changed.'
echo 'RemMini follows local Codex tasks read-only by default. Right-click to change settings.'
"$app/Contents/MacOS/RemMini" --install-pack "$pet" "$pack" "$expected"
if [[ "$app" != "$dest" ]]; then
  [[ ! -e "$dest" && ! -L "$dest" ]] || fail "Already exists: $dest"
  /bin/mv -n "$app" "$dest"
  [[ ! -d "$app" ]] || fail "Could not install $dest"
fi
echo "Ready: $dest"
if [[ "${2:-}" == --no-launch ]]; then exit 0; fi
if [[ -n "${CODEX_HOME:-}" ]]; then
  /usr/bin/open -g --env "CODEX_HOME=$CODEX_HOME" "$dest"
else
  /usr/bin/open -g "$dest"
fi
for _ in {1..30}; do
  sleep 0.2
  if /bin/ps -ax -o comm= | /usr/bin/grep -Fx "$dest/Contents/MacOS/RemMini" >/dev/null; then
    echo "Started RemMini · $pet"
    exit 0
  fi
done
fail "Installed but could not confirm launch. Check macOS prompts or another running copy of $dest."
