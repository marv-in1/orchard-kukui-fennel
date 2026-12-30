# SSH recovery image (v4)

## Status and scope

The v4 USB image is an **experimental remote-diagnostic image**. It has not
been boot-tested on the Chromebook yet. v3 remains the image with the normal
USB host configuration.

v4 changes only the Fennel test DTBs and the root filesystem:

- The MT8183 SSUSB controller is set to `dr_mode = "peripheral"`.
- The separate xHCI child node is disabled, so this image is **USB-device
  only**. USB host devices on that port are not available in v4.
- The USB-C connector data role is `dual`.
- RNDIS is the default USB network function. The gadget script also supports
  `KUKUI_USB_FUNCTION=ecm`.
- OpenSSH is enabled with key-only root login. SSH host keys are generated on
  first boot by the existing `sshdgenkeys.service`.

The DTB change is recorded in `config/0001-fennel-usb-gadget.patch`. Peripheral
mode was chosen deliberately instead of guessing a board-specific VBUS
regulator for a dual-role/OTG configuration.

## PC network setup

The gadget creates a network interface named `usb0` (udev may use its
predictable `enx020000770002` name). No DHCP server is used.

| Side | Address |
|---|---|
| Chromebook / gadget | `192.168.77.2/24` |
| PC | `192.168.77.1/24` |

Configure the PC-side USB network interface with `192.168.77.1/24`. On Linux,
the RNDIS host driver may need to be loaded (for example `rndis_host`), and
the PC must permit the USB network interface. Windows normally provides an
RNDIS driver.

## SSH key and login

The private key is kept outside Git at this computer's absolute path:

```text
/home/marv/Downloads/kukui omarchy/.build/ssh/kukui_ed25519
```

Public-key fingerprint:

```text
SHA256:lwrs+B0bbtw/45D5RXaJAD1Yhq03fkax8NjgkBviBDM
```

After configuring the PC address, connect with:

```bash
ssh -i "/home/marv/Downloads/kukui omarchy/.build/ssh/kukui_ed25519" \
  root@192.168.77.2
```

Do not commit or upload the private key. The image contains only the public
key in `/root/.ssh/authorized_keys`. Password and keyboard-interactive SSH
authentication are disabled; only `root` is allowed to log in over SSH.

## Diagnostics on the Chromebook

```bash
systemctl status kukui-usb-gadget.service sshd.service
ip address show
cat /sys/kernel/config/usb_gadget/kukui/UDC
ls -l /sys/class/udc
journalctl -b -u kukui-usb-gadget.service -u sshd.service --no-pager
sudo dmesg | grep -iE 'mtu3|usb|gadget|rndis|ecm' | tail -100
```

If no UDC appears, check the kernel log and the selected DTB. A specific UDC
can be selected with a systemd drop-in:

```bash
systemctl edit kukui-usb-gadget.service
```

```ini
[Service]
Environment=KUKUI_UDC=<name-from-/sys/class/udc>
```

For ECM instead of RNDIS, use the same drop-in mechanism with:

```ini
[Service]
Environment=KUKUI_USB_FUNCTION=ecm
```

Reboot after changing either setting.

## Hardware tests still required

Boot v4, identify the exact Fennel SKU with `crossystem hwid` and
`/proc/device-tree/model`, then test USB networking and SSH. Also repeat the
audio and touchscreen diagnostics from `HARDWARE-TEST.md`; v4 does not claim
to fix those issues.
