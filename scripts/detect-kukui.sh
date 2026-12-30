#!/usr/bin/env bash
set -u

here=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=kukui-common.sh
source "$here/kukui-common.sh"

if [[ ${1:-} == -h || ${1:-} == --help ]]; then
    cat <<'EOF'
Usage: detect-kukui.sh

Read-only identification of the running Kukui/MT8183 board and its possible DTBs.
EOF
    exit 0
fi

printf '%s\n' '== architecture =='
uname -m
printf '%s\n' '== device-tree model =='
kukui_read_device_tree /proc/device-tree/model || printf '%s\n' '(not available)'
printf '%s\n' '== device-tree compatible =='
kukui_read_device_tree /proc/device-tree/compatible || printf '%s\n' '(not available)'
printf '%s\n' '== ChromeOS board identity (when available) =='
if command -v crossystem >/dev/null 2>&1; then
    crossystem hwid 2>/dev/null || true
else
    printf '%s\n' 'crossystem not installed; device tree is used instead'
fi

printf '%s\n' '== detected board =='
if board=$(kukui_board); then
    printf 'board=%s\n' "$board"
    printf '%s\n' 'possible DTBs:'
    kukui_dtb_candidates "$board" | sed 's/^/  /'
    exit 0
else
    status=$?
    printf 'No unique Kukui board detected (status %s).\n' "$status" >&2
    printf '%s\n' 'Set BOARD manually only after checking /proc/device-tree/model and crossystem hwid.' >&2
    exit "$status"
fi
