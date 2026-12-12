#!/usr/bin/env bash
# Init-hook checks, run as root inside the composed agent image by tests/hook.sh. Root only arranges directories:
# the hook itself runs as its user with nothing but its declared env and the platform baseline, as lifecycle@1
# prescribes.
#
# HOOK_USER, HOOK_CMD, HOOK_PATH  the hook's user, command, and the image's PATH
set -eu

fail() { echo "FAIL [hook]: $*" >&2; exit 1; }
ok() { echo "ok [hook]: $*"; }

hook() { # [WORKSPACE_DIR]
  runuser -u "$HOOK_USER" -- env -i PATH="$HOOK_PATH" HOME="/home/$HOOK_USER" OPENSPEC_TELEMETRY=0 \
    ${1:+WORKSPACE_DIR="$1"} sh -c "$HOOK_CMD"
}
snapshot() { (cd "$1" && find . -printf '%p %U %m %s %T@\n' | sort && find . -type f -exec sha256sum {} + | sort); }

ws=/tmp/ws-empty; install -d -o 1000 -g 1000 "$ws"
hook "$ws" >/dev/null 2>&1 || fail "init failed on an empty workspace"
[ "$(ls -A "$ws")" = openspec ] || fail "init created more than openspec/: $(ls -A "$ws")"
for p in openspec/config.yaml openspec/specs openspec/changes; do [ -e "$ws/$p" ] || fail "init did not create $p"; done
[ -z "$(find "$ws/openspec" ! -uid 1000)" ] || fail "files not owned by uid 1000: $(find "$ws/openspec" ! -uid 1000)"
ok "init creates only openspec/ (config.yaml, specs/, changes/), owned by uid 1000"

before=$(snapshot "$ws"); sleep 1
hook "$ws" >/dev/null 2>&1 || fail "second run failed"
[ "$before" = "$(snapshot "$ws")" ] || fail "second run changed the workspace"
ok "a second run changes nothing"

ws=/tmp/ws-existing; install -d -o 1000 -g 1000 "$ws/openspec"
printf 'schema: custom\n' >"$ws/openspec/config.yaml"; chown -R 1000:1000 "$ws"
before=$(snapshot "$ws"); sleep 1
hook "$ws" >/dev/null 2>&1 || fail "run on an existing setup failed"
[ "$before" = "$(snapshot "$ws")" ] || fail "existing openspec/ was changed"
ok "an existing openspec/ is left unchanged"

hook >/dev/null 2>&1 || fail "run without WORKSPACE_DIR failed"
ok "no WORKSPACE_DIR exits 0"

ws=/tmp/ws-readonly; install -d -o 0 -g 0 -m 0555 "$ws"
if hook "$ws" >/dev/null 2>&1; then fail "init on an unwritable workspace exited 0"; fi
ok "init on an unwritable workspace exits non-zero"
