.DEFAULT_GOAL := all
include srcs/.env

# GNU Make creates the missing include and reads it before running any target.
srcs/.env:
	@cp srcs/.env.example $@

COMPOSE = docker compose -f srcs/docker-compose.yml --env-file srcs/.env
SECRETS = db_root_password db_password wp_admin_password wp_user_password

all: up

up: secrets
	@mkdir -p "$(DATA_DIR)/mariadb" "$(DATA_DIR)/wordpress"
	@$(COMPOSE) up -d --build

down:
	@$(COMPOSE) down

start:
	@$(COMPOSE) start

stop:
	@$(COMPOSE) stop

ps:
	@$(COMPOSE) ps

logs:
	@$(COMPOSE) logs -f

secrets:
	@set -eu; umask 077; mkdir -p secrets; \
	for s in $(SECRETS); do \
	    file="secrets/$$s.txt"; \
	    if [ ! -e "$$file" ]; then \
	        value=$$(openssl rand -hex 16); \
	        printf '%s\n' "$$value" > "$$file"; \
	    fi; \
	    test -s "$$file" || { echo "Empty secret: $$file" >&2; exit 1; }; \
	    chmod 600 "$$file"; \
	done

# one-time helper: point the domain to this machine
hosts:
	@grep -q "$(DOMAIN_NAME)" /etc/hosts \
	    || echo "127.0.0.1 $(DOMAIN_NAME)" | sudo tee -a /etc/hosts > /dev/null

# containers + network + images (data is kept)
clean:
	@$(COMPOSE) down --rmi all

# everything, including the volumes and the data on the host
fclean:
	@test "$(DATA_DIR)" = "/home/aalkhaso/data" || { echo "Refusing to delete a non-default data directory" >&2; exit 1; }
	@$(COMPOSE) down --volumes --rmi all
	@sudo rm -rf -- "$(DATA_DIR)/mariadb" "$(DATA_DIR)/wordpress"

re: fclean
	@$(MAKE) all

.PHONY: all up down start stop ps logs secrets hosts clean fclean re
