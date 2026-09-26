# Ravenstone Resource Pack

Ressourcen-Paket für den **Ravenstone**-Minecraftserver (Paper **26.3**,
Java 25). Enthält die Fahrzeug-Texturen für **MTVehicles** 2.5.9.

Die ZIPs liegen als **Releases** in diesem Repo. Die Download-Adresse wird auf
dem Server in `plugins/SurvivalExtras/config.yml` eingetragen:

```yaml
resourcepack:
  enabled: true
  url: 'https://github.com/tafelsmart/ravenstone-resourcepack/releases/download/v0.2.3-26.3/MTVehicles_Pack_v0.2.3_26.3.zip'
  sha1: 'c6f39f94c16c73da8df3ab651f6adbc1d9ff5e66'
  prompt: '&7Fahrzeug-Texturen werden geladen...'
```

## Releases

| Datei | Versionen | SHA1 |
|---|---|---|
| `MTVehicles_Pack_v0.2.3_26.3.zip` | 1.21.4 – 26.3 | `c6f39f94c16c73da8df3ab651f6adbc1d9ff5e66` |

Größe 7 802 220 Byte. `pack.mcmeta` benutzt den seit 1.21.9 gültigen Bereich
`min_format [46, 0]` / `max_format [97, 1]` — das Original stand auf
`pack_format 46` (1.21.4) und wurde von 26.3 abgelehnt.

**Pack erneuern:** `bash .tools/gh-publish/publish.sh` (GitHub-CLI `gh` nötig).
Das Skript rechnet die SHA1 neu aus, ersetzt den Release-Anhang, prüft den
Download auf HTTP 200 und trägt URL + SHA1 in beide SurvivalExtras-Configs ein.

## Warum nicht über `server.properties`?

`resource-pack=` in der `server.properties` schickt das Paket in der
**Konfigurationsphase**. Auf Paper 26.3 bleibt der Login dann hängen: ViaVersion
5.12.0 verwirft die Antwort des Clients, und der Server wartet unbegrenzt auf
`SUCCESSFULLY_LOADED`. Nachgewiesen mit einem Diagnose-Plugin
(`PlayerResourcePackStatusEvent` feuert nie) — Details in der Migrationsdoku.

Deshalb bietet SurvivalExtras das Paket **nach dem Join im Spiel** an
(`Player#setResourcePack`). Verliert der Client die Antwort, ist das folgenlos.

## Warum das Repo öffentlich sein muss

`releases/download/…` auf einem privaten Repo verlangt einen GitHub-Login.
Spieler bekommen das Paket ohne Konto — das Repo muss also **public** sein.

## Herkunft und Lizenz

Das Pack stammt von **MTVehicles** (<https://github.com/Pollitoyeyes/MTVehicles>),
MIT-Lizenz, Copyright (c) 2020 GamerJoep_. Weitergereicht wurde es unverändert;
es wurde ausschließlich die `pack.mcmeta` auf den 26.3-Formatbereich gehoben.
Die MIT-Lizenz des Originals liegt in dessen Repository.

`server-icon.png` und die RAVENSTONE-Wortmarke sind Eigentum des
Serverbetreibers und **nicht** Teil des Release-Archivs.
