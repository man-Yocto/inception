*This project has been created as part of the 42 curriculum by aalkhaso.*

# Inception

## Description

Inception builds a small web infrastructure with Docker Compose inside a virtual machine. Every service runs in its own container, built from its own Dockerfile on top of Debian 12 "bookworm" (the penultimate stable Debian release; Debian 13 "trixie" is the current stable one).

| Service | What it does |
|---|---|
| `nginx` | The only entry point: HTTPS on port 443, TLS 1.2 / 1.3 only |
| `wordpress` | WordPress served by php-fpm (no web server inside) |
| `mariadb` | The WordPress database (no web server inside) |

Two Docker named volumes hold the database and the website files; their data ends up in `/home/aalkhaso/data` on the host. One Docker network connects the containers. Passwords are Docker secrets, while the other settings live in `srcs/.env`.

## Instructions

### Requirements

A Linux VM with Docker Engine, the Docker Compose plugin, `make`, `openssl` and `sudo`. Your user must be allowed to run Docker.

### Installation and startup

```sh
make hosts     # Once: maps aalkhaso.42.fr to 127.0.0.1 in /etc/hosts
make           # Creates secrets (first run), builds images and starts everything
```

Then open:

`https://aalkhaso.42.fr`

Accept the browser warning because the certificate is self-signed.

The first start downloads and installs WordPress, so startup time depends on network speed.

### Available Makefile commands

| Command | Description |
|---|---|
| `make` | Build and start the infrastructure |
| `make hosts` | Configure the local hostname |
| `make start` | Start the services |
| `make stop` | Stop the services |
| `make down` | Stop and remove containers |
| `make ps` | Display container status |
| `make logs` | Display service logs |
| `make clean` | Clean up containers and images |
| `make fclean` | Perform a full cleanup |
| `make re` | Rebuild and restart the infrastructure |

For more details, see [USER_DOC.md](USER_DOC.md) and [DEV_DOC.md](DEV_DOC.md).

## Project description

### Docker and the sources of the project

```text
Makefile                      Entry point: builds and starts everything through Docker Compose
secrets/                      Passwords, one file each (created by make, ignored by git)
srcs/
├── .env                      Non-secret settings (domain, usernames, data path)
├── docker-compose.yml        Services, volumes, network, secrets
└── requirements/
    ├── mariadb/              Dockerfile, conf/50-server.cnf, tools/init.sh
    ├── wordpress/            Dockerfile, conf/www.conf, tools/setup.sh
    └── nginx/                Dockerfile, conf/nginx.conf, tools/entry.sh
```

### Main design choices

- **One process per container, in the foreground.** Each entrypoint script finishes with `exec`, so `mariadbd`, `php-fpm8.2 -F` and `nginx -g "daemon off;"` run as PID 1 and receive stop signals directly. No `tail -f`, `sleep infinity` or similar tricks.
- **Initialisation runs only once.** MariaDB creates its database and users on the first start of a volume (a flag file marks it as done). WordPress downloads, configures and installs itself only if that was not done before, so restarts are safe.
- **No secrets in the repository.** `make` creates random passwords in `secrets/`, which is ignored by Git. The TLS certificate is generated when the NGINX container starts for the first time.
- **Restart policy.** All containers use `restart: always`.

### Virtual Machines vs Docker

A virtual machine emulates hardware and runs a complete guest operating system with its own kernel: strong isolation, but heavy (gigabytes, slow to boot).

A container is an isolated process (namespaces and cgroups) that shares the kernel of the host: small, starts in seconds, but the isolation is weaker and the kernel is the host's.

In this project, the VM is the host machine and Docker runs the services on it.

### Secrets vs Environment Variables

Environment variables are simple, but they show up in `docker inspect`, in `/proc/<pid>/environ` and can easily leak into logs or child processes.

A Docker secret is mounted as a file under `/run/secrets/` and is only given to the services that list it.

Here, `.env` holds non-confidential settings (domain name, usernames), while passwords are stored as secrets.

### Docker Network vs Host Network

On a user-defined bridge network, every container has its own network namespace and IP. Containers reach each other by service name (`mariadb`, `wordpress`), and only published ports are reachable from outside (here only 443).

With the host network, the container shares the network stack of the host: no isolation, port clashes and everything exposed.

That is why `network: host` is not used.

### Docker Volumes vs Bind Mounts

A named volume is created and managed by Docker (`docker volume ls`, `docker volume inspect`, `docker volume rm`) and does not depend on a path inside the container's build context.

A bind mount maps a host path directly and depends on the host's directory layout and permissions.

This project uses named volumes configured with the `local` driver options (`type: none`, `o: bind`, `device: /home/aalkhaso/data/...`) so that Docker still manages them as volumes while their data sits in a known folder on the host.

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

### AI Usage

AI tools were used as development assistance throughout this project for:

- Understanding Docker, Docker Compose and infrastructure concepts.
- Reviewing configuration files and Dockerfiles.
- Reviewing project documentation and clarifying technical explanations.
