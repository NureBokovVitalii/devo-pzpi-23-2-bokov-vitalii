# Власний образ вебсервера Apache2 (httpd) на базі Alpine Linux
FROM alpine:3.22

LABEL maintainer="Bokov Vitalii (NURE)" \
      description="Apache2 static web server on Alpine Linux, DevOps lab 3"

ENV SERVER_NAME=localhost \
    APACHE_DOCROOT=/var/www/localhost/htdocs

# Встановлення Apache, створення каталогу для PID-файлу та налаштування в одному шарі.
# --no-cache не зберігає індекс apk в образі; rm прибирає залишки кешу, якщо вони є.
RUN apk add --no-cache apache2 && \
    mkdir -p /run/apache2 && \
    sed -i "s/^#ServerName .*/ServerName ${SERVER_NAME}/" /etc/apache2/httpd.conf && \
    echo "ErrorDocument 404 /404.html" >> /etc/apache2/httpd.conf && \
    rm -rf /var/cache/apk/* ${APACHE_DOCROOT}/index.html

# Копіювання статичного сайту
COPY public_html/ /var/www/localhost/htdocs/

EXPOSE 80

# Apache в активному режимі: процес залишається PID 1 і контейнер не завершується
CMD ["httpd", "-D", "FOREGROUND"]
