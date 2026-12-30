# Phase 4: Feinschliff und Hardware-Tests

Alle Tests in dieser Phase sind auf dem Ziel durchzuführen und mit Board-
Codename, Kernel und Datum zu dokumentieren. Bis dahin sind sie **nicht
bestanden**.

Für die strikte Abnahme alle Diagnosen einschließlich GPU, Eingabe, Power und
Session ausführen:

```bash
./scripts/verify-kukui.sh --strict
```

Ohne `--strict` sind nicht verfügbare optionale Tests nur Informationen; mit
`--strict` werden sie als Fehler gezählt.

## 1. Desktop-Start

Der originale Omarchy-Desktop startet über seinen greetd/uwsm-/systemd-user-
Ablauf. Es gibt bewusst keinen zusätzlichen Kukui-Boot-Dienst in `config/`.
Prüfen:

```bash
systemctl is-active greetd.service
systemctl --user is-active omarchy-hyprland.service
loginctl session-status "$XDG_SESSION_ID"
```

Erwartet: `active`; die Session ist `Hyprland`/Wayland. Ein manuell erstellter
Dienst mit `ExecStart=omarchy-system-session start` wäre nicht äquivalent und
wird nicht installiert.

## 2. Sleep/Wake (Suspend to RAM)

Vor dem Test Arbeit speichern und Netzteil anschließen:

```bash
cat /sys/power/mem_sleep
systemctl suspend
# Nach dem Wake:
journalctl -b -p err --no-pager -n 100
```

Prüfen: Display wird wieder aktiv, Tastatur/Touchpad funktionieren, Wi-Fi
verbinden sich automatisch und es gibt keine neuen Kernel-Fehler. Falls der
Kukui nur `s2idle` anbietet, das Ergebnis als solchen Modus dokumentieren, nicht
als vollständigen STR-Test ausgeben.

## 3. Batteriestatus

```bash
upower -e
upower -i "$(upower -e | grep -i battery | head -n1)"
for supply in /sys/class/power_supply/*; do
  printf '%s: ' "$supply"
  cat "$supply/type" 2>/dev/null || true
done
```

Erwartet: mindestens eine Battery-/AC-Quelle mit Ladezustand, Prozentwert und
Status. Fehlende Battery-Erkennung ist ein offener Treiber-/DTB-Punkt.

## 4. Tastatur-Cover-Erkennung

Nur bei Modellen mit abnehmbarem Cover relevant. Zuerst Kernel-Events und
Input-Geräte prüfen:

```bash
journalctl -k --no-pager | grep -Ei 'lid|cover|tablet' || true
ls -l /dev/input
cat /proc/device-tree/model
```

Es gibt keine universale `ectool`- oder Cover-Abfrage für alle Kukui-Boards.
Wenn kein Lid-/Cover-Event und kein passender EC-/DTB-Treiber vorhanden ist,
ist das Feature als **nicht unterstützt** zu dokumentieren; keine erfundene
udev-Regel erfinden.

## 5. Helligkeit und Tasten

```bash
brightnessctl list
brightnessctl get
brightnessctl set 10%+
brightnessctl set 10%-
```

Erwartet: messbare Änderung des Backlight-Werts und sichtbare Display-
Helligkeit. Funktionieren die Omarchy-Tasten nicht, zuerst `hyprctl devices`
und die Tastatur-Bindings prüfen; danach den backlight-Treiber im Kernel-/DTB-
Baum untersuchen.

## 6. Testprotokoll Vorlage

```text
Board / SKU: Lenovo IdeaPad Flex 3 Chromebook (fennel), SKU TODO
Kernel / Release:
Arch Linux ARM Version:
Omarchy Version:
Datum:
Display: bestanden / fehlgeschlagen / nicht getestet
Tastatur: bestanden / fehlgeschlagen / nicht getestet
Touchpad: bestanden / fehlgeschlagen / nicht getestet
Wi-Fi / USB: bestanden / fehlgeschlagen / nicht getestet
GPU: Panfrost bestanden / CPU-Fallback / nicht getestet
Sleep/Wake: bestanden / fehlgeschlagen / nicht getestet
Battery: bestanden / fehlgeschlagen / nicht getestet
Cover: vorhanden / nicht vorhanden / nicht getestet
Brightness: bestanden / fehlgeschlagen / nicht getestet
```
