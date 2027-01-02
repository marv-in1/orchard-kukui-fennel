# Kukui Fennel SKU6 — v13 test image

## Image

- File: `kukui-omarchy-fennel-8g-v13.img`
- Board: Google Fennel SKU6, MediaTek MT8183, aarch64
- Base: Arch Linux ARM with the original Omarchy Desktop 4.6.3-1
- Kernel: `6.12.87-mt81` (Nura/pmOS-derived test kernel)
- Size: 8 GiB (`8589934592` bytes)
- SHA-256: `e5cda532606f69ad191d0eabec72af41687692fbef91d53a46aad014b6a2c46f`
- Status: fresh hardware boot tested; HDMI audio and password unlock confirmed. V14 is the current userspace candidate.

V12 is preserved unchanged at SHA-256
`e728a0b1a8e714ba2d9e76b2fe6a1ee9a26b066f7dd164df1474d59d1edcf483`.
V11 and V10 also remain preserved fallbacks.

## Why V13 is needed

The V12 fresh boot confirmed that its root-filesystem module had the patched
hash, but `TDM_OUT_PINCTRL` still remained `Off` during playback. The cause was
that `mkinitcpio.conf` explicitly includes `mt8183-da7219-max98357` in the
initramfs. The early initramfs therefore loaded the original module before the
root filesystem was mounted.

V13 replaces the module in **both** locations:

```text
/lib/modules/6.12.87-mt81/kernel/sound/soc/mediatek/mt8183/mt8183-da7219-max98357.ko.zst
/boot/initramfs-kukui.img  (early cpio module inside the initramfs)
```

The signed Depthcharge/FIT ramdisk is rebuilt with the same patched initramfs.
The source patch remains `config/0004-mt8183-hdmi-tdm-pinctrl.patch`.

## Static verification completed

- The early uncompressed cpio was edited at archive level; only the intended
  module entry changed. The compressed main cpio is byte-identical to V12.
- Patched initramfs SHA-256:
  `9425e6a66793d3b8be464ca44dd0d701593bc2ab1b84674717bfb1558f57d912`.
- Patched module SHA-256:
  `744a7b42540396243e15468f228150b302cfcc5b46929f69caa29c0440a6dedf`.
- The new Depthcharge image signature verifies with the development key.
- The FIT kernel decompresses to the exact V11 kernel; all three SKU DTBs are
  unchanged.
- KernelA and KernelB are identical and contain the new FIT.
- The Legacy partition is unchanged.
- The complete V13 root partition matches the verified staging root;
  `e2fsck -fn` is clean.
- No proprietary firmware blobs, SSH private keys, or private vboot keys were
  added.

The signed kernel partition artifact has SHA-256:
`7e463280e5fde715169ae683a8bb8df998d3a785a22e8746f6ab0f92665d2992`.

## Fresh-boot hardware results and remaining tests

1. Cold-boot V13 from USB and reach the Omarchy desktop without the `rootpart`
   emergency shell — **confirmed**.
2. Confirm that the early initramfs loads the patched module. During HDMI
   playback, `TDM_OUT_PINCTRL` must be `On`, and the test tone must be audible
   on the external TV/monitor — **confirmed on the fresh V13 boot**.
3. Lock-screen password unlock — **confirmed**; the post-unlock status returned
   `locked:false`. Application launching and backgrounds initially exposed
   missing userspace packages; the live fixes are included in V14 and still
   need a fresh-boot regression test there.
4. Wi-Fi/SSH, keyboard, touchpad, touchscreen, battery indicator, Bluetooth,
   speaker, microphone, and suspend/resume were previously confirmed on the
   running test system; recheck them on V14.
5. Keep camera, lid/tablet-mode, touchpad phantom-input, and `bt-agent.service`
   issues separate; V13 and V14 do not claim to fix them.

For a user-session audio test, use the `alarm` session environment and a local
test WAV (the diagnostic WAV is not included in the image):

```bash
runuser -u alarm -- env XDG_RUNTIME_DIR=/run/user/1000 \
  pw-cat -p --target alsa_output.platform-mt8183-sound.playback.7.0 \
  /path/to/test-tone.wav
```

## Reproduction and scope

Apply `config/0004-mt8183-hdmi-tdm-pinctrl.patch` to
`sound/soc/mediatek/mt8183/mt8183-da7219-max98357.c`, rebuild the module with
the existing 6.12.87-mt81 configuration, and replace it in both the root
filesystem and the early initramfs cpio. Rebuild the initramfs/FIT with the same
kernel, command line, and DTBs, then write the signed image to KernelA and
KernelB. Binary modules, initramfs images, signing keys, and USB images are not
stored in Git.

This image does **not** contain a Linux 7.x kernel. The 7.x evaluation remains
pending until the V14 hardware tests and regression checks are complete.
