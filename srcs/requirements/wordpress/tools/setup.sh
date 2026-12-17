#!/bin/sh
set -e

WP_PATH=/var/www/html
DB_HOST="mariadb:$DB_PORT"

SITE_URL="https://$DOMAIN_NAME"
[ "$HTTPS_PORT" = 443 ] || SITE_URL="$SITE_URL:$HTTPS_PORT"

DB_PASS=$(cat /run/secrets/db_password)
ADMIN_PASS=$(cat /run/secrets/wp_admin_password)
USER_PASS=$(cat /run/secrets/wp_user_password)

mkdir -p /run/php
cd "$WP_PATH"

# wait (max ~60 s) until mariadb accepts the wordpress user
tries=0
until MYSQL_PWD="$DB_PASS" mariadb -h mariadb -P "$DB_PORT" -u "$MYSQL_USER" "$MYSQL_DATABASE" -e "SELECT 1" > /dev/null 2>&1; do
    tries=$((tries + 1))
    if [ "$tries" -ge 30 ]; then
        echo "wordpress: mariadb is not reachable" >&2
        exit 1
    fi
    sleep 2
done

# each step is skipped when it was already done (restart / existing volume)
if [ ! -f wp-includes/version.php ]; then
    wp core download --allow-root
fi

if [ ! -f wp-config.php ]; then
    wp config create --allow-root \
        --dbname="$MYSQL_DATABASE" --dbuser="$MYSQL_USER" \
        --dbpass="$DB_PASS" --dbhost="$DB_HOST"
fi

# wp-config.php and the database persist, so apply the current ports every start
wp config set DB_HOST "$DB_HOST" --allow-root

if ! wp core is-installed --allow-root; then
    wp core install --allow-root --skip-email \
        --url="$SITE_URL" --title="$WP_TITLE" \
        --admin_user="$WP_ADMIN_USER" --admin_password="$ADMIN_PASS" \
        --admin_email="$WP_ADMIN_EMAIL"
fi

wp option update home "$SITE_URL" --allow-root
wp option update siteurl "$SITE_URL" --allow-root

# Also recover if installation finished before the second user was created.
if ! wp user get "$WP_USER" --field=ID --allow-root > /dev/null 2>&1; then
    wp user create "$WP_USER" "$WP_USER_EMAIL" --allow-root \
        --role=author --user_pass="$USER_PASS"
fi

chown -R www-data:www-data "$WP_PATH"
chmod 600 wp-config.php

# php-fpm in the foreground as PID 1
exec php-fpm8.2 -F
