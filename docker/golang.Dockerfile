############################
# STEP 0 build the pinned Worki bilingual dashboard
############################
FROM --platform=$BUILDPLATFORM node:24-alpine AS dashboard
RUN apk add --no-cache git
WORKDIR /dashboard
# Pin the exact upstream UI revision (v1.10.0) compatible with this backend.
RUN git init && git remote add origin https://github.com/aldinokemal/gowa-ui.git && \
    git fetch --depth=1 origin a569697204efb8a5c92777cb4887c36adead4051 && \
    git checkout --detach FETCH_HEAD && \
    test "$(git rev-parse HEAD)" = "a569697204efb8a5c92777cb4887c36adead4051"
COPY patches/gowa-ui-worki.patch /tmp/gowa-ui-worki.patch
RUN git apply --check /tmp/gowa-ui-worki.patch && git apply /tmp/gowa-ui-worki.patch
RUN npm ci --no-audit --no-fund && npm run build && \
    test -s dist/index.html && test "$(find dist -type f | wc -l)" -eq 1

############################
# STEP 1 build executable binary
############################
FROM golang:1.26-alpine3.23 AS builder
RUN apk add --no-cache gcc musl-dev gcompat
WORKDIR /whatsapp

# Cache dependencies — only re-downloads when go.mod/go.sum change
COPY ./src/go.mod ./src/go.sum ./
RUN go mod download

# Copy source and build
COPY ./src .
RUN go build -ldflags="-w -s" -o /app/whatsapp

#############################
## STEP 2 build a smaller image
#############################
FROM alpine:3.23
RUN apk add --no-cache ffmpeg libwebp-tools poppler-utils tzdata su-exec

# BusyBox adduser rejects uid == gid when that gid already exists as a group; use distinct ids.
# Host bind mounts (if entrypoint cannot chown): chown -R 20001:20000 storages statics
ARG APP_UID=20001
ARG APP_GID=20000
RUN addgroup -g "${APP_GID}" gowa && \
	adduser -D -u "${APP_UID}" -G gowa -h /app gowauser

ENV TZ=UTC
# Prefer the immutable dashboard built with this image over a downloaded cache.
ENV APP_UI_BUNDLED_FILE=/app/worki-ui/index.html
WORKDIR /app

# Copy compiled from builder.
COPY --from=builder /app/whatsapp /app/whatsapp
COPY --from=dashboard /dashboard/dist/index.html /app/worki-ui/index.html
COPY docker/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh && chown -R gowauser:gowa /app

# Root only for entrypoint (ownership fix on volumes); process becomes gowauser.
USER root
ENTRYPOINT ["/entrypoint.sh"]
CMD [ "rest" ]
