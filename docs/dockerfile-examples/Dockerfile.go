# ─────────────────────────────────────────────────────────────────────────────
# Dockerfile example – Go application (multi-stage build)
#
# Stage 1 (builder) → compiles the binary with the full Go toolchain
# Stage 2 (runtime) → runs only the compiled binary on a minimal base image
#
# The final image contains NO Go toolchain, source code, or build cache.
# ─────────────────────────────────────────────────────────────────────────────

# ── Stage 1: Builder ─────────────────────────────────────────────────────────
FROM golang:1.24-alpine AS builder

ARG BUILD_DATE
ARG VCS_REF
ARG VERSION

WORKDIR /app

# Download dependencies first (cached layer — only re-runs when go.mod/go.sum change)
COPY go.mod go.sum ./
RUN go mod download

# Copy the rest of the source and build a statically linked binary
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -o server .

# ── Stage 2: Runtime ─────────────────────────────────────────────────────────
# 'scratch' is an empty base image — produces the smallest possible image.
# Switch to 'alpine:3.21' if you need a shell or CA certificates.
FROM scratch AS runtime

LABEL org.opencontainers.image.created="${BUILD_DATE}" \
      org.opencontainers.image.revision="${VCS_REF}" \
      org.opencontainers.image.version="${VERSION}"

# Copy CA certificates from the builder so HTTPS calls work at runtime
COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/

# Copy only the compiled binary
COPY --from=builder /app/server /server

EXPOSE 8080

ENTRYPOINT ["/server"]
