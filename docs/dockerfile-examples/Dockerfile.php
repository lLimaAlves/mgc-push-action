# ─────────────────────────────────────────────────────────────────────────────
# Dockerfile example – PHP application (multi-stage build)
#
# Stage 1 (builder) → installs Composer dependencies
# Stage 2 (runtime) → runs PHP-FPM with only production files
#
# Designed for a typical Laravel / Symfony / plain PHP app.
# Pair with an nginx container in production (nginx → PHP-FPM via FastCGI).
# ─────────────────────────────────────────────────────────────────────────────

# ── Stage 1: Builder ─────────────────────────────────────────────────────────
FROM composer:2 AS builder

WORKDIR /app

# Install dependencies without dev packages and optimise the autoloader
COPY composer.json composer.lock ./
RUN composer install \
      --no-dev \
      --optimize-autoloader \
      --no-interaction \
      --prefer-dist

# Copy the rest of the application
COPY . .

# ── Stage 2: Runtime ─────────────────────────────────────────────────────────
FROM php:8.3-fpm-alpine AS runtime

ARG BUILD_DATE
ARG VCS_REF
ARG VERSION

LABEL org.opencontainers.image.created="${BUILD_DATE}" \
      org.opencontainers.image.revision="${VCS_REF}" \
      org.opencontainers.image.version="${VERSION}"

# Install commonly needed PHP extensions
# Add or remove extensions to match your application's requirements
RUN docker-php-ext-install pdo pdo_mysql opcache

# Run as a non-root user for security
RUN addgroup -S appgroup && adduser -S appuser -G appgroup
USER appuser

WORKDIR /var/www/html

# Copy only the application files from the builder (no Composer, no dev deps)
COPY --from=builder --chown=appuser:appgroup /app ./

EXPOSE 9000

CMD ["php-fpm"]
