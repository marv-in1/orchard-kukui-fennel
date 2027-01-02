# Kukui Fennel SKU6 — v15 Linux 7.3.7 kernel test

## Image

- File: `kukui-omarchy-fennel-8g-v15.img`
- Board: Google Fennel SKU6, MediaTek MT8183, aarch64
- Base: Arch Linux ARM with the original Omarchy Desktop 4.6.3-1
- Kernel: **Nura `7.3.7-mt81`** (Linux 7.3.7)
- Size: 8 GiB (`8589934592` bytes)
- SHA-256: `adc5cbaea23f61872aaf4e18c258da8851e6c5a38bd42c5a221574f27b7ccd62`
- Status: statically built and verified; **fresh hardware boot test pending**

V14 remains the last hardware-confirmed image and is preserved unchanged at
SHA-256 `ab935110bfc29ce838f110631dff18bf7cbd17fb8e181bf3b8f1ff6a7f478e18`.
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

## Hardware tests required after flashing

1. Cold-boot V15 from USB and confirm `uname -r` is `7.3.7-mt81`.
2. Reach the Omarchy desktop without the `rootpart` emergency shell.
3. Recheck Wi-Fi (`ath10k_sdio`), Panfrost GPU, keyboard, touchpad, and
   touchscreen. The V14 DTBs are intentional; any regression must be diagnosed
   before replacing them with Nura's newer DTBs.
4. Recheck internal/HDMI audio, including the TDM output pin control, lock/unlock,
   battery reporting, and deep suspend/resume.
5. Keep camera, lid/tablet-mode, touchpad phantom-input, missing `bt-agent`, and
   headset noise issues separate; V15 does not claim to fix them.

For a user-session audio test, use the `alarm` session environment and a local
test WAV. List the available sources and sinks first so the HDMI target can be
selected from the output of the running 7.3.7 kernel:

```bash
runuser -u alarm -- env XDG_RUNTIME_DIR=/run/user/1000 pw-cat -l
runuser -u alarm -- env XDG_RUNTIME_DIR=/run/user/1000 \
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
