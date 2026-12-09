FROM debian:bookworm

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
        php8.2-fpm php8.2-cli php8.2-mysql php8.2-curl php8.2-gd \
        php8.2-mbstring php8.2-xml php8.2-zip php8.2-intl \
        mariadb-client curl ca-certificates \
 && rm -rf /var/lib/apt/lists/*

# wp-cli: used once, on the first start, to download/configure/install WordPress
RUN curl -fsSL -o /usr/local/bin/wp \
        https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar \
 && chmod +x /usr/local/bin/wp

COPY conf/www.conf /etc/php/8.2/fpm/pool.d/www.conf
COPY tools/setup.sh /usr/local/bin/setup.sh

# /run/php is needed for the pid file, php-fpm errors go to docker logs
RUN chmod +x /usr/local/bin/setup.sh \
 && mkdir -p /run/php /var/www/html \
 && ln -sf /dev/stderr /var/log/php8.2-fpm.log

WORKDIR /var/www/html
EXPOSE 9000

ENTRYPOINT ["/usr/local/bin/setup.sh"]
