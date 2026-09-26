#!/usr/bin/env bash
# =============================================================================
#  publish.sh - Legt das Resource-Pack als GitHub-Release offen.
#
#  Ablauf:
#    1. Zugang pruefen (gh CLI ODER Token in .tools/github-token.txt)
#    2. README committen und ins Repo pushen
#    3. ZIP als Release-Anhang veroeffentlichen
#    4. Release-URL ausgeben und per enable-rp.py eintragen
#
#  Aufruf:  bash .tools/gh-publish/publish.sh [REPO-NAME] [PUBLIC|PRIVATE]
#           Default: ravenstone-resourcepack PUBLIC
#
#  WICHTIG: Das Repo muss PUBLIC sein. Auf einem privaten Repo liefert
#  releases/download/... nur mit GitHub-Login eine Datei - Spieler haben
#  aber keinen. Deshalb der Default.
#
#  Zugang (einer von beiden, nichts davon wird hier im Protokoll ausgegeben):
#    a) GitHub-CLI:  winget install --GitHub.cli   dann   gh auth login
#    b) Token-Datei: GitHub -> Settings -> Developer settings -> Personal
#       access tokens -> Fine-grained, Repo-Zugriff. Dann die Datei
#       .tools/github-token.txt selbst anlegen (Inhalt = Token, 1 Zeile).
# =============================================================================
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
HERE="$ROOT/.tools/gh-publish"
TOKEN_FILE="$ROOT/.tools/github-token.txt"
ZIP="$ROOT/.tools/mtpacks/MTVehicles_Pack_v0.2.3_26.3.zip"
PY="$ROOT/.tools/pyenv/Scripts/python.exe"

REPO_NAME="${1:-ravenstone-resourcepack}"
VISIBILITY="${2:-PUBLIC}"
TAG="v0.2.3-26.3"

log() { echo ">> $*"; }
die() { echo "FEHLER: $*" >&2; exit 1; }

[ -f "$ZIP" ] || die "ZIP fehlt: $ZIP"
[ -x "$PY" ] || PY="$(command -v python || command -v python3)" || die "kein Python"

SHA1="$("$PY" -c "import hashlib,sys;print(hashlib.sha1(open(sys.argv[1],'rb').read()).hexdigest())" "$ZIP")"
SIZE="$(wc -c < "$ZIP" | tr -d ' ')"
log "ZIP: $(basename "$ZIP")  $SIZE Byte  SHA1 $SHA1"

# --- 1. Zugang --------------------------------------------------------------
MODE=""
OWNER=""
if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
  MODE=gh
  OWNER="$(gh api user --jq .login)"
  log "Zugang: GitHub-CLI, angemeldet als $OWNER"
elif [ -s "$TOKEN_FILE" ]; then
  MODE=pat
  TOKEN="$(tr -d '\r\n' < "$TOKEN_FILE")"
  [ -n "$TOKEN" ] || die "$TOKEN_FILE ist leer"
  OWNER="$(curl -fsS -H "Authorization: Bearer $TOKEN" -H "Accept: application/vnd.github+json" \
            https://api.github.com/user | "$PY" -c "import json,sys;print(json.load(sys.stdin)['login'])")" \
    || die "Token ungueltig (GitHub-API lehnte ihn ab)"
  log "Zugang: Token aus $TOKEN_FILE, Konto $OWNER"
else
  cat >&2 <<EOF
FEHLER: kein GitHub-Zugang.

Es fehlt EINE von diesen beiden Sachen - beides musst DU machen, ich komme
ohne Zugangsdaten nicht an dein Konto:

  a) GitHub-CLI (empfohlen, einmalig):
       winget install --GitHub.cli
       gh auth login                  # Browser-Login, Code bestaetigen
     Danach dieses Skript erneut starten.

  b) Token-Datei (ohne Installation):
     GitHub -> Settings -> Developer settings -> Personal access tokens
     -> Fine-grained token, Zugriff auf dein Repo. Dann SELBST anlegen:
       $TOKEN_FILE
     und dort den Token als einzige Zeile einfuegen. Den Token bitte nicht
     hier im Chat eintippen - eine Datei auf deinem Rechner ist sicherer.

Wichtig: Das Repo muss public sein, sonst koennen Spieler die ZIP nicht laden.
EOF
  exit 1
fi

SLUG="$OWNER/$REPO_NAME"

# --- 2. Repo + Commit -------------------------------------------------------
cd "$HERE"
[ -d .git ] || git init -q -b main
git add README.md
if git diff --cached --quiet; then
  log "README unveraendert, nichts zu committen"
else
  git commit -q -m "Ravenstone Resource Pack: 26.3-Paket (MTVehicles 2.5.9)"
  log "Commit angelegt"
fi

if [ "$MODE" = "gh" ]; then
  if gh repo view "$SLUG" >/dev/null 2>&1; then
    log "Repo $SLUG existiert bereits"
  else
    gh repo create "$REPO_NAME" --public --description "Resource pack for the Ravenstone Minecraft server (Paper 26.3)" >/dev/null
    log "Repo $SLUG angelegt (public)"
  fi
  git remote remove origin >/dev/null 2>&1 || true
  git remote add origin "https://github.com/$SLUG.git"
  git push -q -u origin main
  log "Gepusht nach $SLUG"
