#!/bin/sh
set -e

: "${DOMAIN_NAME:?DOMAIN_NAME is not set}"

SSL_DIR=/etc/nginx/ssl

# self-signed certificate, created on the first start of the container
if [ ! -f "$SSL_DIR/inception.crt" ]; then
    openssl req -x509 -nodes -newkey rsa:2048 -days 365 \
        -keyout "$SSL_DIR/inception.key" -out "$SSL_DIR/inception.crt" \
        -subj "/C=JO/O=42/CN=$DOMAIN_NAME" \
        -addext "subjectAltName=DNS:$DOMAIN_NAME"
fi

sed -i "s/__DOMAIN_NAME__/$DOMAIN_NAME/g" /etc/nginx/nginx.conf

# Docker forwards the public HTTPS port to 443 inside this container.
: "${HTTPS_PORT:?HTTPS_PORT is not set}"
authority=$DOMAIN_NAME
[ "$HTTPS_PORT" = 443 ] || authority="$DOMAIN_NAME:$HTTPS_PORT"

params=/etc/nginx/fastcgi_params
sed -i -E '/^[[:space:]]*fastcgi_param[[:space:]]+(HTTP_HOST|SERVER_PORT)[[:space:]]/d' "$params"
cat >> "$params" <<EOF
fastcgi_param HTTP_HOST $authority;
fastcgi_param SERVER_PORT $HTTPS_PORT;
EOF

# nginx in the foreground as PID 1
exec nginx -g "daemon off;"
