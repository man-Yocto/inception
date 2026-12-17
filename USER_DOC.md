# User Documentation

## Services

| Service | Role |
|---|---|
| `nginx` | Web server. The only service reachable from outside (HTTPS, port 443). |
| `wordpress` | The website and its administration panel. |
| `mariadb` | The database that stores content and users. |

## Start and stop

Inside the VM, run `make hosts` once from the repository root, then run `make`. This creates the local settings and passwords if missing.

| Command | Effect |
|---|---|
| `make` | Build if needed and start everything |
| `make stop` | Stop the containers |
| `make start` | Start them again |
| `make down` | Remove the containers and the network; data is kept |
| `make fclean` | Remove everything, **including the website and the database** |

## Access

1. Open a browser inside the VM.
2. Website: `https://aalkhaso.42.fr`
3. Administration panel: `https://aalkhaso.42.fr/wp-admin`

The certificate is self-signed, so accept the browser warning.

## Credentials

Usernames are in `srcs/.env`: `WP_ADMIN_USER` is the administrator and `WP_USER` is a regular author. Passwords are in `secrets/`, generated on the first `make` and never committed.

| File | Password of |
|---|---|
| `secrets/wp_admin_password.txt` | WordPress administrator |
| `secrets/wp_user_password.txt` | WordPress author |
| `secrets/db_password.txt` | WordPress database user |
| `secrets/db_root_password.txt` | Database root user |

These files set the passwords on the first installation only. Change WordPress passwords later under Users → Profile.

The author's first comment is held for moderation until the administrator approves it (Comments menu).

## Check that it works

```sh
make ps                            # three containers, all "Up"
curl -kI https://aalkhaso.42.fr    # HTTP 200
make logs                          # logs (Ctrl+C to leave)
docker volume ls                   # mariadb_data and wordpress_data
```
