# Quellen und Referenzstände

Die folgenden öffentlichen Quellen wurden für dieses Kit eingelesen. Sie sind
Referenzmaterial, keine Hardware-Testberichte für dieses konkrete Gerät.

| Ressource | Referenz / Verwendung |
|---|---|
| https://github.com/OrchardLinux/orchard | Orchard-Gerätedaten, Schemas und Kompatibilitätsdokumentation |
| https://github.com/OrchardLinux/packages | Orchard-Paketrezepte und signiertes `orchard-aarch64`-Release |
| https://github.com/OrchardLinux/omarchy-a | Nur zur Abgrenzung: ausdrücklich Touch-/Apple-Variante |
| https://github.com/omacom/omarchy | Originaler Omarchy Desktop; Hyprland, Quickshell und uwsm |
| https://pkgs.omarchy.org/stable/aarch64/omarchy.db | Offizielle aarch64-Paketdatenbank; originales `omarchy` vorhanden |
| https://gitlab.com/postmarketOS/pmaports | Kernelrezept und Kukui-Device-Definition |
| pmOS-Commit `817ed870e92a64963d926354fb74c75090811fcc` | Gepinnter MT8183-Kernelstand, Linux 6.6.36 |
| https://github.com/hexdump0815/linux-mainline-on-arm-chromebooks | ARM-Chromebook-Hintergrund und Kukui-Boardliste |
| https://github.com/hexdump0815/imagebuilder/tree/main/systems/chromebook_kukui | Kukui-spezifische Bootstrapping- und Hardware-Hinweise |
| https://manpages.debian.org/unstable/depthcharge-tools/mkdepthcharge.1.en.html | `mkdepthcharge`-Syntax, FIT, Kompression, cmdline und DTBs |

## pmOS-Kernelinputs

Das Build-Skript verwendet die im pmOS-APKBUILD aufgeführten Patches und die
Konfiguration `config-postmarketos-mediatek-mt8183.aarch64`. Der Kernel-
Tarball ist gegen den dort dokumentierten SHA-512-Wert geprüft. Eine
Aktualisierung des pmOS-Stands erfordert eine bewusst erneute Prüfung aller
Patches und Checksummen.

## Hardware-Aussagen

Die in hexdump0815/velvet-os dokumentierten Boards sind Referenz für mögliche
Testkandidaten, nicht für eine Behauptung, dass dieses Kit auf ihnen läuft.
Insbesondere sind Panel-Rotation bei bestimmten Krane/Kakadu/Katsu-Boards,
Touchpad-Probleme bei Juniper und Sleep-/Audio-Probleme bei einzelnen Boards
in den Fremddokumenten erwähnt. Diese Punkte müssen auf dem eigenen Board
getestet werden.
