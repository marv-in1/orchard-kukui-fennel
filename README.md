# orchard-kukui

Experimental port of the **original Omarchy Desktop** to Google Kukui Chromebooks
with MediaTek MT8183 (ARM64). The tested board is **Google Fennel SKU6**; the
correct device-tree blob is `mt8183-kukui-jacuzzi-fennel-sku6.dtb`.

This repository contains documentation, configuration examples, build helpers,
and draft Orchard Linux contribution files. USB images, ChromeOS images, kernel
source trees, package caches, private keys, and firmware blobs are not stored in
Git.

## Current status

- Base system: **Arch Linux ARM/aarch64**.
- Desktop: **original Omarchy Desktop 4.6.3-1**, not Omarchy A and not the
  touch-only `buffyboard`, `wvkbd`, or related packages.
- Kernel: V15 uses the Nura **7.3.7-mt81** kernel; V14 uses the custom
  Nura/pmOS **6.12.87-mt81** build. Neither is the Apple-specific Orchard kernel.
- Current test candidate: `kukui-omarchy-fennel-8g-v15.img`, 8 GiB.
- v15 SHA-256: `adc5cbaea23f61872aaf4e18c258da8851e6c5a38bd42c5a221574f27b7ccd62`.
- V15 contains the Nura 7.3.7 kernel, modules, and a newly generated initramfs,
  while retaining the hardware-tested V14 DTBs. It passed static verification
  and a fresh hardware boot with core regression tests: desktop, input, Wi-Fi,
  Panfrost, internal/HDMI audio, lock/unlock, battery, and deep suspend/resume.
  Bluetooth audio is confirmed with **Sound On-Ear BT**, including automatic
  reconnection after suspend; QCA NVM and `bt-agent` warnings remain.
- V14 remains the previous hardware-confirmed fallback, with desktop rendering,
  HDMI audio, lock/unlock, input, and deep suspend/resume verified. Its SHA-256 is
  `ab935110bfc29ce838f110631dff18bf7cbd17fb8e181bf3b8f1ff6a7f478e18`.
- A 64 GB SD-card installation was also created from V15 and fresh-boot tested.
  It includes a persistent ALSA HDMI-route fix; see
  [SD-INSTALL.md](docs/SD-INSTALL.md) for device identification, the clone
  procedure, verification results, and boot safety notes.
- V13 passed its fresh hardware boot test, including audible HDMI audio and
  password unlock. Its missing terminal/background packages were fixed in the
  running system and are included in V14.
- V13 remains preserved at SHA-256
  `e5cda532606f69ad191d0eabec72af41687692fbef91d53a46aad014b6a2c46f`.
- v12 remains preserved at SHA-256
  `e728a0b1a8e714ba2d9e76b2fe6a1ee9a26b066f7dd164df1474d59d1edcf483`;
  v11 remains preserved at SHA-256
  `b3aa7c398d2d4a32dc28faa38825b0947f6750f8e707997165b818f0cc577ed9`;
  v10 remains the previous fallback at SHA-256
  `1aeea748e3ab8394bca0b6c03063591cbce7afc2c31fc001daac301b91ab56e4`.
- Hardware results below distinguish the V15 fresh-boot tests from older V14
  results; untested V15 items remain explicitly open.
- Some older documents in `docs/` describe earlier image baselines and may contain
  outdated “pending” status notes. This README and the v15 document are the
  current status reference.

## Hardware results

