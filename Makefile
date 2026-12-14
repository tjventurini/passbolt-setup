.PHONY: init up start down stop restart logs tail ps clear login-passbolt login-db backup update healthcheck version create-admin

init:
	@if [ -f .env ]; then echo ".env already exists, leaving it untouched"; else cp .env.example .env && sed -i "s|^DB_PASSWORD=.*|DB_PASSWORD=\"$$(openssl rand -hex 24)\"|" .env && echo "Created .env with a random DB_PASSWORD"; fi
	@echo "Is this a production environment? [y/N]" && read ans && if [ "$$ans" = "y" ]; then ln -sfn docker-compose.prod.yml docker-compose.yml; else ln -sfn docker-compose.local.yml docker-compose.yml; fi

up:
	@docker compose up -d
start: up

down:
	@docker compose down --remove-orphans
stop: down

restart: down up

logs:
	@docker compose logs
tail:
	@docker compose logs -f

ps:
	@docker compose ps

clear:
	@docker compose down --remove-orphans --volumes
	@rm docker-compose.yml
	@rm .env

login-passbolt:
	@docker compose exec passbolt bash

login-db:
	@docker compose exec db bash -c 'MYSQL_PWD="$${MYSQL_PASSWORD}" mariadb -u"$${MYSQL_USER}" "$${MYSQL_DATABASE}"'

backup:
	@echo "⏳ 💾 Create backup ./backups/backup_$$(date '+%Y-%m-%d').sql"
	@docker compose exec -T db bash -c 'MYSQL_PWD="$${MYSQL_PASSWORD}" mariadb-dump --single-transaction -u"$${MYSQL_USER}" "$${MYSQL_DATABASE}"' > ./backups/backup_$$(date '+%Y-%m-%d').sql
	@docker compose cp passbolt:/etc/passbolt/gpg/serverkey_private.asc ./backups/serverkey_private.asc
	@docker compose cp passbolt:/etc/passbolt/gpg/serverkey.asc ./backups/serverkey.asc
	@docker compose exec -T passbolt tar cfzp - -C /usr/share/php/passbolt/ webroot/img/avatar > ./backups/passbolt-avatars_$$(date '+%Y-%m-%d').tar.gz
	@echo "✅ 💾 ./backups/backup_$$(date '+%Y-%m-%d').sql"

update: backup
	@docker compose pull
	@docker compose up -d
	@echo "⏳ Waiting for passbolt to finish migrations ..." && sleep 30
	@$(MAKE) --no-print-directory version healthcheck

healthcheck:
	@docker compose exec passbolt su -s /bin/bash -c "source /etc/environment; /usr/share/php/passbolt/bin/cake passbolt healthcheck" www-data

version:
	@docker compose exec passbolt su -s /bin/bash -c "source /etc/environment; /usr/share/php/passbolt/bin/cake passbolt version" www-data

create-admin:
	@echo "Firstname:" && read firstname && echo "Lastname:" && read lastname && echo "E-Mail:" && read email && docker compose exec passbolt su -s /bin/bash -c "source /etc/environment; /usr/share/php/passbolt/bin/cake passbolt register_user -u '$$email' -f '$$firstname' -l '$$lastname' -r admin" www-data
