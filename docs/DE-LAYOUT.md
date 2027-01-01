# DE-Testimage auf v3-Basis

**SHA-256:** `3555ecc73878a06cfeef71a82404bbd6c6698fe4007d05cb578f0779d1c4a426`  
**Status:** vollständig statisch verifiziert; Hardware-Test steht noch aus.

Das Image `kukui-omarchy-fennel-8g-v3-de.img` ist eine kopierte v3-Baseline mit
ausschließlich deutschen Tastatur-Einstellungen. Die USB-, Kernel- und
Boot-Änderungen von v4–v6 sind nicht enthalten.

## Geänderte Dateien

`/etc/vconsole.conf`:

```ini
KEYMAP=de
XKBLAYOUT=de
```

`/home/alarm/.config/hypr/input.lua` und
`/etc/skel/.config/hypr/input.lua`:

```lua
hl.config({
  input = {
    kb_layout = "de",
  },
})
```

Omarchys eigener Layout-Generator liefert mit dieser `vconsole.conf`:

```text
XKBLAYOUT=de,us
```

Damit startet der Login mit Deutsch und bietet US als alternative Layout an.
Die Datei `/usr/share/kbd/keymaps/i386/qwertz/de.map.gz` ist im Rootfs vorhanden.

## Verifizierung

- KernelA, KernelB und Legacy-Boot sind byte-identisch mit v3.
- Das geänderte Root-ext4 wurde mit `e2fsck -fn` geprüft.
- Die drei geänderten Dateien wurden nach dem Schreiben erneut aus dem ext4
  Image gelesen und byte-genau verglichen.
- Dateirechte: `vconsole.conf` und `/etc/skel`-Datei root:root, Benutzerdatei
  `alarm`: UID/GID 1000; jeweils Modus 0644.

Das originale `kukui-omarchy-fennel-8g-v3.img` bleibt unverändert.
