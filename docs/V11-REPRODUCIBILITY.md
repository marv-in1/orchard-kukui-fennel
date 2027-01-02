# V11 source and reproduction notes

These notes describe how the v11 test candidate was derived from v10. They are
source-level reproduction instructions, not a claim that the image has passed a
fresh hardware boot test. Binary images, extracted DTBs, package caches, and
private signing keys are intentionally not stored in Git.

## Inputs and hashes

```text
v10 image: kukui-omarchy-fennel-8g-v10.img
v10 SHA-256: 1aeea748e3ab8394bca0b6c03063591cbce7afc2c31fc001daac301b91ab56e4
v11 image: kukui-omarchy-fennel-8g-v11.img
v11 SHA-256: b3aa7c398d2d4a32dc28faa38825b0947f6750f8e707997165b818f0cc577ed9
Board: Google Fennel SKU6, MT8183, aarch64
Kernel: 6.12.87-mt81
```

The v11 image was made as a new sparse copy of v10; v10 was not modified.

## Shell, screensaver, and PAM fixes

The following packages were installed on the running test system from the
configured Arch Linux ARM and Omarchy repositories:

```text
socat 1.8.1.3-2
omarchy-screensaver 1.3.1-1
python-gobject 3.58.2-1
gobject-introspection-runtime 1.86.0-2
libgirepository 1.86.0-2
```

Package source: `https://pkgs.omarchy.org/stable/aarch64` and the configured
Arch Linux ARM repositories. The package files and their
`/var/lib/pacman/local/<name>-<version>/` database entries were exported from
the running system into the v11 payload.

The PAM file was generated with Omarchy's own setup command, not written as a
new custom authentication design:

```bash
OMARCHY_PATH=/usr/share/omarchy \
OMARCHY_INSTALL_USER=alarm USER=alarm \
  /usr/bin/omarchy-apply-lock
```

This creates `/etc/pam.d/omarchy-lock-password`. The lock screen was visibly
confirmed on the running system after these changes. A fresh v11 boot and
password-unlock test are still required.

## HDMI audio DTB derivation

The earlier prepared HDMI artifact also contained older USB and touchscreen
changes. It was **not** used for v11. Instead, the exact Fennel SKU6 DTB was
extracted from the v10 FIT and changed only at the IT6505 and sound nodes.

The v10 FIT starts at offset `65536` in the ChromeOS kernel partition. Its
components were extracted with `dumpimage -T flat_dt`. The SKU6 DTB node paths
and values used for the v11 change were:

```text
/soc/i2c@1100f000/it6505dptx@5c  phandle = <0x9d>
/mt8183-sound                  mediatek,hdmi-codec = <0x9d>
```

`0x9d` was the first unused phandle after the v10 DTB's existing phandles. The
operations were equivalent to:

```bash
fdtput -t u fennel-sku6.dtb \
  /soc/i2c@1100f000/it6505dptx@5c phandle 157
fdtput -t u fennel-sku6.dtb \
  /mt8183-sound mediatek,hdmi-codec 157
```

The input files were named exactly:

```text
mt8183-kukui-jacuzzi-fennel-sku1.dtb
mt8183-kukui-jacuzzi-fennel-sku6.dtb
mt8183-kukui-jacuzzi-fennel-sku7.dtb
```

Those names preserve the FIT descriptions and Depthcharge board configuration
names. Decompiling the resulting DTB and comparing it with the exact v10 DTB
showed only the two additions above.

## Depthcharge/FIT reconstruction

The kernel and initramfs were extracted from the v10 FIT and reused unchanged.
The three DTBs were packed with the distribution `mkdepthcharge` toolchain using
the standard development test keys. The command line was preserved as:

```text
kern_guid=%U console=tty1 root=LABEL=rootpart rootwait ro loglevel=4
```

The packing operation used the equivalent of:

```bash
mkdepthcharge -o vmlinuz-v11.kpart \
  --arch arm64 --compress lzma \
  --cmdline 'console=tty1 root=LABEL=rootpart rootwait ro loglevel=4' \
  --keydir /path/to/vboot/devkeys \
  -- \
  kernel.Image initramfs.img \
  mt8183-kukui-jacuzzi-fennel-sku1.dtb \
  mt8183-kukui-jacuzzi-fennel-sku6.dtb \
  mt8183-kukui-jacuzzi-fennel-sku7.dtb
```

The local toolchain was unpacked without root from Ubuntu Noble packages:

- `depthcharge-tools 0.6.2-1`
- `u-boot-tools 2025.10-0ubuntu0.24.04.4`
- `vboot-utils` / `vboot-kernel-utils` `0~R106-15054.B-2build2`
- `device-tree-compiler` and `libfdt1`

No private key is included in this repository. The standard development keys
were used only to produce the test image. The final image signature was checked
with:

```bash
vbutil_kernel --verify kernelA.img \
  --signpubkey /path/to/vboot/devkeys/kernel_subkey.vbpubk --verbose
```

The result was `Body verification succeeded.` KernelA and KernelB were written
as identical 128 MiB partitions. The Legacy partition was left unchanged.

## Root payload and image synchronization

The v11 root filesystem was copied from v10 and the exported package/PAM payload
was applied with `debugfs` without loop mounts or root on the build host. Only
changed 4 KiB blocks were then written into the v11 image's root partition:

```text
1979 changed blocks synchronized
```

The complete root partition in the final image was subsequently compared
byte-for-byte with the verified v11 root filesystem. `e2fsck -fn` completed
without errors. The final image is exactly `8589934592` bytes.

## Verification and limitations

Completed static checks:

- GPT layout matches v10.
- KernelA and KernelB match each other.
- Final kernel signature verification succeeds.
- Kernel and initramfs extracted from the new FIT match v10.
- SKU1 and SKU7 DTBs match v10; SKU6 has only the intended HDMI additions.
- Complete root partition matches the verified v11 root filesystem.
- New package files, pacman database entries, and PAM configuration are present.
- No SSH private keys or private vboot keys are included in the payload.
- No proprietary firmware blobs were added.

Not yet established by these checks:

- fresh hardware boot of v11;
- password unlock, application launching, and desktop backgrounds after a fresh
  boot;
- audible HDMI audio;
- camera, lid/tablet-mode, touchpad phantom-input, and `bt-agent.service`
  resolution;
- Linux 7.x compatibility.

See [V11-IMAGE.md](V11-IMAGE.md) for the hardware test checklist and
[SOURCE-ATTRIBUTION.md](SOURCE-ATTRIBUTION.md) for the broader ChromeOS, Nura,
pmOS, Arch, and Omarchy provenance.
