# Kukui-USB-Image (Build-Notizen)

**Status: v4 ist gebaut und statisch verifiziert; Hardware-Boot und Funktionstests stehen noch aus.**
Das Image ist für den originalen Omarchy-Desktop auf einem Lenovo IdeaPad Flex
3 Chromebook (`fennel`, MT8183/aarch64) gedacht. Die genaue SKU muss auf dem
Gerät mit `crossystem hwid` und `/proc/device-tree/model` ermittelt werden.
V2 löste das Input-Problem auf Hardware nicht; v3 ändert den Kernel selbst.

**v4 ist ein SSH-Recovery-Image:** Es verwendet RNDIS über USB und Root-Login
nur per SSH-Schlüssel. Der Fennel-Controller ist in v4 ausdrücklich im
`peripheral`-Modus; der separate xHCI-Kindknoten ist deaktiviert. Daher sind
USB-Host-Geräte an diesem Port in v4 nicht verfügbar. v3 bleibt das Image mit
der normalen USB-Host-Konfiguration. Details: [SSH-RECOVERY.md](SSH-RECOVERY.md).

## Build-Ergebnis

### v4 — SSH-Recovery

- Datei: `kukui-omarchy-fennel-8g-v4.img`, 8 GiB
- SHA-256: `6727c457d3c7e8fbcd5a57f30ab770817cde381ea963f55c2e1c3ecb5bbdd152`
- Root-filesystem-UUID: `c42b4590-cdc6-499d-8402-240e048de7db`
- Kernel: unveränderter `6.12.87-mt81`; neu signiertes Depthcharge-Image mit
  den Fennel-DTBs `sku1`, `sku6` und `sku7` im Peripheral-Modus
- SSH: OpenSSH, Root-Login nur mit ED25519-Schlüssel; privater Schlüssel liegt
  lokal in `.build/ssh/` und nicht im Image/Repository
- USB: RNDIS, Chromebook `192.168.77.2/24`, PC `192.168.77.1/24`
- Hardware-Test: noch nicht durchgeführt; Audio und Touchscreen bleiben offen

### v3 — normale USB-Host-Konfiguration

- Datei: `kukui-omarchy-fennel-8g-v3.img`, 8 GiB
- SHA-256: `91f45b4334b0e9e816b9c6810311fe6372fd3c1d2802c2e67313eb0c6eb1ece2`
- Rootfs: Arch Linux ARM/aarch64, ursprüngliches `omarchy` **4.6.3-1**
  (offizielle aarch64-Paketquelle `https://pkgs.omarchy.org/stable/$arch`);
  keine Touch-Pakete (`omarchy-a`, `buffyboard`, `wvkbd` usw.).
- Kernel: selbst gebauter Nura/pmOS-Kernel **6.12.87-mt81** mit den originalen
  Nura-Patches. Input-Treiber (`evdev`, `elan_i2c`, `hid-generic`, I2C-HID) und
  Simple-Card/DMIC/MT6359 sind builtin; MT8183-Audio-Module und `elants_i2c`
  sind im Initramfs enthalten.
- GPU: Panfrost/Mali (`CONFIG_DRM_PANFROST=y`), Mesa installiert.
- Boot: signiertes Depthcharge-/FIT-Image mit Kernel, Initramfs und den
  Fennel-DTBs `sku1`, `sku6`, `sku7`; Cmdline
  `console=tty1 root=LABEL=rootpart rootwait ro loglevel=4`.
- Desktop-Start: greetd-Autologin für `alarm` (UID 1000) über
  `omarchy-system-login --root ... alarm --autologin`, greetd.service ist
  für `graphical.target` aktiviert; `/etc/skel` wurde nach `/home/alarm`
  kopiert. Das mitgelieferte Base-Passwort bleibt bestehen; für `sudo` kann
  ein Passwort abgefragt werden.
- Bereinigt: `/run`, pacman-Paketcache und Logs; `machine-id` leer;
  keine SSH-Host-Keys; Proot-/Fakeroot-Artefakte entfernt.

Statische Prüfungen: GPT-Layout und ChromeOS-Attribute per `sfdisk`/`cgpt`,
beide Kernelpartitionen byte-identisch mit dem signierten Image, Legacy-ext2
byte-identisch, Root-ext4 byte-identisch mit dem gebauten Dateisystem;
Labels `rootpart`/`legacyboot`, `/home/alarm` UID/GID 1000, übrige Dateien
root. Ein Boot auf echter Hardware wurde nicht getestet.

