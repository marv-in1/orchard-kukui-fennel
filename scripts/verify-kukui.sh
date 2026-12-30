#!/usr/bin/env bash
# Read-only hardware and desktop diagnostics for a Kukui bring-up.
# By default all checks are attempted and the script exits 0. Use --strict to
# make missing required capabilities produce a nonzero exit status.
set -u

here=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=kukui-common.sh
source "$here/kukui-common.sh"

strict=0
for arg in "$@"; do
    case $arg in
        --strict) strict=1 ;;
        -h|--help)
            printf '%s\n' 'Usage: verify-kukui.sh [--strict]'
            printf '%s\n' 'Read-only diagnostics; no services or files are changed.'
            printf '%s\n' '--strict counts unavailable GPU/input/power/session checks as failures and rejects software GPU renderers.'
            exit 0 ;;
        *) printf 'Unknown argument: %s\n' "$arg" >&2; exit 2 ;;
    esac
done

failures=0
section() { printf '\n== %s ==\n' "$1"; }
check() {
    local label=$1
    shift
    if "$@"; then
        printf 'OK: %s\n' "$label"
    else
        printf 'FAIL: %s\n' "$label" >&2
        failures=$((failures + 1))
    fi
}
optional() {
    local label=$1
    shift
    if "$@"; then
        printf 'OK: %s\n' "$label"
    else
        if ((strict)); then
            printf 'FAIL: %s\n' "$label" >&2
            failures=$((failures + 1))
        else
            printf 'INFO: %s (optional/not available)\n' "$label"
        fi
    fi
}

# Informational GPU probes: a missing tool or a headless probe is not itself
# a failure when another probe can prove the hardware renderer.
diagnostic() {
    local label=$1
    shift
    if "$@"; then
        printf 'OK: %s\n' "$label"
    else
        printf 'INFO: %s (not available/headless)\n' "$label"
    fi
}

# Require an actual Panfrost/Mali renderer in at least one available GPU
# diagnostic, and reject explicit software-rendering implementations.
gpu_hardware_check() {
    local output= chunk
    if command -v eglinfo >/dev/null 2>&1; then
        if chunk=$(timeout 30 eglinfo -B 2>&1); then
            output+="$chunk"$'\n'
        fi
    fi
    if command -v glxinfo >/dev/null 2>&1; then
        if chunk=$(timeout 30 glxinfo -B 2>&1); then
            output+="$chunk"$'\n'
        fi
    fi
    if command -v vulkaninfo >/dev/null 2>&1; then
        if chunk=$(timeout 30 vulkaninfo --summary 2>&1); then
            output+="$chunk"$'\n'
        fi
    fi
    [[ -n $output ]] || return 1
    if grep -Eiq 'llvmpipe|lavapipe|softpipe|swrast|software rasterizer|software renderer' <<<"$output"; then
        return 1
    fi
    grep -Eiq 'panfrost|mali' <<<"$output"
}

section 'System and board'
uname -a
printf 'architecture: %s\n' "$(uname -m)"
printf 'device-tree model: '; kukui_read_device_tree /proc/device-tree/model || printf '(not available)\n'
printf 'device-tree compatible:\n'; kukui_read_device_tree /proc/device-tree/compatible || printf '(not available)\n'
board_detected=0
dtb_candidates=()
if board=$(kukui_board); then
    board_detected=1
    printf 'detected board: %s\n' "$board"
    mapfile -t dtb_candidates < <(kukui_dtb_candidates "$board")
    printf 'possible DTBs:\n'; printf '  %s\n' "${dtb_candidates[@]}"
else
    printf 'FAIL: no unique Kukui board detected\n' >&2
    failures=$((failures + 1))
fi

section 'Kernel, DTBs and modules'
printf 'running kernel: %s\n' "$(uname -r)"
if [[ -d /boot/dtbs ]]; then
    find /boot/dtbs -type f -name 'mt8183-kukui*.dtb' -print | sort
else
    printf '%s\n' 'No /boot/dtbs directory; check the custom kernel installation.'
