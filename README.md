# Fashion

A fashion storefront monorepo.

```
apps/api/          NestJS API (Prisma 8 + PostgreSQL)
apps/web/          React + Vite storefront
packages/shared/   Zod schemas shared by the API and web app
seed/              CSV data for the database
```

There are three ways to run it:

1. [Docker, local development](#1-docker-local-development): hot reload.
2. [Docker, production build](#2-docker-production-build)
3. [Without Docker](#3-without-docker)

Run all commands from the repo root.

## 1. Docker, local development

Start:

```bash
docker compose --profile dev up --watch
```

Compose builds the images the first time and reuses them after that.

Stop with `Ctrl+C`, or `docker compose --profile dev stop`. Your database is kept.

You only need to rebuild after changing dependencies (`package.json` or `pnpm-lock.yaml`). While `--watch` is running, Compose rebuilds automatically when those files change. To rebuild yourself, add `--build` to the start command. Code changes under `src` sync without a rebuild.

On first setup, in a second terminal, load the sample brands and products:

```bash
docker compose exec api-dev pnpm --filter @fashion/api db:seed
```

| What | URL |
|---|---|
| Web app | http://localhost:5173 |
| API | http://localhost:3000/api |
| API docs (Swagger) | http://localhost:3000/api/docs |

Logs: `docker compose logs -f api-dev web-dev`

Files sync from your machine to the container, not back.

## 2. Docker, production build

```bash
cp .env.example .env     # then set JWT_SECRET
docker compose --profile prod up --build -d
```

To load the sample data:

```bash
docker compose run --rm migrate pnpm --filter @fashion/api db:seed
```

| What | URL |
|---|---|
| Web app | http://localhost:8080 |
| API | http://localhost:3000/api |
| API docs (Swagger) | http://localhost:8080/api/docs |

Logs: `docker compose logs -f api web`

After changing code:

```bash
docker compose --profile prod up --build -d
docker compose restart web
```

> **Before deploying to a server:** this setup changes the schema directly with `db:update`, has no HTTPS, and exposes the API port and API docs.

## Stopping Docker

```bash
docker compose --profile "*" stop       # stop; containers and data are kept
docker compose --profile "*" down       # remove containers; data is kept
docker compose --profile "*" down -v    # remove containers and DELETE the database
```

The database is stored in the `db-data` volume, so only `down -v` deletes it.

Both Docker setups use the same ports and database, so stop one before starting the other.

## 3. Without Docker

Install these however you like:

- Node.js 22+
- pnpm 12.18
- PostgreSQL 15+, with an empty database

Install dependencies and create the env files:

```bash
pnpm install
cp apps/api/.env.example apps/api/.env
cp apps/web/.env.example apps/web/.env
```

In `apps/api/.env`:

| Variable | Required | Description |
|---|---|---|
| `DATABASE_URL` | yes | `postgresql://user:password@localhost:5432/dbname` |
| `JWT_SECRET` | yes | Generate with `openssl rand -base64 32` |
| `PORT` | no | API port, default `3000` |
| `CORS_ORIGIN` | no | Allowed browser origins, default `http://localhost:5173` |

`apps/web/.env` holds `VITE_BRAND`, the brand name shown in the UI.

Create the tables, load the data and start:

```bash
pnpm --filter @fashion/api db:update
pnpm --filter @fashion/api db:seed
pnpm dev
```

The web app runs at http://localhost:5173 and the API at http://localhost:3000/api.

For a production build, run `pnpm build`, then `pnpm --filter @fashion/api prod`. Serve `apps/web/dist` with any static file server that falls back to `index.html` and forwards `/api` to the API.

## Changing the database schema

Edit [`contract.prisma`](apps/api/src/prisma/contract.prisma), then run:

```bash
pnpm --filter @fashion/api contract:emit
pnpm --filter @fashion/api db:update
```

With Docker development, run `contract:emit` on your machine, then `docker compose exec api-dev pnpm --filter @fashion/api db:update`.

## Other commands

| Command | What it does |
|---|---|
| `pnpm lint` | Lint all packages |
| `pnpm test` | Unit tests |
| `pnpm test:e2e` | API end-to-end tests |
| `pnpm format` | Format the code |

## Troubleshooting

- **Port already in use:** stop whatever is using it, or change the port in `compose.yaml`.
- **Outdated types from `@fashion/shared`:** run `pnpm --filter @fashion/shared build`, then restart the TypeScript server in your editor.
- **`db:update` fails with `MIGRATION.SCHEMA_VERIFY_FAILED`:** fix `contract.prisma`, run `contract:emit`, then `db:update` again. Don't drop the database.
