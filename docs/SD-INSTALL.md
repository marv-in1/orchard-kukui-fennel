# SD-card installation for Google Fennel SKU6

## Status

A 64 GB SD card was partitioned and populated from the working V15 system on
2027-01-02. A fresh boot from the card reader was confirmed. The card provides
a 57.5 GiB root filesystem with the original Omarchy Desktop and Nura
`7.3.7-mt81` kernel.

This document records the installation and the persistent HDMI audio route
fix. It does not create a new downloadable USB image and does not open an
Orchard Linux pull request.

## Device identification and safety

At installation time the devices were:

| Device | Identity | Action |
|---|---|---|
| `/dev/sda` | SanDisk 28.7 GiB USB stick running V15 | Source only; not modified |
| `/dev/sdb` | 58.24 GiB `MassStorageClass` USB SD-card reader | Installed; erased and partitioned |
| `/dev/mmcblk0` | Internal eMMC with `pmOS_boot` and `pmOS_root` | Not modified |

**The SD-card device name is not stable.** After the original USB stick was
removed and the card was booted, the same card reader appeared as `/dev/sda`.
Always identify the card by its size, model, bus, and current mounts before
using a command that writes to a block device.

The source and SD installation intentionally have the same `rootpart` label,
root UUID, and kernel partition GUIDs. For a clean SD boot test, shut down
from the USB system, remove the USB stick after poweroff, and boot with only
the SD-card reader connected. Do not leave both devices connected when testing
this clone without reviewing the duplicate identifiers.

## Partition layout

The V15 Depthcharge layout and identifiers were preserved:

| Partition | Start sector | Size | Purpose |
|---|---:|---:|---|
| 1 | 8192 | 262144 sectors (128 MiB) | KernelA, signed ChromeOS kernel |
| 2 | 270336 | 262144 sectors (128 MiB) | KernelB, signed ChromeOS kernel |
| 3 | 532480 | 1048576 sectors (512 MiB) | `legacyboot` |
| 4 | 1581056 | 120557535 sectors (about 57.5 GiB) | `rootpart`, ext4 |

KernelA UUID: `45E22D1A-C6C7-BF44-ACF9-5DD730862720`  
KernelB UUID: `11BBB329-9DC9-DC45-B29D-51D1A9BB853B`  
Legacy partition UUID: `2FCDBCE7-3828-4518-A399-9CF5C12342F9`  
Root partition UUID: `94CC72F9-F583-4146-B033-54FDA2DECD89`  
Disk identifier: `8014920B-EBF2-644A-847D-8E9AC4604029`

The signed KernelA and KernelB contents and the legacy partition were copied
with `dd` and verified with `cmp` against the working USB partitions. The
kernel command line remains:

```text
cros_secure kern_guid=11bbb329-9dc9-dc45-b29d-51d1a9bb853b console=tty1 root=LABEL=rootpart rootwait ro loglevel=4
```

## Installation procedure

The following is the procedure used on the running V15 system. It is a
record of the test installation, not a command to run without first checking
the current device names.

```bash
# Verify the source and target first.
lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,UUID,MOUNTPOINTS,MODEL
fdisk -l /dev/sda
fdisk -l /dev/sdb

# Save the source layout and create the SD layout with the same first three
# partitions and an enlarged fourth partition. The exact sfdisk script used
# the identifiers listed above and root start=1581056.
sfdisk -d /dev/sda > /tmp/kukui-sda-layout.before-sd.txt
# /tmp/kukui-sd-layout.sfdisk was generated with the values in the table.
sfdisk --force /dev/sdb < /tmp/kukui-sd-layout.sfdisk
blockdev --rereadpt /dev/sdb

# Copy the signed boot partitions bit-for-bit.
dd if=/dev/sda1 of=/dev/sdb1 bs=1M count=128 conv=fsync status=none
dd if=/dev/sda2 of=/dev/sdb2 bs=1M count=128 conv=fsync status=none
dd if=/dev/sda3 of=/dev/sdb3 bs=1M count=512 conv=fsync status=none
cmp /dev/sda1 /dev/sdb1
cmp /dev/sda2 /dev/sdb2
cmp /dev/sda3 /dev/sdb3

# Copy the root filesystem while preventing further writes to the source.
sync
fsfreeze -f /
dd if=/dev/sda4 of=/dev/sdb4 bs=4M conv=fsync status=progress
fsfreeze -u /

# The live block copy required repair on the SD copy only.
e2fsck -fy /dev/sdb4
e2fsck -fn /dev/sdb4
resize2fs /dev/sdb4
e2fsck -fn /dev/sdb4
blkid /dev/sdb4
```

Use a trap or an equivalent safeguard to unfreeze the source if the copy is
interrupted. The installation used a background script with an EXIT trap;
the source root was confirmed writable afterward.

## Persistent HDMI audio route

The first fresh SD boot had working HDMI video but no audible HDMI audio. The
Arch UCM2 configuration did not contain the board's HDMI channel mapping. A
live test established the minimal working route:

```bash
amixer -c 0 sset 'Out DACL Mux' DAIL
amixer -c 0 sset 'Out DACR Mux' DAIR
for i in 0 1 2 3 4 5 6 7; do
  amixer -c 0 sset "HDMI_CH${i}_MUX" "CH${i}"
done
```

`Out DAIL Mux` and `Out DAIR Mux` can remain `ADC`; setting all four DA registers
is not necessary for HDMI and avoids changing the microphone route. During
playback, `TDM_OUT_PINCTRL` becomes `On` automatically after these mux settings.
A direct debugfs write to that widget was rejected and is not part of the fix.

Persist the mixer state with:

