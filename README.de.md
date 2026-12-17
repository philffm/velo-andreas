# Velo Andreas

**Machen wir San Andreas lebenswert: weniger Autos, mehr Fahrräder.**
Lastenräder, Leihräder und Bikesharing mit Docks für GTA San Andreas.
Aufsteigen leiht das Rad aus, Absteigen an einem freien Dock gibt es zurück. Wer es vergisst, zahlt Strafe.

[English version](README.md)

![Leihrad im Spiel: Mietzeit und Kosten im HUD, ein NPC-Radfahrer mit Lastendreirad auf dem Bürgersteig](docs/screenshots/ingame-rental.jpg)

> **Status: v2, früh.** Läuft in meinen Tests mit GTA San Andreas 1.0 US auf macOS (Wine, Apple Silicon).
> Fahrerhaltung, Radhöhe und einiges am Stationsverhalten sind noch nicht fein abgestimmt.
>
> Dieses Repo enthält **kein Spiel** und **keine fremden Mod-Tools**. Du brauchst eine eigene Kopie von GTA San Andreas.
> Fan-Mod, nicht verbunden mit Rockstar Games oder Take-Two Interactive.

Installation, Steuerung und Einstellungen stehen in der [englischen README](README.md). Das Wichtigste:

- **Aufsteigen** leiht aus: $1 zum Entsperren, danach $1 alle 30 s. **Zurückgeben:** an einem freien Dock einer Station absteigen.
- **Strafe:** nicht innerhalb von 120 s zurückgegeben $10 (Warnung nach 90 s), zerstört oder weit weg gelassen $15.
- **F9** Station anlegen (auf dem Bürgersteig stehen, zur Straße schauen) · **F8** Station verschieben · **F10** Station löschen
- **Fahrradstadt-Modus:** NPC-Radfahrer und weniger Autos (`CITY_MODE = false` schaltet ihn ab).
- **Sprache:** Standard ist Englisch. Für Deutsch in `<GTA SA>/moonloader/config/velo_andreas.ini` den Eintrag `language=de` setzen.
- Mac-Anleitung: [docs/macos.md](docs/macos.md)
- **Lizenz:** [CC0 1.0](LICENSE), also gemeinfrei. Ändern, anpassen und weitergeben ist frei, ohne Namensnennung. Ausgenommen sind Screenshots, Foto, Video und Previews, die Inhalte aus GTA San Andreas (Rockstar Games / Take-Two) zeigen.
