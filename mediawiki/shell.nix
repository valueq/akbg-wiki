# MediaWiki local server (no Docker, SQLite backend, no runtime downloads)
#
# Usage:
#   nix-shell shell.nix
#   ./setup.sh [path/to/dump.xml]   # install wiki + import dump (once)
#   ./serve.sh [port]               # serve at http://127.0.0.1:8082
#
# Mirrors the official NixOS module's phpPackage default
# (nixos/modules/services/web-apps/mediawiki.nix):
#   pkgs.php83.buildEnv { extensions = { all, enabled }: enabled ++ (with all; [ apcu ]); }
# The base php83 build already provides everything MediaWiki requires
# (dom, filter, pdo_sqlite, xmlreader, ctype, iconv, fileinfo, intl, ...);
# only apcu is added. NOTE: `enabled ++` is essential — listing extensions
# without it REPLACES the base set.
#
# MediaWiki source comes from the nix store (pkgs.mediawiki -> share/mediawiki).
# Difference vs the module: it serves via php-fpm + nginx/apache; this shell
# uses php's built-in server, which is fine for local use.
{ pkgs ? import <nixpkgs> { } }:

let
  php = pkgs.php83.buildEnv {
    extensions = { all, enabled }: enabled ++ (with all; [ apcu ]);
  };
  mediawiki-src = "${pkgs.mediawiki}/share/mediawiki";
in
pkgs.mkShell {
  packages = [
    php
    pkgs.sqlite
    pkgs.mediawiki
  ];

  shellHook = ''
    export MW_SRC="${mediawiki-src}"
    echo "MediaWiki serve env: php $(php -r 'echo PHP_VERSION;') | sqlite $(sqlite3 --version 2>/dev/null | cut -d' ' -f1)"
    echo "MediaWiki source (nix store): $MW_SRC"
    echo "Next: ./setup.sh [dump.xml]  then  ./serve.sh [port]"
  '';
}