#!/bin/bash
# ============================================================
#  WordPress Egg Entrypoint — by Its2Pawan
#  Pterodactyl Panel | Apache + PHP | Cloudflare Tunnel ready
# ============================================================
set -e
cd /home/container

# ---- Panel variables (with safe defaults) ----
SERVER_PORT="${SERVER_PORT:-80}"
SERVER_IP="${SERVER_IP:-0.0.0.0}"
DB_HOST="${DB_HOST:-127.0.0.1}"
DB_PORT="${DB_PORT:-3306}"
DB_NAME="${DB_NAME:-wordpress}"
DB_USER="${DB_USER:-wordpress}"
DB_PASSWORD="${DB_PASSWORD:-}"
WP_ADMIN_USER="${WP_ADMIN_USER:-admin}"
WP_ADMIN_PASSWORD="${WP_ADMIN_PASSWORD:-}"
WP_ADMIN_EMAIL="${WP_ADMIN_EMAIL:-admin@example.com}"
SITE_TITLE="${SITE_TITLE:-My WordPress Site}"
SITE_URL="${SITE_URL:-}"
CUSTOM_DOMAIN="${CUSTOM_DOMAIN:-}"
TUNNEL_TOKEN="${TUNNEL_TOKEN:-}"
PHP_MEMORY_LIMIT="${PHP_MEMORY_LIMIT:-256M}"
PHP_UPLOAD_MAX="${PHP_UPLOAD_MAX:-64M}"
WP_DEBUG="${WP_DEBUG:-0}"

WEBROOT="/home/container/public_html"
mkdir -p "$WEBROOT"

echo "=============================================="
echo "  WordPress by Its2Pawan"
echo "  Port: ${SERVER_PORT}"
echo "=============================================="

# ---- 1. First run: copy WordPress core into the volume ----
if [ ! -f "$WEBROOT/index.php" ]; then
    echo "[Hozvik] First start — installing WordPress files..."
    cp -a /usr/src/wordpress/. "$WEBROOT/"
fi

# ---- 2. PHP settings from panel variables ----
mkdir -p /home/container/.php
cat > /home/container/.php/99-lama.ini <<EOF
memory_limit = ${PHP_MEMORY_LIMIT}
upload_max_filesize = ${PHP_UPLOAD_MAX}
post_max_size = ${PHP_UPLOAD_MAX}
max_execution_time = 300
max_input_vars = 3000
display_errors = Off
log_errors = On
EOF
export PHP_INI_SCAN_DIR="/home/container/.php:/usr/local/etc/php/conf.d"

# ---- 3. Decide the site URL ----
# Custom domain (Cloudflare Tunnel) wins, then SITE_URL, else IP:PORT
if [ -n "$CUSTOM_DOMAIN" ]; then
    FINAL_URL="https://${CUSTOM_DOMAIN#https://}"
    FINAL_URL="${FINAL_URL#http://}"
    FINAL_URL="https://${FINAL_URL%/}"
elif [ -n "$SITE_URL" ]; then
    FINAL_URL="${SITE_URL%/}"
else
    FINAL_URL="http://${SERVER_IP}:${SERVER_PORT}"
fi
echo "[Hozvik] Site URL: ${FINAL_URL}"

# ---- 4. wp-config.php auto-generate from variables ----
if [ ! -f "$WEBROOT/wp-config.php" ]; then
    echo "[Hozvik] Generating wp-config.php from panel variables..."
    SALT=$(head -c 64 /dev/urandom | base64 | tr -dc 'a-zA-Z0-9' | head -c 64)
    cat > "$WEBROOT/wp-config.php" <<EOF
<?php
// Generated automatically by Lama WordPress Egg (Its2Pawan)
define( 'DB_NAME', '${DB_NAME}' );
define( 'DB_USER', '${DB_USER}' );
define( 'DB_PASSWORD', '${DB_PASSWORD}' );
define( 'DB_HOST', '${DB_HOST}:${DB_PORT}' );
define( 'DB_CHARSET', 'utf8mb4' );
define( 'DB_COLLATE', '' );
define( 'AUTH_KEY',         '${SALT}' );
define( 'SECURE_AUTH_KEY',  '${SALT}2' );
define( 'LOGGED_IN_KEY',    '${SALT}3' );
define( 'NONCE_KEY',        '${SALT}4' );
define( 'AUTH_SALT',        '${SALT}5' );
define( 'SECURE_AUTH_SALT', '${SALT}6' );
define( 'LOGGED_IN_SALT',   '${SALT}7' );
define( 'NONCE_SALT',       '${SALT}8' );
\$table_prefix = 'wp_';
define( 'WP_DEBUG', ${WP_DEBUG} );
define( 'WP_HOME', '${FINAL_URL}' );
define( 'WP_SITEURL', '${FINAL_URL}' );
define( 'FS_METHOD', 'direct' );
if ( isset( \$_SERVER['HTTP_X_FORWARDED_PROTO'] ) && \$_SERVER['HTTP_X_FORWARDED_PROTO'] === 'https' ) {
    \$_SERVER['HTTPS'] = 'on';
}
if ( ! defined( 'ABSPATH' ) ) { define( 'ABSPATH', __DIR__ . '/' ); }
require_once ABSPATH . 'wp-settings.php';
EOF
fi

