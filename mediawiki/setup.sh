#!/usr/bin/env bash
# One-time setup: copy MediaWiki from the nix store, install with SQLite, import the AKBG dump.
set -euo pipefail
cd "$(dirname "$0")"

DUMP="${1:?usage: ./setup.sh <path/to/dump.xml>}"
ADMIN_USER="${MW_ADMIN_USER:-Admin}"
ADMIN_PASS="${MW_ADMIN_PASS:-akbglocal1}"
WIKI_NAME="AKBG资源俱乐部"

mkdir -p .cache data
DUMP_ABS="$(readlink -f "$DUMP")"
[ -f "$DUMP_ABS" ] || { echo "dump not found: $DUMP_ABS" >&2; exit 1; }

# --- MediaWiki source comes from the nix store (MW_SRC set by shell.nix) ---
: "${MW_SRC:?MW_SRC not set — run this inside 'nix-shell shell.nix'}"
if [ ! -d .mediawiki ]; then
  echo "== copying MediaWiki from nix store: $MW_SRC"
  mkdir -p .mediawiki
  cp -r "$MW_SRC"/. .mediawiki/
  chmod -R u+w .mediawiki   # store files are read-only; MW needs a writable tree
fi

# --- install (SQLite) ---
if [ ! -f .installed ]; then
  echo "== installing wiki (sqlite, dbpath=$PWD/data)"
  # the nix store tree ships a LocalSettings.php shim (reads MEDIAWIKI_CONFIG);
  # remove it so install.php can generate a real one.
  rm -f .mediawiki/LocalSettings.php
  (cd .mediawiki && php maintenance/install.php \
    --dbtype sqlite --dbpath "$PWD/../data" \
    --dbname 48gclub \
    --pass "$ADMIN_PASS" "$WIKI_NAME" "$ADMIN_USER")
  # installer guesses $wgScriptPath from the directory name (/.mediawiki) and
  # $wgServer=http://localhost — both break asset URLs when serving at the root.
  # Align with the serve URL (MW_SERVER, default http://127.0.0.1:8082).
  MW_SERVER="${MW_SERVER:-http://127.0.0.1:8082}"
  sed -i "s|\$wgScriptPath = \"/.mediawiki\";|\$wgScriptPath = \"\";|; s|\$wgServer = \"http://localhost\";|\$wgServer = \"$MW_SERVER\";" .mediawiki/LocalSettings.php
  # MediaWiki 1.43+ supports SQLite natively via pdo_sqlite — no extension load needed.
  touch .installed
fi

# --- import the dump ---
if [ ! -f .imported ]; then
  echo "== importing dump: $DUMP_ABS"
  (cd .mediawiki && php maintenance/importDump.php "$DUMP_ABS")
  touch .imported
fi

echo "== done. Serve with: ./serve.sh [port]"
echo "   login: $ADMIN_USER / $ADMIN_PASS (change via LocalSettings or Special:UserLogin)"