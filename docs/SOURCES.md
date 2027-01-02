# Quellen und Referenzstände

Die folgende Übersicht gehört zur [Quellen-/Artefakt-Tabelle](SOURCE-ATTRIBUTION.md).
Dort ist auch getrennt, welche extrahierten Dateien nur lokal vorliegen und
welche Informationen im Repository dokumentiert sind.

## Zentrale Quellen

| Ressource | Referenz / Verwendung |
|---|---|
| Offizielles ChromeOS-Recovery-Image `16868.39.0` für Jacuzzi/Fennel | DTB-, Kernel-, Modul- und Firmware-Referenzen; ZIP-SHA-256 in [SOURCE-ATTRIBUTION.md](SOURCE-ATTRIBUTION.md) |
| https://gitlab.nura.eco/nura/pmaports (Branch `v25.12`, Commit `70624fdb1b26e77ef1e2c1ced074c91e9e0c1dff`) | Nura-Kernel `linux-postmarketos-mediatek-mt81` 6.12.87, Kukui-Patches und Device-Rezepte |
| https://mirror.nura.eco/postmarketos/main/aarch64/linux-nura-mediatek-mt81-7.3.7-r0.apk | Nura-7.3.7-Kernelpaket für V15; APK-SHA-256 `e56f8dbad4b9acd318b8bb3e5812183ced3925bc98a2bfdd9d7118e0a5ef5ee8` |
| https://gitlab.com/postmarketOS/pmaports | Upstream-Kukui-Device-Definition und ältere pmOS-Referenzen |
| https://github.com/OrchardLinux/orchard | Orchard-Gerätedaten, Schemas und Kompatibilitätsdokumentation |
| https://github.com/OrchardLinux/packages | Orchard-Paketrezepte und signiertes `orchard-aarch64`-Release |
| https://github.com/OrchardLinux/omarchy-a | Nur zur Abgrenzung: ausdrücklich Touch-/Apple-Variante |
| https://github.com/omacom/omarchy | Originaler Omarchy Desktop; Hyprland, Quickshell und uwsm |
| https://pkgs.omarchy.org/stable/aarch64/omarchy.db | Offizielle aarch64-Paketdatenbank; originales `omarchy` 4.6.3-1 |
| https://github.com/hexdump0815/linux-mainline-on-arm-chromebooks | ARM-Chromebook-Hintergrund und Kukui-Boardliste |
| https://github.com/hexdump0815/imagebuilder/tree/main/systems/chromebook_kukui | Kukui-spezifische Bootstrapping- und Hardware-Hinweise |
| https://velvet-os.github.io/chromebooks/readme.html | VelvetOS-Referenz; nicht mit dem offiziellen ChromeOS-Image vermischen |
| https://manpages.debian.org/unstable/depthcharge-tools/mkdepthcharge.1.en.html | `mkdepthcharge`-Syntax, FIT, Kompression und DTBs |

## Kernelinputs

Der V14-Testkernel ist ein selbst gebauter **Nura/pmOS-6.12.87-mt81**-Stand.
V15 verwendet stattdessen das fertige Nura-Paket `linux-nura-mediatek-mt81`
**7.3.7-r0** mit Kernel-Release `7.3.7-mt81`; dessen Module und Initramfs wurden
für den Arch-Testsystem-Neubau verwendet. Die V14-DTBs bleiben für diesen ersten
Kernel-Test bewusst erhalten. Das ältere pmOS-Rezept
`linux-postmarketos-mediatek-mt8183` referenziert Linux 6.6.36 und ist nicht mit
diesen Builds zu verwechseln. Orchard referenziert wiederum einen eigenen
Kernelstand und ist für einen PR gesondert zu betrachten.

Die verwendeten Patches und Config-Dateien werden gegen die im Rezept
hinterlegten Hashes geprüft. Eine Aktualisierung des Kernelstands erfordert
eine erneute Prüfung sämtlicher Patches und Checksummen.

## Hardware-Aussagen

Die in hexdump0815/VelvetOS/Nura dokumentierten Boards sind Referenzmaterial,
keine Hardware-Testberichte für dieses konkrete Gerät. Panel-Rotation,
Touchpad-, Audio-, WLAN- und Suspend-Verhalten müssen auf dem eigenen Board
getestet werden. Die exakte Fennel-SKU ist weiterhin zu ermitteln.