# ---- 5. Wait for database + auto-install WordPress ----
if [ -n "$DB_PASSWORD" ]; then
    echo "[Hozvik] Waiting for database ${DB_HOST}:${DB_PORT} ..."
    for i in $(seq 1 30); do
        if mysqladmin ping -h "$DB_HOST" -P "$DB_PORT" -u "$DB_USER" -p"$DB_PASSWORD" --silent 2>/dev/null; then
            echo "[Hozvik] Database connected."
            break
        fi
        sleep 2
    done

    if ! wp core is-installed --path="$WEBROOT" --allow-root 2>/dev/null; then
        if [ -n "$WP_ADMIN_PASSWORD" ]; then
            echo "[Hozvik] Installing WordPress (admin: ${WP_ADMIN_USER})..."
            wp core install --path="$WEBROOT" --allow-root \
                --url="$FINAL_URL" \
                --title="$SITE_TITLE" \
                --admin_user="$WP_ADMIN_USER" \
                --admin_password="$WP_ADMIN_PASSWORD" \
                --admin_email="$WP_ADMIN_EMAIL" \
                --skip-email || echo "[Hozvik] Auto-install failed — open the site URL and finish setup in browser."
        else
            echo "[Hozvik] WP_ADMIN_PASSWORD empty — open ${FINAL_URL} and finish WordPress setup in browser."
        fi
    else
        # Keep URL in sync if domain changed in panel
        wp option update home "$FINAL_URL" --path="$WEBROOT" --allow-root >/dev/null 2>&1 || true
        wp option update siteurl "$FINAL_URL" --path="$WEBROOT" --allow-root >/dev/null 2>&1 || true
    fi
else
    echo "[Hozvik] WARNING: DB_PASSWORD is empty. Set DB_* variables in the panel (Databases tab), then restart."
fi

# ---- 6. Apache listen on the allocated SERVER_PORT ----
# Apache config files are root-owned in the image; use a user-writable
# config copy so the allocated port always applies.
mkdir -p /home/container/.apache/logs /home/container/.apache/run
cat > /home/container/.apache/httpd.conf <<EOF
ServerRoot "/usr/local/apache2"
ServerName localhost
Listen ${SERVER_PORT}
LoadModule mpm_prefork_module /usr/lib/apache2/modules/mod_mpm_prefork.so
LoadModule authz_core_module /usr/lib/apache2/modules/mod_authz_core.so
LoadModule authz_host_module /usr/lib/apache2/modules/mod_authz_host.so
LoadModule dir_module /usr/lib/apache2/modules/mod_dir.so
LoadModule mime_module /usr/lib/apache2/modules/mod_mime.so
LoadModule rewrite_module /usr/lib/apache2/modules/mod_rewrite.so
LoadModule headers_module /usr/lib/apache2/modules/mod_headers.so
LoadModule expires_module /usr/lib/apache2/modules/mod_expires.so
LoadModule deflate_module /usr/lib/apache2/modules/mod_deflate.so
LoadModule setenvif_module /usr/lib/apache2/modules/mod_setenvif.so
LoadModule php_module /usr/lib/apache2/modules/libphp.so
TypesConfig /etc/mime.types
DirectoryIndex index.php index.html
DocumentRoot "${WEBROOT}"
<Directory />
    AllowOverride None
    Require all denied
</Directory>
<Directory "${WEBROOT}">
    Options FollowSymLinks
    AllowOverride All
    Require all granted
</Directory>
<FilesMatch \\.php\$>
    SetHandler application/x-httpd-php
</FilesMatch>
ErrorLog /dev/stderr
CustomLog /dev/stdout combined
PidFile /home/container/.apache/run/httpd.pid
EOF

# ---- 7. Cloudflare Tunnel (custom domain) ----
if [ -n "$TUNNEL_TOKEN" ]; then
    echo "[Hozvik] Cloudflare Tunnel starting — custom domain: ${CUSTOM_DOMAIN:-see Cloudflare dashboard}"
    echo "[Hozvik] In Cloudflare Zero Trust, point your public hostname to: http://localhost:${SERVER_PORT}"
    cloudflared tunnel --no-autoupdate run --token "$TUNNEL_TOKEN" &
    TUNNEL_PID=$!
    trap 'kill $TUNNEL_PID 2>/dev/null || true' EXIT
else
    echo "[Hozvik] No TUNNEL_TOKEN set — site opens on IP:PORT -> http://${SERVER_IP}:${SERVER_PORT}"
    echo "[Hozvik] For a custom domain, add TUNNEL_TOKEN + CUSTOM_DOMAIN in panel variables."
fi

echo "[Hozvik] WordPress is live: ${FINAL_URL}"
echo "[Hozvik] Admin panel: ${FINAL_URL}/wp-admin"

# ---- 8. Start Apache in foreground ----
exec apache2 -f /home/container/.apache/httpd.conf -DFOREGROUND
