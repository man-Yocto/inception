# User Documentation

## What the stack provides

| Service | Role |
|---|---|
| `nginx` | Web server. Receives all traffic on HTTPS (port 443) and is the only service reachable from outside. |
| `wordpress` | The WordPress website and its administration panel (runs with php-fpm). |
| `mariadb` | The database where WordPress stores its content and users. |

## Start and stop

Run these commands from the root of the repository.

| Command | Effect |
|---|---|
| `make` | Builds the images if needed and starts everything. The first start takes about a minute. |
| `make stop` | Stops the containers (they are kept). |
| `make start` | Starts stopped containers again. |
| `make down` | Removes the containers and the network. The data is kept. |
| `make fclean` | Removes the containers, images, volumes, and host data. **This deletes the website and database.** |

## Access the website and the administration panel

1. Map the domain to the VM: `make hosts`
2. Open the website at `https://aalkhaso.42.fr`
3. Open the administration panel at `https://aalkhaso.42.fr/wp-admin`

Your browser will warn you about the certificate: it is self-signed. Accept the warning to continue.

## Credentials

- Usernames and the site settings are in `srcs/.env` (`WP_ADMIN_USER` is the administrator, `WP_USER` is the second, regular user).
- Passwords are in the `secrets/` folder, one file each. They are created with random values the first time you run `make` and are never committed to git.

| File | Password of |
|---|---|
| `secrets/wp_admin_password.txt` | WordPress administrator |
| `secrets/wp_user_password.txt` | WordPress second user |
| `secrets/db_password.txt` | Database user used by WordPress |
| `secrets/db_root_password.txt` | Database root user |

Show one with `cat secrets/wp_admin_password.txt`. WordPress passwords can be changed later from the administration panel (Users → Profile). Changing the database passwords requires a fresh start: edit the files, then run `make fclean && make` (this erases the site data).

## Check that everything runs correctly

- `make ps` should list `mariadb`, `wordpress` and `nginx`, all with status "Up".
- `curl -kI https://aalkhaso.42.fr` should answer with `HTTP/1.1 200 OK`.
- The website opens in the browser and you can log in at `/wp-admin`.
- `make logs` shows the logs of the three containers (stop with Ctrl+C).
- `docker volume ls` lists `mariadb_data` and `wordpress_data`.
