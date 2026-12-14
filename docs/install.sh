#!/bin/bash
# Standalone macOS installer. The Node CLI and the gallery use the same release.
set -euo pipefail
fail() { printf '%s\n' "$*" >&2; exit 1; }
version=3.0.0
pet="${1:-}"
case "$pet" in
  rem-xl) name=RemMini-Rem; sha=e5d52dfd7b16ab6ce9305e21bf381ffdf5aaabc50c742d77ea12f78862bf9a54 ;;
  sprout-mini) name=RemMini-Sprout; sha=814baf2e35a7c431415a6591831e8ad22bd0c554519a75352769e1066509c4c6 ;;
  *) fail 'Usage: install.sh <rem-xl|sprout-mini> [--no-launch]' ;;
esac
[[ $# == 1 || ( $# == 2 && "$2" == --no-launch ) ]] || fail 'Unexpected argument.'
[[ "$(uname -s)" == Darwin ]] || fail 'RemMini V3 needs macOS 14+. No pet was installed.'
os="$(/usr/bin/sw_vers -productVersion)"
[[ "${os%%.*}" -ge 14 ]] || fail 'RemMini V3 needs macOS 14 or later.'
[[ "$HOME" == /* && "$HOME" != "/" ]] || fail 'A home directory is required.'
apps="$HOME/Applications"
dest="$apps/$name.app"
[[ ! -e "$dest" && ! -L "$dest" ]] || fail "Already exists, nothing overwritten: $dest"
printf 'RemMini V3 · %s · %s\n' "$pet" "$dest"
echo 'The app follows local Codex tasks by default (read-only). Right-click the pet to turn this off.'
mkdir -p "$apps"
stage="$(mktemp -d "$apps/.remmini.XXXXXXXX")"
trap 'find "$stage" -depth -delete' EXIT
archive="${REMMINI_ARCHIVE:-}"
if [[ -z "$archive" ]]; then
  archive="$stage/$name.zip"
  /usr/bin/curl -fLsS --proto '=https' --proto-redir '=https' --retry 2 --connect-timeout 20 \
    "https://github.com/hjingsuper/remmini/releases/download/v$version/$name.zip" -o "$archive"
fi
actual="$(/usr/bin/shasum -a 256 "$archive" | /usr/bin/cut -d ' ' -f 1)"
[[ "$actual" == "$sha" ]] || fail 'SHA-256 mismatch. Installation stopped.'
/usr/bin/ditto -x -k "$archive" "$stage"
app="$stage/$name.app"
/usr/bin/codesign --verify --strict --all-architectures "$app"
[[ "$(/usr/bin/plutil -extract RemMiniPet raw -o - "$app/Contents/Info.plist")" == "$pet" ]]
pack="$app/Contents/Resources/$pet"
[[ -s "$pack/spritesheet.webp" && -s "$pack/activities.webp" && -x "$app/Contents/MacOS/RemMini" ]]
[[ ! -e "$dest" && ! -L "$dest" ]] || fail "Already exists, nothing overwritten: $dest"
/bin/mv -n "$app" "$dest"
[[ ! -d "$app" ]] || fail "Could not install $dest"
echo "Installed $dest"
if [[ "${2:-}" == --no-launch ]]; then exit 0; fi
if [[ -n "${CODEX_HOME:-}" ]]; then
  /usr/bin/open -g --env "CODEX_HOME=$CODEX_HOME" "$dest"
else
  /usr/bin/open -g "$dest"
fi
for _ in {1..30}; do
  sleep 0.2
  if /bin/ps -ax -o comm= | /usr/bin/grep -Fx "$dest/Contents/MacOS/RemMini" >/dev/null; then
    echo "Started $name · right-click for settings."
    exit 0
  fi
done
fail "Installed but could not confirm launch. Check macOS prompts or another running copy of $name."
