# Developer Documentation

## Set up the environment from scratch

The VM must have Docker Engine, the Docker Compose plugin, `make`, `openssl`, and `sudo`. On Debian 13, the distribution packages are `docker.io`, `docker-compose`, and `make`. Verify that the Compose command is available with `docker compose version`. If needed, add the current user to the Docker group:

```sh
sudo usermod -aG docker "$USER"
```

Log out and back in after changing the user's groups.

Configuration files:

- `srcs/.env`: non-secret settings. Set `DOMAIN_NAME` and `DATA_DIR` for the VM's 42 login. The WordPress administrator name must not contain "admin", "administrator", or a similar prohibited form.
- `secrets/*.txt`: database and WordPress passwords. `make secrets` creates a random value in any missing file. The secrets folder is ignored by Git, but password files may also be created manually before the first start.
- `srcs/docker-compose.yml`: services, volumes, network and secrets.
- `srcs/requirements/<service>/`: `Dockerfile`, `conf/` (configuration copied into the image) and `tools/` (entrypoint script).

Run `make hosts` once to map the domain to the VM loopback address. Verify it with `getent -s files hosts aalkhaso.42.fr`.

## Build and launch

`make` runs, in this order: `secrets` → create the data folders → `docker compose -f srcs/docker-compose.yml --env-file srcs/.env up -d --build`.

| Target | Effect |
|---|---|
| `make` / `make up` | Build and start |
| `make stop` / `make start` | Stop / start the existing containers |
| `make down` | Remove containers and network (volumes and data stay) |
| `make clean` | `down` + remove the project images |
| `make fclean` | `clean` + remove the volumes + delete `DATA_DIR/mariadb` and `DATA_DIR/wordpress` |
| `make re` | `fclean` then `make` |

Rebuild one service only (for example after editing `nginx.conf`):

```sh
docker compose -f srcs/docker-compose.yml --env-file srcs/.env up -d --build nginx
```

## Manage containers and volumes

```sh
make ps                                   # state of the containers
make logs                                 # follow all logs
docker logs nginx                         # logs of one container
docker exec -it wordpress sh              # shell inside a container
docker exec nginx nginx -t                # check the nginx configuration
docker exec -it mariadb mariadb -uroot -p   # enter the root password at the prompt
docker exec wordpress wp --allow-root --path=/var/www/html user list --fields=user_login,roles
docker volume ls                          # mariadb_data, wordpress_data
docker volume inspect wordpress_data      # shows the host folder (device)
docker network inspect inception          # containers attached to the network
docker exec mariadb cat /proc/1/cmdline | tr '\0' ' '    # what runs as PID 1
```

## Where the data is stored and how it persists

| Data | In the container | On the host |
|---|---|---|
| Database files | `/var/lib/mysql` | `/home/aalkhaso/data/mariadb` |
| WordPress files and uploads | `/var/www/html` | `/home/aalkhaso/data/wordpress` |

Both are Docker named volumes (`mariadb_data`, `wordpress_data`) using the `local` driver with the options `type: none`, `o: bind` and `device: ${DATA_DIR}/...`. Docker manages them as volumes, but the data is stored in the folders above. The data survives `make down`, rebuilds and reboots. It is deleted only by `make fclean`.

Start-up logic that depends on this persistence:

- MariaDB creates the database and its users only if `/var/lib/mysql/.init_done` does not exist yet.
- The WordPress container downloads, configures and installs WordPress only when the files, `wp-config.php` and the installation are missing, so a restart preserves the site. If the configured WordPress author is missing, the startup script creates it.
- For an existing site, rotate database credentials in MariaDB and update the matching secret files. If the WordPress database user password changes, also update the persistent WordPress configuration. Back up both data directories before rotating credentials.

## Troubleshooting

- Browser cannot find `aalkhaso.42.fr`: run `make hosts`.
- `502 Bad Gateway` right after the first start: WordPress is still installing, wait a bit and check `docker logs wordpress`.
- For a startup failure, run `docker compose -f srcs/docker-compose.yml --env-file srcs/.env logs --tail=50` and check the failing service. After correcting the cause, run `make`.

## Check persistence

Record the WordPress site title and a checksum of a core file before each cycle.
After the site responds again, run the same checks and compare the results.

```sh
docker exec wordpress wp --allow-root option get blogname
docker exec wordpress sha256sum /var/www/html/wp-includes/version.php
```

Use `make stop && make start` to test a stop and start. Use
`make down && make` to recreate the containers while retaining the named
volumes. For a stronger persistence check, use a disposable draft and record
its ID, then verify that the same draft is still present after each cycle.
