#!/usr/bin/env bash
# Install the original Omarchy desktop from Omarchy's official aarch64 repo.
# Default: print the transaction only. --apply: perform it on the target.
set -euo pipefail

here=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=kukui-common.sh
source "$here/kukui-common.sh"

apply=0
if [[ ${1:-} == -h || ${1:-} == --help ]]; then
    cat <<'EOF'
Usage: install-original-omarchy.sh [--apply]

Without --apply, print the planned pacman commands and do not change the system.
With --apply, run as root on the aarch64 Kukui target.

Prerequisites: Arch Linux ARM repositories and keys are working, /etc/pacman.conf
contains [omarchy] Server = https://pkgs.omarchy.org/stable/$arch, and the
Omarchy and Arch Linux ARM signing key fingerprints are trusted. The script
refuses to touch an installed omarchy-a or omarchy-a-dev package; remove or
replace that touch variant manually.
EOF
    exit 0
fi
[[ $# -eq 0 || ($# -eq 1 && $1 == --apply) ]] || { printf 'Usage: %s [--apply]\n' "$0" >&2; exit 2; }
if [[ $# -eq 1 ]]; then apply=1; fi

refuse_touch_variant() {
    local package
    for package in omarchy-a omarchy-a-dev; do
        if pacman -Q "$package" >/dev/null 2>&1; then
            printf '%s\n' "$package is installed. It is the touch variant; refusing to continue." >&2
            return 1
        fi
    done
}

if ((apply)); then
    [[ $EUID -eq 0 ]] || { printf '%s\n' 'Run with sudo/root for --apply.' >&2; exit 1; }
    kukui_require_aarch64
    command -v pacman >/dev/null 2>&1 || { printf '%s\n' 'pacman not found.' >&2; exit 1; }
    command -v gpg >/dev/null 2>&1 || { printf '%s\n' 'gpg not found.' >&2; exit 1; }
    refuse_touch_variant
    for fingerprint in "$KUKUI_OMARCHY_KEY_FINGERPRINT" "$KUKUI_ALARM_KEY_FINGERPRINT"; do
        if ! gpg --homedir /etc/pacman.d/gnupg --with-colons --list-keys "$fingerprint" >/dev/null 2>&1; then
            printf '%s\n' "Signing key $fingerprint is not trusted yet." >&2
            printf '%s\n' 'Follow docs/PHASE-3-OMARCHY.md key setup first; this script will not disable signature checks.' >&2
            exit 1
        fi
    done
fi

packages=(omarchy omarchy-keyring libinput libinput-tools mesa)
printf '%s\n' 'Planned packages:' "${packages[@]}"
printf '%s\n' 'Optional when available in the configured repositories: vulkan-panfrost'
printf '%s\n' 'Not requested and intentionally excluded: omarchy-a, omarchy-a-dev, buffyboard, omactivity, folio-touch, wvkbd.'

if ((apply)); then
    # Use the current database only for the optional package hint. The actual
    # transaction below performs the sync and full upgrade in one step.
    if pacman -Si vulkan-panfrost >/dev/null 2>&1; then
        packages+=(vulkan-panfrost)
    else
        printf '%s\n' 'vulkan-panfrost is not available; using the Mesa driver from the configured repositories.'
    fi
    # A full sync/upgrade avoids Arch's partial-upgrade state.
    pacman -Syu --needed "${packages[@]}"
    refuse_touch_variant
    printf '%s\n' 'Original Omarchy packages installed. Configure laptop input and verify the session next.'
else
    printf '%s\n' "pacman -Syu --needed ${packages[*]}"
    printf '%s\n' 'Run with --apply only after reviewing docs/PHASE-3-OMARCHY.md.'
fi