| Function | Status | Evidence and remaining limitations |
|---|---|---|
| USB boot / root filesystem | Working on the V15 fresh boot | V15 booted to the desktop and accepted SSH with kernel `7.3.7-mt81`. Historical v4–v6 images failed with the `rootpart` emergency-shell error and are not current baselines. |
| Internal display | Working | Internal `eDP-1`, 1366x768 at approximately 60 Hz. |
| Brightness | Working on V14; not retested on V15 | Keyboard brightness controls were confirmed on the earlier running system. |
| Keyboard | Working on V15 with `keyd` remapping | User confirmed keyboard input on the V15 fresh boot. Internal keyboard ID `0000:0000:af5c732c`; Chromebook-specific top-row keys are mapped through `keyd`. The permanent lock-symbol-key remap is not included. |
| Omarchy shell / lock screen | Working on the V15 fresh boot | Password unlock was visibly confirmed; post-unlock status returned `locked:false`, `lastEvent:unlocked`, and `passwordPam:true`. No failed user units remained. |
| Application launching / desktop background | Working on the V15 fresh boot | A test `foot` window was mapped and visible in Hyprland; the user confirmed both the terminal and Tokyo Night background. `omarchy-shell shell desktopReady` returned `true`. |
| File manager | Working on the SD installation with `folio` | `folio 0.8.7-1` was installed with its essential dependencies; the user confirmed the `Home` window was visible and correctly rendered. Browser and personal applications were intentionally not installed. |
| Omarchy preinstall apps | 12 installed on the SD installation | `aether`, `cliamp`, `libreoffice-fresh`, `obsidian`, `omacut`, `monologue`, `omacalc`, `omawrite`, `hype`, `signed`, `fantasi`, and `flowtunes` are installed with desktop entries. `pinta` was intentionally excluded. `omacalc` was visually confirmed. |
| LocalSend | Application installed; Folio integration open | `localsend 1.19.1-1` is installed and its server starts. The Folio `Share → LocalSend…` entry was not visible in the final menu test and remains for later investigation. |
| Touchpad | Working on V15; phantom-input issue open | The user confirmed touchpad input on the V15 fresh boot. Earlier captures showed unintended `BTN_LEFT` events; this was not root-caused and was not retested on V15. |
| Touchscreen | Working on V15 | The user confirmed touchscreen input on the V15 fresh boot. Earlier SKU6 testing required a reset delay of approximately 200 ms; `hid-over-i2c` device `04F3:2D64` was confirmed. |
| Wi-Fi and SSH | Working on V15 and after resume | Qualcomm Atheros `QCNFA324`, using `ath10k_sdio`. `wlan0` remained connected to the FRITZ!Box with `192.168.178.40/24`; key-only root SSH worked. |
| GPU | Working on V15 | Panfrost is bound to `13040000.gpu`; the kernel initialized **Mali-G72** (`id 0x6221`) and Hyprland used the DRM backend. MT8183 does not use PowerVR on this board. |
| Camera | Not working visually | UVC streaming produced valid JPEG files, but the captured images were nearly black. This remains unresolved; no camera fix is claimed. |
| Internal speakers | Working on V15 | A short test tone was audible from the internal speakers; the sink was restored to its original muted state afterward. |
| Internal microphone | Working on V14; not retested on V15 | The official route uses capture device `hw:mt8183da7219rt1,5`; clear speech was confirmed after correcting the capture device and gain. |
| Wired headset | Partial on V14; not retested on V15 | Audible stereo headphone output was confirmed. A low-level crackle or noise of about one to two seconds can occur at the transition from tone to digital silence. Headset buttons and complete headset-microphone behavior still need testing. |
| Bluetooth | Working on V15 and the SD installation with Sound On-Ear BT | `Sound On-Ear BT` (`41:42:32:B4:A0:BB`) paired, became trusted/connected, and its Bluetooth sink produced an audible test tone (`pw-cat` rc=0). It reconnected automatically after a second deep suspend/resume. On the SD fresh boot one manual connect retry was needed. Microphone input was not tested; QCA NVM and missing `bt-agent` warnings remain. |
| HDMI / DisplayPort video | Working | An external `DP-1` monitor was detected at 1920x1080 and remained available after suspend/resume. |
| HDMI audio | Working on V15 and the SD fresh boot | A short 440 Hz test tone was audible on the external TV. The SD installation initially needed the board's HDMI mux route; `Out DACL=DAIL`, `Out DACR=DAIR`, and `HDMI_CH0…7=CH0…CH7` are now persisted with `alsactl store` and verified after reboot. See `docs/SD-INSTALL.md`. |
| Suspend / resume | Working on V15 and the SD installation | The journal recorded `PM: suspend entry (deep)` and `PM: suspend exit`; the user confirmed resume. Wi-Fi, displays, Omarchy, and Sound On-Ear BT returned correctly; Bluetooth reconnected automatically after the second V15 test. The SD external image was also confirmed after resume. |
| Battery | Working on V15 | UPower exposed `sbs-12-000b` as model `L20D3PG`; the Omarchy battery indicator was previously confirmed. Some battery estimated-time/energy properties still log kernel warnings. |
| Lid / tablet-mode detection | Partial / incorrect behavior | Raw Chrome EC lid and tablet switch events were observed, but incorrect state handling can trigger suspend in tablet mode. The reported lid angle is frequently unreliable. This needs a separate fix; do not blindly invert `SW_LID`. |
| Linux 7.x kernel | Core tests passed | V15 contains Nura 7.3.7-mt81 and passed fresh-boot desktop, input, Wi-Fi, GPU, internal/HDMI/Bluetooth audio, lock, battery, and suspend/resume tests. QCA NVM and missing `bt-agent` warnings remain; V14 is the 6.12.87-mt81 fallback. |

## Audio findings

The original ChromeOS UCM/CRAS configuration was inspected only as a read-only
reference. The Arch test system actively uses the UCM2 configuration supplied by
`alsa-ucm-conf` for `mt8183_da7219_rt1015p`.

The official headphone route uses:

```text
Out DAIL Mux = DAIL
Out DAIR Mux = DAIR
Out DACL Mux = DAIL
Out DACR Mux = DAIR
```

