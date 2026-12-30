# Hardware test report — Kukui USB images

## v5 status

`kukui-omarchy-fennel-8g-v5.img` is built and statically verified, but has not
been boot-tested on the Chromebook yet.

- SHA-256: `13287fa745522309ec4edbe88a70ab397913a04f0ab5d8bd5aa9abdcabd44810`
- Kernel: `6.12.87-mt81`
- USB-A: boot stick and host devices
- USB-C: PC connection through an OTG role switch and RNDIS/ECM gadget
- SSH: key-only root login; the private key is not included in the image

v5 is intended to fix the v4 boot failure. v4 used a peripheral-only DTB and
disabled the host side needed to read `rootpart` from the USB-A stick, resulting
in `Waiting 10 seconds for device /dev/disk/by-label/rootpart` and an emergency
shell. Do not use v4 for the required USB-A-stick/USB-C-PC layout.

The v5 role switch, gadget binding, SSH login, audio, and touchscreen still
require hardware validation. No hardware fix is claimed for audio or touch.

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

## Diagnostics after booting v5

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
dmesg | grep -iE 'mtu3|usb|gadget|rndis|ecm|role' | tail -100
echo '=== ALSA CARDS ==='; cat /proc/asound/cards; aplay -l; arecord -l
echo '=== AUDIO KERNEL LOG ==='; dmesg | grep -iE 'snd|asoc|audio|da7219|rt1015|max98357|mt8183|codec|hdmi|error|fail' | tail -120
echo '=== TOUCHSCREEN / INPUT ==='; libinput list-devices; dmesg | grep -iE 'i2c|hid|touch|elan|elants|goodix|input' | tail -100
echo '=== MODULES ==='; lsmod | grep -E 'snd|elan|i2c_hid|hid_generic'
echo '=== JOURNAL ERRORS ==='; journalctl -b -p err --no-pager | tail -80
```

From the PC, configure its USB network interface as `192.168.77.1/24` and then:

```bash
ssh -i "/home/marv/Downloads/kukui omarchy/.build/ssh/kukui_ed25519" root@192.168.77.2
```

The key questions are whether the root filesystem boots without the `rootpart`
wait, whether the USB-C role becomes `device`, whether an RNDIS/ECM interface
appears on the PC, and which ALSA/I²C probe errors remain for audio and touch.