fi
if ((board_detected)); then
    dtb_found=0
    for candidate in "${dtb_candidates[@]}"; do
        if find /boot/dtbs -type f -name "$candidate" -print -quit 2>/dev/null | grep -q .; then
            dtb_found=1
            break
        fi
    done
    if ((dtb_found)); then
        check "MT8183 DTB for $board is installed" true
    else
        check "MT8183 DTB for $board is installed" false
    fi
else
    check 'MT8183 Kukui DTB is installed' bash -c "find /boot/dtbs -type f -name 'mt8183-kukui*.dtb' -print -quit 2>/dev/null | grep -q ."
fi
check 'Panfrost DRM driver is bound to a device' bash -c '
    for device in /sys/bus/platform/drivers/panfrost/*; do
        [[ -L $device ]] || continue
        case ${device##*/} in uevent|module) continue ;; esac
        exit 0
    done
    exit 1
'

section 'Display and GPU'
if [[ -d /sys/class/drm ]]; then
    for card in /sys/class/drm/card*; do
        [[ -e $card ]] || continue
        printf '%s: ' "$card"
        cat "$card/status" 2>/dev/null || true
    done
else
    optional 'DRM sysfs entries' false
fi
if [[ -d /dev/dri ]]; then
    ls -l /dev/dri
else
    optional 'DRM device nodes' false
fi
if command -v eglinfo >/dev/null 2>&1; then
    diagnostic 'eglinfo renders/initializes' timeout 30 eglinfo -B
else
    diagnostic 'eglinfo renders/initializes' false
fi
if command -v glxinfo >/dev/null 2>&1; then
    diagnostic 'glxinfo reports renderer' timeout 30 glxinfo -B
else
    diagnostic 'glxinfo reports renderer' false
fi
if command -v vulkaninfo >/dev/null 2>&1; then
    diagnostic 'Vulkan summary' timeout 30 vulkaninfo --summary
else
    diagnostic 'Vulkan summary' false
fi
optional 'Hardware GPU renderer (Panfrost/Mali; no software renderer)' gpu_hardware_check

section 'Keyboard and touchpad'
if command -v libinput >/dev/null 2>&1; then
    optional 'libinput devices' libinput list-devices
else
    optional 'libinput devices' false
fi
if [[ ${XDG_SESSION_TYPE:-} == wayland ]] && command -v hyprctl >/dev/null 2>&1; then
    optional 'Hyprland input devices' hyprctl devices
else
    optional 'Hyprland input devices' false
fi

section 'Power and battery'
if command -v upower >/dev/null 2>&1; then
    optional 'UPower devices' upower -e
    for device in $(upower -e 2>/dev/null | grep -i battery || true); do
        upower -i "$device" 2>/dev/null || true
    done
else
    optional 'UPower devices' false
fi
battery_found=0
for supply in /sys/class/power_supply/*; do
    [[ -e $supply ]] || continue
    supply_type=$(cat "$supply/type" 2>/dev/null || true)
    printf '%s: %s\n' "$supply" "$supply_type"
    [[ $supply_type == Battery ]] && battery_found=1
done
if ((battery_found)); then
    printf 'OK: Battery power supply\n'
else
    optional 'Battery power supply' false
fi

section 'Desktop services'
for unit in NetworkManager.service pipewire.service wireplumber.service greetd.service; do
    if command -v systemctl >/dev/null 2>&1; then
        optional "$unit active" systemctl is-active --quiet "$unit"
    else
        optional "$unit active" false
    fi
done
if command -v systemctl >/dev/null 2>&1; then
    optional 'Omarchy user session unit' systemctl --user is-active omarchy-hyprland.service
else
    optional 'Omarchy user session unit' false
fi

section 'Recent kernel errors'
if command -v journalctl >/dev/null 2>&1; then
    journalctl -b -p err --no-pager -n 80 2>/dev/null || true
fi

printf '\nDiagnostic failures: %s\n' "$failures"
if ((strict && failures > 0)); then exit 1; fi
exit 0
