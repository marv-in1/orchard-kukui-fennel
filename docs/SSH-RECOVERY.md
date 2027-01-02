# SSH recovery image (v6 — historical experiment)

## Status and scope

The v6 USB image was an **experimental remote-diagnostic image**. It is not
the current test baseline and should not be flashed for the present WLAN work.
The current test image is v10; see `V10-IMAGE.md` and `README.md`. The v3/v6
image references below are historical recovery notes, not the current baseline.

v4 and v5 both failed on hardware with the `rootpart` emergency-shell error.
v4 used a peripheral-only DTB. v5 used OTG but initialized the MTU3 gadget
before the host, allowing a gadget failure to prevent xHCI population. v6
initializes the host first, retains a host-only fallback if gadget setup fails,
and includes all five Fennel DTBs in the signed FIT. The exact hardware result
is still pending.

v6 uses the MT8183 controller in **OTG mode**:

- `dr_mode = "otg"` keeps the xHCI host side enabled.
- USB-A remains available for the boot stick and other host devices.
- `role-switch-default-mode = "host"` starts USB-C in host mode.
- After the root filesystem is mounted, `kukui-usb-role.service` writes
  `device` to the USB role-switch sysfs attribute.
- Only after that role switch does `kukui-usb-gadget.service` bind the RNDIS
  gadget. ECM can be selected with `KUKUI_USB_FUNCTION=ecm`.
- OpenSSH is enabled with key-only root login. SSH host keys are generated on
  first boot by the existing `sshdgenkeys.service`.

The Fennel DTS change is in `config/0001-fennel-usb-gadget.patch`. The MTU3
driver change in `config/0002-mtu3-optional-vbus.patch` makes the VBUS
regulator optional, matching the driver's existing `ssusb_set_vbus()` handling.
No board-specific VBUS regulator is guessed. Hardware validation is still
required, especially for VBUS and role switching.

## Required port layout

Use **USB-A for the boot stick** and **USB-C for the PC**. Do not try to use
the same USB-C port for both the boot medium and the PC gadget.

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
systemctl status kukui-usb-role.service kukui-usb-gadget.service sshd.service
ip address show
ls -l /sys/class/usb_role
cat /sys/class/usb_role/*/role
cat /sys/kernel/config/usb_gadget/kukui/UDC
ls -l /sys/class/udc
journalctl -b -u kukui-usb-role.service -u kukui-usb-gadget.service -u sshd.service --no-pager
dmesg | grep -iE 'mtu3|usb|gadget|rndis|ecm|role' | tail -100
```

If no role switch or UDC appears, check the kernel log and the selected DTB.
A specific UDC or role switch can be selected with systemd drop-ins:

```bash
systemctl edit kukui-usb-gadget.service
systemctl edit kukui-usb-role.service
```

```ini
[Service]
Environment=KUKUI_UDC=<name-from-/sys/class/udc>
```

or:

```ini
[Service]
Environment=KUKUI_USB_ROLE=<name-from-/sys/class/usb_role>
```

For ECM instead of RNDIS, use the gadget drop-in with:

```ini
[Service]
Environment=KUKUI_USB_FUNCTION=ecm
```

Reboot after changing these settings. To temporarily return USB-C to host
mode for diagnosis, write `host` to the role-switch `role` attribute; write
`device` to return to gadget mode.

## Hardware tests still required

Boot v6 with the stick on USB-A and the PC on USB-C, identify the exact Fennel
SKU with `crossystem hwid` and `/proc/device-tree/model`, then test the role
switch, USB networking and SSH. Also repeat the audio and touchscreen
diagnostics from `HARDWARE-TEST.md`; v6 does not claim to fix those issues.
