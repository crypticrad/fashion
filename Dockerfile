# One Dockerfile for the whole monorepo. Build from the repo root and pick a
# target: `api`, `web` or `build` (has dev tools, used for db update and seed).

FROM node:22-slim AS base
RUN npm install -g pnpm@12.18.0
WORKDIR /app


# Manifests only, so dependency layers are reused until a dependency changes.
FROM base AS manifests
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml turbo.json ./
COPY apps/api/package.json apps/api/
COPY apps/web/package.json apps/web/
COPY packages/shared/package.json packages/shared/


# Development with hot reload, used by the `dev` Compose profile.
FROM manifests AS dev
# `nest start --watch` needs `ps` to restart the app.
RUN apt-get update && apt-get install -y --no-install-recommends procps && rm -rf /var/lib/apt/lists/*
RUN pnpm install --frozen-lockfile
COPY . .


FROM manifests AS build
RUN pnpm install --frozen-lockfile
COPY . .
# Vite inlines VITE_* variables at build time.
ARG VITE_BRAND=SHOP.CO
ENV VITE_BRAND=$VITE_BRAND
RUN pnpm build


FROM manifests AS api-deps
RUN pnpm install --frozen-lockfile --prod --filter "@fashion/api..."


FROM node:22-slim AS api
ENV NODE_ENV=production
WORKDIR /app
COPY --from=api-deps /app ./
COPY --from=build /app/packages/shared/dist packages/shared/dist
COPY --from=build /app/apps/api/dist apps/api/dist
WORKDIR /app/apps/api
USER node
EXPOSE 3000
CMD ["node", "dist/main.js"]


FROM nginx:1.28-alpine AS web
COPY apps/web/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/apps/web/dist /usr/share/nginx/html
EXPOSE 80