Short direct-ALSA tones through `hw:0,0` and `plughw:0,0`, in S16LE and S32LE,
were audible on both headphone channels without post-tone noise. An extended
sequence containing tone and digital silence produced approximately one to two
seconds of low-level crackling at the tone-to-silence transition with **both
direct ALSA and PipeWire**. Therefore this is not a PipeWire-only or suspend-only
problem.

Disabling WirePlumber's automatic suspend, disabling ALSA mmap, changing the
PipeWire path to `plughw`, and enabling headphone zero-crossing did not produce a
confirmed improvement. No persistent fix is claimed for this low-level silence
noise. The user does not consider it blocking during normal use.

The running test system was returned to muted outputs with zero-crossing
disabled. Temporary UCM copies and diagnostic PipeWire drop-ins were removed.
The `91-kukui-capture-channels.conf` override, `mesa-utils`, and `v4l-utils` were
present only on the running test system, **not in the v10 or v11 images**; they
must be reviewed before any future image is built.

See [the audio diagnostic report](docs/AUDIO-UCM.md) and the
[v10 hardware checklist](docs/V10-HARDWARE-TEST.md) for details.

## Image versions and fallbacks

The current v15 kernel-test candidate is documented in [V15-IMAGE.md](docs/V15-IMAGE.md).
V14's confirmed fresh-boot results are documented in [V14-IMAGE.md](docs/V14-IMAGE.md).
V13's confirmed fresh-boot results are documented in [V13-IMAGE.md](docs/V13-IMAGE.md).
The previous v12, v11, and v10 images are documented in [V12-IMAGE.md](docs/V12-IMAGE.md),
[V11-IMAGE.md](docs/V11-IMAGE.md), and [V10-IMAGE.md](docs/V10-IMAGE.md), and
remain local fallbacks. The old v3-de and v8 images were removed locally to free
space for the newer test images; they are not published in Git. In particular,
v4–v6 are historical experiments with the `rootpart` boot failure and are not
recommended for flashing.

To flash an image, identify the USB device carefully with `lsblk` first. **The
following command erases the selected block device:**

```bash
sudo dd if=kukui-omarchy-fennel-8g-v15.img of=/dev/sdX bs=4M status=progress conv=fsync
```

Replace `/dev/sdX` with the whole USB device, not a partition. Static image
verification is not a substitute for a hardware boot test.

## Building and testing

1. Prepare the Arch rootfs, kernel, DTBs, initramfs, and signed Depthcharge assets
   as described in `docs/IMAGE.md` and `docs/CHROMEOS-REA.md`.
2. Assemble and verify the image with `scripts/assemble-kukui-image.sh` and
   `scripts/verify-kukui.sh`.
3. For the v11 shell/PAM changes, the v13 HDMI module/initramfs patch, the v14
   userspace fixes, and the v15 kernel test, follow
   [V11-REPRODUCIBILITY.md](docs/V11-REPRODUCIBILITY.md), [V13-IMAGE.md](docs/V13-IMAGE.md),
   [V14-IMAGE.md](docs/V14-IMAGE.md), and [V15-IMAGE.md](docs/V15-IMAGE.md).
4. Flash only after identifying the USB device with `lsblk`.
5. Boot from USB-A and run the checklist in [V15-IMAGE.md](docs/V15-IMAGE.md).
6. Record the exact board model, kernel version, command output, and any failures.

## Orchard Linux PR preparation

`pr/` contains drafts only; no Orchard Linux pull request has been opened. The
current Orchard device schema is Apple-oriented, and the kernel baseline needs
further evaluation for a Kukui contribution. A future contribution must address
the device schema and either use a suitable newer kernel or a separate Kukui
platform/package based on the pmOS kernel.

No proprietary firmware blobs are added to the kernel or intended for the Orchard
PR. ChromeOS firmware and images were inspected only as read-only references.

## Repository layout

```text
README.md                 Current hardware, audio, and project status
docs/                     Bring-up, image, hardware, source, and diagnostic notes
config/                   Kernel, pacman, input, and system configuration examples
scripts/                  Image, kernel, detection, and verification helpers
pr/                       Draft Orchard device, compatibility, and kernel recipe files
```

Large USB images, downloaded ChromeOS images, kernel source trees, package
caches, REA raw data, private keys, and other build artifacts are intentionally
excluded.

## Sources and license

Sources include the original ChromeOS recovery image (read-only analysis),
Nura/pmOS MT8183 kernel support, Arch Linux ARM, the original Omarchy packages,
and the distribution packages used for the v11 shell/PAM and v14 userspace fixes. See
`docs/SOURCE-ATTRIBUTION.md`, `docs/SOURCES.md`,
`docs/V11-REPRODUCIBILITY.md`, `docs/V13-IMAGE.md`, `docs/V14-IMAGE.md`, and `docs/V15-IMAGE.md` for provenance, pins,
and reproduction steps.

GPL-2.0-or-later. See `LICENSE`. Individual kernel patches retain their original
licenses.
