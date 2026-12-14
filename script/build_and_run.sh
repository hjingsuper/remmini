#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode="${1:-run}"
case "$mode" in run|--verify|--monitor|--wake-check|--debug|--logs|--telemetry|--build) ;; *) echo "usage: $0 [--verify|--monitor|--wake-check|--debug|--logs|--telemetry|--build]"; exit 2;; esac
mkdir -p dist
app="$PWD/dist/RemMini.app"
stage="$(mktemp -d "$PWD/dist/.stage.XXXXXXXX")"
bundle="$stage/RemMini.app"
previous="$stage/previous.app"
binary="$app/Contents/MacOS/RemMini"
retire_previous() {
  [[ -d "$previous" ]] || return 0
  if [[ -x /usr/bin/trash ]]; then
    /usr/bin/trash "$previous"
  else
    mv "$previous" "$HOME/.Trash/RemMini-${stage##*.}.app"
  fi
}
# Only clean our newly created stage. Keep the old bundle if a rollback ever fails.
trap 'if [[ ! -d "$previous" ]]; then rm -rf "$stage"; fi' EXIT
mkdir -p "$bundle/Contents/MacOS"
swift build -c release
bin="$(swift build -c release --show-bin-path)"
install -m 755 "$bin/RemMini" "$bundle/Contents/MacOS/RemMini"
cat > "$bundle/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>RemMini</string>
<key>CFBundleIdentifier</key><string>local.remmini.taskplayer</string>
<key>CFBundleName</key><string>RemMini</string>
<key>CFBundleDisplayName</key><string>RemMini</string>
<key>CFBundleVersion</key><string>2</string>
<key>CFBundleShortVersionString</key><string>2.0</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
<key>NSPrincipalClass</key><string>NSApplication</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
/usr/bin/plutil -lint "$bundle/Contents/Info.plist"
./script/check_player.sh
/usr/bin/codesign --force --sign - "$bundle"
/usr/bin/codesign --verify --strict --verbose=1 "$bundle"
# Keep the current process and its bundle untouched until the candidate passes.
pid_for_app() {
  while read -r pid; do
    if [[ -n "$pid" ]] && [[ "$(ps -p "$pid" -o comm=)" == "$binary" ]]; then echo "$pid"; fi
  done < <(pgrep -x RemMini || true)
}
stop_app() {
  local old
  old="$(pid_for_app)"
  [[ -n "$old" ]] || return 0
  kill -TERM "$old"
  for _ in {1..40}; do
    if ! kill -0 "$old" 2>/dev/null; then return 0; fi
    sleep 0.1
  done
  echo "Old window has not closed" >&2
  return 1
}
rollback() {
  echo "Activation failed. Restoring previous bundle." >&2
  stop_app || true
  if [[ -d "$app" ]]; then mv "$app" "$stage/failed.app"; fi
  if [[ -d "$previous" ]]; then
    mv "$previous" "$app"
    /usr/bin/open -g "$app"
  fi
  exit 1
}
if [[ -e "$app" && ( ! -f "$binary" || -L "$app" ) ]]; then
  echo "Unexpected output at $app. Move it before building." >&2
  exit 1
fi
if [[ "$mode" == '--build' ]]; then
  if [[ -n "$(pid_for_app)" ]]; then
    echo "Quit RemMini in this folder before replacing the running app." >&2
    exit 1
  fi
elif pgrep -x RemMini >/dev/null && [[ -z "$(pid_for_app)" ]]; then
  echo "A different RemMini is open. Quit it first or run with --build." >&2
  exit 1
fi
if [[ "$mode" == '--verify' || "$mode" == '--monitor' || "$mode" == '--wake-check' ]]; then
  session="$(mktemp -d "$(/usr/bin/getconf DARWIN_USER_TEMP_DIR)RemMini.XXXXXXXX")"
  if [[ "$mode" != '--verify' && "${CODEX_THREAD_ID:-}" =~ ^[0-9a-fA-F-]{36}$ ]]; then
    /usr/bin/sqlite3 -readonly "$HOME/.codex/thread_history_1.sqlite" "SELECT turn_id FROM thread_turns WHERE thread_id='$CODEX_THREAD_ID' AND status='inProgress' ORDER BY rollout_ordinal DESC LIMIT 1" > "$session/observer.turn"
  fi
  if [[ "$mode" == '--wake-check' && ! -s "$session/observer.turn" ]]; then
    echo "A wake check requires a running Codex turn." >&2
    exit 1
  fi
fi
if [[ "$mode" != "--build" ]]; then stop_app; fi
if [[ -d "$app" ]]; then mv "$app" "$previous"; fi
mv "$bundle" "$app" || rollback
if [[ "$mode" == "--build" ]]; then
  retire_previous
  echo "$app"
  exit 0
fi
if [[ "$mode" == '--verify' || "$mode" == '--monitor' || "$mode" == '--wake-check' ]]; then
  printf '%s\n' "$session" > dist/.rem-session
  /usr/bin/open -g -n "$app" --args "$mode" "${session##*/}" || rollback
  # Lock screens and other covering windows can temporarily occlude a healthy panel.
  ready() {
    [[ -s "$session/health.jsonl" ]] && grep -q '"ordered":true' "$session/health.jsonl"
  }
  for _ in {1..48}; do
    if ready; then break; fi
    sleep 0.25
  done
  ready || rollback
  tail -2 "$session/health.jsonl"
else
  /usr/bin/open -g -n "$app" || rollback
  sleep 2
fi
current="$(pid_for_app)"
[[ -n "$current" ]] || rollback
echo "RemMini 2.0 pid $current"
retire_previous
rmdir "$stage"
case "$mode" in
  --debug) exec lldb -p "$current";;
  --logs|--telemetry) exec /usr/bin/log stream --info --style compact --predicate 'process == "RemMini"';;
esac
