#!/bin/sh
# Кеш конфігурації будується під час старту: значення надходять зі змінних середовища, а не з образу
set -e
php artisan config:cache --quiet
php artisan route:cache --quiet
chown -R www-data:www-data storage bootstrap/cache
exec "$@"
