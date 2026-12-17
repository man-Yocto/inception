# Developer Documentation

## Set up from scratch

Install Docker Engine, the Compose plugin, `make`, `openssl` and `sudo`. On Debian 13 the Docker packages are `docker.io` and `docker-compose`. Then allow your user to run Docker, and log out and back in:

```sh
sudo usermod -aG docker "$USER"
docker compose version
```

Configuration:

- `srcs/.env`: domain, data path, ports and usernames. No passwords. The administrator name must not contain "admin".
- `secrets/*.txt`: passwords. `make secrets` fills in any missing file with a random value; you may also write them yourself before the first start.
- `srcs/docker-compose.yml`: services, volumes, network and secrets.
- `srcs/requirements/<service>/`: the `Dockerfile`, `conf/` and `tools/` of each service.

Run `make hosts` once to map the domain to `127.0.0.1`.

## Build and launch

`make` creates the missing secrets and data folders, then runs:

```sh
docker compose -f srcs/docker-compose.yml --env-file srcs/.env up -d --build
```

To rebuild one service:

```sh
docker compose -f srcs/docker-compose.yml --env-file srcs/.env up -d --build nginx
```

## Manage containers and volumes

```sh
make ps
make logs
docker exec -it wordpress sh
docker exec nginx nginx -t
docker exec -it mariadb mariadb -uroot -p    # password: secrets/db_root_password.txt
docker exec wordpress wp --allow-root user list
docker volume ls
docker volume inspect wordpress_data         # "device" is the host folder
docker network inspect inception
```

In the database shell, `USE wordpress; SHOW TABLES;` shows that WordPress is installed.

## Data and persistence

| Volume | In the container | On the host |
|---|---|---|
| `mariadb_data` | `/var/lib/mysql` | `/home/aalkhaso/data/mariadb` |
| `wordpress_data` | `/var/www/html` | `/home/aalkhaso/data/wordpress` |

The data survives `make down`, rebuilds and reboots. Only `make fclean` (and `make re`) deletes it. Usernames and passwords are applied on the first installation; `make re` reinstalls with new values.

## Change a port

| Port | Where to change it |
|---|---|
| Public HTTPS (443) | `HTTPS_PORT` in `srcs/.env` |
| MariaDB (3306) | `DB_PORT` in `srcs/.env` |
| php-fpm (9000) | `listen` in `wordpress/conf/www.conf` and `fastcgi_pass` in `nginx/conf/nginx.conf` |

Then run `make`. The data is kept: on every start the WordPress container writes the current database port to `wp-config.php` and the current address to the site settings. With another HTTPS port, open `https://aalkhaso.42.fr:<port>`.

## Troubleshooting

- The domain does not resolve: run `make hosts`.
- `502 Bad Gateway` on the first start: WordPress is still installing; check `docker logs wordpress`.
- A container keeps restarting: read `docker logs <name>`, fix the cause, run `make`.