else
  API="https://api.github.com/repos/$SLUG"
  CODE="$(curl -s -o /dev/null -w '%{http_code}' -H "Authorization: Bearer $TOKEN" "$API")"
  if [ "$CODE" = "404" ]; then
    VIS_FLAG=$([ "$VISIBILITY" = "PRIVATE" ] && echo private || echo public)
    curl -fsS -X POST -H "Authorization: Bearer $TOKEN" -H "Accept: application/vnd.github+json" \
      -d "{\"name\":\"$REPO_NAME\",\"private\":$([ "$VIS_FLAG" = private ] && echo true || echo false),\"description\":\"Resource pack for the Ravenstone Minecraft server (Paper 26.3)\",\"auto_init\":true}" \
      https://api.github.com/user/repos >/dev/null
    log "Repo $SLUG angelegt ($VIS_FLAG)"
  else
    log "Repo $SLUG existiert bereits"
  fi
  # Askpass statt Token in der URL: so steht er in keinem Prozess und in keinem Log.
  ASKPASS="$(mktemp)"; trap 'rm -f "$ASKPASS"' EXIT
  cat > "$ASKPASS" <<'EOS'
#!/usr/bin/env bash
case "$1" in
  *Username*) echo "x-access-token" ;;
  *Password*) cat "$GITHUB_TOKEN_FILE" ;;
esac
EOS
  chmod +x "$ASKPASS"
  export GITHUB_TOKEN_FILE="$TOKEN_FILE"
  git remote remove origin >/dev/null 2>&1 || true
  git remote add origin "https://github.com/$SLUG.git"
  GIT_ASKPASS="$ASKPASS" GIT_TERMINAL_PROMPT=0 git push -q -u origin main
  log "Gepusht nach $SLUG"
fi

# --- 3. Release mit der ZIP -------------------------------------------------
RELEASE_URL="https://github.com/$SLUG/releases/download/$TAG/$(basename "$ZIP")"
if [ "$MODE" = "gh" ]; then
  if gh release view "$TAG" --repo "$SLUG" >/dev/null 2>&1; then
    log "Release $TAG existiert, ersetze den Anhang"
    gh release delete-asset "$TAG" "$(basename "$ZIP")" --repo "$SLUG" -y >/dev/null 2>&1 || true
    gh release upload "$TAG" "$ZIP#" --repo "$SLUG" --clobber >/dev/null
  else
    gh release create "$TAG" "$ZIP" --repo "$SLUG" \
      --title "Ravenstone Resource Pack $TAG (Minecraft 1.21.4 - 26.3)" \
      --notes "Fahrzeug-Texturen fuer MTVehicles 2.5.9.

pack.mcmeta: min_format [46, 0] / max_format [97, 1]
Groesse: $SIZE Byte
SHA1: $SHA1

Das Server-Plugin SurvivalExtras bietet diese ZIP nach dem Join im Spiel an
(Player#setResourcePack). Ueber resource-pack= in der server.properties
haengt der Login auf Paper 26.3, weil ViaVersion die Antwort des Clients
verwirft." >/dev/null
  fi
else
  API="https://api.github.com/repos/$SLUG"
  if ! curl -fsS -H "Authorization: Bearer $TOKEN" "$API/releases/tags/$TAG" >/dev/null 2>&1; then
    curl -fsS -X POST -H "Authorization: Bearer $TOKEN" -H "Accept: application/vnd.github+json" \
      -d "{\"tag_name\":\"$TAG\",\"name\":\"Ravenstone Resource Pack $TAG (Minecraft 1.21.4 - 26.3)\",\"body\":\"Fahrzeug-Texturen fuer MTVehicles 2.5.9.\\n\\nSHA1: $SHA1\\nGroesse: $SIZE Byte\"}" \
      "$API/releases" >/dev/null
  fi
  # Zwei Schritte: hochladen, dann die fertige Asset-URL als "browser_download_url".
  UPLOAD_URL="$(curl -fsS -H "Authorization: Bearer $TOKEN" "$API/releases/tags/$TAG" \
    | "$PY" -c "import json,sys;d=json.load(sys.stdin);print([a['url'] for a in d['assets'] if a['name']==sys.argv[1]][0])" "$(basename "$ZIP")" 2>/dev/null || true)"
  if [ -z "$UPLOAD_URL" ]; then
    UPLOAD_URL="$(curl -fsS -H "Authorization: Bearer $TOKEN" "$API/releases" \
      | "$PY" -c "import json,sys;d=json.load(sys.stdin);print([a['upload_url'] for a in d if a['tag_name']==sys.argv[1]][0])" "$TAG")"
    UPLOAD_URL="${UPLOAD_URL%\{\}}"
    curl -fsS -X POST -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/zip" \
      --data-binary "@$ZIP" "$UPLOAD_URL?name=$(basename "$ZIP")" >/dev/null
  else
    log "Asset $(basename "$ZIP") existiert bereits"
  fi
fi
log "Release: $RELEASE_URL"

# --- 4. Erreichbarkeit + Config --------------------------------------------
CODE="$(curl -sIL -o /dev/null -w '%{http_code}' "$RELEASE_URL" || true)"
log "Download-Check: HTTP $CODE"
if [ "$CODE" != "200" ]; then
  die "Download liefert HTTP $CODE (nicht 200). Pruefe, ob das Repo public ist - auf einem privaten Repo bekommen Spieler '404'."
fi

log "Config eintragen ..."
"$PY" "$ROOT/.tools/enable-rp.py" "$RELEASE_URL" "$SHA1"

cat <<EOF

================================================================
FERTIG. Release-URL:
  $RELEASE_URL
  SHA1: $SHA1

Naechster Schritt: Server neu starten. Im Log muss stehen:
  [SurvivalExtras] Ressourcen-Paket aktiv: <url> (mit SHA1), id=...
und nach dem ersten Join:
  Ressourcen-Paket <Spieler>: SUCCESSFULLY_LOADED
================================================================
EOF