```bash
alsactl store
alsactl restore
```

The existing `alsa-restore.service` restores this state at boot and stores it
again at shutdown. The saved state is in `/var/lib/alsa/asound.state`; it is
not committed to Git. A backup made before this change was
`/var/lib/alsa/asound.state.before-kukui-hdmi`.

After a fresh reboot, the saved values were present without manual changes and
the HDMI test tone was audible. The first playback attempt occurred before
PipeWire had created its sinks; waiting for the HDMI sink avoided a false
negative test.

## Fresh SD-boot verification

Confirmed on the SD installation:

- Root is the card reader's 57.5 GiB `/dev/sda4` after the original USB stick
  was removed; kernel is `7.3.7-mt81`.
- Omarchy reports `desktopReady=true`; internal and external displays are
  present.
- Keyboard, touchpad, and touchscreen were confirmed by the user.
- Wi-Fi, Panfrost/Mali-G72, battery reporting, internal speakers, HDMI audio,
  and Sound On-Ear BT Bluetooth audio work.
- Bluetooth required one manual connect retry after the fresh boot; the first
  attempt returned `br-connection-page-timeout`, and the retry succeeded.
- Password lock/unlock works; post-unlock status includes `locked:false` and
  `passwordPam:true`.
- Deep suspend/resume works. The journal records `PM: suspend entry (deep)` and
  `PM: suspend exit`; Wi-Fi, Omarchy, and the external display returned.
- `e2fsck -fn` is clean after the SD root was repaired and resized.

After resume, Hyprland reported DP-1 at `0x0` without an active workspace even
though the user confirmed a correct external image. This is a layout/metadata
caveat to review, not a claim of missing HDMI video.

## Remaining issues

- `bt-agent.service` still fails because `/usr/bin/bt-agent` is missing.
- The QCA6390 driver still requests the missing
  `qca/nvm_00440302_i2s.bin`; no proprietary firmware was added or changed.
- Camera, lid/tablet-mode handling, touchpad phantom input, and headset
  noise/buttons were not comprehensively retested on the SD installation.
- The SD clone has duplicate identifiers with the USB image; see the boot
  safety note above.

No proprietary firmware blobs, private keys, passwords, or ChromeOS private
boot keys are included in this repository or added to the kernel by this
installation procedure.

## Locale and package sources

The SD system was configured with `LANG=de_DE.UTF-8` in `/etc/locale.conf`.
The locale was generated with `locale-gen`; the console and X11 keyboard layouts
were already `de`. The timezone was deliberately left unchanged at `UTC`.
Log out and back into the graphical session to apply the locale to existing
applications.

Pacman uses these repositories:

```text
[core]   -> http://mirror.archlinuxarm.org/$arch/$repo
[extra]  -> http://mirror.archlinuxarm.org/$arch/$repo
[alarm]  -> http://mirror.archlinuxarm.org/$arch/$repo
[aur]    -> http://mirror.archlinuxarm.org/$arch/$repo
[omarchy]-> https://pkgs.omarchy.org/stable/$arch
```

Thus Omarchy packages come from the Omarchy repository, while the base system
comes from Arch Linux ARM. The `[aur]` entry is a pacman repository supplied by
the Arch Linux ARM mirror, not an AUR-helper configuration. The Nura 7.3.7
kernel and its modules were installed manually from the Nura APK package; they
are not updated by an ordinary Omarchy repository upgrade. A full system upgrade
should use `pacman -Syu`, not a partial package upgrade. No package update was
performed during the locale setup.

## Essential desktop packages

The following essential packages and their dependencies were installed on the
SD system:

```text
folio gvfs-mtp gvfs-smb gvfs-nfs udisks2 xdg-user-dirs dosfstools exfatprogs
qtengine gnome-themes-extra gnome-disk-utility grim slurp
hyprland-preview-share-picker hyprsunset kernel-modules-hook bash-completion
bluez-tools cups cups-filters cups-pk-helper expac inetutils less man-db
noto-fonts noto-fonts-emoji nss-mdns pamixer plocate rtkit terminus-font
tzupdate ufw unzip wireless-regdb wl-clipboard woff2-font-awesome xorg-xrandr
pipewire-jack qt6-multimedia-ffmpeg
```

Browser and personal applications were deliberately not installed. The `vi`
package was excluded because it conflicts with the existing `ex-vi-compat`.
`pipewire-jack` and `qt6-multimedia-ffmpeg` were selected explicitly for the
existing PipeWire/FFmpeg setup. The package databases were refreshed with
`pacman -Sy` after a stale `librist` entry caused a mirror 404; no full system
upgrade was performed.

`folio 0.8.7-1` was launched in the Hyprland session and the user confirmed
that its `Home` window was visible and correctly rendered. The test window was
closed afterward. Optional `localsend` and `tailscale` integrations remain disabled because those
packages are not installed.

## Omarchy preinstall applications

The following 12 official Omarchy preinstall applications were installed;
`pinta` was intentionally excluded:

```text
aether cliamp libreoffice-fresh obsidian omacut monologue omacalc omawrite
hype signed fantasi flowtunes
```

All 12 packages provide desktop entries. `omacalc` was also launched successfully
and its `Calculator` window was confirmed visually. `libreoffice-fresh-i18n` was
not available in the current synchronized repositories. `omarchy-local-ai` is an
optional runtime for Fantasi and Flowtunes and was not installed.

`localsend 1.19.1-1` is installed and its application server starts, but the
Folio `Share → LocalSend…` entry was not visible during the final menu test.
The package and a user-level absolute-path plugin override remain on the system
for later investigation; Tailscale was not installed.
