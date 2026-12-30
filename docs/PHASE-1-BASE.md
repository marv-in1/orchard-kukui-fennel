# Phase 1: Arch-Linux-ARM-Basis auf dem Kukui

## Blocker vor Beginn

Ohne die genaue SKU (Ziel: `fennel`, nicht `fennel14`; SKU noch zu ermitteln)
und ein nachweislich bootfähiges Kukui-Medium ist keine reproduzierbare
Installation möglich. Ein generisches
`ArchLinuxARM-aarch64-latest.tar.gz` ist ein Rootfs, aber kein automatisch
bootfähiges Kukui-Image. `altreact/archbk` listet Kukui nicht als bestätigtes
Gerät und sollte nicht ungeprüft verwendet werden.

Empfehlenswerter Weg: zuerst ein bekanntes Kukui-Bootmedium (zum Beispiel die
VelvetOS-/hexdump0815-Umgebung) für einen Hardware-Smoke-Test verwenden und
anschließend den Arch-Linux-ARM-Userspace auf USB oder eMMC installieren. Die
velvet-Images sind dabei nur ein Bootstrapping-Werkzeug, nicht das Ziel-OS.

## 1. Developer Mode und Backup

1. Alle Daten sichern. Das Aktivieren des Developer Mode löscht auf vielen
   Chromebooks den lokalen Speicher.
2. Für ein normales Laptop-Keyboard ist der übliche Ablauf
   `Esc + Refresh + Power`, dann `Ctrl+D`, dann `Enter`. Bei abnehmbaren
   Tablets weichen die Tastenkombinationen ab; das konkrete Modell und die
   ChromeOS-Dokumentation sind maßgeblich.
3. Nach dem Reset in ChromeOS die Board-Identität notieren:

   ```bash
   sudo crossystem hwid
   sudo crossystem board 2>/dev/null || true
   uname -m
   ```

   Erwartet: `aarch64` und eine Kukui-/MT8183-Boardkennung. Für das Ziel muss
   `fennel` (Lenovo IdeaPad Flex 3) bestätigt und die SKU notiert werden; nicht
   mit `fennel14` verwechseln. Die Ausgabe von `hwid` ist für die DTB-Auswahl
   wichtiger als der Marketingname. Details: [FENNEL.md](FENNEL.md).

## 2. Bootfähiges Arch-ARM-System bereitstellen

Verwende eine Arch-Linux-ARM-aarch64-Umgebung, in der `pacstrap`, `arch-chroot`,
`mkinitcpio` und die Arch-ARM-Schlüssel vorhanden sind. Ein VelvetOS-System kann
für den ersten Hardware-Test dienen; für `pacstrap` wird eine Arch-ARM-Umgebung
benötigt.

Prüfe zuerst die Devices, ohne etwas zu formatieren:

```bash
lsblk -o NAME,SIZE,TYPE,FSTYPE,UUID,PARTUUID,MOUNTPOINTS
sudo sfdisk -d /dev/mmcblk0 > /sicherer-ort/kukui-gpt-backup.sfdisk
blkid
```

Ersetze `/dev/mmcblk0` nur durch das tatsächlich gesicherte Zieldevice. USB-
und eMMC-Installation sind unterschiedliche Fälle; die ChromeOS-Kernel-
Partitionslayout nicht mit dem Linux-Rootpartitionslayout verwechseln.

## 3. Userspace mit pacstrap (Vorlage, nach Device-Prüfung)

Die folgenden Befehle sind eine **Vorlage für eine bereits vorbereitete
Arch-ARM-Umgebung**, kein blind auszuführendes Partitionierungsrezept. Die
verwendete `/etc/pacman.conf` muss die Arch-ARM-Repos und deren mirrorlist
enthalten. Mount zuerst das eindeutig identifizierte Root- und Bootdateisystem:

```bash
export ROOT_MNT=/mnt
export BOOT_MNT=/mnt/boot

sudo pacstrap -c /etc/pacman.conf "$ROOT_MNT" \
  base base-devel mkinitcpio linux-firmware archlinuxarm-keyring networkmanager

# Nur wenn die Zieldatei noch keine brauchbaren Einträge enthält:
genfstab -U "$ROOT_MNT" > "$ROOT_MNT/etc/fstab"
```

