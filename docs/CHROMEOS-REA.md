# ChromeOS-/REA-Referenz für Fennel (MT8183)

**Zweck:** Analyse-Referenz für den Arch-Linux-ARM-/Omarchy-Build. Kein Basiswechsel zu Alpine und keine Hardware-Aussage ohne Boot-Test.

> **Herkunft und Ablage:** Die Übersicht [SOURCE-ATTRIBUTION.md](SOURCE-ATTRIBUTION.md)
> trennt offizielles ChromeOS, VelvetOS, Nura/pmOS und Omarchy. Die ekstrahierten
> Binärdateien und REA-Rohdaten liegen nur lokal unter `.build/` und sind nicht
> Teil des GitHub-Repositories.

## Quellen und Unterscheidung

1. **Offizielles Google-Recovery-Image** für das Kukui-Hauptboard `jacuzzi` (enthält Fennel):
   `https://dl.google.com/dl/edgedl/chromeos/recovery/chromeos_16868.39.0_jacuzzi_recovery_stable-channel_JacuzziMPKeys-v21.bin.zip`
   ZIP-SHA-256: `f9b750dfdccf01ae5ab2dbae9499f6355c3b302f6b9de4335fac27c54503d203`.
   - Kernel: `Linux version 5.10.262-26484-gc8b1fad5cb58` (ChromeOS)
   - FIT mit LZ4-komprimiertem Kernel und DTBs
   - `ROOT-A`: ext4
2. **Lokales VelvetOS-Template** `.build/template.img`, KernelA-Partition:
   - Enthält einen VelvetOS-Kernel `6.12.50-stb-cbm+` und Kukui-DTBs.
   - Das ist **nicht** der Kernel des offiziellen ChromeOS-Recovery-Images.
   - Die passende VelvetOS-Config liegt als `config.cbm-6.12.50-stb-cbm+` im lokalen `linux-mainline-mediatek`-Research-Repo.

## REA und Extraktion

REA ist unter `/home/marv/tools/rea` installiert; Node/npm unter `/home/marv/rea/bin`.

```bash
export PATH=/home/marv/rea/bin:$PATH
rea inspect-devicetree <datei.dtb> --detail summary --evidence_output <evidence.json>
rea inspect-kernel-build-config <kernel.image>
```

`rea extract-firmware` benötigt Unblob über `REA_UNBLOB_COMMAND`; Unblob ist noch nicht installiert. FIT-Komponenten wurden deshalb mit `dd`, `dumpimage`, `lzma` und `lz4` extrahiert. Die REA-DTB- und Kernel-Banner-Analyse funktioniert ohne Unblob.

Wichtige extrahierte Dateien:

- Offiziell: `.build/chromeos-reference/official-fIT/`
- Offizielle REA-Evidence: `.build/chromeos-reference/rea/official-*.evidence.json`
- Template/VelvetOS: `.build/chromeos-reference/chromeos-fIT/`
- Template-REA-Evidence: `.build/chromeos-reference/rea/chromeos-*.evidence.json`
- Node-/Property-Vergleiche: `.build/chromeos-reference/dt-diff/`

## Befunde aus dem offiziellen ChromeOS-Image

- Kernel-Banner: `Linux version 5.10.262-26484-gc8b1fad5cb58`.
- Kein eingebettetes IKCFG in Kernel oder DTBs; REA meldet `config.status=absent`.
- Offizielle Fennel-DTBs für sku1/sku6/sku7 enthalten:
  - `/soc/i2c@11007000/touchscreen@10`: `hid-over-i2c`, `status=okay`
  - `/soc/i2c@11009000/trackpad@15`: `elan,ekth3000`
  - `/soc/i2c@11009000/trackpad@2c`: `hid-over-i2c`
  - `/soc/spi@11012000/cros-ec@0/keyboard-controller`: `google,cros-ec-keyb`, 8 Zeilen × 13 Spalten.
- Diese Input-Knoten stimmen mit den pmOS-Fennel-DTBs überein. Der abweichende `elan,ekth6a12nay`-Touchscreen-Eintrag stammt aus dem älteren VelvetOS-Template-DTB, nicht aus dem offiziellen aktuellen Recovery-Image.

## Offizielle ChromeOS-Module aus `ROOT-A`

Das offizielle `ROOT-A` wurde mit `debugfs` gelesen; die Module liegen unter
`.build/chromeos-reference/official-rootA-modules/5.10.262-26484-gc8b1fad5cb58/`.
`modules.builtin` bestätigt für den originalen ChromeOS-Kernel:

- `kernel/drivers/input/evdev.ko`
- `kernel/drivers/input/keyboard/cros_ec_keyb.ko`
- `kernel/drivers/input/mouse/elan_i2c.ko`
- `kernel/drivers/hid/hid-generic.ko`
- `kernel/drivers/hid/i2c-hid/i2c-hid.ko`
- `kernel/drivers/hid/i2c-hid/i2c-hid-of.ko`
- `kernel/drivers/hid/i2c-hid/i2c-hid-of-goodix.ko`

