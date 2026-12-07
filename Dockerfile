# syntax=docker/dockerfile:1

# Stage 1: build the static bundle.
# Base images are pinned by digest (Dependabot moves them): a tag can be re-pointed under us.
FROM node:24.23.0-alpine3.25@sha256:c20202e30389495313c0525dea9595a486ff2b09dda6bdf40bf95706e2498a54 AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build

# Stage 2: serve it from an already-hardened, non-root nginx image - no manual user/chown
# work needed, nginx-unprivileged listens on 8080 as uid 101 out of the box.
# Mainline: the stable tag's nginx lagged a security release behind (1.30.6 on 2026-12-07).
FROM nginxinc/nginx-unprivileged:1.31.7-alpine3.24@sha256:b5047b9b76845eac124358373c6852377c52e4b05834a47647e955dd91cb8f1e
# Security fixes released since the base image was built (OpenSSL, libxml2, busybox...).
USER root
RUN apk upgrade --no-cache
USER 101
COPY services/web/nginx.container.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist /usr/share/nginx/html
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
  CMD wget -qO- http://127.0.0.1:8080/ >/dev/null || exit 1
