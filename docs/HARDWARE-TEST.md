# Hardware test report — Kukui USB images

> **Current status:** See `README.md` and `V10-HARDWARE-TEST.md` for the tested
> Fennel SKU6 hardware matrix and the v10 audio findings. The v3 section below
> is historical and its pending-test notes are outdated.

## Historical test image: v3 with DE layout

`kukui-omarchy-fennel-8g-v3-de.img` is the current test image. It is based on
the known-working v3 boot baseline and changes only the console/XKB and
Hyprland keyboard layout files to German.

- SHA-256: `3555ecc73878a06cfeef71a82404bbd6c6698fe4007d05cb578f0779d1c4a426`
- KernelA, KernelB, and Legacy are byte-identical to v3
- The original `kukui-omarchy-fennel-8g-v3.img` remains the unchanged fallback
- Hardware boot and Wi-Fi testing are still pending

## Historical v6 status (not recommended for flashing)

`kukui-omarchy-fennel-8g-v6.img` is built and statically verified, but has not
been boot-tested on the Chromebook yet.

- SHA-256: `17de3c6b3ca063a53c145e251a5083bc87e016b578ac1a410456bcae9f368eee`
- Kernel: `6.12.87-mt81` with the v6 MTU3 host-first patch
- USB-A: boot stick and host devices
- USB-C: PC connection through an OTG role switch and RNDIS/ECM gadget
- FIT: all five Fennel DTBs; `fennel-sku1` remains the default configuration
- SSH: key-only root login; the private key is not included in the image
- Kernel command line includes `loglevel=7` for useful boot diagnostics

v6 addresses two static boot risks found after v5 failed with the same
`rootpart` emergency-shell error as v4:

1. The MTU3 OTG probe now initializes the host before the gadget and retains a
   host-only fallback if gadget initialization fails.
2. The signed FIT includes `fennel14` and `fennel14-sku2` in addition to
   `fennel-sku1`, `fennel-sku6`, and `fennel-sku7`.

The v6 role switch, gadget binding, SSH login, audio, and touchscreen still
require hardware validation. No hardware fix is claimed for audio or touch.

## v5 and v4 status

v5 was statically verified but still produced the same hardware failure as v4:
`Waiting 10 seconds for device /dev/disk/by-label/rootpart` followed by an
emergency shell. v4 used a peripheral-only DTB and disabled the host side needed
to read `rootpart` from the USB-A stick. Do not use v4 or v5 for the required
USB-A-stick/USB-C-PC layout.

## v3 image and reported results

### Image

- File: `kukui-omarchy-fennel-8g-v3.img`
- SHA-256: `91f45b4334b0e9e816b9c6810311fe6372fd3c1d2802c2e67313eb0c6eb1ece2`
- Board family: Fennel, MediaTek MT8183; exact SKU still to be identified on the device

### Reported results

| Function | Result |
|---|---|
| Keyboard | Works |
| Touchpad | Works |
| Audio | Still not working |
| Touchscreen | Still not working |
| Other functions | Reported as apparently working; a detailed feature matrix is still pending |

These are hardware observations, not static-image assertions. Audio and
touchscreen remain open issues.

## Diagnostics after booting v6

Run on the device and attach the output. If SSH is available, these commands
can also be run through the recovery connection.

```bash
echo '=== BOARD ==='; crossystem hwid; cat /proc/device-tree/model; cat /proc/cmdline
echo '=== USB ROLE / GADGET ==='
systemctl status kukui-usb-role.service kukui-usb-gadget.service sshd.service
ip -br address
ls -l /sys/class/usb_role
cat /sys/class/usb_role/*/role
cat /sys/kernel/config/usb_gadget/kukui/UDC
ls -l /sys/class/udc
journalctl -b -u kukui-usb-role.service -u kukui-usb-gadget.service -u sshd.service --no-pager
dmesg | grep -iE 'mtu3|usb|gadget|rndis|ecm|role|xhci' | tail -120
echo '=== ALSA CARDS ==='; cat /proc/asound/cards; aplay -l; arecord -l
echo '=== AUDIO KERNEL LOG ==='; dmesg | grep -iE 'snd|asoc|audio|da7219|rt1015|max98357|mt8183|codec|hdmi|error|fail' | tail -120
echo '=== TOUCHSCREEN / INPUT ==='; libinput list-devices; dmesg | grep -iE 'i2c|hid|touch|elan|elants|goodix|input' | tail -100
echo '=== MODULES ==='; lsmod | grep -E 'snd|elan|i2c_hid|hid_generic'
echo '=== JOURNAL ERRORS ==='; journalctl -b -p err --no-pager | tail -80
```

If v6 still stops in the emergency shell, the most useful output is:

```bash
cat /proc/cmdline
cat /proc/device-tree/model
crossystem hwid
dmesg | grep -iE 'mtu3|usb|xhci|rootpart|error|fail' | tail -200
ls -l /dev/disk/by-label
```

From the PC, configure its USB network interface as `192.168.77.1/24` and then:

```bash
ssh -i "/home/marv/Downloads/kukui omarchy/.build/ssh/kukui_ed25519" root@192.168.77.2
```

The key questions are whether the root filesystem boots without the `rootpart`
wait, whether the USB-C role becomes `device`, whether an RNDIS/ECM interface
appears on the PC, and which ALSA/I²C probe errors remain for audio and touch.
