# Phase 3: Originalen Omarchy Desktop installieren

## 1. Repos und Signaturen

Verwende für den originalen Desktop das offizielle Omarchy-Repository:

```text
[omarchy]
Server = https://pkgs.omarchy.org/stable/$arch
```

Die aarch64-Paketdatenbank wurde geprüft und enthält das originale `omarchy`-
Paket sowie aarch64-Builds von Hyprland und Quickshell. Arch-spezifische
Abhängigkeiten kommen aus den Arch-Linux-ARM-Repos `[core]`, `[extra]` und
`[alarm]`.

Sichere die bestehenden Dateien und installiere die vollständige Beispiel-
Konfiguration aus diesem Kit:

```bash
KUKUI_KIT=/pfad/zu/kukui-omarchy
sudo cp -a /etc/pacman.conf /etc/pacman.conf.pre-kukui
sudo cp -a /etc/pacman.d/mirrorlist /etc/pacman.d/mirrorlist.pre-kukui
sudo install -m 0644 "$KUKUI_KIT/config/pacman.conf" /etc/pacman.conf
sudo install -m 0644 "$KUKUI_KIT/config/mirrorlist" /etc/pacman.d/mirrorlist
```

Die Omarchy-Signing-Key wird über die Omarchy-WKD und mit dem gepinnten
Fingerprint importiert. Vor dem Import muss der Schlüssel tatsächlich
erscheinen; keine Signaturprüfung deaktivieren.

```bash
gpg --batch --auto-key-locate clear,nodefault,wkd \
  --locate-external-keys pkgs@omarchy.org
gpg --with-colons --list-keys 40DFB630FF42BCFFB047046CF0134EE680CAC571

gpg --export 40DFB630FF42BCFFB047046CF0134EE680CAC571 | \
  sudo pacman-key --add -
sudo pacman-key --lsign-key 40DFB630FF42BCFFB047046CF0134EE680CAC571

# Falls das Arch-ARM-Keyring-Paket noch fehlt, zuerst aus den bestehenden
# Arch-ARM-Repos installieren:
sudo pacman -S --needed archlinuxarm-keyring
sudo pacman-key --populate archlinuxarm
sudo pacman -Syu
```

## 2. Original statt Omarchy A

Zuerst nur die Vorschau ansehen:

```bash
./scripts/install-original-omarchy.sh
```

Dann auf dem Ziel und nach Kontrolle der Konfiguration:

```bash
sudo ./scripts/install-original-omarchy.sh --apply
```

Das Skript installiert `omarchy`, `omarchy-keyring`, `libinput`,
`libinput-tools` und `mesa`; `vulkan-panfrost` wird nur aufgenommen, wenn es in
den konfigurierten Repos vorhanden ist. Der optionale Paket-Hinweis nutzt die
aktuelle Datenbank; die Installation selbst führt Sync und vollständig
`pacman -Syu --needed` in einer Transaktion aus, um eine partielle
Paketaktualisierung zu vermeiden. Das Skript bricht ab, wenn `omarchy-a` oder
`omarchy-a-dev` installiert ist oder einer der Omarchy-/Arch-ARM-Keys nicht
vertrauend ist.

Explizit **nicht** installieren:

- `omarchy-a` und `omarchy-a-dev`;
- `buffyboard`, `omactivity`, `folio-touch`, `wvkbd` und andere reine
  Touch-/Tablet-Helfer;
- Orchard-Labwc-/Wlroots-/Qt-Patches nur wegen ihrer Touch-Funktionen.

Kontrolle:

```bash
pacman -Q omarchy hyprland quickshell
pacman -Q omarchy-a     # muss "not found" melden
pacman -Q omarchy-a-dev # muss "not found" melden
```

Die Stable-Repos sind rolling. Für einen reproduzierbaren Test die installierten
Versionen mit `pacman -Q` und die Paket-Revisionen im PR dokumentieren.

### Warum nicht einfach die Orchard-Repo hinzufügen?

`OrchardLinux/packages` bietet zwar ein signiertes `orchard-aarch64`-Repo, aber
seine Desktop-Pakete sind überwiegend für Omarchy A/Apple gedacht. Insbesondere
ersetzen dessen `labwc`, `libinput`, `qt6-declarative` und `mesa`-Rezepte
Distribution-Pakete mit Tablet-Patches. `omarchy-a` deklariert außerdem einen
Konflikt mit `omarchy`.

Deshalb ist `config/pacman-orchard-optional.conf` absichtlich auskommentiert.
Falls Orchard-Pakete benötigt werden, müssen sie aus den Rezepten lokal gebaut
und ihre Ersetzungen einzeln geprüft werden.

## 3. Laptop-Eingabe

Die Datei `config/hypr/input.lua` enthält vollständige Overrides für
Tastaturlayout, Repeat und Touchpad. Sie ist für das originale Hyprland/
Quickshell-Setup gedacht, nicht für Labwc. Vor dem Kopieren eine vorhandene
Datei sichern und die Overrides mit den Omarchy-Defaults zusammenführen:

```bash
mkdir -p "$HOME/.config/hypr"
[[ ! -f "$HOME/.config/hypr/input.lua" ]] || \
  cp -a "$HOME/.config/hypr/input.lua" "$HOME/.config/hypr/input.lua.pre-kukui"
install -m 0644 "$KUKUI_KIT/config/hypr/input.lua" \
  "$HOME/.config/hypr/input.lua"
```

`kb_layout = "de"` ist ein Beispiel und muss an das gewünschte Layout
angepasst werden. Nach dem Neuladen prüfen:

```bash
hyprctl reload
hyprctl devices
libinput list-devices
```

Erwartet: interne Tastatur und Touchpad als Pointer-/Touchpad-Geräte. Ein
Touchscreen ist für dieses Setup nicht erforderlich.

## 4. Display und Skalierung

Zuerst die tatsächlich erkannten Outputs lesen:

```bash
hyprctl monitors all
```

`config/hypr/monitors.lua` lässt das Omarchy-Monitor-Panel standardmäßig
aktiv. Für einen erzwungenen Modus die auskommentierte `hl.monitor`-Zeile an das
gefundene Output-/Mode-Format anpassen und Scale bzw. Auflösung anhand des
Panel testen. Nicht pauschal eine Apple- oder Tablet-Auflösung übernehmen.

## 5. Session-Start

Der originale Omarchy-Desktop verwendet seinen vorhandenen greetd/uwsm- und
systemd-user-Session-Ablauf. Es wird **kein zusätzlicher systemd-Dienst** für
den Desktop-Start installiert; ein zweiter Autostart könnte zwei Compositor-
Sessions erzeugen.

Prüfen:

```bash
systemctl status greetd.service
systemctl --user status omarchy-hyprland.service
loginctl session-status "$XDG_SESSION_ID"
```

Erwartet: greetd ist aktiv und nach dem Login läuft die Omarchy-Hyprland-
User-Session. Autologin nur über die vom Omarchy-Paket dokumentierte greetd-
Konfiguration einrichten, nicht über einen eigenständigen Boot-Skript.
