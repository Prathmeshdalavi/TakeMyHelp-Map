# Build from the repository root: docker build -f apps/web/Dockerfile .
FROM node:22-alpine AS build
WORKDIR /app
RUN npm install -g pnpm@10.34.10
COPY . .
RUN pnpm install --frozen-lockfile

# Both values are public once built into the bundle; the key is protected by its restrictions.
# Never pass the server key here. The build fails if a required value is missing or a placeholder.
# MAPS_CI_BUILD is for CI's credential-free check only; never set it for a deployable image.
ARG VITE_GOOGLE_MAPS_BROWSER_KEY
ARG VITE_GOOGLE_MAPS_MAP_ID
ARG MAPS_CI_BUILD
RUN pnpm --filter @takemyhelp/maps-web build

FROM nginx:1.30-alpine
COPY apps/web/deploy/nginx.conf /etc/nginx/conf.d/default.conf
# The base image ships a welcome page; only the remote's files may be in the web root.
RUN rm -rf /usr/share/nginx/html/*
COPY --from=build /app/apps/web/dist /usr/share/nginx/html
# Empty for a real build. A CI validation image is marked, and check-image.sh refuses it for release.
ARG MAPS_CI_BUILD
LABEL com.takemyhelp.maps.ci-build="${MAPS_CI_BUILD}"
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=3s CMD wget -q -O /dev/null http://127.0.0.1/healthz || exit 1
