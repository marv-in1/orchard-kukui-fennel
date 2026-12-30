# Troubleshooting

| Symptom | Wahrscheinliche Ursache | Nächster Prüfschritt |
|---|---|---|
| `omarchy-a` wird installiert | Orchard-Repo oder falsches Paket gewählt | `pacman -Q omarchy-a`; Touch-Paket entfernen und stattdessen offizielle `[omarchy]`-Repo verwenden |
| `unknown public key` | Omarchy- oder Arch-ARM-Key fehlt | Fingerprint und `pacman-key --list-keys` prüfen; keine `Trusted`- oder `SigLevel`-Abschaltung |
| Kernel findet kein Root | Falsche UUID, initramfs oder fehlender eMMC-Treiber | `blkid`, `/etc/fstab`, Kernel-Release und `CONFIG_MMC_MTK` prüfen |
| Depthcharge bootet nicht | FIT ohne passenden DTB/signiert/falscher Slot | `depthchargectl check`, `depthchargectl list`, alle Kukui-DTBs packen |
| Display bleibt schwarz | Falscher DTB, Panel-Rotation oder DRM-Treiber | `/proc/device-tree/compatible`, `/sys/class/drm`, Kernel-Log und Board-spezifische Rotation prüfen |
| GPU funktioniert nicht | Panfrost nicht geladen oder Mesa fehlt | `/dev/dri`, `eglinfo -B`, `glxinfo -B`, `vulkaninfo --summary`; CPU-Fallback separat markieren |
| Touchpad funktioniert nach Boot nicht | Board-spezifisches Kernel-/Input-Problem | `libinput list-devices`, `hyprctl devices`, Kernel-Log; Juniper-Hinweise aus hexdump0815 prüfen |
| Wi-Fi fehlt | Firmware oder board-spezifisches wireless-Modul | `/lib/firmware`, `journalctl -k`, passendes MediaTek-/Qualcomm-Firmware-Paket prüfen |
| Sleep erzeugt Audio-/GPU-Fehler | Bekannte Kukui-Resume-Probleme | Display-Resume-/DPMS-Patches und board-spezifische hexdump0815-Hinweise prüfen |
| Cover wird nicht erkannt | Kein EC-/Lid-Treiber oder kein solches Hardwarefeature | Kernel-Events und DTB prüfen; Feature als nicht unterstützt dokumentieren |

Bei jedem Fehler zuerst `journalctl -b -p err --no-pager` und die Ausgabe von
`./scripts/verify-kukui.sh` sichern. Keine Signaturprüfungen, Root-
Sicherheitseinstellungen oder Hardware-Sperren deaktivieren, um einen Fehler
zu übergehen.
