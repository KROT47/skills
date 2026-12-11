# MONOREPO ARCHITECTURE

```text
<monorepo>/
  apps/                                # applications developed in this monorepo
    app/                               # example: client application
    admin/                             # example: admin panel
    api/                               # example: backend API
  services/                            # third-party services added as needed
    <service-name>/                    # files for a third-party service
  deploy/                              # development, production, and staging launch/deployment configuration
    docker-compose.yml                 # base Docker Compose configuration
    docker-compose.dev.yml             # development extension of the base configuration
    docker-compose.prod.yml            # production extension of the base configuration
    docker-compose.staging.yml         # staging extension of the base configuration
    .env.docker.common                 # tracked template shared by all environments
    .env.docker.common.local           # local copy of the common template
    .env.docker.development            # tracked development template
    .env.docker.development.local      # local copy of the development template
    .env.docker.production             # tracked production template
    .env.docker.production.local       # local copy of the production template
    .env.docker.staging                # tracked staging template
    .env.docker.staging.local          # local copy of the staging template
    base/                              # base service image
      Dockerfile
      docker-entrypoint.sh
      docker-entrypoint-srv.sh
  scripts/
    deploy/
      compose.sh                      # `docker compose` command with resolved environment variables using NODE_ENV from .env.docker.local
      recreate.sh                     # `compose.sh up -d --force-recreate --build` with extra args passed through
  .env.docker                         # contains NODE_ENV which defines current environment (development, production, staging)
  .env.docker.local                   # local copy of the .env.docker file (here you set NODE_ENV)
```

- The application names above are examples. Create only the applications and services the project needs.
- Every launch or build combines the base Compose file with the selected environment's extension and uses both the common local env file and that environment's local env file.
- Tracked env templates hold setting names and non-sensitive defaults only.
- `.local` env files are git-ignored and user-managed. Do not read, print, or edit them.
