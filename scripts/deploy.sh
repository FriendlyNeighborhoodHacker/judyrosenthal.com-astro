#!/bin/bash
# Build judyrosenthal.com from the git checkout and swap it into the web root.
# Runs ON THE SERVER as the site user, invoked by public/gitwebhook.php on a
# GitHub push or by hand. See README "Deploying".
#
# Same shape as lillyrosenthal.com/scripts/deploy.sh, minus the .env step: this
# site needs no environment variables (images are in the repo under src/assets).
# Paths default to the current user's home; override in the environment if yours differ.
set -euo pipefail

# PHP-FPM clears the environment before running the webhook, so HOME may be unset.
HOME="${HOME:-$(getent passwd "$(id -un)" | cut -d: -f6)}"
export HOME
REPO="${REPO:-$HOME/deploy/judyrosenthal.com}"
SECRETS="${SECRETS:-$HOME/deploy/judyrosenthal.com.secrets}"
WEBROOT="${WEBROOT:-$HOME/judyrosenthal.com}"
BRANCH="${BRANCH:-main}"
export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"

if [ -s "$NVM_DIR/nvm.sh" ]; then
  . "$NVM_DIR/nvm.sh"
else
  echo "ERROR: nvm.sh not found at $NVM_DIR/nvm.sh"
  exit 1
fi
nvm use 22

echo "Node is: $(which node) $(node -v)"
echo "npm is: $(which npm) $(npm -v)"

cd "$REPO"
git fetch --prune
git reset --hard "origin/$BRANCH"

[ -r "$SECRETS/config.local.php" ] || { echo "missing $SECRETS/config.local.php (copy public/config.local.php.example)"; exit 1; }

npm ci
npm run build

# Swap the whole web root for the fresh build; keep the previous one.
rm -rf "$WEBROOT.old"
if [ -d "$WEBROOT" ]; then
  mv "$WEBROOT" "$WEBROOT.old"
fi
mv "$REPO/dist" "$WEBROOT"

# gitwebhook.php reads config.local.php from the web root, which was just
# replaced, so reinstall it (the secrets copy is the master).
cp -p "$SECRETS/config.local.php" "$WEBROOT/config.local.php"
chmod 600 "$WEBROOT/config.local.php"

echo "deployed $(git rev-parse --short HEAD) to $WEBROOT"
