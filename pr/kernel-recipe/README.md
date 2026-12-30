# Kernel-Rezept (Entwurf)

`arch/PKGBUILD` baut Linux 6.6.36 mit den lokalen Kopien der pmOS-MT8183-
Patches und `config-postmarketos-mediatek-mt8183.aarch64`. Die SHA-512-Werte
stimmen mit dem pmOS-APKBUILD überein; `source.json` pinnt den Kernel-Tarball
mit SHA-256 und den pmOS-Referenz-Commit. Das PKGBUILD prüft den Tarball zusätzlich
mit SHA-256 und verwendet die aus `kernel.release` abgeleitete Modulversion.

Vor einem echten Build:

```bash
cd arch
makepkg --printsrcinfo
makepkg -f
```

Das Rezept wurde nicht mit `makepkg` ausgeführt (in der Vorbereitungsumgebung
fehlt `makepkg`) und ist nicht für ein Produktiv-Release freigegeben. Boot-
Hooks, Initramfs und Depthcharge-Integration müssen noch an Orchard angepasst
werden.
