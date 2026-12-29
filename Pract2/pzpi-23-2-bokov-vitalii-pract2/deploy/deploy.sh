#!/usr/bin/env bash
# Blue-Green розгортання: ./deploy.sh <образ:тег>
set -Eeuo pipefail
source "$(dirname "$0")/lib.sh"

image=${1:?"використання: deploy.sh <образ:тег>"}
exec 9> .deploy.lock
flock -n 9 || { log "інше розгортання ще триває"; exit 1; }

old=$(active_color)
new=$(other_color "$old")
log "активний колір: $old, новий: $new, образ: $image"

[ "${SKIP_PULL:-0}" = 1 ] || docker pull -q "$image"
set_var NEW_IMAGE "$image"
set_var "${new^^}_IMAGE" "$image"

log "1/5 міграції (лише Expand)"
dc run --rm -T migrate

log "2/5 запуск app-$new"
dc up -d --no-deps --force-recreate "app-$new"

log "3/5 readiness і smoke-перевірка app-$new"
if ! { wait_ready "$new" && smoke "$new"; }; then
  log "app-$new не пройшов перевірку: трафік лишається на $old"
  dc logs --tail 30 "app-$new"
  dc stop "app-$new"
  exit 1
fi

log "4/5 перемикання трафіку $old -> $new"
switch_to "$new"

log "5/5 спостереження"
if ! ./observe.sh; then
  [ "$old" = none ] || ./rollback.sh
  exit 1
fi

set_var WORKER_IMAGE "$image"
dc up -d --no-deps worker
log "реліз завершено; активний колір: $new, резерв: $old"
