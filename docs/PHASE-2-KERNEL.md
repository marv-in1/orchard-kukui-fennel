# Phase 2: pmOS-Kernel, Firmware und Depthcharge

## 1. Gepinnte Quellen

Der Build verwendet den pmOS-Paketstand mit Linux **6.6.36** und den Patches
des pmOS-Rezepts. Referenz-Commit:
`817ed870e92a64963d926354fb74c75090811fcc`. Bei vorhandenem Git-Checkout
(auch Worktree mit `.git`-Datei) wird `HEAD` auf diesen Commit geprüft; ohne
Git-Metadaten sind die gepinnten
Datei-Hashes maßgeblich.

```bash
git clone https://gitlab.com/postmarketOS/pmaports.git
git -C pmaports checkout 817ed870e92a64963d926354fb74c75090811fcc
```

Auf Arch Linux ARM werden die Build-Werkzeuge benötigt:

```bash
sudo pacman -S --needed base-devel bc bison flex libelf openssl perl \
  rsync curl xz zstd
```

Das Kernel-Rezept und die SHA-512-Werte stehen in
`pr/kernel-recipe/arch/PKGBUILD`. Das Build-Skript prüft den Kernel-Tarball
und alle Patch- und Konfigurationsdateien gegen die gepinnten pmOS-SHA-512-Werte
und wendet die Patches in der Reihenfolge des APKBUILD an. Die Eingaben können
ohne Compilieren geprüft werden (der Kernel-Tarball wird dabei heruntergeladen
und hash-geprüft):

```bash
./scripts/build-pmos-kernel.sh \
  --pmaports "$PWD/pmaports" \
  --output "$PWD/kukui-kernel" \
  --check-inputs
```

## 2. Kernel bauen

Native auf dem aarch64-Ziel:

```bash
./scripts/build-pmos-kernel.sh \
  --pmaports "$PWD/pmaports" \
  --output "$PWD/kukui-kernel" \
  --jobs "$(nproc)"
```

Oder auf einem x86-Buildhost mit Cross-Compiler:

```bash
./scripts/build-pmos-kernel.sh \
  --pmaports "$PWD/pmaports" \
  --output "$PWD/kukui-kernel" \
  --cross-prefix aarch64-linux-gnu-
```

Erwartete Ausgaben:

```text
kukui-kernel/boot/vmlinuz*       (oder Image* je nach zinstall)
kukui-kernel/boot/dtbs/mediatek/mt8183-kukui*.dtb
kukui-kernel/lib/modules/...
kukui-kernel/kernel.release       # z. B. 6.6.36-mt8183
```

Die Release wird aus `include/config/kernel.release` gelesen, weil die
pmOS-Konfiguration `CONFIG_LOCALVERSION="-mt8183"` setzt. Der Build installiert
nicht automatisch nach `/boot`. Die Installation ist in
Phase 1 beschrieben und muss mit der tatsächlich erzeugten Release erfolgen.

## 3. Patches und DTBs

Das Rezept enthält unter anderem:

- fehlende GPU-Clocks und register/sys-Definitionen für MT8183;
- Video-Encoder-/Decoder- und VDEC-Korrekturen;
- Kukui-Katsu-, Jacuzzi-Makomo-/Pico-/Cerise-Boardergänzungen;
- Display-Resume-/DPMS-Korrekturen für den Analogix-Bridge;
- Bluetooth- und Audio-Korrekturen, darunter Fennel14 RT1015P.

Typische DTBs (die tatsächlich gebauten Dateien sind maßgeblich):

| Board | DTB-Beispiele |
|---|---|
| Krane | `mt8183-kukui-krane-sku0.dtb`, `...-sku176.dtb` |
| Kodama | `mt8183-kukui-kodama-sku16.dtb`, `...-sku32.dtb`, `...-sku272.dtb`, `...-sku288.dtb` |
| Kakadu | `mt8183-kukui-kakadu.dtb`, `...-sku22.dtb` |
| Katsu | `mt8183-kukui-katsu-sku32.dtb`, `...-sku38.dtb` (aus pmOS-Patches) |
| Juniper | `mt8183-kukui-jacuzzi-juniper-sku16.dtb` |
| Fennel (Zielboard) | `mt8183-kukui-jacuzzi-fennel-sku1.dtb`, `...-sku6.dtb`, `...-sku7.dtb` |
| Fennel14 (nicht das Ziel) | `mt8183-kukui-jacuzzi-fennel14.dtb`, `...-fennel14-sku2.dtb` |
| Jacuzzi-Varianten | Damu, Kappa, Cozmo, Kenzo, Willow, Burnet und weitere im Kernelbaum |

