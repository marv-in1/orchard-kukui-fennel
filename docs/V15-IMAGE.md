# Kukui Fennel SKU6 — v15 Linux 7.3.7 kernel test

## Image

- File: `kukui-omarchy-fennel-8g-v15.img`
- Board: Google Fennel SKU6, MediaTek MT8183, aarch64
- Base: Arch Linux ARM with the original Omarchy Desktop 4.6.3-1
- Kernel: **Nura `7.3.7-mt81`** (Linux 7.3.7)
- Size: 8 GiB (`8589934592` bytes)
- SHA-256: `adc5cbaea23f61872aaf4e18c258da8851e6c5a38bd42c5a221574f27b7ccd62`
- Status: statically verified; fresh hardware boot and core regression tests passed;
  Bluetooth audio is confirmed with **Sound On-Ear BT**, including reconnection
  after suspend; QCA NVM and `bt-agent` warnings remain

V14 remains the previous hardware-confirmed fallback and is preserved unchanged
at SHA-256 `ab935110bfc29ce838f110631dff18bf7cbd17fb8e181bf3b8f1ff6a7f478e18`.
V15 is a separate kernel-test image; V14 was not overwritten.

## Kernel source and provenance

The kernel and modules come from the official Nura package repository:

```text
Package: linux-nura-mediatek-mt81-7.3.7-r0.apk
URL: https://mirror.nura.eco/postmarketos/main/aarch64/linux-nura-mediatek-mt81-7.3.7-r0.apk
Package SHA-256: e56f8dbad4b9acd318b8bb3e5812183ced3925bc98a2bfdd9d7118e0a5ef5ee8
Package license: GPL-2.0-only
Kernel release: 7.3.7-mt81
```

The package contains the kernel, 1,065 module files, kernel config, System.map,
and MT8183/Kukui DTBs. V15 uses the Nura kernel and module tree, but **retains
the hardware-tested V14 Fennel SKU1/SKU6/SKU7 DTBs** for this first test. The
Nura 7.3.7 DTBs are not silently substituted: their IT6505/HDMI representation
is different and would need a separate semantic review.

The replacement initramfs was generated on the Arch test system with:

```bash
mkinitcpio -k 7.3.7-mt81 -c /etc/mkinitcpio.conf \
  -g /tmp/initramfs-7.3.7-mt81.img
```

It contains only `7.3.7-mt81` modules. The signed Depthcharge artifact has
SHA-256 `cd880c8bc64cabb055531b502667f6870c1b4bde71ef706ac74a1e3b1c1929b0`;
the initramfs has SHA-256
`6baf38e60a95d2276009dff82a48f22f260621aff8b2949562445b6fd5a9eb62`.

## Static verification completed

- `vbutil_kernel` reports a valid keyblock signature and successful body
  verification for the V15 kernel partition.
- KernelA and KernelB contain the same signed kpart and zero padding.
- The kernel command line remains:
  `kern_guid=%U console=tty1 root=LABEL=rootpart rootwait ro loglevel=4`.
- The GPT prefix, Legacy partition, and trailing sectors are unchanged from V14.
- The complete V15 root partition matches the verified working root byte-for-byte.
- `e2fsck -fn` reports a clean root filesystem.
- The root payload contains 1,069 files, including the complete Nura module tree,
  kernel config, System.map, and replacement initramfs.
- No proprietary firmware blobs or private credential files were included in
  the payload. Signing keys and binary images are not stored in Git.

## Hardware validation completed (2027-01-02)

A fresh USB boot succeeded without the `rootpart` emergency shell. The device
reported `Google fennel sku6 board` and `uname -r` = `7.3.7-mt81`.

Confirmed on V15:

- `omarchy-shell shell desktopReady` returned `true`; a test `foot` window was
  mapped and visible, and the user confirmed the terminal and Tokyo Night
  background. The test terminal was closed afterward.
