# Kukui-USB-Image (Build-Notizen)

**Status: v5 ist gebaut und statisch verifiziert; Hardware-Boot und Funktionstests stehen noch aus.**
Das Image ist für den originalen Omarchy-Desktop auf einem Lenovo IdeaPad Flex
3 Chromebook (`fennel`, MT8183/aarch64) gedacht. Die genaue SKU muss auf dem
Gerät mit `crossystem hwid` und `/proc/device-tree/model` ermittelt werden.

**v5 ist ein experimentelles SSH-Recovery-Image:** Es verwendet USB-C als
OTG-/Gadget-Port und USB-A für den Boot-Stick. Der Controller startet in
Host-Modus; nach dem Mounten des Root-Filesystems wechselt
`kukui-usb-role.service` USB-C in den Device-Modus. Danach bindet
`kukui-usb-gadget.service` das RNDIS-/ECM-Gadget. Details:
[SSH-RECOVERY.md](SSH-RECOVERY.md).

**v4 ist nicht mehr der aktuelle Boot-Weg:** v4 verwendete einen
Peripheral-only-DTB und deaktivierte die Host-Seite. Dadurch konnte das Kernel
`rootpart` auf dem USB-A-Stick nicht lesen und fiel in die Emergency Shell mit
`Waiting 10 seconds for device /dev/disk/by-label/rootpart`. v4 wird nicht mehr
zum Flashen empfohlen. v3 bleibt der bekannte Fallback mit normaler
USB-Host-Konfiguration.

## Build-Ergebnis

### v5 — SSH-Recovery mit OTG

- Datei: `kukui-omarchy-fennel-8g-v5.img`, 8 GiB
- SHA-256: `13287fa745522309ec4edbe88a70ab397913a04f0ab5d8bd5aa9abdcabd44810`
- Root-filesystem-UUID: `57c3faa5-02f2-45da-a0e8-cc609d7cf46a`
- Kernel: selbst gebaufter `6.12.87-mt81`; neu signiertes Depthcharge-/FIT-Image
  mit den Fennel-DTBs `sku1`, `sku6` und `sku7`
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
- Hardware-Ergebnisse von v3: Tastatur und Touchpad funktionierten; Audio und
  Touchscreen funktionierten nicht. Die übrigen Funktionen wurden als
  offenbar funktionierend gemeldet, eine vollständige Matrix steht noch aus.

Statische Prüfungen für v5: GPT-Layout und ChromeOS-Attribute per
`sfdisk`/`cgpt`, beide Kernelpartitionen byte-identisch mit dem signierten
Image, Legacy-ext2 byte-identisch, Root-ext4 byte-identisch mit dem gebauten
Dateisystem; Labels `rootpart`/`legacyboot`, Root-Dateisystem sauber. Die
OTG-/SSH-Dateien im ext4-Image wurden mit dem Staging-Verzeichnis verglichen;
beide Skripte bestehen `bash -n`. In `/root` und `/etc/ssh` wurden keine
privaten SSH-Schlüsseldateien gefunden, und der exakte Recovery-private-key
ist nicht im Image enthalten. Ein Boot auf echter Hardware wurde nicht getestet.

**Versionshinweise:** v1 und v2 verwenden den vorgebauten pmOS-Kernel. Auf
Hardware änderte v2 das Tastatur-/Touchpad-Problem nicht. v3 verwendet den
selbst gebauten Kernel mit builtin-Input-Treibern und den audio-relevanten
Config-Änderungen. v5 ändert nur den USB-Boot-/Gadget-Weg und die Recovery-
Dienste; Audio und Touchscreen sind damit nicht als behoben zu werten.

## Enthaltene Komponenten

- Arch Linux ARM/aarch64 als Rootfs
- pmOS-Kernel `6.12.87-mt81` mit Kukui-/Fennel-DTBs
- signiertes Depthcharge-/FIT-Image für KernelA und KernelB
- Initramfs mit den für den Boot relevanten MT8183-Modulen
- originaler `omarchy`-Desktop (nicht `omarchy-a` oder `omarchy-a-dev`)
- Tastatur- und Touchpad-Unterstützung über libinput/Hyprland
- experimentelles USB-Role-Switching und RNDIS-/ECM-SSH-Recovery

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
export KUKUI_KPART="$PWD/.build/boot/vmlinuz-v5.kpart"
export KUKUI_LEGACY_EXT2="$PWD/.build/legacy-v5.ext2"
export KUKUI_OUTPUT="$PWD/kukui-omarchy-fennel-8g-v5.img"
./scripts/assemble-kukui-image.sh
```

Das Skript verwendet `fakeroot` und `mke2fs`; es benötigt weder Root noch Loop-
Mounts. Es verweigert das Überschreiben einer vorhandenen Zieldatei.

## Flashen und Starten (vom Benutzer auszuführen)

**Achtung:** Das folgende Kommando löscht das angegebene Blockdevice komplett.
Vorher mit `lsblk` das USB-Stick-Device eindeutig identifizieren; kein `/dev/sdX`
blind verwenden.

```bash
sudo dd if=kukui-omarchy-fennel-8g-v5.img of=/dev/sdX bs=4M status=progress conv=fsync
```

Danach das Chromebook in den Developer Mode versetzen, USB-Boot in den
ChromeOS-Boot-Einstellungen erlauben und vom USB-Stick booten. Developer Mode
kann lokale Daten löschen; vorher ein Backup erstellen.

**Portlayout für v5:** Boot-Stick an **USB-A**, PC an **USB-C**. Nicht denselben
USB-C-Port für Bootmedium und PC verwenden.

Auf dem Chromebook die SKU bestimmen:

```bash
crossystem hwid
cat /proc/device-tree/model
cat /proc/cmdline
```

## Verifizierung vor dem Flashen

```bash
sfdisk -d kukui-omarchy-fennel-8g-v5.img
cgpt show kukui-omarchy-fennel-8g-v5.img
dumpe2fs -h kukui-omarchy-fennel-8g-v5.img.work/root.ext4 2>/dev/null | grep -E 'volume name|UUID|state'
sha256sum kukui-omarchy-fennel-8g-v5.img
```

Erwartet werden zwei ChromeOS-Kernelpartitionen, ein Legacy-Boot-Flag und die
ext4-Rootpartition mit Label `rootpart`. Der Depthcharge-Image-Header muss
`CHROMEOS` lauten; der FIT-Teil muss Kernel, Initramfs und die Fennel-DTBs
`sku1`, `sku6` und `sku7` enthalten. Der SHA-256 muss dem oben genannten Wert
entsprechen.

## Offene Hardware-Punkte

Ein erfolgreicher statischer Image-Check ist kein Hardware-Test. Display,
Tastatur, Touchpad, Wi-Fi, Panfrost-GPU, Suspend/Wake, Batterie, Cover und
Helligkeit müssen auf dem konkreten Fennel-Board geprüft werden. Bis dahin
sind diese Funktionen nicht als funktionieren deklariert. Audio und
Touchscreen bleiben ausdrücklich offene Probleme; v5 enthält keine behauptene
Behebung dafür.
