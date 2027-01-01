# orchard-kukui

Experimental port of the **original Omarchy Desktop** to Google Kukui Chromebooks with MediaTek MT8183 (ARM64), initially the Lenovo IdeaPad Flex 3 Chromebook (`fennel`).

## Status

- Base system: **Arch Linux ARM/aarch64**
- Desktop: **original Omarchy 4.6.3-1**, not Omarchy A and not the touch-only packages
- Kernel: custom Nura/pmOS **6.12.87-mt81** build with input and audio configuration changes
- USB image assembly and static verification are working
- Current test image: **v3-based DE layout image** `kukui-omarchy-fennel-8g-v3-de.img`; hardware boot testing is still required
- DE image SHA-256: `3555ecc73878a06cfeef71a82404bbd6c6698fe4007d05cb578f0779d1c4a426`
- The DE image changes only console/XKB and Hyprland keyboard layout files; the original v3 image remains the unchanged fallback
- v4–v6 are historical experimental images and are not the recommended test baseline
- Hardware report for v3: keyboard and touchpad work; audio and touchscreen still do not work; other functions are reported as apparently working, with a detailed matrix pending
- The exact Fennel SKU must still be identified on the device; see `docs/HARDWARE-TEST.md` for results and diagnostics

## Goals and constraints

- Use **Arch Linux ARM**, not Alpine or Debian, as the base system.
- Use the **original Omarchy Desktop**, not Omarchy A, `buffyboard`, `wvkbd`, or other touch-only packages.
- Do **not** add proprietary firmware blobs to the kernel or the Orchard Linux PR. ChromeOS images are used only as read-only analysis references.
- Do not claim boot, GPU, input, audio, Wi-Fi, suspend, battery, cover, or brightness support without hardware evidence.
- The eventual Orchard Linux PR must account for Orchard's current Apple-oriented device/platform schema and its pinned Linux 7.4.0 kernel base.

## Repository layout

```text
README.md
.gitignore
docs/
  PHASES.md              Bring-up phases and verification steps
  IMAGE.md               USB image layout, build and flash notes
  DE-LAYOUT.md           v3-based German keyboard test image
  CHROMEOS-REA.md        ChromeOS/REA analysis and hardware findings
  SOURCE-ATTRIBUTION.md  ChromeOS, VelvetOS, Nura/pmOS and Omarchy sources
  HARDWARE-TEST.md       Hardware results and next diagnostics
  SSH-RECOVERY.md        Historical v6 USB recovery notes
  ORCHARD-KERNEL.md      Orchard kernel/version and PR constraints
  FENNEL.md              Fennel board notes
  TROUBLESHOOTING.md     Diagnostics and known issues
  SOURCES.md             General source references and kernel pins
scripts/
  assemble-kukui-image.sh
  verify-kukui.sh
  kukui-usb-gadget       USB RNDIS/ECM gadget setup for the recovery image
  kukui-usb-role         Select USB-C device mode after root mount
  ...                    Bring-up and boot-asset helpers
config/
  0001-fennel-usb-gadget.patch
                         Fennel OTG/role-switch DTB change for v6
  0002-mtu3-optional-vbus.patch
                         Optional MTU3 VBUS regulator handling
  0003-mtu3-host-first.patch
                         Host-first OTG initialization and host fallback
  ssh/00-kukui-ssh.conf  Key-only root SSH configuration
  vconsole.conf          German console and XKB layout for the DE test image
  systemd/               Role-switch, gadget and static USB network configuration
  mkinitcpio.conf
  kernel-6.12.87-kukui-input.aarch64
  ...                    pacman, Hyprland, fstab and systemd examples
pr/
  ...                    Draft Orchard device, compatibility and kernel recipe files
```

Large USB images, downloaded ChromeOS images, kernel source trees, package caches, and other build artifacts are intentionally not stored in Git.

## Building and testing

1. Prepare the Arch rootfs, kernel, DTBs, initramfs, and signed Depthcharge assets as described in `docs/IMAGE.md` and `docs/CHROMEOS-REA.md`.
2. Assemble the USB image with `scripts/assemble-kukui-image.sh`; the required environment variables are documented in `docs/IMAGE.md`.
3. Verify the image with `sfdisk`, `cgpt`, and `scripts/verify-kukui.sh`.
4. Flash only after identifying the USB device with `lsblk`.
5. Boot with the **stick on USB-A and the PC on USB-C**, then record the role-switch, SSH, audio, and touchscreen results.

## PR preparation

`pr/` contains drafts only, not a ready-to-submit contribution. Orchard's current device schema is Apple-oriented, and its pinned upstream kernel is Linux 7.4.0. A Kukui contribution therefore needs either a port to that kernel series or a separate Kukui platform/package using the pmOS kernel.

## Firmware and extracted artifacts

No proprietary firmware blobs are included in the kernel or intended for the PR.
ChromeOS firmware was inspected only as a read-only reference. Extracted images,
DTBs, modules, firmware blobs, and REA raw data remain local under `.build/` and
are not published in GitHub; see `docs/SOURCE-ATTRIBUTION.md` for the complete
source and artifact breakdown.

## License

GPL-2.0-or-later. See `LICENSE`. Individual kernel patches retain their original licenses.
