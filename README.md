# Ravenstone Resource Pack

Ressourcen-Paket für den **Ravenstone**-Minecraftserver (Paper **26.3**,
Java 25).

Es enthält **zwei** Dinge in **einer** ZIP:

* die **Fahrzeug-Texturen** für **MTVehicles** 2.5.9 (Namespace `minecraft`)
* die **Rohrpost-Modelle** für **PaperTubes** 2.0 (Namespace `papertubes`),
  erzeugt aus den Blender-Quellen in `neuespapertubes/blender-assets/`

**Warum ein einziges Paket?** Minecraft nimmt pro Sitzung genau ein
Ressourcen-Paket an. Ein zweites würde das erste ersetzen und damit die
jeweils anderen Inhalte unsichtbar machen — ohne jede Fehlermeldung.

## Releases

| Datei | Versionen | Größe | SHA1 |
|---|---|---|---|
| `Ravenstone_Pack_v0.3.0_26.3.zip` | 1.21.4 – 26.3 | 7 891 045 B | `91835bd8917d86dbbf9c8c8ad60849aa00dae1a2` |
| `MTVehicles_Pack_v0.2.3_26.3.zip` | 1.21.4 – 26.3 | 7 802 220 B | `c6f39f94c16c73da8df3ab651f6adbc1d9ff5e66` |

`v0.2.3` enthält nur die Fahrzeuge und ist seit `v0.3.0` **ersetzt** — bitte
nur noch `v0.3.0` verwenden.

`pack.mcmeta` benutzt den Bereich `min_format [46, 0]` / `max_format [97, 1]`.
Ein einzelnes `pack_format: 97` lehnt der 26.3-Client ab.

## Auf dem Server

Die Download-Adresse steht in `plugins/SurvivalExtras/config.yml`:

```yaml
resourcepack:
  enabled: true
  url: 'https://github.com/tafelsmart/ravenstone-resourcepack/releases/download/v0.3.0-26.3/Ravenstone_Pack_v0.3.0_26.3.zip'
  sha1: '91835bd8917d86dbbf9c8c8ad60849aa00dae1a2'
  prompt: '&7Ravenstone-Paket (Fahrzeuge + Rohrpost) wird geladen...'
```

Zustellung erfolgt im **Play-Zustand** per `Player#setResourcePack` —
`resource-pack=` in den `server.properties` würde auf Paper 26.3 den Login
hängen lassen, weil ViaVersion die Antwort des Clients in der
Konfigurationsphase verwirft.

## Pack erneuern

```bash
.tools/pyenv/Scripts/python.exe .tools/merge-rp.py         # zusammenführen
.tools/pyenv/Scripts/python.exe .tools/verify-rp.py        # byteweise prüfen
.tools/pyenv/Scripts/python.exe .tools/check-tubes-rp.py   # Plugin ↔ Pack
bash .tools/gh-publish/publish.sh                          # veröffentlichen
```

`publish.sh` ermittelt den Release-Tag aus dem Dateinamen
(`…_Pack_v0.3.0_26.3.zip` → `v0.3.0-26.3`), prüft den Download auf HTTP 200
und trägt URL + SHA1 in alle vier Server-Configs ein. Zugang über die
GitHub-CLI (`gh auth login`) genügt.
