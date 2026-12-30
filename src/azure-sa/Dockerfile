# Stage 1: install only the packages the app needs to run
FROM node:22-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev

# Stage 2: the final image
FROM node:22-alpine
ENV NODE_ENV=production
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY package.json index.js ./
COPY public ./public

# FileVault saves its file list and temporary uploads in the current folder,
# so run it from /data, which can be kept in a volume
RUN mkdir /data && chown node:node /data
WORKDIR /data

# The pipeline sets this to the Git commit it built
ARG APP_VERSION=dev
ENV APP_VERSION=$APP_VERSION

# Don't run as root
USER node

EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s \
  CMD wget -qO /dev/null "http://127.0.0.1:${PORT:-3000}/files" || exit 1

CMD ["node", "/app/index.js"]
