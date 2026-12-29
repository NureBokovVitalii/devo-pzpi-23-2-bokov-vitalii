#!/usr/bin/env bash
# Встановлення LAMP (MySQL 8.4 + Apache2 + PHP 7.3) та OpenCart 3.0.3.8 на Debian 12 (bookworm).
# Скрипт зведено з команд, які виконувались покроково у ВМ (див. commands-listing.txt).
# Запуск: sudo bash install_opencart.sh
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
PW='Lv-2026DevOps'
MYSQL_APT_CONFIG='mysql-apt-config_0.8.40-1_all.deb'
OC_VER='3.0.3.8'

# Крок 1. Підготовка системи
apt update && apt upgrade -y
apt install -y lsb-release ca-certificates apt-transport-https \
               software-properties-common gnupg2 zlib1g unzip curl wget
mkdir -p ~/opencart_install && cd ~/opencart_install

# Крок 2. MySQL Server з репозиторію MySQL APT
wget -c -nv "https://dev.mysql.com/get/${MYSQL_APT_CONFIG}"
echo 'mysql-apt-config mysql-apt-config/select-server select mysql-8.4-lts' | debconf-set-selections
dpkg -i "${MYSQL_APT_CONFIG}"
apt update
debconf-set-selections <<SEL
mysql-community-server mysql-community-server/root-pass password ${PW}
mysql-community-server mysql-community-server/re-root-pass password ${PW}
SEL
apt install -y mysql-server
# PHP 7.3 не підтримує caching_sha2_password -> вмикаємо mysql_native_password
grep -q 'mysql_native_password' /etc/mysql/mysql.conf.d/mysqld.cnf || \
    echo 'mysql_native_password=ON' >> /etc/mysql/mysql.conf.d/mysqld.cnf
systemctl enable mysql.service
systemctl restart mysql.service
mysql_secure_installation -u root --password="${PW}" --use-default
mysql -u root --password="${PW}" <<SQL_CODE
CREATE USER '${PW}'@'localhost' IDENTIFIED WITH mysql_native_password BY '${PW}';
GRANT ALL PRIVILEGES ON *.* TO '${PW}'@'localhost';
CREATE USER '${PW}'@'%' IDENTIFIED WITH mysql_native_password BY '${PW}';
GRANT ALL PRIVILEGES ON *.* TO '${PW}'@'%';
CREATE DATABASE opencart CHARACTER SET utf8 COLLATE utf8_bin;
SHOW DATABASES;
SQL_CODE

# Крок 3. Apache2
apt-get install -y apache2 apache2-utils
systemctl enable apache2
date_label="$(date +%y%m%d%H%M)"
cp /etc/apache2/apache2.conf "/etc/apache2/apache2.conf-${date_label}"
sed -i 's/AllowOverride None/AllowOverride All/g' /etc/apache2/apache2.conf
systemctl restart apache2

# Крок 4. PHP 7.3 з репозиторію packages.sury.org
curl -sSLo /usr/share/keyrings/deb.sury.org-php.gpg https://packages.sury.org/php/apt.gpg
echo "deb [signed-by=/usr/share/keyrings/deb.sury.org-php.gpg] https://packages.sury.org/php/ $(lsb_release -sc) main" \
    > /etc/apt/sources.list.d/php.list
apt update
apt install -y php7.3 php7.3-common php7.3-cli
apt install -y php7.3-fpm php7.3-opcache php7.3-gd php7.3-mysql php7.3-curl php7.3-intl \
    php7.3-xsl php7.3-mbstring php7.3-zip php7.3-bcmath php7.3-soap php7.3-ldap \
    php7.3-odbc php-pear php7.3-xml php7.3-xmlrpc php7.3-snmp php7.3-mcrypt \
    libapache2-mod-php7.3
a2enmod proxy_fcgi setenvif
a2enconf php7.3-fpm
systemctl restart apache2

# Крок 5. OpenCart
cd ~/opencart_install
wget -c -nv "https://github.com/opencart/opencart/releases/download/${OC_VER}/opencart-${OC_VER}.zip"
unzip -q -o "opencart-${OC_VER}.zip"
mv upload /var/www/html/opencart
cd /var/www/html/opencart/
cp config-dist.php config.php
cp ./admin/config-dist.php ./admin/config.php
chown -R www-data:www-data /var/www/html/opencart
chmod -R 755 /var/www/html/opencart
apt autoremove -y

ip address | grep 'inet '
echo "Відкрийте http://<IP>/opencart/install/index.php, пройдіть майстер, потім виконайте:"
echo "  rm -rf /var/www/html/opencart/install"
