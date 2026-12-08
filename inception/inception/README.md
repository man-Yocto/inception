*This project has been created as part of the 42 curriculum by aalkhaso.*

# Inception

## Description

Inception builds a small web infrastructure with Docker Compose inside a virtual machine. Every service runs in its own container, built from its own Dockerfile on top of Debian 12 "bookworm" (the penultimate stable Debian release; Debian 13 "trixie" is the current stable one).

| Service | What it does |
|---|---|
| `nginx` | The only entry point: HTTPS on port 443, TLS 1.2 / 1.3 only |
| `wordpress` | WordPress served by php-fpm (no web server inside) |
| `mariadb` | The WordPress database (no web server inside) |

Two Docker named volumes hold the database and the website files; their data ends up in `/home/aalkhaso/data` on the host. One Docker network connects the containers. Passwords are Docker secrets, the other settings live in `srcs/.env`.

## Instructions

Requirements: a Linux VM with Docker Engine, the Docker Compose plugin, `make`, `openssl` and `sudo`. Your user must be allowed to run `docker`.

```sh
make hosts     # once: maps aalkhaso.42.fr to 127.0.0.1 in /etc/hosts
make           # creates the secrets (first run), builds the images, starts everything
```

Then open `https://aalkhaso.42.fr` and accept the browser warning (the certificate is self-signed). The first start downloads and installs WordPress, so startup time depends on network speed.

Other targets: `make stop`, `make start`, `make down`, `make ps`, `make logs`, `make clean`, `make fclean`, `make re`.
More details: [USER_DOC.md](USER_DOC.md) and [DEV_DOC.md](DEV_DOC.md).

## Project description

### Docker and the sources of the project

```
Makefile                      entry point: builds and starts everything through docker compose
secrets/                      passwords, one file each (created by make, ignored by git)
srcs/
├── .env                      non-secret settings (domain, usernames, data path)
├── docker-compose.yml        services, volumes, network, secrets
└── requirements/
    ├── mariadb/              Dockerfile, conf/50-server.cnf, tools/init.sh
    ├── wordpress/            Dockerfile, conf/www.conf, tools/setup.sh
    └── nginx/                Dockerfile, conf/nginx.conf, tools/entry.sh
```

### Main design choices

- **One process per container, in the foreground.** Each entrypoint script finishes with `exec`, so `mariadbd`, `php-fpm8.2 -F` and `nginx -g "daemon off;"` run as PID 1 and receive the stop signals directly. No `tail -f`, `sleep infinity` or similar tricks.
- **Initialisation runs only once.** MariaDB creates its database and users on the first start of a volume (a flag file marks it as done). WordPress downloads, configures and installs itself only if that was not done before, so restarts are safe.
- **No secrets in the repository.** `make` creates random passwords in `secrets/`, which is ignored by git. The TLS certificate is generated when the nginx container starts for the first time.
- **Restart policy.** All containers use `restart: always`.

### Virtual Machines vs Docker

A virtual machine emulates hardware and runs a complete guest operating system with its own kernel: strong isolation, but heavy (gigabytes, slow to boot). A container is an isolated process (namespaces and cgroups) that shares the kernel of the host: small, starts in seconds, but the isolation is weaker and the kernel is the host's. In this project the VM is the host machine and Docker runs the services on it.

### Secrets vs Environment Variables

Environment variables are simple, but they show up in `docker inspect`, in `/proc/<pid>/environ` and easily leak into logs or child processes. A Docker secret is mounted as a file under `/run/secrets/` and is only given to the services that list it. Here, `.env` holds non-confidential settings (domain name, usernames) and the passwords are secrets.

### Docker Network vs Host Network

On a user-defined bridge network every container has its own network namespace and IP, containers reach each other by service name (`mariadb`, `wordpress`), and only published ports are reachable from outside (here only 443). With the host network the container shares the network stack of the host: no isolation, port clashes and everything exposed. That is why `network: host` is forbidden.

### Docker Volumes vs Bind Mounts

A named volume is created and managed by Docker (`docker volume ls / inspect / rm`) and does not depend on a path inside the container's build context. A bind mount maps a host path directly and depends on the host's directory layout and permissions. This project uses named volumes, configured with the `local` driver options (`type: none`, `o: bind`, `device: /home/aalkhaso/data/...`) so that Docker still manages them as volumes while their data sits in a known folder on the host.

## Resources

- [Docker Compose documentation](https://docs.docker.com/compose/)
- [Dockerfile best practices](https://docs.docker.com/build/building/best-practices/)
- [Docker volume documentation](https://docs.docker.com/engine/storage/volumes/)
- [Docker Compose secrets](https://docs.docker.com/compose/how-tos/use-secrets/)
- [NGINX HTTPS configuration](https://nginx.org/en/docs/http/configuring_https_servers.html)
- [PHP-FPM documentation](https://www.php.net/manual/en/install.fpm.configuration.php)
- [MariaDB knowledge base](https://mariadb.com/kb/en/)
- [WP-CLI command reference](https://developer.wordpress.org/cli/commands/)
- [Debian releases](https://www.debian.org/releases/)

### Use of AI

AI assisted with drafting Docker configuration, shell scripts and documentation, and with reviewing MariaDB initialization, WordPress account setup and the Docker Compose configuration.

Codex reviewed the archived project, updated the setup, credential-handling, and persistence instructions, and changed MariaDB initialization to run synchronously in bootstrap mode. Codex also ran the stack and checked HTTPS, account roles, database access, and volume persistence.
