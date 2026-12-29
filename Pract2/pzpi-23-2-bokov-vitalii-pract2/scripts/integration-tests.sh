#!/usr/bin/env bash
# Інтеграційні тести проти розгорнутого середовища: integration-tests.sh <URL> <очікувана версія>
set -euo pipefail
url=$1; version=$2; failed=0

check() { # check <назва> <команда...>
  local name=$1; shift
  if "$@" > /dev/null; then echo "PASS $name"; else echo "FAIL $name"; failed=1; fi
}
code() { [ "$(curl -s -o /dev/null -w '%{http_code}' "${@:2}")" = "$1" ]; }

check "liveness відповідає 200"             code 200 "$url/health/live"
check "PostgreSQL і Redis доступні"         code 200 "$url/health/ready"
check "розгорнуто очікувану версію"         grep -q "\"version\":\"$version\"" <(curl -s "$url/health/ready")
check "каталог повертає товари"             grep -q '"items":\[{' <(curl -s "$url/catalog")
check "замовлення створюється (201)"        code 201 -X POST -d 'email=test@example.com' "$url/orders"
check "невідома адреса повертає 404"        code 404 "$url/no-such-page"
exit "$failed"
