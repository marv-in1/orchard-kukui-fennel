# Phase 5: PR-Vorbereitung

## Status: nicht einreichfertig

In diesem Arbeitsordner ist kein Git-Repository und kein Orchard-Checkout
vorhanden. Es wurde kein Branch, Commit oder Pull Request erstellt. Außerdem
fehlt der hardwarebasierte Testnachweis. Die Dateien in `pr/` sind Entwürfe.

## 1. Orchard-Schema zuerst klären

Der aktuelle Orchard-Branch verwendet `schemas/v1/device.schema.json`. Dort ist
`device.maker` auf `apple`, `amazon` und `samsung` begrenzt und
`apple_products` ist erforderlich. Eine Kukui-Gerätedatei mit `maker = "google"`
wäre nach diesem Schema ungültig.

Deshalb ist `pr/device-kukui.toml.example` nur eine Formvorlage für eine
spätere Schema-Erweiterung. Vor einem PR muss Orchard entscheiden, ob
nicht-Apple-Devices, Depthcharge und ein fremder Kernel unterstützt werden.
Keine Schema-Datei lokal abschwächen und als fertigen Beitrag einreichen.

## 2. Kernel-Rezept

`pr/kernel-recipe/arch/PKGBUILD` und `source.json` enthalten den gepinnten
pmOS-Stand als Ausgangspunkt für ein Arch-Paket. Vor der Verwendung:

```bash
cd pr/kernel-recipe/arch
makepkg --printsrcinfo
# Erst nach Prüfung auf einem aarch64-Buildhost:
makepkg -f
```

Das Rezept ist nicht als bereits gebautes oder veröffentlichtes Orchard-Paket
zu verstehen. Boot-Hooks, Initramfs-Integration und die Installation in den
Depthcharge-Slot müssen noch mit dem Orchard-Kernel-/Paketdesign abgestimmt
werden.

## 3. Device- und Kompatibilitätseinträge

- `pr/device-kukui.toml.example`: Zukunftsform, aktuell schema-inkompatibel.
- `pr/compatibility-entry.md`: proposed row with unknown/untested states.
- `pr/CHANGELOG.md`: klarer Unreleased-Eintrag ohne Erfolgsbehauptung.

Orchards `docs/compatibility.md` ist laut Datei generated und nicht von Hand zu
bearbeiten. Nach einer schema-fähigen Device-Definition muss die Matrix mit dem
Orchard-Tool generiert werden.

## 4. Branch und Commits (erst in einem echten Orchard-Clone)

```bash
git clone https://github.com/OrchardLinux/orchard.git
cd orchard
git checkout -b feat/kukui-mt8183
```

Die vorbereiteten Dateien erst übernehmen, nachdem Schema, Kernel-Design und
Testnachweise geklärt sind. Commit-Nachrichten sollten die tatsächlich
geänderten Teile nennen, zum Beispiel:

```text
docs: add draft Google Kukui MT8183 bring-up notes
packages: add pinned MT8183 kernel recipe draft
```

Keine Commit-Nachricht behaupten, Kukui sei unterstützt oder getestet, bevor
das nicht durch das Testprotokoll gedeckt ist.

## 5. PR-Text

Verwende `pr/PR_DESCRIPTION.md` als Ausgangspunkt. Der Titel lautet:

```text
Add Google Kukui (MT8183) support
```

Der Text muss das getestete Board, funktionierende und fehlende Funktionen,
Reproduktionsschritte und die offenen Schema-/Kernel-Fragen enthalten. Solange
das Testprotokoll leer ist, gehört der Entwurf nicht in den Produktiv-PR-
Status.
