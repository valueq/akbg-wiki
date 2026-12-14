#!/usr/bin/env bash
# Serve the local MediaWiki (default port 8082). Browse via index.php?title=...
set -euo pipefail
cd "$(dirname "$0")"
PORT="${1:-8082}"
[ -f .mediawiki/LocalSettings.php ] || { echo "run ./setup.sh first" >&2; exit 1; }
export PHP_CLI_SERVER_WORKERS=4
echo "== MediaWiki on http://127.0.0.1:${PORT}/index.php?title=%E9%A6%96%E9%A1%B5"
cd .mediawiki
exec php -S "127.0.0.1:${PORT}" -t .