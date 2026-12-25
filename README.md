# WordPress Pterodactyl Egg — Its2Pawan

[![WordPress](https://img.shields.io/badge/WordPress-Pterodactyl%20Egg-21759B?logo=wordpress&logoColor=white)](https://github.com/Its2Pawan/Hozvik-wordpress-egg) [![Pterodactyl Panel](https://img.shields.io/badge/Pterodactyl-Panel-0B7BC0)](https://github.com/Its2Pawan/Hozvik-wordpress-egg) [![Docker](https://img.shields.io/badge/Docker-GHCR-2496ED?logo=docker&logoColor=white)](https://github.com/Its2Pawan/Hozvik-wordpress-egg) [![PHP 8.3](https://img.shields.io/badge/PHP-8.3-777BB4?logo=php&logoColor=white)](https://github.com/Its2Pawan/Hozvik-wordpress-egg)

**WordPress Egg for Pterodactyl Panel by [Its2Pawan](https://github.com/Its2Pawan)** — a ready-to-import Pterodactyl egg for one-click WordPress hosting on your own Pterodactyl Panel. Import `egg.json`, create a server, start it, and your WordPress site is live on the allocated IP:PORT. Add a custom domain with Cloudflare Tunnel — no port forwarding needed. This WordPress hosting egg runs Apache + PHP 8.3 in Docker with MySQL/MariaDB, WP-CLI, automatic `wp-config.php` generation and automatic WordPress installation, all configured through simple panel variables.

> Looking for a **WordPress egg**, **Pterodactyl WordPress egg**, or an easy way to host WordPress on Pterodactyl Panel? This is the Its2Pawan WordPress egg — import, start, and open your site.

## Features

- **One-click WordPress hosting** on Pterodactyl Panel — import the egg, create the server, press Start
- **IP:PORT access** — server start karo, IP:PORT par click karke site kholo
- **Custom domain via Cloudflare Tunnel** — HTTPS from Cloudflare, koi port forwarding nahi
- **Docker image from GHCR** — `ghcr.io/its2pawan/wordpress-egg:latest` (Apache + PHP 8.3 + WordPress + WP-CLI + cloudflared)
- **Auto wp-config + auto WordPress install** on first start
- **Saare settings panel variables se** — DB, admin, domain, PHP limits
- **MySQL / MariaDB support** — panel database or any external database
- WordPress files stay in `public_html/` on the server volume, safe across restarts

## Requirements

- A working **Pterodactyl Panel** with a node (Wings) and one free port allocation
- A **MySQL or MariaDB database** (the panel's built-in database works fine)
- Optional: a **Cloudflare account + domain** if you want a custom domain through Cloudflare Tunnel

## Installation (quick summary)

1. Build/publish the Docker image to GHCR (Step 1 below) — or use the published image directly.
2. In Pterodactyl Panel Admin, go to **Nests → Import Egg** and upload `egg.json`.
3. Create a new server with the **WordPress (Its2Pawan)** egg, give it a port allocation and a database.
4. Fill the panel variables (database, WordPress admin, site title) and press **Start**.
5. Open `http://IP:PORT` — WordPress is live. Admin panel: `http://IP:PORT/wp-admin`.

Full step-by-step setup (Hinglish) is below.

---

## Files

| File | Kaam |
|---|---|
| `egg.json` | Pterodactyl egg (PTDL_v2) — panel me import karo |
| `Dockerfile` | Custom image: Apache + PHP 8.3 + WordPress + WP-CLI + cloudflared |
| `entrypoint.sh` / `endpoint.sh` | Server start script (dono same hain) |

## Step 1 — Docker image GitHub Actions se build karo (GHCR)

Egg ko custom image chahiye, lekin VPS par build karne ki zaroorat nahi — GitHub Actions khud build karega:

1. Repo me **Actions** tab → agar workflows band hain to enable karo
2. `docs/docker-workflow.yml` ka pura content copy karo
3. Repo me nayi file banao: `.github/workflows/docker.yml` aur paste karke commit karo (ye file assistant push nahi kar sakta, GitHub restriction hai — ek baar manually karna hoga)
4. Actions me **"Docker Image"** workflow chalega, image banegi: `ghcr.io/its2pawan/wordpress-egg:latest` (+ commit SHA wala tag)
5. Pehli baar ke baad GitHub profile → **Packages → wordpress-egg → Package settings → Change visibility → Public** kar do, taaki panel bina login image pull kar sake
6. Egg ke `docker_images` me direct wahi image hai (koi local build nahi chahiye): `ghcr.io/its2pawan/wordpress-egg:latest` — Panel server create karte hi ye image GHCR se direct pull hogi.

## Step 2 — Egg import karo

Panel Admin → **Nests → Import Egg** → `egg.json` upload karo.

## Step 3 — Server banao

1. New Server → Nest/Egg me **WordPress (Its2Pawan)** choose karo
2. Allocation me ek port do (yahi tumhara IP:PORT hoga)
3. **Databases** tab se ek MySQL database banao (ya external DB use karo)
4. Variables bharo:
   - `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD` — database se
   - `WP_ADMIN_USER`, `WP_ADMIN_PASSWORD`, `WP_ADMIN_EMAIL` — pehle install ke liye
   - `SITE_TITLE` — site ka naam
5. Server **Start** karo

## Step 4 — Site kholo (IP:PORT)

Console me `WordPress is live: http://IP:PORT` dikhega. Browser me wahi **IP:PORT** kholo — site ready. Admin: `http://IP:PORT/wp-admin`

## Step 5 — Custom domain (Cloudflare Tunnel)

1. Cloudflare Dashboard → **Zero Trust → Networks → Tunnels → Create tunnel**
2. Tunnel token copy karo → panel variable `TUNNEL_TOKEN` me paste karo
3. `CUSTOM_DOMAIN` me apna domain likho, jaise `blog.example.com`
4. Cloudflare tunnel me **Public Hostname** add karo:
   - Subdomain/domain: tumhara domain
   - Service: `http://localhost:SERVER_PORT` (apna allocated port likho)
5. Server restart karo — site ab `https://blog.example.com` par khulegi, HTTPS Cloudflare khud dega. IP:PORT bhi saath me chalta rahega.

## Configuration — Variables list

| Variable | Matlab |
|---|---|
| `DB_HOST` / `DB_PORT` / `DB_NAME` / `DB_USER` / `DB_PASSWORD` | Database connection |
| `SITE_TITLE` | Site ka title |
| `SITE_URL` | Full URL (optional, khali = IP:PORT auto) |
| `CUSTOM_DOMAIN` | Tunnel wala domain |
| `TUNNEL_TOKEN` | Cloudflare tunnel token (khali = tunnel off) |
| `WP_ADMIN_USER` / `WP_ADMIN_PASSWORD` / `WP_ADMIN_EMAIL` | Pehla admin account |
| `PHP_MEMORY_LIMIT` | jaise `256M`, `512M` |
| `PHP_UPLOAD_MAX` | jaise `64M`, `128M` |
| `WP_DEBUG` | `1` on, `0` off |

`SERVER_PORT` aur `SERVER_IP` panel khud deta hai (allocation se) — Apache usi port par chalta hai, kuch set karne ki zaroorat nahi.

## Notes

- WordPress files `public_html/` me rehti hain (server volume, restart par safe).
- `wp-config.php` pehle start par variables se auto banta hai. DB ya domain badlo to `public_html/wp-config.php` delete karke restart karo, naya ban jayega.
- Database zaroori hai (MySQL/MariaDB). Panel ka database sabse easy hai.
- Tunnel token secret hai — kisi ke saath share mat karo.

## FAQ

### What is this WordPress egg?

It is a Pterodactyl Panel egg (PTDL_v2) by Its2Pawan that installs and runs a full WordPress site inside a Pterodactyl server, using a Docker image with Apache, PHP 8.3, WP-CLI and cloudflared.

### How do I host WordPress on Pterodactyl Panel with this egg?

Import `egg.json` in Panel Admin → Nests → Import Egg, create a server with the WordPress (Its2Pawan) egg, add a port allocation and a MySQL/MariaDB database, fill the variables, and press Start. Your site opens on `http://IP:PORT`.

### Can I use a custom domain without port forwarding?

Yes. Set `TUNNEL_TOKEN` and `CUSTOM_DOMAIN` panel variables and add a Public Hostname in your Cloudflare Tunnel. Cloudflare provides HTTPS automatically, and IP:PORT keeps working at the same time.

### Which database does the WordPress Pterodactyl egg need?

A MySQL or MariaDB database is required. The panel's built-in database is the easiest option; an external database also works through the `DB_*` variables.

### I changed the database or domain — why is the old config still used?

`wp-config.php` is generated on first start. Delete `public_html/wp-config.php` and restart the server; a fresh config will be generated from the current variables.

## Links

- GitHub: [github.com/Its2Pawan](https://github.com/Its2Pawan)
- Website: [its2pawan.us.ci](https://its2pawan.us.ci)
- This repo: [Its2Pawan/Hozvik-wordpress-egg](https://github.com/Its2Pawan/Hozvik-wordpress-egg)

## Search keywords

WordPress egg, Pterodactyl egg, Pterodactyl WordPress egg, WordPress hosting on Pterodactyl Panel, Its2Pawan WordPress, WordPress Docker egg, PHP 8.3 WordPress, MySQL/MariaDB WordPress, Cloudflare Tunnel custom domain.

---

Crafted by **Its2Pawan** — [github.com/Its2Pawan](https://github.com/Its2Pawan) · [its2pawan.us.ci](https://its2pawan.us.ci)
