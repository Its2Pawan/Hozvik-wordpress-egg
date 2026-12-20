# WordPress Egg for Pterodactyl Panel — by Its2Pawan

WordPress server Pterodactyl panel par, easy setup ke saath:
- Server start karo, **IP:PORT par click karke site kholo**
- **Custom domain** Cloudflare Tunnel se (koi port forwarding nahi)
- Saare settings **panel variables** se — DB, admin, domain, PHP limits
- Auto wp-config + auto WordPress install

## Files
| File | Kaam |
|---|---|
| `egg.json` | Pterodactyl egg (PTDL_v2) — panel me import karo |
| `Dockerfile` | Custom image: Apache + PHP 8.3 + WordPress + WP-CLI + cloudflared |
| `entrypoint.sh` / `endpoint.sh` | Server start script (dono same hain) |

## Step 1 — Docker image GitHub Actions se build karo (GHCR)
Egg ko custom image chahiye, lekin VPS par build karne ki zaroorat nahi —
GitHub Actions khud build karke GHCR par push karega:

1. Repo me **Actions** tab → agar workflows band hain to enable karo
2. `docs/docker-workflow.yml` ka pura content copy karo
3. Repo me nayi file banao: **`.github/workflows/docker.yml`** aur paste karke commit karo
   (ye file assistant push nahi kar sakta, GitHub restriction hai — ek baar khud paste karna hai)
4. Actions me **"Docker Image"** workflow chalega, image banegi:
   `ghcr.io/its2pawan/wordpress-egg:latest` (+ commit SHA wala tag)
5. Pehli baar ke baad GitHub profile → **Packages → wordpress-egg → Package settings →
   Change visibility → Public** kar do, taaki panel bina login image pull kar sake
6. Egg ke `docker_images` me direct wahi image hai (koi local build nahi chahiye):
   `ghcr.io/its2pawan/wordpress-egg:latest`
   Panel server create karte hi ye image GHCR se direct pull hogi.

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
Console me `WordPress is live: http://IP:PORT` dikhega.
Browser me wahi **IP:PORT** kholo — site ready.
Admin: `http://IP:PORT/wp-admin`

## Step 5 — Custom domain (Cloudflare Tunnel)
1. Cloudflare Dashboard → **Zero Trust → Networks → Tunnels → Create tunnel**
2. Tunnel token copy karo → panel variable `TUNNEL_TOKEN` me paste karo
3. `CUSTOM_DOMAIN` me apna domain likho, jaise `blog.example.com`
4. Cloudflare tunnel me **Public Hostname** add karo:
   - Subdomain/domain: tumhara domain
   - Service: `http://localhost:SERVER_PORT` (apna allocated port likho)
5. Server restart karo — site ab `https://blog.example.com` par khulegi,
   HTTPS Cloudflare khud dega. IP:PORT bhi saath me chalta rahega.

## Variables list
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

`SERVER_PORT` aur `SERVER_IP` panel khud deta hai (allocation se) —
Apache usi port par chalta hai, kuch set karne ki zaroorat nahi.

## Notes
- WordPress files `public_html/` me rehti hain (server volume, restart par safe).
- `wp-config.php` pehle start par variables se auto banta hai. DB ya domain
  badlo to `public_html/wp-config.php` delete karke restart karo, naya ban jayega.
- Database zaroori hai (MySQL/MariaDB). Panel ka database sabse easy hai.
- Tunnel token secret hai — kisi ke saath share mat karo.

---
**Crafted by Its2Pawan**