**Versionshinweise:** v1 und v2 verwenden den vorgebauten pmOS-Kernel. Auf
Hardware änderte v2 das Tastatur-/Touchpad-Problem nicht. v3 verwendet den
selbst gebauten Kernel mit builtin-Input-Treibern und den audio-relevanten
Config-Änderungen; ein Hardware-Test steht noch aus.

## Enthaltene Komponenten

- Arch Linux ARM/aarch64 als Rootfs
- pmOS-Kernel `6.12.87-mt81` mit Kukui-/Fennel-DTBs
- signiertes Depthcharge-/FIT-Image für KernelA und KernelB
- Initramfs mit den für den Boot relevanten MT8183-Modulen
- originaler `omarchy`-Desktop (nicht `omarchy-a` oder `omarchy-a-dev`)
- Tastatur- und Touchpad-Unterstützung über libinput/Hyprland

## Image-Layout

Das Layout folgt dem geprüften VelvetOS-Kukui-Vorlageimage, hat aber eine
größere ext4-Rootpartition:

| Partition | Start (Sektoren) | Größe | Inhalt |
|---|---:|---:|---|
| KernelA | 8192 | 128 MiB | signiertes Depthcharge-Image |
| KernelB | 270336 | 128 MiB | identisches Fallback-Image |
| Legacy-Boot | 532480 | 512 MiB | ext2 mit pmOS-Kernel, Initramfs und DTBs |
| Root | 1581056 | 15196120 Sektoren (~7,2 GiB) | ext4, Label `rootpart` |

Das finale Image ist auf 8 GiB ausgelegt. Das Kernel-Cmdline enthält
`root=LABEL=rootpart`; eine gerätespezifische PARTUUID ist daher nicht
notwendig.

## Assembly nach Fertigstellung des Rootfs

Die folgenden Variablen müssen auf die vorbereiteten Dateien zeigen:

```bash
export KUKUI_ROOTFS="$PWD/.build/rootfs"
export KUKUI_KPART="$PWD/.build/boot/vmlinuz-v4.kpart"
export KUKUI_LEGACY_EXT2="$PWD/.build/legacy-v4.ext2"
export KUKUI_OUTPUT="$PWD/kukui-omarchy-fennel-8g-v4.img"
./scripts/assemble-kukui-image.sh
```

Das Skript verwendet `fakeroot` und `mke2fs`; es benötigt weder Root noch Loop-
Mounts. Es verweigert das Überschreiben einer vorhandenen Zieldatei.

## Flashen und Starten (vom Benutzer auszuführen)

**Achtung:** Das folgende Kommando löscht das angegebene Blockdevice komplett.
Vorher mit `lsblk` das USB-Stick-Device eindeutig identifizieren; kein `/dev/sdX`
blind verwenden.

```bash
sudo dd if=kukui-omarchy-fennel-8g-v4.img of=/dev/sdX bs=4M status=progress conv=fsync
```

Danach das Chromebook in den Developer Mode versetzen, USB-Boot in den
ChromeOS-Boot-Einstellungen erlauben und vom USB-Stick booten. Developer Mode
kann lokale Daten löschen; vorher ein Backup erstellen.

Auf dem Chromebook die SKU bestimmen:

```bash
crossystem hwid
cat /proc/device-tree/model
cat /proc/cmdline
```

## Verifizierung vor dem Flashen

```bash
sfdisk -d kukui-omarchy-fennel-8g-v4.img
cgpt show kukui-omarchy-fennel-8g-v4.img
```

Erwartet werden zwei ChromeOS-Kernelpartitionen, ein Legacy-Boot-Flag und die
ext4-Rootpartition mit Label `rootpart`. Der Depthcharge-Image-Header muss
`CHROMEOS` lauten; der FIT-Teil muss Kernel, Initramfs und die Fennel-DTBs
`sku1`, `sku6` und `sku7` enthalten.

## Offene Hardware-Punkte

Ein erfolgreicher statischer Image-Check ist kein Hardware-Test. Display,
Tastatur, Touchpad, Wi-Fi, Panfrost-GPU, Suspend/Wake, Batterie, Cover und
Helligkeit müssen auf dem konkreten Fennel-Board geprüft werden. Bis dahin
sind diese Funktionen nicht als funktionieren deklariert.
