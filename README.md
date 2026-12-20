# Astro Starter Kit: Basics

```sh
npm create astro@latest -- --template basics
```

> 🧑‍🚀 **Seasoned astronaut?** Delete this file. Have fun!

## 🚀 Project Structure

Inside of your Astro project, you'll see the following folders and files:

```text
/
├── public/
│   └── favicon.svg
├── src
│   ├── assets
│   │   └── astro.svg
│   ├── components
│   │   └── Welcome.astro
│   ├── layouts
│   │   └── Layout.astro
│   └── pages
│       └── index.astro
└── package.json
```

To learn more about the folder structure of an Astro project, refer to [our guide on project structure](https://docs.astro.build/en/basics/project-structure/).

## 🧞 Commands

All commands are run from the root of the project, from a terminal:

| Command                   | Action                                           |
| :------------------------ | :----------------------------------------------- |
| `npm install`             | Installs dependencies                            |
| `npm run dev`             | Starts local dev server at `localhost:4321`      |
| `npm run build`           | Build your production site to `./dist/`          |
| `npm run preview`         | Preview your build locally, before deploying     |
| `npm run astro ...`       | Run CLI commands like `astro add`, `astro check` |
| `npm run astro -- --help` | Get help using the Astro CLI                     |

## 👀 Want to learn more?

Feel free to check [our documentation](https://docs.astro.build) or jump into our [Discord server](https://astro.build/chat).

## Deploying

The site is static; every image is in the repo under `src/assets`, so the
server needs no environment variables or media bucket. Production is the
Linode at `45.56.104.146`, in the `lillyrosenthal` account, where Apache serves
`/home/lillyrosenthal/judyrosenthal.com` and a GitHub webhook rebuilds it on
every push to `main`. (Until 2026-12-20 it was on the DreamHost cloud server
at `208.113.213.189`, shared with hackleyclubz.org.)

Layout on the server (all under the site user's home; `scripts/deploy.sh`
derives every path from `$HOME`, override `SITE`, `CHECKOUT`, `SECRETS`,
`LIVE`, `OLD` or `BRANCH` if yours differ):

| Path | Purpose |
| --- | --- |
| `~/deploy/judyrosenthal.com/` | git checkout; built here, never served |
| `~/deploy/judyrosenthal.com.secrets/config.local.php` | webhook secret + paths (master copy; the deploy installs it into the web root) |
| `~/deploy/judyrosenthal.com.sh` | the copy of `scripts/deploy.sh` that the webhook runs |
| `~/deploy/locks/judyrosenthal.com.lock` | lock file: one deploy at a time (the file stays; that is normal) |
| `~/deploy/deploy.logs/judyrosenthal.com.deploy.log` | webhook + deploy output |
| `~/judyrosenthal.com/` | web root; replaced by `dist/` on every deploy |
| `~/old/judyrosenthal.com.old/` | previous build, for a one-step rollback |

How a deploy runs:

- **The webhook answers at once.** `public/gitwebhook.php` checks the
  signature, starts the deploy in the background and replies `202`. GitHub's
  delivery page therefore only says the push was received; the deploy log says
  how it ended (`Deploy successful` or `Deploy failed`).
- **The image cache is kept.** Astro stores its processed photos in
  `node_modules/.astro`, and processing them is nearly all of the build time
  (about six minutes from nothing). `npm ci` would delete that cache, so the
  script runs it only when `package-lock.json` or the Node version has changed.
  An ordinary deploy reprocesses only new or changed photos.
- **One at a time.** A push that arrives during a build waits for it and then
  deploys.
- **The script the webhook runs is a copy.** After changing
  `scripts/deploy.sh`, refresh it on the server:
  `cp ~/deploy/judyrosenthal.com/scripts/deploy.sh ~/deploy/judyrosenthal.com.sh`

One-time setup, as the site user (needs Node 22.12 or newer, system-wide or
from nvm at `~/.nvm`):

```sh
mkdir -p ~/deploy/judyrosenthal.com.secrets ~/deploy/locks ~/deploy/deploy.logs ~/old
chmod 700 ~/deploy/judyrosenthal.com.secrets
git clone --depth 1 https://github.com/FriendlyNeighborhoodHacker/judyrosenthal.com-astro.git ~/deploy/judyrosenthal.com
cp ~/deploy/judyrosenthal.com/public/config.local.php.example ~/deploy/judyrosenthal.com.secrets/config.local.php
# set webhook_secret (php -r 'echo bin2hex(random_bytes(32)), "\n";'); chmod 600 the file
cp ~/deploy/judyrosenthal.com/scripts/deploy.sh ~/deploy/judyrosenthal.com.sh
bash ~/deploy/judyrosenthal.com.sh
```

`--depth 1` matters: the history is about 1.5 GB of photos and the server only
needs the current tree. Then an Apache vhost for the web root, certbot, and a
GitHub webhook (repo → Settings → Webhooks: payload URL
`https://judyrosenthal.com/gitwebhook.php`, content type `application/json`,
Secret = `webhook_secret`, push events only). `public/uptime.php` answers
`success : <timestamp>` with HTTP 200 while a complete build is in the web root,
503 otherwise; point an uptime monitor at it.