Für das konkrete Zielboard und die SKU-Abgrenzung siehe [FENNEL.md](FENNEL.md).

Depthcharge wählt den DTB aus der FIT-Datei anhand der Board-Compatibility aus.
Deshalb müssen alle relevanten Kukui-DTBs gepackt werden, nicht nur eine
ausgewählte Datei.

## 4. Firmware

Installiere das Arch-Linux-ARM-Firmware-Paket und prüfe die board-spezifischen
Dateien:

```bash
sudo pacman -S --needed linux-firmware
find /lib/firmware -maxdepth 3 -type f \( -iname '*mediatek*' -o -iname '*ath10k*' -o -iname '*qca*' \) -print
```

Die pmOS-Subpackages `linux-firmware-ath10k`, `linux-firmware-qca` und
`linux-firmware-mediatek` sind Alpine-Paketnamen. Sie nicht ungeprüft als
Arch-Pakete installieren. Wi-Fi/Bluetooth-Firmware und Audio-Firmware sind
boardabhängig; ChromeOS-Blobs nicht ohne Lizenz- und Versionsprüfung kopieren.

Für Panfrost wird kein PowerVR-Firmware-Blob benötigt. Video-Decode/Firmware
kann für Beschleunigung separat relevant sein, ist aber nicht Voraussetzung
für einen funktionierenden Desktop mit CPU-Rendering.

## 5. GPU verifizieren

Nach dem Boot und Installation von Mesa:

```bash
ls -l /dev/dri
sudo pacman -S --needed mesa libglvnd vulkan-icd-loader
# Falls im konfigurierten Repo verfügbar:
sudo pacman -S --needed vulkan-panfrost

eglinfo -B
glxinfo -B
vulkaninfo --summary
```

Erwarteter Hinweis: Panfrost/Mali als Treiber/Renderer. `eglinfo` oder
`vulkaninfo` können je nach installierten Tools und Session fehlen; dann ist
das ein offener Testpunkt, kein erfolgreicher GPU-Test. Für die strikte
Abnahme führt `./scripts/verify-kukui.sh --strict` eine zusätzliche Prüfung
durch: Sie verlangt Panfrost/Mali und lehnt llvmpipe, lavapipe und andere
explizite Software-Renderer ab.

Für eine reine Diagnose kann software rendering erzwungen werden:

```bash
LIBGL_ALWAYS_SOFTWARE=1 glxinfo -B
```

Das ist ein **CPU-Fallback**, kein GPU-Nachweis. Falls Panfrost abstürzt oder
`GPU sched timeout`/Page faults meldet, Kernel-Devfreq- und Display-Resume-
Patches sowie die board-spezifischen hexdump0815-Hinweise prüfen. Keine
PowerVR-Treiberinstallation als Alternative verwenden.

## 6. Depthcharge packen und prüfen

Zuerst ein initramfs für die installierte Kernel-Release erzeugen, dann:

```bash
./scripts/pack-depthcharge.sh \
  --boot "$PWD/kukui-kernel" \
  --root "UUID=$ROOT_UUID" \
  --initramfs "/boot/initramfs-$KVER.img" \
  --output "$PWD/vmlinuz.kpart" \
  --dry-run
```

Der Dry-Run zeigt den vollständigen `mkdepthcharge`-Aufruf. Der echte Aufruf
verwendet `--arch arm64 --compress lzma` und paketiert Kernel, initramfs und
alle gefundenen `mt8183-kukui*.dtb`. Danach:

```bash
sudo depthchargectl check "$PWD/vmlinuz.kpart"
sudo depthchargectl list
```

Nur nach Kontrolle von Image, Signierung und Zielslot schreiben. Ein
Depthcharge-Image ist nicht mit einem gewöhnlichen `/boot/vmlinuz`-Update
auszutauschen.

## Bekannte Grenzen dieses Kernels

Linux 6.6.36 ist für einen reproduzierbaren ersten Build gepinnt, aber kein
aktueller Sicherheits- oder Feature-Stand. Nach erfolgreichem Bring-up sollten
Kernel und Patches aktualisiert und die Tests wiederholt werden. Sleep, Audio
und GPU sind boardabhängig und nicht durch das Vorhandensein eines DTBs
garantiert.