- Hyprland showed `eDP-1` at 1366x768@60.077 and `DP-1` at 1920x1080@30.
- Panfrost was bound to `13040000.gpu`; the kernel initialized Mali-G72
  (`id 0x6221`) and Hyprland used the DRM backend.
- The user confirmed keyboard, touchpad, and touchscreen input.
- `wlan0` using `ath10k_sdio` stayed connected to the FRITZ!Box with
  `192.168.178.40/24`, including after resume.
- `Sound On-Ear BT` (`41:42:32:B4:A0:BB`) paired, became trusted and connected,
  and its Bluetooth sink produced an audible test tone (`pw-cat` returned `0`).
  It reconnected automatically after a second deep suspend/resume. Bluetooth
  microphone input was not tested.
- Short test tones were audible through both internal speakers and HDMI. Both
  `pw-cat` invocations returned `0`. The internal sink was restored to its
  original muted state after the test.
- `omarchy-shell lock lock` succeeded and the user unlocked with a password.
  The post-unlock status was `locked:false`, `lastEvent:unlocked`, and
  `passwordPam:true`; no failed user units remained.
- The journal recorded `PM: suspend entry (deep)` and `PM: suspend exit`.
  After resume, the user confirmed the desktop returned; Wi-Fi, both monitors,
  and Omarchy were also verified again.
- UPower exposed battery `sbs-12-000b` as model `L20D3PG` (58% at the final
  check). USB sysfs devices were also detected.

Open issues and warnings:

- The earlier Fairbuds test was inconclusive because its batteries were empty.
  Bluetooth was successfully tested with Sound On-Ear BT instead. The QCA6390
  controller remains present, but the kernel requests the missing
  `qca/nvm_00440302_i2s.bin`; only other QCA NVM variants are installed.
  `bt-agent.service` also fails because `/usr/bin/bt-agent` is missing. No
  firmware file was changed during diagnosis.
- Kernel messages included a GPIO7 request conflict involving `2-002c` and
  `elan_i2c` `2-0015`, a long ASoC driver-name warning, a `Playback_2` backend
  warning, QCA NVM errors, and battery estimated-time/energy property errors.
  These need separate review even though the core tests passed.
- Camera, lid/tablet-mode handling, touchpad phantom input, and headset
  noise/buttons were not retested on V15; their earlier findings remain open.

For another user-session audio test, use the `alarm` session environment and a
local test WAV. List sinks with `pactl` (this PipeWire version does not support
`pw-cat -l`), then select a target from that list:

```bash
runuser -u alarm -- env XDG_RUNTIME_DIR=/run/user/1000 \
  DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
  pactl list short sinks
runuser -u alarm -- env XDG_RUNTIME_DIR=/run/user/1000 \
  DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
  pw-cat -p --target TARGET_FROM_LIST_ABOVE /path/to/test-tone.wav
```

## Reproduction and scope

Start with V14, install the Nura 7.3.7 module tree, generate the initramfs with
the command above, and pack the Nura kernel with the new initramfs and the
unchanged V14 DTBs using `mkdepthcharge`. Write the signed kpart to KernelA and
KernelB, then synchronize the changed root blocks into a separate V15 image.
The build does not include a proprietary firmware blob or a private signing key
in Git.

This is a kernel-version test, not yet a complete port of Nura's 7.3.7 DTBs or an
Orchard Linux pull request.

## SD-card clone

A 64 GB SD-card installation was made from this V15 system and fresh-boot
tested. The card-reader boot, desktop, input, Wi-Fi, GPU, internal/HDMI/Bluetooth
audio, lock, and deep suspend/resume were confirmed. The SD boot initially
exposed the missing board-specific HDMI mux route; the minimal route is now
persisted with `alsactl store` and verified after reboot. See
[SD-INSTALL.md](SD-INSTALL.md) for the partition layout, clone procedure,
persistent audio fix, and duplicate-identifier boot safety notes.
