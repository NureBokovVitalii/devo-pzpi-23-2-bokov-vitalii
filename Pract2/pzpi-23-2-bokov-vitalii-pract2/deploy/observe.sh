#!/usr/bin/env bash
# Спостереження після перемикання: readiness, частка 5xx і p95 затримки за журналом Nginx.
# Два невдалі виміри поспіль -> код 1 (deploy.sh виконає відкат).
set -Eeuo pipefail
source "$(dirname "$0")/lib.sh"

checks=${CHECKS:-30}; interval=${INTERVAL:-10}
max_errors=${MAX_ERROR_PERCENT:-1}; max_p95=${MAX_P95_MS:-800}; min_requests=${MIN_REQUESTS:-20}
start=$(date +%s); bad=0

for i in $(seq "$checks"); do
  sleep "$interval"
  from=$(( $(date +%s) - interval )); [ "$from" -lt "$start" ] && from=$start
  read -r total errors p95 < <(tail -n 100000 logs/access.log | awk -v from="$from" '$1 >= from {print $2, $3}' |
    sort -k2,2n | awk '{t[NR]=$2; if ($1 >= 500) e++} END {k=int(NR*0.95+0.5); if (k<1) k=1; print NR+0, e+0, int(t[k]*1000)}')
  ready=ok
  dc exec -T edge wget -q -T 3 -O /dev/null "http://app-$(active_color):8080/health/ready" || ready=fail

  verdict=ok
  [ "$ready" = ok ] || verdict=bad
  if [ "$total" -ge "$min_requests" ]; then
    [ $((errors * 100)) -le $((total * max_errors)) ] || verdict=bad
    [ "$p95" -le "$max_p95" ] || verdict=bad
  fi
  log "перевірка $i/$checks: запитів $total, 5xx $errors, p95 $p95 мс, readiness $ready -> $verdict"
  if [ "$verdict" = bad ]; then bad=$((bad + 1)); else bad=0; fi
  [ "$bad" -lt 2 ] || { log "пороги перевищено двічі поспіль"; exit 1; }
done
