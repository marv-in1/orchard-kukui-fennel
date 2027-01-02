# v10 Kukui USB image

- File: `kukui-omarchy-fennel-8g-v10.img`
- Size: 8 GiB (8,589,934,592 bytes)
- SHA-256: `1aeea748e3ab8394bca0b6c03063591cbce7afc2c31fc001daac301b91ab56e4`
- Base: v9; KernelA, KernelB, Legacy, and the partition layout are identical to v9.
- Board: Google Fennel SKU6, MediaTek MT8183, aarch64.

## Included fixes

- v9 German keyboard layout, NetworkManager/SSH, SKU6 touchscreen reset delay,
  brightness support, and persistent direct-ALSA speaker configuration.
- `keyd` 2.6.0-5 with the Fennel SKU6 internal `cros_ec` keyboard mapping.
- `upower` 1.91.6-1 and dependencies for the Omarchy battery indicator.
- `bluez` and `bluez-utils` 5.88-1 with the Bluetooth system service enabled.

Hardware testing was performed on the running v10 test system. Keyboard
remapping, battery display, Wi-Fi/SSH, touchpad, touchscreen, brightness, GPU,
internal speakers/microphone, Bluetooth audio, HDMI video, and suspend/resume
were confirmed with the limitations listed in the README. The low-level
headphone silence noise remains a known, non-blocking issue; no persistent fix
is claimed.

The `91-kukui-capture-channels.conf` override and `mesa-utils` were installed
only on the running test system and are not part of this image. Temporary UCM
copies and diagnostic PipeWire drop-ins are not included.

## Static verification

The final image passed the v10 verification script:

- 919 new regular files and 18 new symlinks checked byte-for-byte or by link target.
- 9 new pacman database entries checked.
- Root partition in the finished image matches the staging filesystem.
- `e2fsck -fn` completed without filesystem errors.
- Boot assets and partition layout match v9.
- No private SSH key is included.

## Flashing

Identify the USB stick carefully with `lsblk`; the following command erases the
specified block device completely.

```bash
sudo dd if=kukui-omarchy-fennel-8g-v10.img of=/dev/sdX bs=4M status=progress conv=fsync
```

Boot the Chromebook from that stick and run the checklist in
[V10-HARDWARE-TEST.md](V10-HARDWARE-TEST.md). Do not treat static image
verification as a substitute for hardware testing.
