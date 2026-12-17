FROM debian:bookworm

RUN apt-get update \
 && apt-get install -y --no-install-recommends nginx openssl \
 && rm -rf /var/lib/apt/lists/*

COPY conf/nginx.conf /etc/nginx/nginx.conf
COPY tools/entry.sh /usr/local/bin/entry.sh

RUN chmod +x /usr/local/bin/entry.sh \
 && mkdir -p /etc/nginx/ssl /var/www/html \
 && rm -rf /var/www/html/*

EXPOSE 443

ENTRYPOINT ["/usr/local/bin/entry.sh"]
