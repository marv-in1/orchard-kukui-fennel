# Kukui-USB-Image (Build-Notizen)

> **Current status:** The current test image is v10. See `V10-IMAGE.md` for its
> hash and contents, and `README.md` for the hardware results. The v3/v6 notes
> below are historical and may contain outdated status statements.

**Historischer Teststand: `kukui-omarchy-fennel-8g-v3-de.img` mit deutschem Tastatur-Layout; Details in [DE-LAYOUT.md](DE-LAYOUT.md).**
Die folgenden v6-Notizen dokumentieren einen früheren experimentellen Stand und sind nicht mehr der empfohlene Flash-Stand.
Das Image ist für den originalen Omarchy-Desktop auf einem Lenovo IdeaPad Flex
3 Chromebook (`fennel`, MT8183/aarch64) gedacht. Die genaue SKU muss auf dem
Gerät mit `crossystem hwid` und `/proc/device-tree/model` ermittelt werden.

**v6 ist ein experimentelles SSH-Recovery-Image:** USB-A ist der Boot-Stick,
USB-C ist der PC-Anschluss. Der Controller startet in Host-Modus; nach dem
Mounten des Root-Filesystems schaltet `kukui-usb-role.service` USB-C in den
Device-Modus. Danach bindet `kukui-usb-gadget.service` RNDIS/ECM.
Details: [SSH-RECOVERY.md](SSH-RECOVERY.md).

## Warum v6?

- v4 und v5 endeten auf Hardware mit demselben `rootpart`-Timeout in der
  Emergency Shell. v4 hatte einen Peripheral-only-DTB; v5 wechselte zwar auf
  OTG, initialisierte aber im MTU3-Treiber zuerst das Gadget und erst danach
  den Host. Ein Gadget-Fehler konnte daher den xHCI-Host verhindern.
- v6 initialisiert den Host vor dem Gadget. Schlägt die Gadget-Initialisierung
  fehl, bleibt der Kernel im Host-only-Modus statt das USB-Bootmedium zu
  verlieren. SSH/Gadget muss in diesem Fall gesondert diagnostiziert werden.
- Das signierte FIT enthält jetzt alle fünf Fennel-DTBs:
  `fennel-sku1`, `fennel-sku6`, `fennel-sku7`, `fennel14` und
  `fennel14-sku2`. `fennel-sku1` bleibt wie bei v5 die Default-Konfiguration.
- Der Kernel-Cmdline verwendet `loglevel=7`, damit USB-/Treiberfehler bei einem
  erneuten Bootfehler sichtbar sind.

v3 bleibt der bekannte Fallback mit normaler USB-Host-Konfiguration. v4 und v5
sollten nicht mehr geflasht werden.

## Build-Ergebnis

### v6 — früherer experimenteller Stand (nicht mehr empfohlen)

- Datei: `kukui-omarchy-fennel-8g-v6.img`, 8 GiB
- SHA-256: `17de3c6b3ca063a53c145e251a5083bc87e016b578ac1a410456bcae9f368eee`
- Root-filesystem-UUID: `01aa750d-4355-4792-a06d-e102fecec648`
- Kernel: selbst gebaufter `6.12.87-mt81` mit dem v6-MTU3-Patch
- Boot: signiertes Depthcharge-/FIT-Image mit Kernel, Initramfs und allen fünf
  Fennel-DTBs; `sku1` ist die Default-Konfiguration
- Cmdline: `console=tty1 root=LABEL=rootpart rootwait ro loglevel=7`
- USB: `dr_mode = "otg"`, `usb-role-switch`,
  `role-switch-default-mode = "host"`; USB-A bleibt Host, USB-C wird nach dem
  Boot in Device-Modus geschaltet
- SSH: OpenSSH, Root-Login nur mit ED25519-Schlüssel; privater Schlüssel liegt
  lokal in `.build/ssh/` und nicht im Image/Repository
- Netzwerk: Chromebook `192.168.77.2/24`, PC `192.168.77.1/24`
- Hardware-Test: noch nicht durchgeführt; Audio und Touchscreen bleiben offen

### v3 — bekannte Fallback-Image

- Datei: `kukui-omarchy-fennel-8g-v3.img`, 8 GiB
- SHA-256: `91f45b4334b0e9e816b9c6810311fe6372fd3c1d2802c2e67313eb0c6eb1ece2`
- Rootfs: Arch Linux ARM/aarch64, ursprüngliches `omarchy` **4.6.3-1**
  (offizielle aarch64-Paketquelle `https://pkgs.omarchy.org/stable/$arch`);
  keine Touch-Pakete (`omarchy-a`, `buffyboard`, `wvkbd` usw.).
- Kernel: selbst gebauter Nura/pmOS-Kernel **6.12.87-mt81** mit den originalen
  Nura-Patches. Input-Treiber (`evdev`, `elan_i2c`, `hid-generic`, I2C-HID) und
  Simple-Card/DMIC/MT6359 sind builtin.
