#!/usr/bin/bash
# Explicit opt-in: use supplied Kitty 0.51.1 and Zellij binaries only.
# Run from the repository, in a disposable private headless compositor.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
if [[ ${1:-} != --inside ]]; then
    [[ $# == 2 && "$1" == /* && "$2" == /* ]] || { echo "Usage: $0 /absolute/kitty /absolute/zellij"; exit 2; }
    [[ -x "$1" && -x "$2" && $(basename "$2") == zellij ]]
    work=$(mktemp -d /tmp/pa-kitty-native.XXXXXXXX)
    echo "PRIVATE FIXTURE // $work"
    env -i PATH=/usr/bin:/bin HOME="$work/home" USER="$USER" dbus-run-session -- "$0" --inside "$work" "$1" "$2"
    exit
fi
w=$2
k=$3
z=$4
[[ "$w" == /tmp/pa-kitty-native.* && -d "$w" && -O "$w" ]]
owner="$root/bin/pretty-kitty-checkpoint"
export HOME="$w/home" XDG_RUNTIME_DIR="$w/runtime" XDG_CONFIG_HOME="$w/config" XDG_CACHE_HOME="$w/cache" XDG_DATA_HOME="$w/data" XDG_STATE_HOME="$w/state"
export KITTY_CONFIG_DIRECTORY="$w/config/kitty" KITTY_CACHE_DIRECTORY="$w/cache/kitty" ZELLIJ_SOCKET_DIR="$w/zellij-socket"
export PATH="$(dirname "$z"):/usr/bin:/bin" SHELL=/usr/bin/bash
export XDG_CURRENT_DESKTOP=sway WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 LIBGL_ALWAYS_SOFTWARE=1
export DBUS_SYSTEM_BUS_ADDRESS=unix:path="$w/no-system-bus"
unset DISPLAY WAYLAND_DISPLAY SWAYSOCK
mkdir -p "$HOME" "$XDG_RUNTIME_DIR" "$KITTY_CONFIG_DIRECTORY" "$KITTY_CACHE_DIRECTORY" "$w/cwd1" "$w/cwd2" "$XDG_CONFIG_HOME/zellij"
chmod 700 "$XDG_RUNTIME_DIR"
printf 'xwayland disable\noutput HEADLESS-1 mode --custom 1000x800\n' > "$w/sway.conf"
cat > "$w/fixture.kitty-session" <<EOF
new_tab Alpha
cd $w/cwd1
launch
new_tab Beta
cd $w/cwd2
launch
EOF
cat > "$KITTY_CONFIG_DIRECTORY/kitty.conf" <<EOF
shell $root/bin/kitty-zellij
startup_session $w/fixture.kitty-session
shell_integration disabled
confirm_os_window_close 0
EOF
/usr/bin/python3 "$root/DEV/tests/kitty-test-portal.py" >"$w/portal.log" 2>&1 & portal=$!
/usr/bin/sway -c "$w/sway.conf" >"$w/sway.log" 2>&1 & sw=$!
kp=""
trap 'if [[ -S "$ZELLIJ_SOCKET_DIR/contract_version_1/main" ]]; then "$z" kill-session main >/dev/null 2>&1 || true; fi; if [[ -n "$kp" ]]; then kill -TERM "$kp" 2>/dev/null || true; fi; kill -TERM "$sw" "$portal" 2>/dev/null || true' EXIT
for i in {1..60}; do [[ -S "$XDG_RUNTIME_DIR/wayland-1" ]] && break; sleep .1; done
export WAYLAND_DISPLAY=wayland-1
own="$XDG_RUNTIME_DIR/post-apollo-pretty-kitty-checkpoint"
"$owner" launch --kitty "$k" --config "$KITTY_CONFIG_DIRECTORY/kitty.conf" --shell "$root/bin/kitty-zellij" >"$w/kitty.log" 2>&1 & kp=$!
for i in {1..80}; do [[ -s "$own/owner.json" ]] && break; sleep .1; done
sleep .8
[[ -S "$own/kitty.sock" ]] || { cat "$w/kitty.log"; exit 1; }
"$z" list-sessions --no-formatting >"$w/zellij-sessions.txt"
rg -q '^main' "$w/zellij-sessions.txt"
export KITTY_PUBLIC_KEY=$(cat "$own/public-key")
# Known correct password cannot read text/inventory or execute other action.
for action in get-text ls; do
    if "$k" @ --to "unix:$own/kitty.sock" --password-file "$own/password" --use-password always "$action" >"$w/deny-$action.log" 2>&1; then exit 2; fi
done
if "$k" @ --to "unix:$own/kitty.sock" --password-file "$own/password" --use-password always action 'new_tab' >"$w/deny-action.log" 2>&1; then exit 2; fi
"$owner" save
mark=31234567-89ab-4cde-8f01-23456789abcd
"$owner" save --mark "$mark"
marked="$XDG_STATE_HOME/post-apollo-pretty-kitty-checkpoint/marks/$mark.kitty-session"
[[ $(stat -c %a "$marked") == 600 ]]
mark_hash=$(sha256sum "$marked" | cut -d' ' -f1)
if "$owner" save --mark "$mark"; then exit 3; fi
saved="$XDG_STATE_HOME/post-apollo-pretty-kitty-checkpoint/saved.kitty-session"
[[ $(stat -c %a "$saved") == 600 ]]
[[ $(rg --count '^new_tab ' "$saved") == 2 ]]
# Only retire the exact private process; a fresh owner namespace simulates
# a new login without touching the existing private Zellij server.
kill -TERM "$kp";wait "$kp" || true;kp=""
[[ ! -e "$own" ]]
# A different actual native fresh layout becomes the latest ordinary
# checkpoint. The marked Alpha/Beta layout must remain immutable.
printf 'new_tab DIFFERENT_LATEST\nlaunch\n' > "$w/fixture.kitty-session"
"$owner" launch --fresh --kitty "$k" --config "$KITTY_CONFIG_DIRECTORY/kitty.conf" --shell "$root/bin/kitty-zellij" >"$w/kitty-latest.log" 2>&1 & kp=$!
for i in {1..80}; do [[ -s "$own/owner.json" ]] && break; sleep .1; done
sleep .8
"$owner" save
rg -q '^new_tab DIFFERENT_LATEST$' "$saved"
[[ $(sha256sum "$marked" | cut -d' ' -f1) == "$mark_hash" ]]
"$owner" select --mark "$mark"
kill -TERM "$kp";wait "$kp" || true;kp=""
[[ ! -e "$own" ]]
# Ordinary no-command managed launch selects the marked artifact rather
# than the different latest checkpoint or startup fixture.
"$owner" launch --kitty "$k" --config "$KITTY_CONFIG_DIRECTORY/kitty.conf" --shell "$root/bin/kitty-zellij" >"$w/kitty-resume.log" 2>&1 & kp=$!
for i in {1..80}; do [[ -s "$own/owner.json" ]] && break; sleep .1; done
sleep .8
"$owner" save
[[ $(rg --count '^new_tab ' "$saved") == 2 ]]
rg -q '^new_tab Alpha$' "$saved"; rg -q '^new_tab Beta$' "$saved"
[[ $(sha256sum "$marked" | cut -d' ' -f1) == "$mark_hash" ]]
[[ ! -e "$XDG_STATE_HOME/post-apollo-pretty-kitty-checkpoint/next-mark" ]]
"$z" list-sessions --no-formatting >"$w/zellij-sessions-resumed.txt"
rg -q '^main' "$w/zellij-sessions-resumed.txt"
# Repeat ordinary launch into the same exact native owner. No fresh
# session or implicit Mark replay; one additional genuine OS window.
receipt_before=$(cat "$own/owner.json")
"$owner" launch --kitty "$k" --config "$KITTY_CONFIG_DIRECTORY/kitty.conf" --shell "$root/bin/kitty-zellij"
sleep .8
[[ "$(cat "$own/owner.json")" == "$receipt_before" ]]
if "$owner" launch --fresh --kitty "$k" --config "$KITTY_CONFIG_DIRECTORY/kitty.conf" --shell "$root/bin/kitty-zellij"; then exit 4; fi
if XDG_SESSION_ID=foreign "$owner" launch --kitty "$k" --config "$KITTY_CONFIG_DIRECTORY/kitty.conf" --shell "$root/bin/kitty-zellij"; then exit 4; fi
if KITTY_PUBLIC_KEY=$(cat "$own/public-key") "$k" @ --to "unix:$own/kitty.sock" --password-file "$own/password" --use-password always action 'new_os_window /usr/bin/false' >"$w/deny-window-command.log" 2>&1; then exit 4; fi
"$owner" save
[[ $(rg --count '^launch ' "$saved") == 3 ]]
[[ $(rg --count '^new_os_window' "$saved") == 1 ]]
# Actual ordinary close of all exact private native OS windows using the
# compositor fixture, not a live user terminal or unrestricted Kitty RPC.
export SWAYSOCK=$(find "$XDG_RUNTIME_DIR" -maxdepth 1 -name 'sway-ipc.*.sock' -print -quit)
for i in {1..3}; do /usr/bin/swaymsg '[app_id="post-apollo-pretty-kitty-checkpoint"] kill' >/dev/null; done
for i in {1..80}; do [[ ! -e "$own" ]] && break; sleep .1; done
[[ ! -e "$own" ]];wait "$kp" || true;kp=""
# Same login normal relaunch must not replay the old three-window checkpoint.
"$owner" launch --kitty "$k" --config "$KITTY_CONFIG_DIRECTORY/kitty.conf" --shell "$root/bin/kitty-zellij" >"$w/kitty-repeat.log" 2>&1 & kp=$!
for i in {1..80}; do [[ -s "$own/owner.json" ]] && break; sleep .1; done
sleep .8
"$owner" save
[[ $(rg --count '^launch ' "$saved") == 1 ]]
# Simulate exact private supervisor crash while native Kitty survives.
# Same-owner open still works; once the exact child retires the next
# launch can clean the receipt without touching arbitrary files.
native_pid=$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["pid"])' "$own/owner.json")
kill -KILL "$kp";wait "$kp" || true;kp=""
kill -0 "$native_pid"
"$owner" launch --kitty "$k" --config "$KITTY_CONFIG_DIRECTORY/kitty.conf" --shell "$root/bin/kitty-zellij"
sleep .8
"$owner" save
[[ $(rg --count '^launch ' "$saved") == 2 ]]
/usr/bin/swaymsg '[app_id="post-apollo-pretty-kitty-checkpoint"] kill' >/dev/null
for i in {1..80}; do
    if [[ ! -e /proc/$native_pid/stat ]] || [[ $(awk '{print $3}' /proc/$native_pid/stat 2>/dev/null) == Z ]]; then break; fi
    sleep .1
done
[[ -s "$own/owner.json" ]]
"$owner" launch --kitty "$k" --config "$KITTY_CONFIG_DIRECTORY/kitty.conf" --shell "$root/bin/kitty-zellij" >"$w/kitty-stale-relaunch.log" 2>&1 & kp=$!
for i in {1..80}; do [[ -s "$own/owner.json" ]] && [[ "$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["pid"])' "$own/owner.json")" != "$native_pid" ]] && break; sleep .1; done
sleep .8
"$owner" save
[[ $(rg --count '^launch ' "$saved") == 1 ]]
echo "SCOPED KITTY SAVE/RESUME + SAME-OWNER REPEATED OPEN/CLOSE + STALE RECEIPT + ZELLIJ MAIN PASS"