Prüfe `$ROOT_MNT/etc/fstab` vor dem nächsten Schritt. UUIDs aus `genfstab` sind
zu verwenden, nicht die Beispiele aus `config/fstab.example`.

Grundkonfiguration im chroot:

```bash
arch-chroot "$ROOT_MNT"
ln -sf /usr/share/zoneinfo/Europe/Berlin /etc/localtime
hwclock --systohc
printf 'kukui\n' > /etc/hostname
pacman -S --needed networkmanager wireless-regdb
mkinitcpio -P
exit
```

Das erzeugte initramfs passt noch nicht unbedingt zum später gebauten pmOS-
Kernel. Nach Phase 2 muss es mit der tatsächlichen Kernel-Version neu erzeugt
werden.

## 4. Kernel und Bootdateien ergänzen

Führe Phase 2 aus. Installiere anschließend den gebauten Kernel, die Module
und die Kukui-DTBs in das Ziel-`/boot` und erzeuge ein initramfs für die
tatsächlich installierte Kernel-Release:

```bash
# Examples; paths and KVER must be checked before execution:
KVER=$(cat /pfad/zu/kukui-kernel/kernel.release)
sudo cp -a /pfad/zu/kukui-kernel/boot/. /boot/
sudo cp -a /pfad/zu/kukui-kernel/lib/modules/. /lib/modules/
sudo mkinitcpio -P -k "$KVER"
```

Prüfe vorher, ob das Verzeichnis `/lib/modules/$KVER` tatsächlich existiert.
Die pmOS-Konfiguration setzt `CONFIG_LOCALVERSION="-mt8183"`; daher ist die
erwartete Release typischerweise `6.6.36-mt8183`, nicht nur `6.6.36`. Das
Build-Skript liest den Wert aus `include/config/kernel.release` und prüft den
Modulordner dagegen.

## 5. Depthcharge-FIT-Image

Mit `pack-depthcharge.sh` wird nur eine Image-Datei erzeugt:

```bash
ROOT_UUID=$(blkid -s UUID -o value "$ROOT_PART")
./scripts/pack-depthcharge.sh \
  --boot /pfad/zu/kukui-kernel \
  --root "UUID=$ROOT_UUID" \
  --initramfs "/boot/initramfs-$KVER.img" \
  --output "$PWD/vmlinuz.kpart" \
  --dry-run
```

Nach Kontrolle der ausgegebenen Command-Zeile ohne `--dry-run` ausführen. Das
Image muss Kernel, initramfs und **alle** `mt8183-kukui*.dtb` enthalten. Die
Signatur-/vboot-Schlüssel von `depthcharge-tools` werden dabei benötigt.

Vor dem Schreiben auf eine ChromeOS-Kernelpartition:

```bash
sudo depthchargectl list
sudo depthchargectl check "$PWD/vmlinuz.kpart"
```

Erst nach Prüfung des Zielslots mit den von `depthchargectl` dokumentierten
Befehlen schreiben. Keine `dd`-Zeile ohne explizite Partition und Backup.

## Verifizierung nach dem ersten Boot

```bash
./scripts/detect-kukui.sh
uname -a
cat /proc/device-tree/model
find /boot/dtbs -name 'mt8183-kukui*.dtb' -print
```

Erwartet: aarch64, der pmOS-Kernel und ein passender Kukui-DTB. Dann Display,
Tastatur, Touchpad, Wi-Fi und USB einzeln testen. Erst wenn das Basis-System
stabil bootet, geht es zu Phase 3 über.

## Troubleshooting

- **Kernel Panic `VFS: Unable to mount root`:** Root-UUID, initramfs und
  `CONFIG_MMC_MTK`/Root-Hooks prüfen; nicht einfach `root=/dev/sda` raten.
- **Depthcharge startet ChromeOS weiter:** Developer-Mode-Bootoption und den
  gewählten Kernel-Slot mit `depthchargectl list` prüfen.
- **Kein passender DTB:** Board-Codename und SKU mit
  `/proc/device-tree/compatible` abgleichen; nicht den nächstbesten DTB nehmen.
- **USB root device wird nicht gefunden:** USB-Neustecken kann bei bestimmten
  Kukui-Images helfen, ist aber nur ein Workaround; Treiber und Root-Parameter
  danach gründlich prüfen.