- GPU: Panfrost/Mali (`CONFIG_DRM_PANFROST=y`), Mesa installiert.
- Hardware-Ergebnisse von v3: Tastatur und Touchpad funktionierten; Audio und
  Touchscreen funktionierten nicht. Die übrigen Funktionen wurden als
  offenbar funktionierend gemeldet, eine vollständige Matrix steht noch aus.

Statische Prüfungen für v6: GPT-Layout und ChromeOS-Attribute per
`sfdisk`/`cgpt`, beide Kernelpartitionen byte-identisch mit dem signierten
Image, Legacy-ext2 byte-identisch, Root-ext4 byte-identisch mit dem gebauten
Dateisystem; Labels `rootpart`/`legacyboot`, Root-Dateisystem sauber. Der
Signaturcheck von `vbutil_kernel` ist erfolgreich. Kernel, Initramfs und alle
fünf FIT-DTBs wurden nach dem Extrahieren byte-genau verglichen. Die
OTG-/SSH-Dateien im ext4-Image stimmen mit dem Staging-Verzeichnis überein;
beide Skripte bestehen `bash -n`. In `/root` und `/etc/ssh` wurden keine
privaten SSH-Schlüsseldateien gefunden, und der exakte Recovery-private-key
ist nicht im Image enthalten. Ein Boot auf echter Hardware wurde nicht getestet.

## Enthaltene Komponenten

- Arch Linux ARM/aarch64 als Rootfs
- pmOS-Kernel `6.12.87-mt81` mit Kukui-/Fennel-DTBs und v6-USB-Fix
- signiertes Depthcharge-/FIT-Image für KernelA und KernelB
- Initramfs mit den für den Boot relevanten MT8183-Modulen
- originaler `omarchy`-Desktop (nicht `omarchy-a` oder `omarchy-a-dev`)
- Tastatur- und Touchpad-Unterstützung über libinput/Hyprland
- experimentelles USB-Role-Switching und RNDIS-/ECM-SSH-Recovery

## Image-Layout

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

```bash
export KUKUI_ROOTFS="$PWD/.build/rootfs"
export KUKUI_KPART="$PWD/.build/boot/vmlinuz-v6.kpart"
export KUKUI_LEGACY_EXT2="$PWD/.build/legacy-v6.ext2"
export KUKUI_OUTPUT="$PWD/kukui-omarchy-fennel-8g-v6.img"
./scripts/assemble-kukui-image.sh
```

Das Skript verwendet `fakeroot` und `mke2fs`; es benötigt weder Root noch Loop-
Mounts. Es verweigert das Überschreiben einer vorhandenen Zieldatei.

## Flashen und Starten (vom Benutzer auszuführen)

**Achtung:** Das folgende Kommando löscht das angegebene Blockdevice komplett.
Vorher mit `lsblk` das USB-Stick-Device eindeutig identifizieren; kein `/dev/sdX`
blind verwenden.

```bash
sudo dd if=kukui-omarchy-fennel-8g-v6.img of=/dev/sdX bs=4M status=progress conv=fsync
```

Danach das Chromebook in den Developer Mode versetzen, USB-Boot in den
ChromeOS-Boot-Einstellungen erlauben und vom USB-Stick booten. Developer Mode
kann lokale Daten löschen; vorher ein Backup erstellen.

**Portlayout für v6:** Boot-Stick an **USB-A**, PC an **USB-C**. Nicht denselben
USB-C-Port für Bootmedium und PC verwenden.

Auf dem Chromebook die SKU bestimmen:

```bash
crossystem hwid
cat /proc/device-tree/model
cat /proc/cmdline
```

## Verifizierung vor dem Flashen

```bash
sfdisk -d kukui-omarchy-fennel-8g-v6.img
cgpt show kukui-omarchy-fennel-8g-v6.img
dumpe2fs -h kukui-omarchy-fennel-8g-v6.img.work/root.ext4 2>/dev/null | grep -E 'volume name|UUID|state'
sha256sum kukui-omarchy-fennel-8g-v6.img
```

Erwartet werden zwei ChromeOS-Kernelpartitionen, ein Legacy-Boot-Flag und die
ext4-Rootpartition mit Label `rootpart`. Der SHA-256 muss dem oben genannten
Wert entsprechen.

## Offene Hardware-Punkte

Ein erfolgreicher statischer Image-Check ist kein Hardware-Test. Display,
Tastatur, Touchpad, Wi-Fi, Panfrost-GPU, Suspend/Wake, Batterie, Cover und
Helligkeit müssen auf dem konkreten Fennel-Board geprüft werden. Bis dahin
sind diese Funktionen nicht als funktionieren deklariert. Audio und
Touchscreen bleiben ausdrücklich offene Probleme; v6 enthält keine behauptene
Behebung dafür.