Nur `elants_i2c.ko.gz` ist dort als Modul vorhanden. Das erklärt, warum der
originalen Eingabegeräte ohne separate Modulladung bereitstellt.
Der pmOS-Kernel baut diese Treiber dagegen überwiegend als Module.

## Kernel-Build mit originalen Input-Optionen

Der exakte Nura/pmOS-Build für `6.12.87` wurde verwendet. Die Config
`config/kernel-6.12.87-kukui-input.aarch64` setzt gegenüber der Original-Config:

- `CONFIG_INPUT_EVDEV=y`
- `CONFIG_MOUSE_ELAN_I2C=y`
- `CONFIG_HID_GENERIC=y`
- `CONFIG_I2C_HID_CORE=y`
- `CONFIG_I2C_HID_OF=y`
- `CONFIG_I2C_HID_OF_GOODIX=y`

`CONFIG_TOUCHSCREEN_ELAN=m` bleibt wie im offiziellen ChromeOS-Kernel ein Modul.
Der Build läuft in `/home/marv/kukui-kernel-build` (ohne Leerzeichen im Pfad).

## Relevante Config-/Initramfs-Befunde

Verglichen wurde die VelvetOS-Config `6.12.50-stb-cbm+` mit der pmOS-Config `6.12.87-mt81`:

- `CONFIG_I2C_HID_OF_ELAN=m` in VelvetOS, im pmOS-Kernel deaktiviert.
- `CONFIG_INPUT_EVDEV=y` in VelvetOS, im pmOS-Kernel Modul.
- `CONFIG_INPUT_MOUSEDEV=y` in VelvetOS, im pmOS-Kernel deaktiviert.
- `CONFIG_HID_GENERIC=y` in VelvetOS, im pmOS-Kernel Modul.

Das erste Initramfs enthielt weder `evdev` noch `elan_i2c`/`elants_i2c`. Version 2 ergänzt diese Module sowie `hid-generic` und die vorhandenen I2C-HID-Module.

## Audio-Referenz aus dem offiziellen ChromeOS-Image

Das offizielle Fennel-DTB enthält:

- `/mt8183-sound`: `compatible=mediatek,mt8183_da7219_rt1015p`,
  `mediatek,platform`, `mediatek,headset-codec` und `mediatek,hdmi-codec`.
- `/soc/audio-controller@11220000/mt8183-afe-pcm`:
  `compatible=mediatek,mt8183-audio`, zusätzlich `i2s0-share` und `i2s3-share`.
- `/soc/i2c@11016000/da7219@1a`: `dlg,da7219`, `status=okay`.
- PMIC-Audio-Codec: `mediatek,mt6358-sound`.

Das pmOS-DTB verwendet dieselben Haupt-Compartibles, aber andere Mainline-
Bindings/Knotennamen. Es fehlen `mediatek,hdmi-codec`, `i2s0-share` und
`i2s3-share`. Der mt8183-Machine-Driver behandelt `hdmi-codec` optional;
die fehlenden Share-Properties wurden im pmOS-Treiber nicht gefunden.

Offizielle Audio-Module in `ROOT-A`:

- `snd-soc-da7219`, `snd-soc-max98357a`, `snd-soc-rt1015p`
- `snd-soc-mt6358`, `snd-soc-ts3a227e`, `snd-soc-cros-ec-codec`
- `snd-soc-mt8183-afe`, `mt8183-da7219-max98357`,
  `mt8183-mt6358-ts3a227-max98357`

pmOS enthält dieselben Module. Der relevante Config-Unterschied ist,
dass ChromeOS `snd-soc-simple-card`, `snd-soc-simple-card-utils`, DMIC und
MT6359 builtin hat; pmOS baut sie als Module. Der Kernel-Build setzt daher
`CONFIG_SND_SIMPLE_CARD=y`, `CONFIG_SND_SIMPLE_CARD_UTILS=y`,
`CONFIG_SND_SOC_DMIC=y` und `CONFIG_SND_SOC_MT6359=y`. Die spezifischen
MT8183-Audio-Module bleiben Module und werden jetzt auch im Initramfs
aufgeführt.

Offizielle Firmware unter `/lib/firmware/mediatek/mt8183`:

- `scp.img` (1.032.064 Bytes)
- `scp_legacy.img` (1.032.064 Bytes)

## Grenzen und nächste Schritte

- Statische Artefakanalyse, kein Laufzeit-Test.
- v2 testet zunächst die Initramfs-/Modul-Korrektur mit pmOS-Kernel und pmOS-DTBs.
- Das offizielle `ROOT-A` wird zusätzlich auf originale Module und Firmware geprüft.
- Falls Eingaben weiterhin ausfallen: pmOS-Kernel mit passenden Input-Optionen bauen oder originalen ChromeOS-Kernel samt passenden Modulen verwenden.
- Exakte Fennel-SKU bleibt für board-spezifische Auswahl relevant; die Input-Knoten sind in sku1/sku6/sku7 gleich.
