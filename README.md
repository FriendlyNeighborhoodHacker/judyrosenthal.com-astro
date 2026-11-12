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
self-managed DreamHost VPS at `208.113.213.189` (shared with hackleyclubz.org
and lillyrosenthal.org), where Apache serves `/home/lillytech/judyrosenthal.com`
and a GitHub webhook rebuilds it on every push. The setup mirrors
`../lillyrosenthal.com` (see its README "Deploying" for the Apache/PHP-FPM
side, and `../hackleyclubz.org/docs/deploy_instructions.md` for how the box
itself is built).

Layout on the VPS (all under the site user's home; `scripts/deploy.sh` derives
every path from `$HOME`, override `REPO`, `SECRETS`, `WEBROOT` or `BRANCH` if
yours differ):

| Path | Purpose |
| --- | --- |
| `~/deploy/judyrosenthal.com/` | git checkout; built here, never served |
| `~/deploy/judyrosenthal.com.secrets/config.local.php` | webhook secret + paths (master copy; the deploy installs it into the web root) |
| `~/judyrosenthal.com/` | web root; replaced by `dist/` on every deploy, previous build kept in `~/judyrosenthal.com.old/` |
| `~/deploy/judyrosenthal.com.deploy.log` | webhook + deploy output |

One-time setup, as the site user (needs nvm with Node 22 at `~/.nvm`):

```sh
mkdir -p ~/deploy/judyrosenthal.com.secrets && chmod 700 ~/deploy/judyrosenthal.com.secrets
git clone --depth 1 https://github.com/FriendlyNeighborhoodHacker/judyrosenthal.com-astro.git ~/deploy/judyrosenthal.com
cp ~/deploy/judyrosenthal.com/public/config.local.php.example ~/deploy/judyrosenthal.com.secrets/config.local.php
# set webhook_secret (php -r 'echo bin2hex(random_bytes(32)), "\n";'); chmod 600 the file
bash ~/deploy/judyrosenthal.com/scripts/deploy.sh
```

`--depth 1` matters: the history is about 1.5 GB of photos and the server only
needs the current tree. Then an Apache vhost for the web root, certbot, and a
GitHub webhook (repo → Settings → Webhooks: payload URL
`https://judyrosenthal.com/gitwebhook.php`, content type `application/json`,
Secret = `webhook_secret`, push events only). `public/uptime.php` answers
`success : <timestamp>` with HTTP 200 while a complete build is in the web root,
503 otherwise; point an uptime monitor at it.
