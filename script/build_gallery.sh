#!/bin/bash
# ./script/build_gallery.sh [spritesheet.webp activities.webp]
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
out="$(mktemp -d "${TMPDIR:-/tmp}/RemMini-gallery.XXXXXXXX")"
trap 'find "$out" -depth -delete' EXIT
export COPYFILE_DISABLE=1 TZ=UTC
command -v cwebp >/dev/null || { echo 'Install the WebP command line tools first.' >&2; exit 1; }
xcrun swiftc Sources/RemMini/Motion.swift script/Gallery.swift -o "$out/Gallery"
mkdir -p "$out/rem-xl/v3"
if [[ $# == 2 ]]; then
  cp -X "$1" "$out/rem-xl/v3/spritesheet.webp"
  cp -X "$2" "$out/rem-xl/v3/activities.webp"
elif [[ $# == 0 ]]; then
  unzip -q docs/pets/rem-xl/rem-xl-v3.zip spritesheet.webp activities.webp -d "$out/rem-xl/v3"
else
  exit 2
fi
./script/export_example.sh "$out/sprout-mini" --preview
mkdir "$out/sprout-mini/v3"
for sheet in spritesheet activities; do
  cwebp -quiet -lossless -exact "$out/sprout-mini/$sheet.png" -o "$out/sprout-mini/v3/$sheet.webp"
done
for id in rem-xl sprout-mini; do
  cd "$out/$id"
  mkdir v2 gifs
  "$out/Gallery" "$id"
  cwebp -quiet -lossless -exact compat.png -o v2/spritesheet.webp
  touch -t 202601010000 v2/* v3/* gifs/*
  # The site and the CLI read these stored entries directly. No paths or extra fields.
  (cd v2 && zip -0qX "../$id.codex-pet.zip" pet.json spritesheet.webp)
  (cd v3 && zip -0qX "../$id-v3.zip" pet.json spritesheet.webp activities.webp)
  (cd gifs && zip -0qX "../$id-gifs.zip" *.gif)
  "$root/script/check_player.sh" "$PWD/v3"
done
for id in rem-xl sprout-mini; do
  mkdir -p "$root/docs/pets/$id"
  cp "$out/$id/"*.zip "$out/$id/gifs/wave.gif" "$root/docs/pets/$id/"
done
cp "$out/sprout-mini/"{sprout.gif,motions.json} "$root/docs/"
