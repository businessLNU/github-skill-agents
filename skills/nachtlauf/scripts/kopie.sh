#!/usr/bin/env bash
# Arbeitskopie (git worktree) für einen Agenten anlegen, unter <NL>/<name>.
#   kopie.sh <name> <basis> [zweig] [--eigen]
#   ohne zweig: Lese-Kopie (detached) für Prüfer · --eigen: eigene Abhängigkeiten (NL_INSTALL) statt Symlinks (NL_TEILEN)
# Liegt .env im Git, wird sie in der Kopie entschärft (NL_ENTSCHAERFEN oder NL_GEHEIM) und auf skip-worktree gesetzt.
set -euo pipefail
hier="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=gemeinsam.sh
. "$hier/gemeinsam.sh"
nl_konfig
nl_ordner

eigen=0; args=()
for a in "$@"; do
  if [ "$a" = "--eigen" ]; then eigen=1; else args+=("$a"); fi
done
set -- ${args[@]+"${args[@]}"}
[ $# -ge 2 ] || { sed -n '2,5p' "$0"; exit 2; }
name="$1"; basis="$2"; zweig="${3:-}"
case "$name" in ''|*/*|.*) nl_fehler "Name ohne / und ohne führenden Punkt angeben" ;; esac

repo="${NL_REPO:-$(git rev-parse --show-toplevel)}"
ziel="$NL_DIR/$name"
[ ! -e "$ziel" ] || nl_fehler "existiert schon: $ziel"

if [ -z "$zweig" ]; then
  git -C "$repo" worktree add --detach "$ziel" "$basis"
elif git -C "$repo" show-ref --verify --quiet "refs/heads/$zweig"; then
  echo "Zweig $zweig existiert – Basis $basis wird nicht verwendet."
  git -C "$repo" worktree add "$ziel" "$zweig"
else
  # --no-track: kein Upstream origin/main, damit ein blankes `git push` nie main trifft.
  git -C "$repo" worktree add --no-track -b "$zweig" "$ziel" "$basis"
fi

# Abhängigkeiten: teilen (Symlink, nie neu installieren) oder eigene Installation.
geteilt=""
if [ "$eigen" = 1 ]; then
  if [ -n "${NL_INSTALL:-}" ]; then (cd "$ziel" && bash -c "$NL_INSTALL"); fi
else
  ausschluss="$(git -C "$ziel" rev-parse --git-common-dir)/info/exclude"
  mkdir -p "$(dirname "$ausschluss")"
  for d in ${NL_TEILEN:-}; do
    if [ -e "$repo/$d" ] && [ ! -e "$ziel/$d" ]; then
      ln -s "$repo/$d" "$ziel/$d"; geteilt="$geteilt $d"
      grep -qxF "/$d" "$ausschluss" 2>/dev/null || echo "/$d" >> "$ausschluss"
    fi
  done
fi

# Getrackte .env-Dateien entschärfen.
envinfo="keine .env im Git"
envs="$(git -C "$ziel" ls-files | grep -E '(^|/)\.env(\.[^/]+)?$' || true)"
if [ -n "$envs" ]; then
  envinfo="entschärft:"
  muster="${NL_GEHEIM:-DATABASE|DIRECT_URL|REDIS|SECRET|KEY|TOKEN|PASS|sk_live}"
  while IFS= read -r e; do
    git -C "$ziel" update-index --skip-worktree -- "$e"
    if [ -n "${NL_ENTSCHAERFEN:-}" ]; then
      bash -c "$NL_ENTSCHAERFEN" entschaerfen "$ziel" "$e"
      envinfo="$envinfo $e (eigener Befehl)"
    else
      n="$(awk -v m="$muster" '
        /^[[:space:]]*#/ || index($0, "=") == 0 { print; next }
        tolower($0) ~ tolower(m) { print substr($0, 1, index($0, "=") - 1) "=nachtlauf-entschaerft"; n++; next }
        { print }
        END { print n + 0 > "/dev/stderr" }' "$ziel/$e" 2>&1 > "$ziel/$e.nl-tmp")"
      mv "$ziel/$e.nl-tmp" "$ziel/$e"
      envinfo="$envinfo $e ($n Werte)"
    fi
  done <<EOF
$envs
EOF
fi

echo "KOPIE=$ziel"
echo "Stand: ${zweig:-Lese-Kopie (detached)} @ $(git -C "$ziel" rev-parse --short HEAD)"
if [ "$eigen" = 1 ]; then echo "Abhängigkeiten: eigene"; else echo "Geteilt (nie neu installieren):${geteilt:- nichts}"; fi
echo ".env: $envinfo"
