# DRAFT PR description — not ready to submit

**Title:** Add Google Kukui (MT8183) support

## Summary

Add a reproducible bring-up kit for running the original Omarchy desktop on a
Google Kukui/MT8183 Chromebook with Arch Linux ARM, a pinned pmOS kernel and
Depthcharge. The desktop is the original `omacom/omarchy` Hyprland/Quickshell
variant, not OrchardLinux's touch-oriented `omarchy-a` package.

## Tested hardware

Target: Lenovo IdeaPad Flex 3 Chromebook (MT8183, board family `fennel`),
SKU TODO. No hardware was available while preparing this draft, so this target
is not claimed as tested.

## Working / not working

TODO: fill in only from the phase 4 test protocol. At preparation time, boot,
display, keyboard, touchpad, Wi-Fi, GPU acceleration, sleep/wake, battery,
cover detection and brightness are all unverified on the target.

## Reproduction

1. Enable developer mode after backing up data and identify the board with
   `crossystem hwid`.
2. Install a minimal Arch Linux ARM aarch64 base using the phase 1 procedure.
3. Build the pinned pmOS MT8183 kernel and pack its Kukui DTBs with
   `mkdepthcharge`.
4. Configure the official Omarchy aarch64 repository and install `omarchy`,
   not `omarchy-a`.
5. Run `scripts/verify-kukui.sh` and record the results.

## Open upstream questions

- The current Orchard device schema is Apple-oriented and does not accept a
  Google Kukui device description unchanged.
- The kernel recipe needs review for Orchard's package and boot-hook design.
- Panfrost is the expected GPU path; PowerVR is not the MT8183 GPU path.

## Testing

Shell syntax and dry-run checks were performed in the preparation environment.
No hardware installation or boot test was performed. A product PR requires the
hardware evidence and upstream schema decision described in `docs/PHASE-5-PR.md`.
