# ─────────────────────────────────────────────────────────────────────────────
# Example Dockerfile – Node.js application (multi-stage build)
#
# Multi-stage builds keep the final image small:
#   Stage 1 (builder) → installs dependencies and compiles code
#   Stage 2 (runtime) → copies only the compiled artifact, no dev tools
#
# Replace the Node.js base image / commands with whatever your app needs.
# ─────────────────────────────────────────────────────────────────────────────

# ── Stage 1: Builder ─────────────────────────────────────────────────────────
FROM node:20-alpine AS builder

# Good-practice labels (populated by the CI workflow via --build-arg)
ARG BUILD_DATE
ARG VCS_REF
ARG VERSION

LABEL org.opencontainers.image.created="${BUILD_DATE}" \
      org.opencontainers.image.revision="${VCS_REF}" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.title="my-app" \
      org.opencontainers.image.description="Example application for Magalu Cloud Registry tutorial"

WORKDIR /app

# Copy dependency manifests first (layer cache — only re-runs npm install when
# package files change, not on every code change)
COPY app/package*.json ./

RUN npm ci --omit=dev

# Copy the rest of the application source
COPY app/ .

# ── Stage 2: Runtime ─────────────────────────────────────────────────────────
FROM node:20-alpine AS runtime

# Run as a non-root user for security
RUN addgroup -S appgroup && adduser -S appuser -G appgroup

WORKDIR /app

# Copy only what is needed from the builder stage
COPY --from=builder --chown=appuser:appgroup /app ./

USER appuser

# Document which port the app listens on (does NOT publish it automatically)
EXPOSE 3000

# Healthcheck – Docker / Kubernetes will use this to know if the container is alive
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD wget -qO- http://localhost:3000/health || exit 1

# Start the application
CMD ["node", "server.js"]
