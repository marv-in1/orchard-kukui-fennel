#!/usr/bin/env bash
# Shared, read-only helpers for the Kukui bring-up scripts.
# This file is intended to be sourced, not executed.

KUKUI_PMOS_COMMIT=817ed870e92a64963d926354fb74c75090811fcc
KUKUI_KERNEL_VERSION=6.6.36
KUKUI_OMARCHY_KEY_FINGERPRINT=40DFB630FF42BCFFB047046CF0134EE680CAC571
KUKUI_ALARM_KEY_FINGERPRINT=68B3537F39A313B3E574D06777193F152BDBE6A6

kukui_die() {
    printf 'kukui: %s\n' "$*" >&2
    return 1
}

kukui_read_device_tree() {
    local file=$1
    [[ -r $file ]] || return 1
    tr '\0' '\n' <"$file" | sed '/^[[:space:]]*$/d'
}

# Print the Kukui board codename (for example fennel14 or juniper-sku16).
# Returns 1 when the running system is not identifiable as Kukui/MT8183.
kukui_board() {
    local model compatible hwid
    model=$(kukui_read_device_tree /proc/device-tree/model 2>/dev/null || true)
    compatible=$(kukui_read_device_tree /proc/device-tree/compatible 2>/dev/null || true)
    hwid=$(crossystem hwid 2>/dev/null || true)

    local text="${model}"$'\n'"${compatible}"$'\n'"${hwid}"
    text=${text,,}
    # DTS models use spaces ("fennel sku1"), while board identifiers use
    # hyphens ("fennel-sku1"). Check both representations.
    local normalized=${text//[[:space:]]/-}

    # More specific names must be tested before their shorter prefixes.
    local board
    for board in \
        fennel14 juniper-sku16 fennel-sku1 fennel-sku6 fennel-sku7 \
        kodama-sku16 kodama-sku272 kodama-sku288 kodama-sku32 \
        kakadu-sku22 katsu-sku32 katsu-sku38 krane-sku0 krane-sku176 \
        makomo-sku0 makomo-sku1 willow-sku0 willow-sku1 \
        krane kodama kakadu katsu juniper fennel damu kappa cozmo \
        kenzo willow burnet makomo cerise stern pico6 pico; do
        if [[ $text == *"$board"* || $normalized == *"$board"* ]]; then
            printf '%s\n' "$board"
            return 0
        fi
    done

    if [[ $text == *kukui* || $text == *mt8183* ]]; then
        printf 'kukui-unknown\n'
        return 2
    fi
    return 1
}

# Print possible DTB basenames for a board. Depthcharge normally selects the
# DTB from the FIT image; these names are for installation and verification.
kukui_dtb_candidates() {
    local board=${1:-}
    case $board in
        krane*) printf '%s\n' mt8183-kukui-krane-sku0.dtb mt8183-kukui-krane-sku176.dtb ;;
        kodama*) printf '%s\n' mt8183-kukui-kodama-sku16.dtb mt8183-kukui-kodama-sku32.dtb mt8183-kukui-kodama-sku272.dtb mt8183-kukui-kodama-sku288.dtb ;;
        kakadu*) printf '%s\n' mt8183-kukui-kakadu.dtb mt8183-kukui-kakadu-sku22.dtb ;;
        katsu*) printf '%s\n' mt8183-kukui-katsu-sku32.dtb mt8183-kukui-katsu-sku38.dtb ;;
        juniper*) printf '%s\n' mt8183-kukui-jacuzzi-juniper-sku16.dtb ;;
        fennel14*) printf '%s\n' mt8183-kukui-jacuzzi-fennel14.dtb mt8183-kukui-jacuzzi-fennel14-sku2.dtb ;;
        fennel-sku1) printf '%s\n' mt8183-kukui-jacuzzi-fennel-sku1.dtb ;;
        fennel-sku6) printf '%s\n' mt8183-kukui-jacuzzi-fennel-sku6.dtb ;;
        fennel-sku7) printf '%s\n' mt8183-kukui-jacuzzi-fennel-sku7.dtb ;;
        fennel*) printf '%s\n' mt8183-kukui-jacuzzi-fennel-sku1.dtb mt8183-kukui-jacuzzi-fennel-sku6.dtb mt8183-kukui-jacuzzi-fennel-sku7.dtb ;;
        damu) printf '%s\n' mt8183-kukui-jacuzzi-damu.dtb ;;
        kappa) printf '%s\n' mt8183-kukui-jacuzzi-kappa.dtb ;;
        cozmo) printf '%s\n' mt8183-kukui-jacuzzi-cozmo.dtb ;;
        kenzo) printf '%s\n' mt8183-kukui-jacuzzi-kenzo.dtb ;;
        willow*) printf '%s\n' mt8183-kukui-jacuzzi-willow-sku0.dtb mt8183-kukui-jacuzzi-willow-sku1.dtb ;;
        burnet) printf '%s\n' mt8183-kukui-jacuzzi-burnet.dtb ;;
        makomo*) printf '%s\n' mt8183-kukui-jacuzzi-makomo-sku0.dtb mt8183-kukui-jacuzzi-makomo-sku1.dtb ;;
        cerise) printf '%s\n' mt8183-kukui-jacuzzi-cerise.dtb ;;
        pico6) printf '%s\n' mt8183-kukui-jacuzzi-pico6.dtb ;;
        pico) printf '%s\n' mt8183-kukui-jacuzzi-pico.dtb ;;
        *) printf '%s\n' 'mt8183-kukui-*.dtb' ;;
    esac
}

kukui_require_aarch64() {
    [[ $(uname -m) == aarch64 || $(uname -m) == arm64 ]] || \
        kukui_die "dieses Skript muss auf aarch64 ausgefuehrt werden (gefunden: $(uname -m))"
}
