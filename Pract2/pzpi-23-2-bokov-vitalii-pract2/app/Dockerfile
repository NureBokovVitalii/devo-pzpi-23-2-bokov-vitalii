# Один образ = код + залежності + статика. Той самий образ проходить Staging і Production.
FROM composer:2 AS vendor
WORKDIR /app
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-scripts --no-autoloader --prefer-dist --no-interaction --ignore-platform-reqs
COPY . .
# без --no-scripts: package:discover будує перелік пакетів без dev-залежностей
RUN composer dump-autoload --no-dev --optimize

FROM node:22-alpine AS assets
WORKDIR /app
COPY package*.json vite.config.js ./
RUN npm install --no-audit --no-fund
COPY resources ./resources
RUN npm run build

FROM php:8.4-fpm-alpine
RUN apk add --no-cache nginx supervisor libpq \
 && apk add --no-cache --virtual .build $PHPIZE_DEPS postgresql-dev \
 && docker-php-ext-install -j"$(nproc)" pdo_pgsql opcache pcntl \
 && pecl install redis && docker-php-ext-enable redis \
 && apk del .build && rm -rf /tmp/pear
WORKDIR /var/www/shop
COPY --chown=www-data:www-data --from=vendor /app ./
COPY --chown=www-data:www-data --from=assets /app/public/build ./public/build
COPY docker/nginx.conf /etc/nginx/nginx.conf
COPY docker/supervisord.conf /etc/supervisord.conf
COPY docker/entrypoint.sh /usr/local/bin/entrypoint
RUN chmod +x /usr/local/bin/entrypoint
ARG APP_VERSION=dev
ENV APP_VERSION=$APP_VERSION
EXPOSE 8080
ENTRYPOINT ["entrypoint"]
CMD ["supervisord", "-c", "/etc/supervisord.conf"]
