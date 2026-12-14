#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $# == 0 ]] || { echo 'Add source packs under pets/<id>/ first.' >&2; exit 2; }
npm run gallery
