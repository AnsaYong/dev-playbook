# syntax=docker/dockerfile:1
# Build context is the repo root (see compose.yml) so nginx config can be copied in.
FROM node:22-alpine AS build
WORKDIR /src
COPY frontend/package*.json ./
RUN if [ -f package-lock.json ]; then npm ci; else npm install; fi
COPY frontend/ .
RUN npm run build

FROM nginx:1.27-alpine AS prod
COPY nginx/default.conf /etc/nginx/conf.d/default.conf
COPY nginx/snippets /etc/nginx/snippets
COPY --from=build /src/dist /usr/share/nginx/html
HEALTHCHECK --interval=30s --timeout=5s --retries=3 --start-period=180s \
  CMD wget -qO- http://127.0.0.1/nginx-health || exit 1
