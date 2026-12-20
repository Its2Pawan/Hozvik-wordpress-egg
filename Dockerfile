# WordPress Egg for Pterodactyl Panel — by Its2Pawan
# Apache + PHP 8.3 + WordPress + WP-CLI + Cloudflare Tunnel (cloudflared)
FROM php:8.3-apache

LABEL author="Its2Pawan" \
      description="WordPress egg for Pterodactyl with Cloudflare Tunnel support"

# System packages + PHP extensions WordPress needs
RUN apt-get update && apt-get install -y --no-install-recommends \
        curl unzip git mariadb-client libpng-dev libjpeg-dev libfreetype6-dev \
        libzip-dev libonig-dev libxml2-dev libicu-dev libcurl4-openssl-dev \
        libmagickwand-dev imagemagick default-mysql-client ca-certificates \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j"$(nproc)" \
        mysqli pdo_mysql gd zip intl mbstring xml curl exif bcmath opcache \
    && pecl install imagick redis \
    && docker-php-ext-enable imagick redis \
    && a2enmod rewrite headers expires deflate \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# WP-CLI
RUN curl -fsSL -o /usr/local/bin/wp \
        https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar \
    && chmod +x /usr/local/bin/wp

# Cloudflared (Cloudflare Tunnel client) — custom domain support
ARG TARGETARCH
RUN ARCH="${TARGETARCH:-amd64}" \
    && curl -fsSL -o /usr/local/bin/cloudflared \
        "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-${ARCH}" \
    && chmod +x /usr/local/bin/cloudflared \
    && cloudflared --version

# WordPress core (copied into the server volume on first start by entrypoint)
RUN mkdir -p /usr/src/wordpress \
    && curl -fsSL https://wordpress.org/latest.tar.gz -o /tmp/wordpress.tar.gz \
    && tar -xzf /tmp/wordpress.tar.gz -C /usr/src/wordpress --strip-components=1 \
    && rm /tmp/wordpress.tar.gz

# Pterodactyl runs as user "container" with home /home/container
RUN useradd -m -d /home/container -s /bin/bash container \
    && mkdir -p /home/container \
    && chown -R container:container /home/container /var/www/html \
    && sed -i 's|/var/www/html|/home/container/public_html|g' \
        /etc/apache2/sites-available/000-default.conf \
    && printf '<Directory /home/container/public_html>\n    AllowOverride All\n    Require all granted\n</Directory>\n' \
        > /etc/apache2/conf-available/wordpress.conf \
    && a2enconf wordpress

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

USER container
ENV USER=container HOME=/home/container
WORKDIR /home/container

CMD ["/bin/bash", "/entrypoint.sh"]
