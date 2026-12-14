# mediawiki/ — local MediaWiki server for the original AKBG资源俱乐部 dump

Serves the original [AKBG资源俱乐部](http://48wiki.akbgclub.online) MediaWiki dump
(`../AKBG资源俱乐部-20260702080241.xml`, 171 pages, snapshot 2026-07-02) as a live,
browsable wiki — **no Docker, no database server** (SQLite backend).

This is the ground-truth original of the content that was LLM-converted into the
MkDocs site in `../docs/`; use it to verify or repair conversion damage.

## Requirements

Any Linux/macOS with:

- **PHP 8.3+** with the extensions MediaWiki needs. Distro PHP builds usually
  include most of them; verify with `php -m`:
  `dom simplexml filter iconv fileinfo ctype mbstring intl pdo_sqlite sqlite3 xmlreader sodium posix openssl session curl zip`
  plus **APCu** (recommended cache).
- **sqlite3** CLI (for `sqlite3 --version` checks; the DB itself is driven by PHP's `pdo_sqlite`)
- **MediaWiki 1.46 source** — either from the nix store (`pkgs.mediawiki`) or a
  [release tarball](https://releases.wikimedia.org/mediawiki/1.46/), pointed to
  via the `MW_SRC` environment variable
- The dump file at `../AKBG资源俱乐部-20260702080241.xml` (or pass another path to `setup.sh`)

Nix/NixOS is **optional** — `shell.nix` is provided as a one-command way to get
a complete, reproducible environment, but nothing requires it.

## Usage

### With Nix (easiest)

```bash
cd mediawiki
nix-shell shell.nix        # php 8.3 (+apcu), sqlite CLI, MediaWiki source via $MW_SRC
./setup.sh ../AKBG资源俱乐部-20260702080241.xml   # one-time: install wiki (SQLite) + import the dump
./serve.sh 8082            # serve on http://127.0.0.1:8082
```

### Without Nix

```bash
cd mediawiki
# 1. make sure your php has the extensions listed above (e.g. apt install php8.3-{xml,mbstring,intl,curl,sqlite3,apcu,...})
# 2. get MediaWiki 1.46 source and point MW_SRC at it:
wget https://releases.wikimedia.org/mediawiki/1.46/mediawiki-1.46.3.tar.gz
tar xzf mediawiki-1.46.3.tar.gz
export MW_SRC="$PWD/mediawiki-1.46.3"
# 3. install + import, then serve
./setup.sh ../AKBG资源俱乐部-20260702080241.xml
./serve.sh 8082
```

### Browse

- Main page: `http://127.0.0.1:8082/`
- Original front page: `http://127.0.0.1:8082/index.php?title=首页`
- Any imported page: `http://127.0.0.1:8082/index.php?title=<页面名>`
- Admin login: **Admin** / **akbglocal1** (change before first setup: `MW_ADMIN_PASS=... ./setup.sh`)

## Configuration (env vars)

| Variable | Default | Meaning |
|---|---|---|
| `MW_SRC` | from nix store | path to a MediaWiki source tree (required when not using nix-shell) |
| `MW_ADMIN_PASS` | `akbglocal1` | admin password (min 10 chars, enforced by MediaWiki) |
| `MW_ADMIN_USER` | `Admin` | admin username |
| `MW_SERVER` | `http://127.0.0.1:8082` | URL written into LocalSettings.php (must match the port you serve on) |
| `./setup.sh <path>` | *(required)* | dump file to import — no default; pass e.g. `../AKBG资源俱乐部-20260702080241.xml` |

## How it works

- **`shell.nix`** (optional) mirrors the official NixOS module
  ([`nixos/modules/services/web-apps/mediawiki.nix`](https://github.com/NixOS/nixpkgs/blob/nixos-unstable/nixos/modules/services/web-apps/mediawiki.nix)):
  PHP = `php83.buildEnv { extensions = { all, enabled }: enabled ++ (with all; [ apcu ]); }`
  — nixpkgs' base php83 already provides everything MediaWiki needs; only apcu
  is added. **`enabled ++` is essential**: listing extensions without it
  *replaces* the base set and breaks the installer. MediaWiki source comes from
  `pkgs.mediawiki` (nix store, `share/mediawiki`), exposed as `$MW_SRC`.
- **`setup.sh`** copies `$MW_SRC` into `./.mediawiki/` (writable), runs
  `maintenance/install.php` with `--dbtype sqlite`, fixes the installer's
  guessed `$wgScriptPath`/`$wgServer` (it writes `/.mediawiki` + `http://localhost`,
  which breaks asset URLs when serving at the root), then runs
  `maintenance/importDump.php`. Idempotent: `.installed` / `.imported` markers
  skip completed steps.
- **`serve.sh`** runs PHP's built-in server (`php -S`, 4 workers). Fine locally;
  for production use php-fpm + nginx/apache (as the NixOS module does).
- **Database**: SQLite via `pdo_sqlite` — MediaWiki ≥1.43 needs **no** SQLite
  extension load (the NixOS module only sets `$wgSQLiteDataDir`). DB files live
  in `./data/` (gitignored).

## Known limitations

- The dump contains **wikitext only** (no `<binary>` attachments) — all `File:`
  image links stay dead, same as on the MkDocs site.
- 171 pages only: the dump is a subset of the `../docs/` tree (833 files), which
  also contains per-show variant pages and later community additions.
- Article URLs use the default `?title=` form (no `/wiki/` pretty URLs — that
  would need a router script + `$wgArticlePath`).
- PHP's built-in server is not production-grade.

## Files

```
mediawiki/
├── shell.nix    # optional nix environment (php83+apcu, sqlite, mediawiki source)
├── setup.sh     # install + import (idempotent; uses $MW_SRC)
├── serve.sh     # php -S launcher
├── README.md
└── .gitignore   # .mediawiki/ .cache/ data/ markers
```

Generated at runtime (all gitignored): `.mediawiki/` (writable wiki tree),
`data/` (SQLite DBs), `.installed`, `.imported`.