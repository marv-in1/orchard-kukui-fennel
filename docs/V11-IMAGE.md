# Kukui Fennel SKU6 — v11 test image

## Image

- File: `kukui-omarchy-fennel-8g-v11.img`
- Board: Google Fennel SKU6, MediaTek MT8183, aarch64
- Base: Arch Linux ARM with the original Omarchy Desktop 4.6.3-1
- Kernel: `6.12.87-mt81` (the existing Nura/pmOS-derived test kernel)
- Size: 8 GiB (`8589934592` bytes)
- Status: statically built and verified; **not yet hardware-boot-tested**

The v10 image is preserved unchanged. Its SHA-256 remains:

```text
1aeea748e3ab8394bca0b6c03063591cbce7afc2c31fc001daac301b91ab56e4
```

## Changes from v10

### Omarchy shell, lock screen, and PAM

The following packages were added from the configured Arch/Omarchy repositories:

- `socat 1.8.1.3-2`
- `omarchy-screensaver 1.3.1-1`
- `python-gobject 3.58.2-1`
- `gobject-introspection-runtime 1.86.0-2`
- `libgirepository 1.86.0-2`

Their pacman local-database entries and package files are included. The image also includes `/etc/pam.d/omarchy-lock-password`, generated with Omarchy's own `omarchy-apply-lock` setup command.

These changes address the live-system failures found during v10 testing:

- `omarchy-shell` could not use its fast IPC path because `socat` was missing.
- The screensaver executable was missing.
- The idle helper could not import `gi.require_version` because `python-gobject` was missing.
- The lock plugin rejected locking with `missing-pam` because `/etc/pam.d/omarchy-lock-password` had not been generated.

The lock screen was visibly confirmed on the running test system after these changes. A fresh boot of v11 must still be tested.

### HDMI audio DTB

KernelA and KernelB contain a newly signed Depthcharge/FIT image. The kernel and initramfs are identical to the extracted v10 components. The Fennel SKU1 and SKU7 DTBs are also unchanged.

For Fennel SKU6 only, the exact v10 DTB was modified with two semantically related additions:

```dts
// IT6505 DPTX node
phandle = <0x9d>;

// mt8183-sound node
mediatek,hdmi-codec = <0x9d>;
```

No older USB, touchscreen, or other DTB changes from the earlier prepared HDMI artifact were carried over. The resulting DTB was checked against the exact v10 DTB: the only semantic differences are the new IT6505 phandle and the `mediatek,hdmi-codec` property.

**HDMI audio is included as a test fix, not as a confirmed working feature.** It must be tested with an external display/TV after booting v11.

## Static verification completed

- GPT partition layout is identical to v10.
- KernelA and KernelB are identical to each other.
- The final KernelA signature verifies with the development `kernel_subkey.vbpubk` key.
- Kernel and initramfs extracted from the new FIT match the v10 components.
- SKU1 and SKU7 DTBs match v10; SKU6 has only the two intended additions.
- The complete root partition in the final image matches the verified v11 root filesystem byte-for-byte.
- `e2fsck -fn` reports a clean root filesystem.
- The new package files, pacman database entries, and PAM configuration are present.
- The Legacy partition is unchanged from v10; the primary Depthcharge KernelA/KernelB path is the one updated for this test.
- No SSH private keys or private vboot keys are included in the image payload.
- No proprietary firmware blobs were added.

## Hardware tests required after flashing

1. Cold boot from USB and reach the Omarchy login/desktop without the `rootpart` emergency shell.
2. Confirm the lock screen, password unlock, application launching, and desktop backgrounds.
3. Test the lock-symbol key. It was previously mapped to `KEY_SLEEP`; do not assume the permanent key remap is included unless it is explicitly added later.
4. Connect an external monitor/TV and test both HDMI video and HDMI audio.
5. Recheck Wi-Fi/SSH, keyboard, touchpad, touchscreen, battery indicator, Bluetooth, speaker, microphone, and suspend/resume.
6. Recheck the previously unresolved camera, lid/tablet-mode, touchpad phantom-input, and `bt-agent.service` issues.

Useful read-only checks after login:

```bash
omarchy-shell shell ping
omarchy-shell lock status
pactl list short sinks
pactl list short sources
hyprctl monitors
dmesg | grep -iE 'it6505|hdmi|da7219|rt1015|pipewire|wireplumber' | tail -100
```

For user-session commands, use the `alarm` session environment. Do not treat an idle/suspended PipeWire sink alone as proof of an audio failure.

## Flashing

Identify the USB stick carefully with `lsblk`; do not select the internal eMMC or a data disk. After unmounting its partitions, flash the image with the appropriate device node:

```bash
sudo dd if=kukui-omarchy-fennel-8g-v11.img of=/dev/sdX bs=4M conv=fsync status=progress
```

Replace `/dev/sdX` with the actual whole USB device, not a partition such as `/dev/sdb1`.

## Scope and next step

This image does **not** contain a Linux 7.x kernel. The 7.x port should be evaluated only after the v11 hardware tests and regression checks. Diagnostic-only live packages such as `mesa-utils` and `v4l-utils`, and the experimental `91-kukui-capture-channels.conf`, are not included in v11.
