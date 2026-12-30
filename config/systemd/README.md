# Session-Start: bewusst keine zusätzliche Kukui-Unit

Der originale Omarchy-Desktop bringt seinen greetd/uwsm- und systemd-user-
Ablauf mit (`omarchy-hyprland.service`). Eine zusätzliche Unit, die
`omarchy-system-session start` beim Boot startet, würde den Login-Prozess
umgehen und möglicherweise eine zweite Session erzeugen.

Deshalb enthält dieses Verzeichnis keine installierbare Desktop-Unit. Prüfe
nach der Installation stattdessen:

```bash
systemctl status greetd.service
systemctl --user status omarchy-hyprland.service
```

Autologin nur nach der Dokumentation des installierten Omarchy-Pakets über
greetd konfigurieren.
