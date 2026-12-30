# OrchardLinux: aktuelle Kernel-Version (Stand der Abfrage)

## Upstream-Linux

Orchard pinnt in `kernel/upstream.lock` auf `main`:

- Repository: `https://github.com/OrchardLinux/linux.git`
- Commit: `16d52905a4358a96e1f07d8fab2729418379ee55`
- Commit-Datum: 2026-12-23
- Makefile am Commit: `VERSION = 7`, `PATCHLEVEL = 4`, `SUBLEVEL = 0`
- also **Linux 7.4.0**

Die Platform-Deskriptoren `platforms/apple-16k.toml`, `apple-4k.toml`,
`apple-armv7.toml` und `generic-armv7.toml` verwenden diesen Lock und ihre
jeweiligen Orchard-Defconfigs. Die 32-Bit-Plattformen beschreiben den Kernel
ausdrücklich als Linux 7.4.

## Pakete vs. Linux-Version

Die stabilen Kernel-Pakete in `OrchardLinux/packages` haben aktuell
`pkgver=0.4.6`. Das ist die **Orchard-Release-/Platform-Layer-Version**, nicht
die Linux-Kernelversion. Die Dev-Pakete haben aktuell
`pkgver=20261230.0306` (`_tag=dev-20261230.0306`).

Die PKGBUILDs installieren die veröffentlichten `platform-*.tar.gz`-Layer
unverändert; sie kompilieren den Kernel nicht selbst.

## Konsequenz für den Kukui-PR

- Für eine Integration in Orchards Kernel-Series wäre die Basis **Linux 7.4.0**
  am Lock-Commit `16d52905a4358a96e1f07d8fab2729418379ee55`.
- Die derzeitigen pmOS-/ChromeOS-Analysen und der lokale Build verwenden
  `6.12.87-mt81`; eine direkte Übernahme in Orchard erfordert also einen
  Port auf 7.4 oder ein separates Kukui-Plattform-/Kernel-Paket mit pmOS-Kernel.
- Orchards aktuelle Kernel-Pakete und Device-Daten sind Apple-/32-Bit-
  Plattformen geprägt; Kukui benötigt zusätzlich eine passende Plattform- und
  Device-Struktur.

## PR-Einschränkung: keine proprietären Firmware-Blobs

Für Kernel und PR werden **keine proprietären Firmware-Blobs** hinzugefügt.
ChromeOS-Firmware dient ausschließlich als Read-only-Referenz und wird nicht in
den Kernel oder PR kopiert. Der gebaute Kernel hat `CONFIG_EXTRA_FIRMWARE=""`
und `CONFIG_PREVENT_FIRMWARE_BUILD=y`; im Kernel-BuildOutput sind keine
Firmware-Blobs enthalten. Distributionsseitige Firmware-Pakete in der lokalen
Test-Rootfs sind nicht Teil des Kernel-Patches.
