# shellcheck shell=bash
# Gemeinsame Funktionen der Nachtlauf-Skripte (bash 3.2-kompatibel, Linux und macOS).

nl_fehler() { echo "nachtlauf: $*" >&2; exit 2; }

# Lädt die Konfiguration: $NL_KONFIG, sonst <bin>/../nachtlauf.env (Nachtordner),
# sonst <repo>/.claude/nachtlauf.env.
nl_konfig() {
  local hier top k
  hier="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  top="$(git rev-parse --show-toplevel 2>/dev/null || true)"
  for k in "${NL_KONFIG:-}" "$hier/../nachtlauf.env" "${top:+$top/.claude/nachtlauf.env}"; do
    if [ -n "$k" ] && [ -f "$k" ]; then
      # shellcheck disable=SC1090
      . "$k"
      NL_KONFIG="$(cd "$(dirname "$k")" && pwd)/$(basename "$k")"
      break
    fi
  done
  [ -n "${NL_BASIS:-}" ] || nl_fehler "keine Konfiguration gefunden (NL_BASIS fehlt). Vorlage: vorlagen/nachtlauf.env -> <repo>/.claude/nachtlauf.env"
  NL_DIR="${NL_DIR:-$NL_BASIS/aktuell}"
  NL_TIMEOUT="${NL_TIMEOUT:-1700}"
}

# Nachtordner muss von start.sh angelegt sein (sonst entstünde <NL_BASIS>/aktuell als echter Ordner).
nl_ordner() { [ -d "$NL_DIR" ] || nl_fehler "Nachtordner fehlt: $NL_DIR – zuerst start.sh"; }
