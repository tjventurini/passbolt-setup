# Passbolt Setup

This is my [Passbolt](https://www.passbolt.com/) Community Edition Docker 🐳 setup. It expects a [Traefik](https://traefik.io/) reverse proxy on the external Docker network `reverse-proxy` that terminates TLS (Let's Encrypt resolver `letsencrypt`, entrypoints `web`/`websecure`).

In production Traefik must redirect `web` to `websecure`: `docker-compose.prod.yml` sets `HTTPS=on` and `PASSBOLT_SSL_FORCE=true`, so passbolt treats every request as HTTPS (HSTS, secure cookies) although Traefik forwards it over plain HTTP inside the Docker network.

## Versions

All images are pinned to exact versions, so every upgrade shows up in `git diff`:

| Service | Image |
| --- | --- |
| Passbolt | `passbolt/passbolt:5.19.0-1-ce` |
| MariaDB | `mariadb:10.11.20` |
| Mailpit (local only) | `axllent/mailpit:v1.35.1` |

Passbolt releases are published on [GitHub](https://github.com/passbolt/passbolt_api/releases). Check the **Security** section of the release notes there; the changelog on passbolt.com does not always list it.

## Setup

Run the following to clone the repository.

```bash
git clone git@github.com:tjventurini/passbolt-setup.git
```

Now run `make init` to initialize the setup and follow the instructions from there. It creates `.env` from `.env.example` with a random `DB_PASSWORD`. Adjust `DOMAIN` and the `MAIL_*` settings in `.env` before you run `make up`, then create the first user with `make create-admin`.

`.env`, `docker-compose.yml` and everything in `backups/` are ignored by git. Never commit them: the backups contain the server's private GPG key.

## Upgrading

1. Bump the image tags in `docker-compose.local.yml` and `docker-compose.prod.yml` and read the release notes for migration notes.
2. On the server: `git pull`, then `make update`. This creates a backup, pulls the new images, recreates the containers (Passbolt runs its database migrations on start) and prints the version and the healthcheck.

## Commands

In the `Makefile` you have the following commands available. You can run them using `make <command>`.

`make init`: Copies `.env.example` to `.env` (unless `.env` already exists) and sets a random database password. It then asks if this is a production environment and links `docker-compose.prod.yml` or `docker-compose.local.yml` to `docker-compose.yml`.

`make up` and `make start`: Start the Docker Compose services in detached mode.

`make down` and `make stop`: Stop the Docker Compose services and remove the containers and networks. Volumes are kept.

`make restart`: Runs `down` and then `up`.

`make logs`: Shows the logs of the Docker Compose services.

`make tail`: Follows the logs of the Docker Compose services.

`make ps`: Shows the status of the Docker Compose services.

`make clear`: Stops the services and removes the containers, networks, **volumes** (database and keys), `docker-compose.yml` and `.env`. Run `make backup` first if you need the data.

`make login-passbolt`: Opens a bash shell in the passbolt container.

`make login-db`: Opens a MariaDB shell for the passbolt database.

`make backup`: Writes a database dump, the server's GPG key pair and the avatars to `./backups`.

`make update`: Runs `backup`, pulls the images, recreates the containers and runs `version` and `healthcheck`.

`make healthcheck`: Runs Passbolt's healthcheck.

`make version`: Prints the running Passbolt version.

`make create-admin`: Reads first name, last name and email from the command line and registers an admin user with them.

Locally, sent emails are caught by Mailpit at `http://mailpit.<DOMAIN>`.
