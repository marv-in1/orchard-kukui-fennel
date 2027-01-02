# Quellen und extrahierte Artefakte

Diese Übersicht trennt die verschiedenen Ursprünge. Sie ist keine Hardware-
Freigabe und keine Aussage, dass alle referenzierten Funktionen auf dem eigenen
Gerät funktionieren.

## Kurzfassung: Was ist auf GitHub und was nur lokal?

- **Auf GitHub:** Markdown-Dokumentation, Patches, Rezept-/Konfigurations-
  beispiele und textuelle Analyseergebnisse.
- **Nur lokal unter `.build/`:** heruntergeladene Images, entpackte Kernel-/
  DTB-/Rootfs-Dateien, Module, Firmware-Blobs und REA-Rohdaten. Diese großen
  oder lizenzrechtlich sensiblen Artefakte werden nicht ins Repository
  kopiert.
- **Keine proprietären Firmware-Blobs im Kernel oder Orchard-PR:** ChromeOS-
  Firmware dient ausschließlich als read-only Referenz für die Diagnose.

## Herkunftstabelle

| Ursprung | Artefakte / Verwendung | Extraktion oder Bezug | Ablage |
|---|---|---|---|
| **Offizielles Google ChromeOS-Recovery-Image** für Jacuzzi/Fennel, Version `16868.39.0` | Kernel `5.10.262-26484-gc8b1fad5cb58`, Fennel-DTBs für sku1/sku6/sku7, `ROOT-A`, Module und Firmware-Referenzen | ZIP-SHA-256 `f9b750dfdccf01ae5ab2dbae9499f6355c3b302f6b9de4335fac27c54503d203`; FIT mit `dd`/`dumpimage`/`lz4`, Rootfs mit `debugfs`, DTB-/Kernel-Analyse mit REA | Lokal: `.build/chromeos-reference/official-fIT/`, `official-rootA.ext4`, `official-rootA-modules/`, `rea/`, `dt-diff/`; **nicht als Binärdateien auf GitHub** |
| **VelvetOS-/hexdump0815-Template** | Lokales Template mit Kernel `6.12.50-stb-cbm+` und Kukui-DTBs; nur zum Vergleich, **nicht** das offizielle ChromeOS-Image | Lokales `.build/template.img` und Research-Checkouts | Lokal: `.build/chromeos-reference/chromeos-fIT/`, `velvet-kernelA.*`; **nicht auf GitHub** |
| **Nura pmaports, Branch `v25.12`** | Kernel-Rezept `linux-postmarketos-mediatek-mt81` mit Linux 6.12.87, Kukui-/MediaTek-Patches und Konfiguration; Device-Rezept `device-google-kukui` | `https://gitlab.nura.eco/nura/pmaports`, Commit `70624fdb1b26e77ef1e2c1ced074c91e9e0c1dff` (Branch `v25.12`); lokaler Checkout `/tmp/kukui-omarchy-research/nura-pmaports` | Rezepte/Patches/Konfigurationsbeispiele in `config/` und `pr/`; kompletter Kernel-Quellcode nicht im Repo |
| **Nura package repository, Branch `main`** | Fertiges Kernelpaket `linux-nura-mediatek-mt81-7.3.7-r0.apk` für den V15-Kerneltest; Kernel `7.3.7-mt81`, Module und DTBs | `https://mirror.nura.eco/postmarketos/main/aarch64/linux-nura-mediatek-mt81-7.3.7-r0.apk`; APK-SHA-256 `e56f8dbad4b9acd318b8bb3e5812183ced3925bc98a2bfdd9d7118e0a5ef5ee8` | Paket und Binärdateien lokal unter `.build/kernel7/`; Quelle und Hash auf GitHub dokumentiert |
| **Upstream postmarketOS pmaports** | Kukui-Device-Definition, `modules-initfs`, Firmware-Abhängigkeiten und ältere Kernel-Rezepte | `https://gitlab.com/postmarketOS/pmaports`; lokaler Checkout `/tmp/kukui-omarchy-research/pmaports` | Referenz und textuelle Rezeptdateien; keine fertigen pmOS-Images im Repo |
| **Arch Linux ARM und originales Omarchy** | Arch-aarch64-Rootfs und originales `omarchy` 4.6.3-1, nicht Omarchy A | Paketquelle `https://pkgs.omarchy.org/stable/aarch64` | Nur Dokumentation/Konfiguration; Paket-Caches und Rootfs nicht im Repo |
| **Upstream Linux / lokaler 6.16-Quelltextvergleich** | Die DAPM-Route `I2S Playback -> TDM_OUT_PINCTRL` für den MT8183-Audio-Treiber; Backport für den verwendeten 6.12.87-Baum | `config/0004-mt8183-hdmi-tdm-pinctrl.patch`; kein upstream Commit-ID behauptet | Patch und Dokumentation auf GitHub; kompiliertes Modul nur lokal |
| **Eigenes Projekt** | DE-Layout, USB-/MTU3-Experimente und Dokumentationsänderungen | Diese Repository-History | `config/`, `docs/`, `scripts/`; v4–v6 sind historische Experimente |

## Offizielles ChromeOS-Image im Detail

Quelle:
`https://dl.google.com/dl/edgedl/chromeos/recovery/chromeos_16868.39.0_jacuzzi_recovery_stable-channel_JacuzziMPKeys-v21.bin.zip`

Extrahiert und untersucht wurden unter anderem:

- Fennel-DTBs für `sku1`, `sku6` und `sku7`
- Kernel-Banner und FIT-Struktur
- Input- und Audio-Knoten sowie deren Properties
- Module aus `ROOT-A`, insbesondere Input-, Audio- und ath10k-Module
- Firmware-Referenzen wie `scp.img`, `scp_legacy.img` und QCA6174-
  ath10k-Firmware
- REA-Evidence und textuelle Node-/Property-Vergleiche

Die detaillierten Befunde stehen in [CHROMEOS-REA.md](CHROMEOS-REA.md). Die
Binärdateien selbst bleiben lokale Analyseartefakte und werden nicht
veröffentlicht.

## Firmware und Lizenzen

Die im ChromeOS-Image gefundenen Firmware-Dateien sind **Referenzmaterial**.
Sie werden nicht in den Kernel kopiert, nicht aus dem ChromeOS-Image in die
DE-Baseline übernommen und nicht in einen Orchard-PR aufgenommen. Die Nura-/pmOS-Device-Datei sieht für WLAN/BT ein separates
`nonfree_firmware`-Subpackage mit `linux-firmware-ath10k`,
`linux-firmware-qca` und `linux-firmware-mediatek` vor; auch das ist eine
Abhängigkeitsinformation, kein eingebettetes Firmware-Blob.

## Weitere Quellen

- [SOURCES.md](SOURCES.md): allgemeine Referenzquellen und Kernel-Pins
- [CHROMEOS-REA.md](CHROMEOS-REA.md): konkrete Extraktions- und Vergleichsbefunde
- [FENNEL.md](FENNEL.md): Board- und SKU-Hinweise

## V11-Ergänzung

Die V11-Testkandidatenänderungen sind in [V11-REPRODUCIBILITY.md](V11-REPRODUCIBILITY.md)
dokumentiert. Dazu gehören die Paketversionen aus den konfigurierten Arch-/Omarchy-
Repositories, der Original-Setup-Aufruf `omarchy-apply-lock`, die Ableitung des
HDMI-DTB aus dem exakten v10-DTB und die Signatur-/Verifizierungs Schritte.
Binäre Images, extrahierte DTBs, Paket-Caches und private Signierschlüssel werden
nicht als Quellenartefakte in Git veröffentlicht.
