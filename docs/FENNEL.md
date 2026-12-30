# Zielboard: Lenovo IdeaPad Flex 3 Chromebook (fennel)

## Abgrenzung

Das vom Benutzer gewählte Ziel ist das **Lenovo IdeaPad Flex 3 Chromebook mit
MT8183, Board-Familie `fennel`**. Es ist nicht das separate Board `fennel14`.
Die genaue SKU ist noch nicht bekannt und muss auf dem Gerät ermittelt werden;
die folgenden DTB-Kandidaten sind daher eine Kandidatenliste, keine Auswahl.

## Board und SKU auf dem Gerät ermitteln

In ChromeOS:

```bash
sudo crossystem hwid
```

Nach dem Linux-Boot:

```bash
cat /proc/device-tree/model
tr '\0' '\n' < /proc/device-tree/compatible
./scripts/detect-kukui.sh
```

Erwartet wird ein Fennel-Modell und idealerweise ein SKU-spezifischer Eintrag.
Die Kernel-DTS definiert für die bekannten Varianten:

| SKU | Model im DTS | Compatibility |
|---|---|---|
| sku1 | `Google fennel sku1 board` | `google,fennel-sku1`, `google,fennel`, `mediatek,mt8183` |
| sku6 | `Google fennel sku6 board` | `google,fennel-sku6`, `google,fennel`, `mediatek,mt8183` |
| sku7 | `Google fennel sku7 board` | `google,fennel-sku7`, `google,fennel`, `mediatek,mt8183` |

`google,fennel` ist ein Family-Fallback und wird auch von Fennel14 genutzt.
Deshalb ist die Model-/SKU-Angabe für die endgültige Device-Definition
entscheidend.

## DTB-Kandidaten

```text
mt8183-kukui-jacuzzi-fennel-sku1.dtb
mt8183-kukui-jacuzzi-fennel-sku6.dtb
mt8183-kukui-jacuzzi-fennel-sku7.dtb
```

Depthcharge soll den passenden DTB aus der FIT-Datei auswählen. Nach dem Boot
prüfen:

```bash
find /boot/dtbs -type f -name 'mt8183-kukui-jacuzzi-fennel*.dtb' -print
cat /proc/device-tree/model
```

Nicht einfach `fennel14` oder einen beliebigen Jacuzzi-DTB verwenden.

## Board-spezifische Hinweise aus den Referenzprojekten

- VelvetOS/hexdump0815 listen Fennel als mit **deren eigenen Images** getestet;
  das ist kein Testbericht für dieses Omarchy-Kit.
- Die Referenznotizen nennen SKU-abhängige Audio-Setup(s), unter anderem
  `mt8183-da7219-max98357` für bestimmte Fennel-Varianten. Kein Modul und kein
  ALSA-UCM-Profil blind für alle SKUs übernehmen; zuerst Model, Kernel-Module
  und `alsa-ucm-conf` prüfen.
- Die dokumentierte Panel-Rotation betrifft andere Kukui-Boards (insbesondere
  Krane/Kakadu/Katsu), nicht pauschal Fennel. Display stattdessen mit
  `hyprctl monitors all` prüfen.
- Panfrost/Mali ist der erwartete GPU-Pfad; PowerVR ist nicht die richtige
  Driver-Richtung für MT8183.

## Offene Abnahme für genau dieses Board

- [ ] Exakte SKU aus `crossystem hwid` und `/proc/device-tree/model` eintragen.
- [ ] Passender Fennel-DTB nachweislich geladen.
- [ ] Display/Rotation, Tastatur, Touchpad, Wi-Fi und USB getestet.
- [ ] Audio nur mit der für die SKU passenden Konfiguration getestet.
- [ ] Panfrost-Nachweis ohne llvmpipe/lavapipe; CPU-Fallback separat dokumentieren.
- [ ] Sleep/Wake, Akku, Helligkeit und gegebenenfalls Cover-Verhalten getestet.

Das Testprotokoll in [PHASE-4-POLISH.md](PHASE-4-POLISH.md) ist auszufüllen;
bis dahin bleibt der Board-Status **untested**.
