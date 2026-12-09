include srcs/.env

COMPOSE = docker compose -f srcs/docker-compose.yml --env-file srcs/.env
SECRETS = db_root_password db_password wp_admin_password wp_user_password

all: up

up: secrets
	@mkdir -p $(DATA_DIR)/mariadb $(DATA_DIR)/wordpress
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

# creates a random password file for every secret that does not exist yet
secrets:
	@mkdir -p secrets
	@for s in $(SECRETS); do \
	    [ -f secrets/$$s.txt ] || openssl rand -hex 16 > secrets/$$s.txt; \
	done
	@chmod 600 secrets/*.txt

# one-time helper: point the domain to this machine
hosts:
	@grep -q "$(DOMAIN_NAME)" /etc/hosts \
	    || echo "127.0.0.1 $(DOMAIN_NAME)" | sudo tee -a /etc/hosts > /dev/null

# containers + network + images (data is kept)
clean:
	@$(COMPOSE) down --rmi all

# everything, including the volumes and the data on the host
fclean:
	@$(COMPOSE) down --volumes --rmi all
	@sudo rm -rf $(DATA_DIR)/mariadb $(DATA_DIR)/wordpress

re: fclean all

.PHONY: all up down start stop ps logs secrets hosts clean fclean re
