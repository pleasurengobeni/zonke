# syntax=docker/dockerfile:1

# Build stage: better-sqlite3 is a native module - needs a C++ toolchain to compile its
# binding. Only this stage carries that toolchain; the final image copies just the
# already-compiled node_modules across, not python3/make/g++.
# Base images are pinned by digest (Dependabot moves them): a tag can be re-pointed under us.
FROM node:24.23.0-alpine3.25@sha256:c20202e30389495313c0525dea9595a486ff2b09dda6bdf40bf95706e2498a54 AS build
WORKDIR /app
RUN apk add --no-cache python3 make g++
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build

FROM node:24.23.0-alpine3.25@sha256:c20202e30389495313c0525dea9595a486ff2b09dda6bdf40bf95706e2498a54
# Security fixes released since the base image was built; and no package managers at runtime:
# the server runs `node dist/index.js`, while npm (with its own copies of tar, cross-spawn...),
# npx, corepack and yarn only add vulnerabilities to scan and tools for an intruder.
RUN apk upgrade --no-cache \
 && rm -rf /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/corepack /opt/yarn-* \
           /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack /usr/local/bin/yarn /usr/local/bin/yarnpkg \
 && addgroup -S app && adduser -S app -G app
WORKDIR /app
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/dist ./dist
COPY package.json ./
RUN mkdir -p /data && chown -R app:app /app /data
USER app
ENV DATA_DIR=/data
ENV PORT=4000
EXPOSE 4000
HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
  CMD wget -qO- http://127.0.0.1:4000/health >/dev/null || exit 1
CMD ["node", "dist/index.js"]
