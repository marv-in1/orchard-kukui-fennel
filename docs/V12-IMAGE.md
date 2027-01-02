# Kukui Fennel SKU6 — v12 test image

> **Superseded for HDMI audio:** the V12 fresh boot loaded the original module
> from the early initramfs even though the root module was patched.
> `TDM_OUT_PINCTRL` consequently remained `Off`. Use V13, which patches both
> the root module and the initramfs/FIT ramdisk; see `V13-IMAGE.md`.

## Image

- File: `kukui-omarchy-fennel-8g-v12.img`
- Board: Google Fennel SKU6, MediaTek MT8183, aarch64
- Base: Arch Linux ARM with the original Omarchy Desktop 4.6.3-1
- Kernel: `6.12.87-mt81` (Nura/pmOS-derived test kernel)
- Size: 8 GiB (`8589934592` bytes)
- SHA-256: `e728a0b1a8e714ba2d9e76b2fe6a1ee9a26b066f7dd164df1474d59d1edcf483`
- Status: statically built and verified; **fresh hardware boot test pending**

The v11 image is preserved unchanged. Its SHA-256 remains:

```text
b3aa7c398d2d4a32dc28faa38825b0947f6750f8e707997165b818f0cc577ed9
```

## Change from v11: HDMI audio DAPM route

The Fennel SKU6 uses the `mt8183_da7219_rt1015p` sound-card variant. In the
6.12.87 source used for the test kernel, that variant inherits the
`max98357` DAPM route table, in which this route was commented out:

```c
{"I2S Playback", NULL, "TDM_OUT_PINCTRL"},
```

The route is backported as `config/0004-mt8183-hdmi-tdm-pinctrl.patch`.
It enables the TDM output pin control while HDMI/I²S playback is active.
The same route is present in the locally examined newer Linux source; no
upstream commit ID is claimed by this document.

On the running test system, playback before the patch had active `HDMI`, `TDM`,
`I2S Playback`, and `SDB` widgets, but `TDM_OUT_PINCTRL` remained `Off`.
After loading the patched module, `TDM_OUT_PINCTRL` became `On`, and a
10-second 440 Hz test tone was audible on the external TV. This is a hardware
observation on the running system, not a substitute for a fresh V12 boot test.

V12 changes only the root-filesystem copy of:

```text
/lib/modules/6.12.87-mt81/kernel/sound/soc/mediatek/mt8183/mt8183-da7219-max98357.ko.zst
```

The kernel, initramfs, FIT, DTBs, KernelA/KernelB, and Legacy boot data are
unchanged from v11. No proprietary firmware blob is added.

## Static verification completed

- V12 was created as a sparse copy of V11; V11 was not modified.
- Only **4 changed 4 KiB blocks** were synchronized from the verified V12 root
  into the V12 image.
- The complete V12 root partition matches the verified V12 root filesystem
  byte-for-byte.
- `e2fsck -fn` reports a clean root filesystem.
- The boot/legacy prefix and trailing sectors are identical to V11.
- The patched module is present byte-for-byte; its compressed SHA-256 is:

  ```text
  744a7b42540396243e15468f228150b302cfcc5b46929f69caa29c0440a6dedf
  ```

- Existing `modules.dep` and `modules.alias` entries for the machine driver are
  retained, so normal module auto-loading remains available.
- No SSH private keys, private vboot keys, or proprietary firmware blobs were
  added.

## Hardware tests required after flashing

1. Cold-boot V12 from USB and reach the Omarchy desktop without the `rootpart`
   emergency shell.
2. Confirm that the patched module is loaded and that HDMI audio is audible with
   an external TV/monitor.
3. Recheck the V11 pending regressions: lock-screen password unlock,
   application launching, and desktop backgrounds.
4. Recheck Wi-Fi/SSH, keyboard, touchpad, touchscreen, battery indicator,
   Bluetooth, speaker, microphone, and suspend/resume.
5. Keep the previously unresolved camera, lid/tablet-mode, touchpad
   phantom-input, and `bt-agent.service` issues separate; do not claim they are
   fixed by V12.

For a user-session audio test, use the `alarm` session environment and a local
test WAV (the diagnostic WAV is not included in the image):

```bash
runuser -u alarm -- env XDG_RUNTIME_DIR=/run/user/1000 \
  pw-cat -p --target alsa_output.platform-mt8183-sound.playback.7.0 \
  /path/to/test-tone.wav
```

During playback, the following debugfs widgets should be `On`, including
`TDM_OUT_PINCTRL`:

```text
/sys/kernel/debug/asoc/mt8183_da7219_rt1015p/dapm/TDM_OUT_PINCTRL
/sys/kernel/debug/asoc/mt8183_da7219_rt1015p/11220000.audio-controller:mt8183-afe-pcm/dapm/HDMI
/sys/kernel/debug/asoc/mt8183_da7219_rt1015p/11220000.audio-controller:mt8183-afe-pcm/dapm/TDM
```

## Reproduction and scope

Apply `config/0004-mt8183-hdmi-tdm-pinctrl.patch` to
`sound/soc/mediatek/mt8183/mt8183-da7219-max98357.c` in the 6.12.87-mt81
source tree, rebuild that module with the existing kernel configuration, compress
it with `zstd`, and replace the corresponding file in the root filesystem. The
binary module and USB image are intentionally not stored in Git.

This image does **not** contain a Linux 7.x kernel. The 7.x evaluation remains
pending until the V12 hardware tests and regression checks are complete.
