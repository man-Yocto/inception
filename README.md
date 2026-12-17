*This project has been created as part of the 42 curriculum by aalkhaso.*

# Inception

## Description

A small web infrastructure built with Docker Compose inside a virtual machine. Each service runs in its own container, built from its own Dockerfile on Debian 12 "bookworm", the penultimate stable Debian release.

| Service | Role |
|---|---|
| `nginx` | The only entry point: HTTPS on port 443, TLS 1.2 / 1.3 only |
| `wordpress` | WordPress run by php-fpm, without a web server |
| `mariadb` | The WordPress database |

Two named volumes keep the database and the website files under `/home/aalkhaso/data`. One bridge network connects the containers. Passwords are Docker secrets; other settings are in `srcs/.env`.

## Instructions

You need a Linux VM with Docker Engine, the Compose plugin, `make`, `openssl` and `sudo`, and a user allowed to run Docker.

```sh
make hosts   # once: map aalkhaso.42.fr to 127.0.0.1
make         # create missing secrets, build the images, start the stack
```

Open `https://aalkhaso.42.fr` and accept the self-signed certificate warning. The first start downloads WordPress, so NGINX may answer `502` until it finishes.

| Command | Effect |
|---|---|
| `make` | Build and start |
| `make stop` / `make start` | Stop / start the containers |
| `make down` | Remove the containers and the network |
| `make ps` / `make logs` | Show status / follow logs |
| `make clean` | `down` and remove the images |
| `make fclean` | `clean`, then **delete the volumes and all data** |
| `make re` | `fclean`, then `make` |

See [USER_DOC.md](USER_DOC.md) to use the stack and [DEV_DOC.md](DEV_DOC.md) to work on it.

## Project description

### Docker and the sources

```text
Makefile                  builds and starts everything through Docker Compose
secrets/                  one password per file (created by make, ignored by git)
srcs/
├── .env                  non-secret settings: domain, ports, usernames, data path
├── docker-compose.yml    services, volumes, network, secrets
└── requirements/
    ├── mariadb/          Dockerfile, conf/50-server.cnf, tools/init.sh
    ├── nginx/            Dockerfile, conf/nginx.conf, tools/entry.sh
    └── wordpress/        Dockerfile, conf/www.conf, tools/setup.sh
```

### Main design choices

- **One service per container, in the foreground.** Each entrypoint ends with `exec`, so the server is PID 1 and receives stop signals. No `tail -f` or `sleep infinity`.
- **Safe restarts.** The database, the WordPress files and the users are created only when missing. All containers use `restart: always`.
- **Local images only.** `pull_policy: build` stops Compose from pulling an image with the same name from a registry. Only the Debian base image is pulled.
- **No passwords in git.** `make` generates random ones. The TLS certificate is generated when the NGINX container first starts.

### Virtual Machines vs Docker

A virtual machine emulates hardware and runs a full guest operating system with its own kernel: strong isolation, but large and slow to boot. A container is a process isolated with namespaces and cgroups that shares the host kernel: small and fast to start, with weaker isolation. Here the VM is the host and Docker runs the services inside it.

### Secrets vs Environment Variables

Environment variables are visible in `docker inspect` and `/proc/<pid>/environ` and are inherited by child processes. A secret is a file mounted under `/run/secrets/`, only in the services that list it. This project uses `.env` for settings and secrets for passwords.

### Docker Network vs Host Network

On a user-defined bridge network each container has its own network stack and reaches the others by service name; only published ports (here 443) are reachable from outside. With the host network a container uses the host's stack directly, with no network isolation and possible port clashes.

### Docker Volumes vs Bind Mounts

A named volume is a Docker object, managed with `docker volume ls`, `inspect` and `rm`. A bind mount attaches a host path directly to a container, outside Docker's volume management. The services here mount named volumes. Their `local` driver options (`type: none`, `o: bind`, `device: ...`) only choose where the data is stored: `/home/aalkhaso/data`.

## Resources

- [Docker Compose](https://docs.docker.com/compose/) and [Dockerfile best practices](https://docs.docker.com/build/building/best-practices/)
- [Docker volumes](https://docs.docker.com/engine/storage/volumes/) and [Compose secrets](https://docs.docker.com/compose/how-tos/use-secrets/)
- [NGINX HTTPS servers](https://nginx.org/en/docs/http/configuring_https_servers.html)
- [PHP-FPM configuration](https://www.php.net/manual/en/install.fpm.configuration.php)
- [MariaDB documentation](https://mariadb.com/kb/en/)
- [WP-CLI commands](https://developer.wordpress.org/cli/commands/)
- [Debian releases](https://www.debian.org/releases/)

### AI usage

AI assistants, including Claude, were used for:

- explaining Docker, Compose and infrastructure concepts;
- reviewing the Dockerfiles, the Compose file, the service configuration and the entrypoint scripts, and applying fixes to them (port settings, local image builds, pinned WP-CLI, NGINX PHP handling);
- testing the entrypoint scripts and editing `README.md`, `USER_DOC.md` and `DEV_DOC.md`.
