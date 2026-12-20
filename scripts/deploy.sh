#!/usr/bin/env bash
# Build judyrosenthal.com from the git checkout and swap it into the web root.
# Runs ON THE SERVER as the site user. See README "Deploying".
#
#   ~/deploy/judyrosenthal.com/           git checkout; built here, never served
#   ~/deploy/judyrosenthal.com.secrets/   config.local.php (webhook secret and paths), not in git
#   ~/deploy/judyrosenthal.com.sh         the copy of THIS script that the webhook runs
#   ~/deploy/locks/                       lock file, so only one deploy runs at a time
#   ~/deploy/deploy.logs/                 webhook and deploy output
#   ~/judyrosenthal.com/                  live web root (the Astro build)
#   ~/old/judyrosenthal.com.old/          previous web root (one-step rollback)
#
# The webhook (public/gitwebhook.php) runs the copy OUTSIDE the checkout, so
# the script cannot change under its own feet while git updates the checkout.
# After editing this file, refresh that copy on the server:
#   cp ~/deploy/judyrosenthal.com/scripts/deploy.sh ~/deploy/judyrosenthal.com.sh
#
# By hand:  bash ~/deploy/judyrosenthal.com.sh
#
# Every path derives from $HOME; override SITE, CHECKOUT, SECRETS, LIVE, OLD or
# BRANCH in the environment if yours differ.
set -euo pipefail
trap 'echo "deploy: aborted at line $LINENO (exit status $?). The live site is unchanged unless the swap (last step) was reached." >&2' ERR

# PHP-FPM clears the environment before running the webhook, so HOME may be unset.
HOME="${HOME:-$(getent passwd "$(id -un)" | cut -d: -f6)}"; export HOME
export PATH="/usr/local/bin:/usr/bin:/bin"
export ASTRO_TELEMETRY_DISABLED=1
umask 022
cd "$HOME"

SITE="${SITE:-judyrosenthal.com}"
CHECKOUT="${CHECKOUT:-$HOME/deploy/$SITE}"
SECRETS="${SECRETS:-$HOME/deploy/$SITE.secrets}"
LIVE="${LIVE:-$HOME/$SITE}"
OLD="${OLD:-$HOME/old/$SITE.old}"
BRANCH="${BRANCH:-main}"

die() { echo "deploy: $*" >&2; exit 1; }
[ "$(id -u)" -ne 0 ] || die "run as the site user, not root"
[ -d "$CHECKOUT/.git" ] || die "no git checkout at $CHECKOUT"
[ -f "$SECRETS/config.local.php" ] || die "missing $SECRETS/config.local.php (copy public/config.local.php.example)"

# ---- one deploy at a time ----------------------------------------------------
# A deploy that starts while another is running waits for it and then runs, so
# a push that arrives mid-build is still deployed. The lock is released when
# this script exits, however it exits; the lock file itself stays.
mkdir -p "$HOME/deploy/locks"
exec 9>"$HOME/deploy/locks/$SITE.lock"
flock -w 900 9 || die "another deployment has been running for fifteen minutes"

# ---- Node --------------------------------------------------------------------
# Use the system Node if it is new enough, otherwise Node 22 from nvm.
node_ok() { command -v node >/dev/null 2>&1 && node -e 'const [a,b]=process.versions.node.split(".").map(Number); process.exit(a>22||(a===22&&b>=12)?0:1)'; }
if ! node_ok; then
  export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
  [ -s "$NVM_DIR/nvm.sh" ] || die "Node 22.12 or newer not found, and no nvm at $NVM_DIR"
  set +u; . "$NVM_DIR/nvm.sh"; nvm use 22 >/dev/null || die "nvm has no Node 22 (nvm install 22)"; set -u
  node_ok || die "Node 22.12 or newer is required; found $(node -v)"
fi
echo "node $(node -v), npm $(npm -v)"

# ---- update the checkout -----------------------------------------------------
cd "$CHECKOUT"
git fetch --prune --quiet origin
git reset --hard --quiet "origin/$BRANCH"

# ---- install and build -------------------------------------------------------
# Astro keeps its processed images in node_modules/.astro, and processing the
# photos is nearly all of the build time. `npm ci` deletes node_modules, cache
# included, so it runs only when package-lock.json or the Node version changed
# since the last install. A build with the cache intact redoes only new or
# changed photos.
stamp="node_modules/.deployed-lock"
want="$(cksum < package-lock.json) node $(node -v)"
if [ ! -d node_modules ] || [ "$(cat "$stamp" 2>/dev/null)" != "$want" ]; then
  echo "installing packages (the image cache is rebuilt after this)"
  npm ci --no-audit --no-fund --silent
  printf '%s' "$want" > "$stamp"
fi

rm -rf dist
npm run build
[ -f dist/index.html ] || die "the build produced no dist/index.html"

# gitwebhook.php reads config.local.php from the web root, which is about to
# be replaced, so install it into the new one (the secrets copy is the master).
install -m 600 "$SECRETS/config.local.php" dist/config.local.php

# ---- swap: live -> old, dist -> live -----------------------------------------
mkdir -p "$(dirname "$OLD")"
rm -rf "$OLD"
if [ -e "$LIVE" ]; then mv "$LIVE" "$OLD"; fi
mv dist "$LIVE"
echo "Deployed $SITE at $(git rev-parse --short HEAD) on $(date "+%Y-%m-%d %H:%M:%S %Z")"
