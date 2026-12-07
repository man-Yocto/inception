# Developer Documentation

## Set up the environment from scratch

The VM must have Docker Engine and the Docker Compose plugin, `make`, `openssl`, and `sudo`. Verify that the Compose command is available with `docker compose version`. If needed, add the current user to the Docker group:

```sh
sudo usermod -aG docker "$USER"
```

Log out and back in after changing the user's groups.

Configuration files:

- `srcs/.env`: non-secret settings. Set `DOMAIN_NAME` and `DATA_DIR` for the VM's 42 login. The WordPress administrator name must not contain "admin", "administrator", or a similar prohibited form.
- `secrets/*.txt`: database and WordPress passwords. `make secrets` creates a random value in any missing file. The secrets folder is ignored by Git, but password files may also be created manually before the first start.
- `srcs/docker-compose.yml`: services, volumes, network and secrets.
- `srcs/requirements/<service>/`: `Dockerfile`, `conf/` (configuration copied into the image) and `tools/` (entrypoint script).

Make the domain resolve to the VM once: `make hosts`.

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
docker exec -it mariadb mariadb -uroot -p"$(cat secrets/db_root_password.txt)"
docker exec wordpress wp --allow-root --path=/var/www/html user list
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
- The WordPress container downloads, configures and installs WordPress only when the files, `wp-config.php` and the installation are missing, so a restart never overwrites a site.
- The database passwords are stored inside the database on the first start. If you change `secrets/db_*.txt` afterwards, run `make fclean && make`.

## Troubleshooting

- Browser cannot find `aalkhaso.42.fr`: run `make hosts`.
- `502 Bad Gateway` right after the first start: WordPress is still installing, wait a bit and check `docker logs wordpress`.
- Something is stuck in a strange state: `make fclean && make`.
