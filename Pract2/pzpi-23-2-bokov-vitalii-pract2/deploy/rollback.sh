#!/usr/bin/env bash
# Відкат: повернути трафік на попередній колір. Нова схема сумісна зі старим кодом, тому БД не змінюється.
set -Eeuo pipefail
source "$(dirname "$0")/lib.sh"

bad=$(active_color)
prev=$(other_color "$bad")
log "ВІДКАТ: $bad -> $prev"
wait_ready "$prev" || { log "app-$prev не готовий, потрібне втручання чергового"; exit 2; }
switch_to "$prev"
sleep "${DRAIN:-10}"   # старі процеси Nginx завершують розпочаті запити
dc stop "app-$bad"
log "трафік повернуто на app-$prev"
