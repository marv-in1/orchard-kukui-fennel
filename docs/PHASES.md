# Phasenübersicht

Die Reihenfolge ist bewusst ein Bring-up, kein fertiger Installationsassistent.
Jede Phase hat einen eigenen Blocker-Nachweis und Verifizierungsschritt.

| Phase | Inhalt | Aktueller Status |
|---|---|---|
| [1](PHASE-1-BASE.md) | Developer Mode, Board erkennen, Arch-Linux-ARM-Basis auf USB/eMMC | **Hardware blockiert:** genaue SKU und bootfähiges Basismedium fehlen |
| [2](PHASE-2-KERNEL.md) | pmOS-Kernel, DTBs, Firmware, Panfrost und Depthcharge | **Skripte vorbereitet:** Build und Boot auf Hardware nicht getestet |
| [3](PHASE-3-OMARCHY.md) | Originales Omarchy statt `omarchy-a`, Repos, Laptop-Eingabe | **Paketweg verifiziert:** Installation und Abhängigkeiten auf Ziel nicht getestet |
| [4](PHASE-4-POLISH.md) | Session-Start, Sleep, Akku, Cover, Helligkeit | **Nur Prüfplan:** keine Funktion auf Hardware behauptet |
| [5](PHASE-5-PR.md) | Orchard-Gerätedatei, Kernel-Rezept, Kompatibilität und PR | **Nur Entwurf:** Schema und Hardware-Nachweise fehlen |

Zielboard-Details: [FENNEL.md](FENNEL.md) (Lenovo IdeaPad Flex 3, `fennel`).

## Allgemeine Konventionen

Befehle ohne besondere Kennzeichnung sind für das **ZIEL-Chromebook** gedacht,
  nicht für den aktuellen x86-Arbeitsplatz.
- `ROOT_MNT`, `BOOT_PART`, `ROOT_PART`, `BOARD` und UUIDs sind bewusst
  Platzhalter. Sie müssen aus `lsblk`, `blkid` und `crossystem hwid` ersetzt
  werden; keine Beispielpartition blind übernehmen.
- Vor jedem schreibenden Schritt eine Sicherung und einen Rückfall-Bootweg
  vorbereiten. Depthcharge bietet normalerweise mehrere Kernel-Slots; deren
  Verwendung muss mit `depthchargectl list` geprüft werden.
- `scripts/*.sh` ohne `--apply` bzw. mit `--dry-run` verändern das System nicht.
  Ausnahmen sind ausschließlich die ausdrücklich dokumentierten manuellen
  Installationsbefehle in den Phasen.

## Minimale Abnahme-Checkliste

Ein späterer PR ist erst nach allen folgenden Punkten belastbar:

- [ ] Exakter Hersteller/Modellname und Board-Codename dokumentiert.
- [ ] Arch Linux ARM aarch64 startet von USB und optional von interner eMMC.
- [ ] Der gewählte Kukui-DTB wird nachweislich geladen.
- [ ] Display, Tastatur, Touchpad, Wi-Fi und USB funktionieren.
- [ ] Panfrost/Mesa wird mit `eglinfo`, `glxinfo` oder `vulkaninfo` geprüft;
      ein CPU-Fallback ist separat gekennzeichnet.
- [ ] Originales `omarchy` ist installiert; `omarchy-a` ist nicht installiert.
- [ ] Sleep/Wake, Akku, Helligkeit und – falls vorhanden – Cover-Erkennung
      sind mit Datum/Board und Ergebnis dokumentiert.
- [ ] Orchard-Schema und device description sind vom upstream akzeptabel.
